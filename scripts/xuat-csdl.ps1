<#
.SYNOPSIS
    Xuất toàn bộ database GemWorld ra MỘT file SQL cài đặt (schema, procedure và mọi dữ liệu) để chuyển sang máy khác.

.DESCRIPTION
    Nguồn là database mà website đang dùng: chuỗi kết nối "GemWorld" trong src/GemWorld.Web/ConnectionStrings.config.
    Không nhận mật khẩu qua tham số, không in chuỗi kết nối.

    File xuất gồm:
      0. Khi mở trong SSMS: tạo database GemWorld (Vietnamese_100_CI_AS) nếu chưa có rồi chuyển sang đó. Hai lô này
         đánh dấu GW:CHI-SSMS; nap-csdl.ps1 bỏ qua chúng vì đã kết nối thẳng tới database đích.
      1. Khối kiểm tra: chỉ chạy trên database TRỐNG, collation Vietnamese_100_CI_AS.
      2. Schema + procedure: nội dung các script trong database/ theo đúng thứ tự cài đặt (bỏ USE/CREATE DATABASE để
         nạp được vào database tên bất kỳ). Bỏ qua 003, 021, 027 vì chỉ chứa dữ liệu mẫu, dữ liệu thật nằm ở phần 3.
      3. Dữ liệu: mọi bảng, giữ nguyên Id (IDENTITY_INSERT), nội dung ảnh nhị phân, HTML mô tả, mật khẩu đã băm,
         quyền, đơn, sổ kho, giao dịch, đánh giá, nhật ký. Bản ghi mẫu mà phần 2 vừa tạo được xóa trước khi chép.
         Bộ đếm IDENTITY đặt về đúng giá trị nguồn (đơn tiếp theo có cùng mã như ở máy nguồn).
      4. Đối chiếu: số dòng và checksum từng bảng, mã băm ảnh; sai lệch thì báo lỗi và hoàn tác.
    Toàn bộ nằm trong một transaction: lỗi ở bất kỳ đâu thì database đích vẫn trống. Trước mỗi lô có một lô chốt:
    transaction đã bị hủy (lỗi ở lô trước) thì bật NOEXEC, nên SSMS không chạy tiếp các lô sau như chế độ thường.

    Dữ liệu được đọc trong một transaction SERIALIZABLE nên ảnh chụp nhất quán giữa các bảng (thao tác ghi trên
    website chờ trong lúc xuất, thường vài giây).

.PARAMETER TepRa
    Đường dẫn file kết quả. Mặc định database\ban-giao\gemworld-day-du.sql.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\xuat-csdl.ps1
#>
[CmdletBinding()]
param(
    [string]$TepRa
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$VN = [System.Globalization.CultureInfo]::InvariantCulture

# Thứ tự cài đặt. Dấu * = chỉ chứa dữ liệu mẫu, không đưa vào file xuất.
$ThuTu = @('001', '002', '*003', '*027', '028', '004', '005', '022', '007', '023', '008', '026', '009', '011', '010',
    '013', '016', '017', '019', '020', '*021', '024')

$goc = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $TepRa) { $TepRa = Join-Path $goc 'database\ban-giao\gemworld-day-du.sql' }
$TepRa = [System.IO.Path]::GetFullPath($TepRa)

function Doc-ChuoiKetNoi {
    $cauHinh = Join-Path $goc 'src\GemWorld.Web\ConnectionStrings.config'
    if (-not (Test-Path $cauHinh)) { throw 'Chưa có src\GemWorld.Web\ConnectionStrings.config. Chạy scripts\setup-local.ps1 trước.' }
    [xml]$xml = Get-Content -LiteralPath $cauHinh -Raw -Encoding UTF8
    $chuoi = ($xml.connectionStrings.add | Where-Object { $_.name -eq 'GemWorld' } | Select-Object -First 1).connectionString
    if (-not $chuoi) { throw 'ConnectionStrings.config không có chuỗi kết nối tên GemWorld.' }
    $b = New-Object System.Data.SqlClient.SqlConnectionStringBuilder $chuoi
    $b['Application Name'] = 'GemWorld xuat-csdl'
    return $b
}

function Chuoi-Sql([string]$s, [bool]$unicode) {
    # Văn bản một dòng: xuống dòng ghi bằng NCHAR(13)/NCHAR(10) để không dòng dữ liệu nào trông như lệnh GO.
    $tien = if ($unicode) { 'N' } else { '' }
    $ham = if ($unicode) { 'NCHAR' } else { 'CHAR' }
    $t = $tien + "'" + $s.Replace("'", "''") + "'"
    if ($s.IndexOf("`r") -ge 0 -or $s.IndexOf("`n") -ge 0) {
        $t = $t.Replace("`r", "' + $ham(13) + $tien'").Replace("`n", "' + $ham(10) + $tien'")
    }
    return $t
}

function Gia-Tri($v, [string]$kieu) {
    if ($v -is [System.DBNull]) { return 'NULL' }
    switch ($kieu) {
        { $_ -in 'nvarchar', 'nchar', 'ntext', 'xml', 'sysname' } { return (Chuoi-Sql ([string]$v) $true) }
        { $_ -in 'varchar', 'char', 'text' } { return (Chuoi-Sql ([string]$v) $false) }
        { $_ -in 'int', 'bigint', 'smallint', 'tinyint', 'decimal', 'numeric', 'money', 'smallmoney' } { return ([System.Convert]::ToString($v, $VN)) }
        'bit' { if ($v) { return '1' } else { return '0' } }
        { $_ -in 'float', 'real' } { return ([double]$v).ToString('R', $VN) }
        'datetime2' { return "'" + ([datetime]$v).ToString('yyyy-MM-ddTHH:mm:ss.fffffff', $VN) + "'" }
        'datetime' { return "'" + ([datetime]$v).ToString('yyyy-MM-ddTHH:mm:ss.fff', $VN) + "'" }
        'smalldatetime' { return "'" + ([datetime]$v).ToString('yyyy-MM-ddTHH:mm:ss', $VN) + "'" }
        'date' { return "'" + ([datetime]$v).ToString('yyyy-MM-dd', $VN) + "'" }
        'datetimeoffset' { return "'" + ([datetimeoffset]$v).ToString('yyyy-MM-ddTHH:mm:ss.fffffffzzz', $VN) + "'" }
        'time' { return "'" + ([timespan]$v).ToString('hh\:mm\:ss\.fffffff', $VN) + "'" }
        'uniqueidentifier' { return "'" + ([guid]$v).ToString() + "'" }
        { $_ -in 'varbinary', 'binary', 'image' } {
            $b = [byte[]]$v
            if ($b.Length -eq 0) { return '0x' }
            return '0x' + [System.BitConverter]::ToString($b).Replace('-', '')
        }
        default { throw "Chưa hỗ trợ xuất kiểu dữ liệu $kieu." }
    }
}

function Doc-Bang([System.Data.SqlClient.SqlConnection]$kn, [System.Data.SqlClient.SqlTransaction]$gd, [string]$sql) {
    $lenh = $kn.CreateCommand()
    $lenh.Transaction = $gd
    $lenh.CommandTimeout = 300
    $lenh.CommandText = $sql
    $bang = New-Object System.Data.DataTable
    $doc = $lenh.ExecuteReader()
    try { $bang.Load($doc) } finally { $doc.Dispose() }
    return , $bang
}

try {
    $b = Doc-ChuoiKetNoi
    $nguon = $b['Initial Catalog']
    if (-not $nguon) { throw 'Chuỗi kết nối GemWorld chưa có Initial Catalog (tên database).' }
    Write-Output ("Nguồn: máy chủ {0}, database {1}" -f $b['Data Source'], $nguon)

    # 1. Đọc các script cài đặt.
    $schema = New-Object System.Text.StringBuilder
    $daDung = @()
    foreach ($so in $ThuTu) {
        if ($so.StartsWith('*')) { continue }
        $tep = Get-ChildItem (Join-Path $goc 'database') -Filter "$so`_*.sql" | Select-Object -First 1
        if (-not $tep) { throw "Thiếu script database\$so`_*.sql." }
        $noiDung = [System.IO.File]::ReadAllText($tep.FullName, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
        # Bỏ chọn database cố định để nạp được vào database tên bất kỳ (database đích do bộ nạp chọn).
        $noiDung = [regex]::Replace($noiDung, '(?im)^\s*IF\s+DB_ID\(N''GemWorld''\)\s+IS\s+NULL\s*\r?\n\s*CREATE\s+DATABASE\s+GemWorld[^\r\n]*\r?\n', '')
        $noiDung = [regex]::Replace($noiDung, '(?im)^\s*USE\s+GemWorld\s*;?\s*\r?\n', '')
        if ($noiDung -match '(?im)^\s*(USE\s+|CREATE\s+DATABASE)') { throw "$($tep.Name) còn lệnh USE/CREATE DATABASE chưa xử lý." }
        $noiDung = $noiDung -replace "(?<!`r)`n", "`r`n"
        [void]$schema.AppendLine('-- ==== ' + $tep.Name + ' ' + ('=' * [Math]::Max(3, 100 - $tep.Name.Length)))
        [void]$schema.AppendLine($noiDung.TrimEnd())
        [void]$schema.AppendLine('GO')
        $daDung += $tep.Name
    }

    $kn = New-Object System.Data.SqlClient.SqlConnection $b.ConnectionString
    $kn.Open()
    $gd = $kn.BeginTransaction([System.Data.IsolationLevel]::Serializable)
    try {
        $thongTin = Doc-Bang $kn $gd "SELECT CONVERT(nvarchar(128), DATABASEPROPERTYEX(DB_NAME(), 'Collation')) AS Coll, CONVERT(varchar(30), SYSUTCDATETIME(), 126) AS Luc"
        if ($thongTin.Rows[0].Coll -ne 'Vietnamese_100_CI_AS') { throw "Database nguồn có collation $($thongTin.Rows[0].Coll), cần Vietnamese_100_CI_AS." }
        $luc = $thongTin.Rows[0].Luc

        $bangs = Doc-Bang $kn $gd @"
SELECT t.object_id, s.name AS SchemaTen, t.name AS Ten,
    (SELECT CONVERT(bigint, ic.last_value) FROM sys.identity_columns ic WHERE ic.object_id = t.object_id) AS IdentityCuoi,
    OBJECTPROPERTY(t.object_id, 'TableHasIdentity') AS CoIdentity
FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
WHERE t.is_ms_shipped = 0
ORDER BY t.name
"@
        $phanDuLieu = New-Object System.Text.StringBuilder
        $phanKiemTra = New-Object System.Text.StringBuilder
        $tomTat = @()

        foreach ($bg in $bangs.Rows) {
            $ten = '[' + $bg.SchemaTen + '].[' + $bg.Ten + ']'
            $cot = Doc-Bang $kn $gd @"
SELECT c.name, TYPE_NAME(c.system_type_id) AS Kieu, c.is_identity
FROM sys.columns c
WHERE c.object_id = $($bg.object_id) AND c.is_computed = 0 AND TYPE_NAME(c.system_type_id) NOT IN ('timestamp')
ORDER BY c.column_id
"@
            $khoa = Doc-Bang $kn $gd @"
SELECT c.name FROM sys.indexes i
JOIN sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE i.object_id = $($bg.object_id) AND i.is_primary_key = 1 ORDER BY ic.key_ordinal
"@
            $dsCot = @($cot.Rows | ForEach-Object { '[' + $_.name + ']' })
            $kieuCot = @($cot.Rows | ForEach-Object { $_.Kieu })
            $coNhiPhan = @($kieuCot | Where-Object { $_ -in 'varbinary', 'binary', 'image' }).Count -gt 0
            $sapXep = if ($khoa.Rows.Count) { ($khoa.Rows | ForEach-Object { '[' + $_.name + ']' }) -join ', ' } else { $dsCot[0] }
            $cotCheck = ($cot.Rows | Where-Object { $_.Kieu -notin 'text', 'ntext', 'image', 'xml' } | ForEach-Object { '[' + $_.name + ']' }) -join ', '

            $duLieu = Doc-Bang $kn $gd "SELECT $($dsCot -join ', ') FROM $ten WITH (TABLOCK, HOLDLOCK) ORDER BY $sapXep"
            $tong = Doc-Bang $kn $gd "SELECT COUNT_BIG(*) AS SoDong, ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM($cotCheck)), 0) AS Tong FROM $ten"
            $soDong = [long]$tong.Rows[0].SoDong
            $checksum = [int]$tong.Rows[0].Tong
            $tomTat += [pscustomobject]@{ Bang = $bg.Ten; SoDong = $soDong }

            [void]$phanDuLieu.AppendLine("-- $ten`: $soDong dòng")
            if ($soDong -gt 0) {
                if ($bg.CoIdentity -eq 1) { [void]$phanDuLieu.AppendLine("SET IDENTITY_INSERT $ten ON;") }
                $moiLenh = if ($coNhiPhan) { 1 } else { 100 }
                $moiLo = if ($coNhiPhan) { 10 } else { 1000 }
                $dau = "INSERT $ten ($($dsCot -join ', ')) VALUES"
                $i = 0
                foreach ($r in $duLieu.Rows) {
                    $giaTri = for ($k = 0; $k -lt $dsCot.Count; $k++) { Gia-Tri $r[$k] $kieuCot[$k] }
                    $dong = '(' + ($giaTri -join ', ') + ')'
                    if ($i % $moiLenh -eq 0) {
                        if ($i -gt 0) { [void]$phanDuLieu.AppendLine(';') }
                        if ($i -gt 0 -and $i % $moiLo -eq 0) { [void]$phanDuLieu.AppendLine('GO') }
                        [void]$phanDuLieu.AppendLine($dau)
                        [void]$phanDuLieu.Append('    ' + $dong)
                    }
                    else { [void]$phanDuLieu.Append(",`r`n    " + $dong) }
                    $i++
                }
                [void]$phanDuLieu.AppendLine(';')
                if ($bg.CoIdentity -eq 1) { [void]$phanDuLieu.AppendLine("SET IDENTITY_INSERT $ten OFF;") }
            }
            if ($bg.CoIdentity -eq 1 -and -not ($bg.IdentityCuoi -is [System.DBNull])) {
                # Đặt bộ đếm IDENTITY về giá trị cuối của nguồn; bảng chưa từng có dòng thì RESEED trả đúng giá trị đó
                # cho dòng đầu tiên nên cộng thêm 1.
                $cuoi = [long]$bg.IdentityCuoi
                [void]$phanDuLieu.AppendLine(@"
DECLARE @Cuoi bigint = $cuoi, @Lenh nvarchar(300);
IF (SELECT last_value FROM sys.identity_columns WHERE object_id = OBJECT_ID(N'$ten')) IS NULL SET @Cuoi += 1;
SET @Lenh = N'DBCC CHECKIDENT (N''$ten'', RESEED, ' + CONVERT(nvarchar(30), @Cuoi) + N') WITH NO_INFOMSGS;';
EXEC (@Lenh);
"@.TrimEnd())
            }
            [void]$phanDuLieu.AppendLine('GO')

            [void]$phanKiemTra.AppendLine(@"
IF OBJECT_ID(N'$ten', N'U') IS NULL OR (SELECT COUNT_BIG(*) FROM $ten) <> $soDong
    OR (SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM($cotCheck)), 0) FROM $ten) <> $checksum
    INSERT @Lech VALUES (N'$($bg.Ten)');
"@.TrimEnd())
            Write-Output ("  {0,-22} {1,6} dòng" -f $bg.Ten, $soDong)
        }
        $gd.Commit()
    }
    catch { try { $gd.Rollback() } catch { }; throw }
    finally { $kn.Dispose() }

    $dsBang = @($bangs.Rows | ForEach-Object { '[' + $_.SchemaTen + '].[' + $_.Ten + ']' })
    $tongDong = ($tomTat | Measure-Object SoDong -Sum).Sum

    $w = New-Object System.Text.StringBuilder
    [void]$w.AppendLine(@"
/*
    GemWorld - FILE CÀI ĐẶT ĐẦY ĐỦ (schema, procedure và toàn bộ dữ liệu). Tạo tự động bởi scripts\xuat-csdl.ps1, không sửa tay.

    Xuất lúc (UTC): $luc
    Database nguồn: $nguon
    Số bảng: $($tomTat.Count); tổng số dòng: $tongDong
$(($tomTat | ForEach-Object { '        {0,-22} {1,7}' -f $_.Bang, $_.SoDong }) -join "`r`n")
    Script cài đặt đã gộp: $($daDung -join ', ')

    CÁCH NẠP BẰNG SSMS: kết nối tới SQL Server, File → Open → File… chọn file này, bấm Execute (F5).
    File tự tạo database GemWorld (collation Vietnamese_100_CI_AS) nếu chưa có và chỉ nạp khi database đó còn trống,
    không xóa hay ghi đè dữ liệu đang có. Muốn tên database khác: sửa chữ GemWorld ở hai lô GW:CHI-SSMS ngay dưới
    và Initial Catalog trong ConnectionStrings.config cho giống nhau.

    Trên máy phát triển có thể dùng nap-csdl.cmd: nạp vào database ghi trong ConnectionStrings.config.

    Toàn bộ nằm trong một transaction; lỗi ở bất kỳ đâu thì dừng, database vẫn trống.
*/
SET NOEXEC OFF; -- lần chạy trước trong cùng cửa sổ SSMS có thể đã bật NOEXEC
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
-- GW:CHI-SSMS: tạo database đích khi chưa có.
IF DB_ID(N'GemWorld') IS NULL CREATE DATABASE GemWorld COLLATE Vietnamese_100_CI_AS;
GO
-- GW:CHI-SSMS: chuyển sang database đích.
USE GemWorld;
GO
-- 1. KIỂM TRA ĐÍCH: database trống, đúng collation. Sai thì dừng, không chạy lô nào sau.
DECLARE @Loi nvarchar(400) = CASE
    WHEN DB_NAME() IN (N'master', N'tempdb', N'model', N'msdb')
        THEN N'Đang ở database hệ thống ' + DB_NAME() + N': chưa tạo hoặc chưa chuyển được sang database GemWorld (xem lỗi phía trên).'
    WHEN EXISTS (SELECT 1 FROM sys.objects WHERE is_ms_shipped = 0)
        THEN N'Database ' + DB_NAME() + N' không trống (đã nạp trước đó?). File này chỉ nạp vào database trống, không ghi đè dữ liệu đang có.'
    WHEN CONVERT(nvarchar(128), DATABASEPROPERTYEX(DB_NAME(), 'Collation')) <> N'Vietnamese_100_CI_AS'
        THEN N'Database ' + DB_NAME() + N' có collation ' + CONVERT(nvarchar(128), DATABASEPROPERTYEX(DB_NAME(), 'Collation'))
            + N'. Xóa database trống đó rồi chạy lại file (file tự tạo với collation Vietnamese_100_CI_AS).'
    END;
IF @Loi IS NOT NULL
BEGIN
    RAISERROR(@Loi, 16, 1);
    SET NOEXEC ON;
END;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
-- 2. SCHEMA VÀ PROCEDURE =============================================================================================
"@)
    [void]$w.Append($schema.ToString())
    [void]$w.AppendLine(@"
-- 3. DỮ LIỆU ==========================================================================================================
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
-- Tạm tắt khóa ngoại/CHECK để chép theo thứ tự bất kỳ; bật lại kèm kiểm tra toàn bộ ở cuối.
$(($dsBang | ForEach-Object { "ALTER TABLE $_ NOCHECK CONSTRAINT ALL;" }) -join "`r`n")
-- Xóa bản ghi mẫu mà phần 2 vừa tạo (quyền, thông tin cửa hàng, ...) để thay bằng dữ liệu nguồn.
$(($dsBang | ForEach-Object { "DELETE FROM $_;" }) -join "`r`n")
GO
"@)
    [void]$w.Append($phanDuLieu.ToString())
    [void]$w.AppendLine(@"
-- 4. ĐỐI CHIẾU =========================================================================================================
$(($dsBang | ForEach-Object { "ALTER TABLE $_ WITH CHECK CHECK CONSTRAINT ALL;" }) -join "`r`n")
GO
DECLARE @Lech TABLE (Bang nvarchar(128));
$($phanKiemTra.ToString().TrimEnd())
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1)
    OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1)
    INSERT @Lech VALUES (N'(ràng buộc chưa bật lại)');
IF EXISTS (SELECT 1 FROM dbo.ANH_SAN_PHAM WHERE MaBam <> LOWER(CONVERT(char(64), HASHBYTES('SHA2_256', NoiDung), 2)))
    INSERT @Lech VALUES (N'ANH_SAN_PHAM (mã băm nội dung ảnh)');
IF EXISTS (SELECT 1 FROM @Lech)
BEGIN
    DECLARE @DsLech nvarchar(2000) = N'Dữ liệu sau khi nạp không khớp nguồn ở: '
        + (SELECT STRING_AGG(Bang, N', ') FROM @Lech) + N'. Đã hoàn tác.';
    THROW 50100, @DsLech, 1;
END;
GO
-- 5. HOÀN TẤT
COMMIT;
GO
SELECT N'GemWorld: đã nạp xong $($tomTat.Count) bảng, $tongDong dòng vào database ' + DB_NAME() + N'.' AS KetQua;
GO
"@)

    $thuMuc = Split-Path $TepRa -Parent
    if (-not (Test-Path $thuMuc)) { New-Item -ItemType Directory -Path $thuMuc | Out-Null }
    $noiDungRa = $w.ToString() -replace "(?<!`r)`n", "`r`n"

    # Lô chốt sau mỗi GO trong phần transaction: lỗi ở một lô làm XACT_ABORT hủy transaction, lô chốt kế tiếp thấy
    # @@TRANCOUNT = 0 thì báo lỗi và bật NOEXEC, nên SSMS (vốn chạy tiếp lô sau khi có lỗi) không ghi gì thêm.
    $chot = "IF @@TRANCOUNT = 0 BEGIN RAISERROR(N'GemWorld: đã dừng vì lỗi ở lô phía trên; mọi thay đổi đã được hoàn tác, database vẫn trống. Sửa nguyên nhân rồi chạy lại file.', 16, 1); SET NOEXEC ON; END;`r`nGO`r`n"
    $a = $noiDungRa.IndexOf('-- 2. SCHEMA VÀ PROCEDURE')
    $z = $noiDungRa.IndexOf('-- 5. HOÀN TẤT')
    if ($a -lt 0 -or $z -lt $a) { throw 'Không tìm thấy mốc phần 2 / phần 5 để chèn lô chốt.' }
    $giua = [regex]::Replace($noiDungRa.Substring($a, $z - $a), '(?m)^([ \t]*GO[ \t]*(--[^\r\n]*)?)\r\n',
        [System.Text.RegularExpressions.MatchEvaluator] { param($m) $m.Groups[1].Value + "`r`n" + $chot })
    $noiDungRa = $noiDungRa.Substring(0, $a) + $giua + $noiDungRa.Substring($z)
    [System.IO.File]::WriteAllText($TepRa, $noiDungRa, (New-Object System.Text.UTF8Encoding($true)))
    $kichThuoc = (Get-Item $TepRa).Length / 1MB
    Write-Output ("Đã xuất {0} bảng, {1} dòng → {2} ({3:N1} MB)." -f $tomTat.Count, $tongDong, $TepRa, $kichThuoc)
    exit 0
}
catch {
    Write-Error ('Không xuất được database: ' + $_.Exception.GetBaseException().Message)
    exit 1
}
