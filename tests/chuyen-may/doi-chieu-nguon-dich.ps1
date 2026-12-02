<#
.SYNOPSIS
    Đối chiếu hai database GemWorld (nguồn và đích sau khi nạp file SQL đầy đủ): schema, procedure, dữ liệu từng bảng,
    bộ đếm IDENTITY. Chỉ đọc. Dùng cho BS06–BS08 (docs/data-transfer-verification.md).

.DESCRIPTION
    Kết nối bằng đăng nhập Windows (không nhận mật khẩu qua tham số).
    - Schema: cột (kiểu, độ dài, NULL, collation, IDENTITY, công thức cột tính), index (cột, UNIQUE, điều kiện lọc),
      ràng buộc CHECK/DEFAULT/khóa ngoại, nội dung procedure/function. So theo tên, không theo thứ tự cột.
    - Dữ liệu: SHA-256 của toàn bộ dòng từng bảng (sắp theo khóa chính, mọi cột trừ rowversion), kể cả nội dung ảnh.
    - IDENTITY: Id mà dòng tiếp theo sẽ nhận ở từng bảng (đơn tiếp theo có cùng mã ở hai nơi).
    Mã thoát 0 khi mọi mục khớp.

.EXAMPLE
    powershell -File tests\chuyen-may\doi-chieu-nguon-dich.ps1 -MayNguon localhost -DbNguon GemWorld -MayDich "(localdb)\MSSQLLocalDB" -DbDich GemWorld_NhanThu
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$MayNguon,
    [Parameter(Mandatory = $true)][string]$DbNguon,
    [Parameter(Mandatory = $true)][string]$MayDich,
    [Parameter(Mandatory = $true)][string]$DbDich
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Ket-Noi([string]$may, [string]$db) {
    $b = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
    $b['Data Source'] = $may; $b['Initial Catalog'] = $db; $b['Integrated Security'] = $true
    $b['Application Name'] = 'GemWorld doi-chieu'
    $b['Encrypt'] = -not $may.StartsWith('(localdb)'); $b['TrustServerCertificate'] = $true
    $kn = New-Object System.Data.SqlClient.SqlConnection $b.ConnectionString
    $kn.Open()
    return $kn
}

function Doc([System.Data.SqlClient.SqlConnection]$kn, [string]$sql) {
    $l = $kn.CreateCommand(); $l.CommandText = $sql; $l.CommandTimeout = 300
    $t = New-Object System.Data.DataTable
    $r = $l.ExecuteReader(); try { $t.Load($r) } finally { $r.Dispose() }
    return , $t
}

function Dong-Van([System.Data.DataTable]$t) {
    # Mỗi dòng thành một chuỗi; sắp xếp để so tập hợp không phụ thuộc thứ tự trả về.
    return @($t.Rows | ForEach-Object { ($_.ItemArray | ForEach-Object { if ($_ -is [System.DBNull]) { '<null>' } else { [string]$_ } }) -join ' | ' } | Sort-Object)
}

$SchemaSql = [ordered]@{
    'Cột' = @"
SELECT t.name + '.' + c.name, TYPE_NAME(c.user_type_id), c.max_length, c.precision, c.scale, c.is_nullable,
    ISNULL(c.collation_name, ''), c.is_identity, ISNULL(cc.definition, ''), ISNULL(CONVERT(varchar(5), cc.is_persisted), '')
FROM sys.columns c JOIN sys.tables t ON t.object_id = c.object_id
LEFT JOIN sys.computed_columns cc ON cc.object_id = c.object_id AND cc.column_id = c.column_id
WHERE t.is_ms_shipped = 0
"@
    'Index' = @"
SELECT t.name + '.' + i.name, i.type_desc, i.is_unique, i.is_primary_key, i.is_unique_constraint, ISNULL(i.filter_definition, ''),
    STUFF((SELECT ',' + c.name + CASE WHEN ic.is_descending_key = 1 THEN ' DESC' ELSE '' END + CASE WHEN ic.is_included_column = 1 THEN ' (incl)' ELSE '' END
           FROM sys.index_columns ic JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
           WHERE ic.object_id = i.object_id AND ic.index_id = i.index_id ORDER BY ic.is_included_column, ic.key_ordinal, c.name FOR XML PATH('')), 1, 1, '')
FROM sys.indexes i JOIN sys.tables t ON t.object_id = i.object_id
WHERE t.is_ms_shipped = 0 AND i.type > 0
"@
    'CHECK' = "SELECT OBJECT_NAME(parent_object_id) + '.' + name, definition, is_disabled, is_not_trusted FROM sys.check_constraints"
    'DEFAULT' = "SELECT OBJECT_NAME(d.parent_object_id) + '.' + c.name, d.definition FROM sys.default_constraints d JOIN sys.columns c ON c.object_id = d.parent_object_id AND c.column_id = d.parent_column_id"
    'Khóa ngoại' = @"
SELECT f.name, OBJECT_NAME(f.parent_object_id), OBJECT_NAME(f.referenced_object_id), f.delete_referential_action_desc, f.is_disabled, f.is_not_trusted,
    STUFF((SELECT ',' + COL_NAME(fc.parent_object_id, fc.parent_column_id) + '->' + COL_NAME(fc.referenced_object_id, fc.referenced_column_id)
           FROM sys.foreign_key_columns fc WHERE fc.constraint_object_id = f.object_id ORDER BY fc.constraint_column_id FOR XML PATH('')), 1, 1, '')
FROM sys.foreign_keys f
"@
    # Bỏ CR khi so: sqlcmd gửi lệnh với xuống dòng LF, công cụ khác có thể giữ CRLF; nội dung lệnh như nhau.
    'Procedure/function' = @"
SELECT o.name, o.type_desc, CONVERT(char(64), HASHBYTES('SHA2_256', REPLACE(CONVERT(nvarchar(max), m.definition), NCHAR(13), N'')), 2), m.uses_quoted_identifier, m.uses_ansi_nulls
FROM sys.sql_modules m JOIN sys.objects o ON o.object_id = m.object_id WHERE o.is_ms_shipped = 0
"@
    'Database' = "SELECT CONVERT(nvarchar(128), DATABASEPROPERTYEX(DB_NAME(), 'Collation'))"
}

# Id mà dòng tiếp theo sẽ nhận (bảng chưa từng có dòng thì là giá trị khởi đầu, không cộng bước nhảy); -1: không có IDENTITY.
$IdKeTiep = @"
SELECT CASE WHEN OBJECTPROPERTY(OBJECT_ID(N'#T'), 'TableHasIdentity') = 0 THEN -1
    WHEN (SELECT last_value FROM sys.identity_columns WHERE object_id = OBJECT_ID(N'#T')) IS NULL THEN CONVERT(bigint, IDENT_CURRENT(N'#T'))
    ELSE CONVERT(bigint, IDENT_CURRENT(N'#T') + IDENT_INCR(N'#T')) END
"@

$nguon = Ket-Noi $MayNguon $DbNguon
$dich = Ket-Noi $MayDich $DbDich
$ketQua = @()
try {
    foreach ($muc in $SchemaSql.Keys) {
        $a = Dong-Van (Doc $nguon $SchemaSql[$muc]); $b = Dong-Van (Doc $dich $SchemaSql[$muc])
        $lech = @(Compare-Object $a $b)
        $ketQua += [pscustomobject]@{ Nhom = 'Schema'; Muc = $muc; Nguon = $a.Count; Dich = $b.Count; Khop = ($lech.Count -eq 0) }
        foreach ($l in $lech | Select-Object -First 5) { Write-Host ("    {0} {1}: {2}" -f $muc, $(if ($l.SideIndicator -eq '<=') { 'chỉ ở nguồn' } else { 'chỉ ở đích' }), $l.InputObject) -ForegroundColor Yellow }
    }

    $bangs = Doc $nguon "SELECT name, object_id FROM sys.tables WHERE is_ms_shipped = 0 ORDER BY name"
    foreach ($bg in $bangs.Rows) {
        $ten = 'dbo.[' + $bg.name + ']'
        $cot = Doc $nguon "SELECT name FROM sys.columns WHERE object_id = $($bg.object_id) AND TYPE_NAME(system_type_id) <> 'timestamp' ORDER BY name"
        $khoa = Doc $nguon "SELECT c.name FROM sys.indexes i JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id WHERE i.object_id = $($bg.object_id) AND i.is_primary_key = 1 ORDER BY ic.key_ordinal"
        $ds = ($cot.Rows | ForEach-Object { '[' + $_.name + ']' }) -join ', '
        $sx = ($khoa.Rows | ForEach-Object { '[' + $_.name + ']' }) -join ', '
        $bam = @{}
        foreach ($cap in @(@('n', $nguon), @('d', $dich))) {
            $l = $cap[1].CreateCommand(); $l.CommandText = "SELECT $ds FROM $ten ORDER BY $sx"; $l.CommandTimeout = 300
            $sha = [System.Security.Cryptography.SHA256]::Create()
            $r = $l.ExecuteReader(); $so = 0
            try {
                while ($r.Read()) {
                    $so++
                    for ($k = 0; $k -lt $r.FieldCount; $k++) {
                        $v = $r.GetValue($k)
                        if ($v -is [System.DBNull]) { [byte[]]$by = @(0) }
                        elseif ($v -is [byte[]]) { [byte[]]$by = $v }
                        elseif ($v -is [datetime]) { [byte[]]$by = [System.Text.Encoding]::UTF8.GetBytes($v.ToString('o')) }
                        else { [byte[]]$by = [System.Text.Encoding]::UTF8.GetBytes([System.Convert]::ToString($v, [System.Globalization.CultureInfo]::InvariantCulture)) }
                        $do = [System.BitConverter]::GetBytes([int]$by.Length)
                        [void]$sha.TransformBlock($do, 0, 4, $null, 0); [void]$sha.TransformBlock($by, 0, $by.Length, $null, 0)
                    }
                }
            }
            finally { $r.Dispose() }
            [void]$sha.TransformFinalBlock([byte[]]@(), 0, 0)
            $bam[$cap[0]] = @{ So = $so; Bam = [System.BitConverter]::ToString($sha.Hash).Replace('-', '').Substring(0, 16) }
        }
        $idN = (Doc $nguon $IdKeTiep.Replace('#T', $ten)).Rows[0][0]
        $idD = (Doc $dich $IdKeTiep.Replace('#T', $ten)).Rows[0][0]
        $khop = $bam.n.So -eq $bam.d.So -and $bam.n.Bam -eq $bam.d.Bam -and $idN -eq $idD
        $ketQua += [pscustomobject]@{ Nhom = 'Dữ liệu'; Muc = $bg.name; Nguon = "$($bam.n.So) dòng, $($bam.n.Bam), Id kế tiếp $idN"; Dich = "$($bam.d.So) dòng, $($bam.d.Bam), Id kế tiếp $idD"; Khop = $khop }
    }
}
finally { $nguon.Dispose(); $dich.Dispose() }

$ketQua | Format-Table Nhom, Muc, Nguon, Dich, @{ n = 'Kết quả'; e = { if ($_.Khop) { 'Khớp' } else { 'LỆCH' } } } -AutoSize | Out-String -Width 200 | Write-Output
$lechTong = @($ketQua | Where-Object { -not $_.Khop }).Count
Write-Output ("Tổng: {0} mục, {1} lệch." -f $ketQua.Count, $lechTong)
if ($lechTong -gt 0) { exit 1 } else { exit 0 }
