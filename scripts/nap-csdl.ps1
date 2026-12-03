<#
.SYNOPSIS
    Nạp file SQL đầy đủ của GemWorld (scripts\xuat-csdl.ps1 tạo ra) vào SQL Server trên máy nhận. Dùng qua nap-csdl.cmd.

.DESCRIPTION
    Đích là database trong chuỗi kết nối "GemWorld" của src/GemWorld.Web/ConnectionStrings.config, tức đúng database
    website sẽ dùng. Đổi máy chủ hay tên database thì sửa file đó, không cần sửa C# hay SQL.

    An toàn dữ liệu:
      - Database chưa có: tạo mới với collation Vietnamese_100_CI_AS.
      - Database đã có nhưng trống: nạp vào.
      - Database đã có bảng/procedure (kể cả bản GemWorld nạp trước đó): DỪNG, không xóa, không ghi đè, không nạp trùng.
      - Không bao giờ DROP hay làm trống database.
      - Toàn bộ file chạy trong một transaction; lỗi ở bất kỳ lô nào thì hoàn tác, database đích vẫn trống.
    Không nhận mật khẩu qua tham số, không in chuỗi kết nối hay mật khẩu ra màn hình.

    Mã thoát: 0 nạp xong; 1 lỗi (đã hoàn tác); 2 từ chối nạp (cấu hình sai, database không trống, sai collation);
              3 người dùng không đồng ý.

.PARAMETER TepSql
    File cần nạp. Mặc định database\ban-giao\gemworld-day-du.sql.

.PARAMETER KhongHoi
    Không hỏi xác nhận trước khi nạp (dùng khi chạy tự động).

.PARAMETER BoQuaNeuDaCo
    Database đích đã có dữ liệu GemWorld thì coi là xong (mã thoát 0) thay vì từ chối (mã 2). Dùng cho chay-gemworld.cmd:
    lần chạy đầu nạp dữ liệu, các lần sau dùng luôn database đang có. Vẫn không xóa hay ghi đè gì.

.EXAMPLE
    nap-csdl.cmd
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\nap-csdl.ps1 -KhongHoi
#>
[CmdletBinding()]
param(
    [string]$TepSql,
    [switch]$KhongHoi,
    [switch]$BoQuaNeuDaCo
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$goc = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $TepSql) { $TepSql = Join-Path $goc 'database\ban-giao\gemworld-day-du.sql' }

function Thong-Bao([string]$s, [string]$mau = 'Gray') { Write-Host $s -ForegroundColor $mau }
function Tu-Choi([string]$s) { Thong-Bao $s 'Yellow'; exit 2 }

function Mo-KetNoi([string]$chuoi) {
    $kn = New-Object System.Data.SqlClient.SqlConnection $chuoi
    $kn.Open()
    return $kn
}

function Gia-Tri([System.Data.SqlClient.SqlConnection]$kn, [string]$sql) {
    $lenh = $kn.CreateCommand()
    $lenh.CommandText = $sql
    $lenh.CommandTimeout = 60
    return $lenh.ExecuteScalar()
}

try {
    # 1. Cấu hình: cùng file với website.
    $cauHinh = Join-Path $goc 'src\GemWorld.Web\ConnectionStrings.config'
    if (-not (Test-Path $cauHinh)) {
        Tu-Choi 'Chưa có src\GemWorld.Web\ConnectionStrings.config. Chạy scripts\setup-local.ps1 (hoặc chép từ ConnectionStrings.example.config) rồi sửa máy chủ, tên database, tài khoản SQL.'
    }
    [xml]$xml = Get-Content -LiteralPath $cauHinh -Raw -Encoding UTF8
    $chuoi = ($xml.connectionStrings.add | Where-Object { $_.name -eq 'GemWorld' } | Select-Object -First 1).connectionString
    if (-not $chuoi) { Tu-Choi 'ConnectionStrings.config không có chuỗi kết nối tên GemWorld.' }
    $b = New-Object System.Data.SqlClient.SqlConnectionStringBuilder $chuoi
    $db = $b['Initial Catalog']
    if (-not $db) { Tu-Choi 'Chuỗi kết nối GemWorld chưa có Initial Catalog (tên database đích).' }
    if ($db -in 'master', 'tempdb', 'model', 'msdb') { Tu-Choi "Không nạp vào database hệ thống '$db'. Đặt Initial Catalog là tên database của GemWorld." }
    $b['Application Name'] = 'GemWorld nap-csdl'
    $b['Pooling'] = $false
    $xacThuc = if ($b['Integrated Security']) { 'đăng nhập Windows' } else { 'tài khoản SQL ' + $b['User ID'] }

    if (-not (Test-Path $TepSql)) { Tu-Choi "Không thấy file $TepSql. Tạo bằng scripts\xuat-csdl.ps1 trên máy nguồn." }
    $tep = Get-Item $TepSql
    $dau = [System.IO.File]::ReadLines($tep.FullName) | Select-Object -First 2
    if (-not (($dau -join ' ') -match 'GemWorld - FILE CÀI ĐẶT ĐẦY ĐỦ')) { Tu-Choi "$($tep.Name) không phải file do scripts\xuat-csdl.ps1 tạo." }

    Thong-Bao ''
    Thong-Bao 'GemWorld - nạp database' 'Cyan'
    Thong-Bao ("  Máy chủ SQL : {0} ({1})" -f $b['Data Source'], $xacThuc)
    Thong-Bao ("  Database    : {0}" -f $db)
    Thong-Bao ("  File        : {0} ({1:N1} MB)" -f $tep.FullName, ($tep.Length / 1MB))
    Thong-Bao ''

    # 2. Database đích: tạo nếu chưa có; có rồi thì phải trống.
    $bMaster = New-Object System.Data.SqlClient.SqlConnectionStringBuilder $b.ConnectionString
    $bMaster['Initial Catalog'] = 'master'
    $coDb = $null
    try {
        $kn = Mo-KetNoi $bMaster.ConnectionString
        try { $coDb = [bool](Gia-Tri $kn "SELECT CASE WHEN DB_ID(N'$($db.Replace("'", "''"))') IS NULL THEN 0 ELSE 1 END") }
        finally { $kn.Dispose() }
    }
    catch [System.Data.SqlClient.SqlException] {
        # Tài khoản không vào được master: thử thẳng database đích (nếu chưa có thì bên dưới báo lỗi kết nối).
        $coDb = $true
    }

    if (-not $coDb) {
        if (-not $KhongHoi) {
            $tl = Read-Host "Database '$db' chưa có. Tạo mới rồi nạp dữ liệu? (C = có, K = không)"
            if ($tl -notmatch '^[cCyY]') { Thong-Bao 'Đã dừng, không thay đổi gì.' 'Yellow'; exit 3 }
        }
        $kn = Mo-KetNoi $bMaster.ConnectionString
        try {
            $lenh = $kn.CreateCommand()
            $lenh.CommandText = "CREATE DATABASE [$($db.Replace(']', ']]'))] COLLATE Vietnamese_100_CI_AS"
            $lenh.CommandTimeout = 300
            [void]$lenh.ExecuteNonQuery()
        }
        catch [System.Data.SqlClient.SqlException] {
            Tu-Choi ("Không tạo được database '$db': " + $_.Exception.GetBaseException().Message + "`r`nNhờ quản trị SQL Server tạo database trống: CREATE DATABASE [$db] COLLATE Vietnamese_100_CI_AS, cấp quyền db_owner cho tài khoản trong cấu hình, rồi chạy lại.")
        }
        finally { $kn.Dispose() }
        Thong-Bao "Đã tạo database '$db' (collation Vietnamese_100_CI_AS)." 'Green'
    }

    $kn = Mo-KetNoi $b.ConnectionString
    try {
        $soDoiTuong = [int](Gia-Tri $kn 'SELECT COUNT(*) FROM sys.objects WHERE is_ms_shipped = 0')
        if ($soDoiTuong -gt 0) {
            $laGemWorld = [int](Gia-Tri $kn "SELECT CASE WHEN OBJECT_ID(N'dbo.DON_HANG', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.SAN_PHAM', N'U') IS NOT NULL THEN 1 ELSE 0 END")
            if ($laGemWorld -eq 1) {
                $soSp = Gia-Tri $kn 'SELECT COUNT(*) FROM dbo.SAN_PHAM'
                $soDon = Gia-Tri $kn 'SELECT COUNT(*) FROM dbo.DON_HANG'
                if ($BoQuaNeuDaCo) {
                    Thong-Bao ("Database '$db' đã có dữ liệu GemWorld ($soSp sản phẩm, $soDon đơn): dùng luôn, không nạp lại.") 'Green'
                    exit 0
                }
                Tu-Choi ("Database '$db' đã có dữ liệu GemWorld ($soSp sản phẩm, $soDon đơn). Bộ nạp không xóa hay ghi đè dữ liệu đang có.`r`n" +
                    "Muốn nạp bản mới: đặt Initial Catalog là tên database khác (chưa có hoặc trống) rồi chạy lại; " +
                    "hoặc tự sao lưu và xóa database cũ trong SSMS nếu chắc chắn không cần nữa.")
            }
            Tu-Choi "Database '$db' không trống ($soDoiTuong bảng/procedure/đối tượng khác). Chọn database trống hoặc tên database mới."
        }
        $coll = [string](Gia-Tri $kn "SELECT CONVERT(nvarchar(128), DATABASEPROPERTYEX(DB_NAME(), 'Collation'))")
        if ($coll -ne 'Vietnamese_100_CI_AS') {
            Tu-Choi "Database '$db' có collation $coll. GemWorld cần Vietnamese_100_CI_AS: tạo database trống bằng CREATE DATABASE [$db] COLLATE Vietnamese_100_CI_AS (hoặc để bộ nạp tự tạo với tên chưa dùng)."
        }

        if (-not $KhongHoi -and $coDb) {
            $tl = Read-Host "Nạp toàn bộ dữ liệu GemWorld vào database trống '$db'? (C = có, K = không)"
            if ($tl -notmatch '^[cCyY]') { Thong-Bao 'Đã dừng, không thay đổi gì.' 'Yellow'; exit 3 }
        }

        # 3. Chia file theo dòng GO và chạy lần lượt trên cùng một kết nối (file tự mở/đóng transaction).
        # Lô đánh dấu GW:CHI-SSMS (tạo và chuyển sang database GemWorld khi mở file trong SSMS) bị bỏ qua:
        # bộ nạp đã kết nối thẳng tới database trong ConnectionStrings.config.
        $lo = New-Object System.Collections.Generic.List[string]
        $sb = New-Object System.Text.StringBuilder
        $dongLo = New-Object System.Collections.Generic.List[int]
        $soDong = 0; $batDau = 1
        $themLo = {
            $t = $sb.ToString()
            if ($t.Trim().Length -gt 0 -and $t -notmatch '--\s*GW:CHI-SSMS') { $lo.Add($t); $dongLo.Add($batDau) }
        }
        foreach ($dong in [System.IO.File]::ReadLines($tep.FullName, [System.Text.Encoding]::UTF8)) {
            $soDong++
            if ($dong -match '^\s*GO\s*(--.*)?$') {
                . $themLo
                [void]$sb.Clear(); $batDau = $soDong + 1
            }
            # Nối dòng bằng LF như sqlcmd, để nội dung procedure trên máy nhận giống hệt khi cài bằng sqlcmd.
            else { [void]$sb.Append($dong).Append("`n") }
        }
        . $themLo

        Thong-Bao ("Đang nạp {0} lô lệnh..." -f $lo.Count)
        $dongHo = [System.Diagnostics.Stopwatch]::StartNew()
        $moc = 0
        for ($i = 0; $i -lt $lo.Count; $i++) {
            $lenh = $kn.CreateCommand()
            $lenh.CommandText = $lo[$i]
            $lenh.CommandTimeout = 0
            try { [void]$lenh.ExecuteNonQuery() }
            catch [System.Data.SqlClient.SqlException] {
                $loi = $_.Exception
                try { $h = $kn.CreateCommand(); $h.CommandText = 'IF @@TRANCOUNT > 0 ROLLBACK'; [void]$h.ExecuteNonQuery() } catch { }
                Thong-Bao ''
                Thong-Bao ("LỖI ở lô {0}/{1} (dòng {2} của file): {3}" -f ($i + 1), $lo.Count, $dongLo[$i], $loi.GetBaseException().Message) 'Red'
                Thong-Bao "Đã hoàn tác: database '$db' không có thay đổi nào từ lần nạp này." 'Yellow'
                exit 1
            }
            $phanTram = [int][Math]::Floor(($i + 1) * 10 / $lo.Count) * 10
            if ($phanTram -gt $moc) { $moc = $phanTram; Thong-Bao ("  {0,3}%  ({1:N0} giây)" -f $phanTram, $dongHo.Elapsed.TotalSeconds) }
        }

        # 4. Tóm tắt sau khi nạp (đối chiếu số dòng, checksum, ảnh đã chạy trong file trước khi COMMIT).
        $conMo = [int](Gia-Tri $kn 'SELECT @@TRANCOUNT')
        if ($conMo -ne 0) {
            try { $h = $kn.CreateCommand(); $h.CommandText = 'ROLLBACK'; [void]$h.ExecuteNonQuery() } catch { }
            Thong-Bao 'File không kết thúc transaction (thiếu COMMIT): đã hoàn tác. Tạo lại file bằng scripts\xuat-csdl.ps1.' 'Red'
            exit 1
        }
        $tom = $kn.CreateCommand()
        $tom.CommandText = @"
SELECT (SELECT COUNT(*) FROM dbo.DANH_MUC), (SELECT COUNT(*) FROM dbo.SAN_PHAM), (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM),
       (SELECT COUNT(*) FROM dbo.TAI_KHOAN), (SELECT COUNT(*) FROM dbo.DON_HANG), (SELECT COUNT(*) FROM dbo.DANH_GIA),
       (SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG)
"@
        $r = $tom.ExecuteReader()
        try {
            [void]$r.Read()
            Thong-Bao ''
            Thong-Bao ("Đã nạp xong vào '{0}' sau {1:N0} giây." -f $db, $dongHo.Elapsed.TotalSeconds) 'Green'
            Thong-Bao ("  {0} danh mục, {1} sản phẩm, {2} ảnh, {3} tài khoản, {4} đơn hàng, {5} đánh giá, {6} dòng nhật ký." -f `
                $r[0], $r[1], $r[2], $r[3], $r[4], $r[5], $r[6])
        }
        finally { $r.Dispose() }
        Thong-Bao '  Số dòng, checksum từng bảng và mã băm ảnh đã được đối chiếu với nguồn.'
        Thong-Bao '  Tiếp theo: chạy website (Ctrl+F5 trong Visual Studio) và cài tác vụ dọn đơn quá hạn: scripts\tac-vu-het-han.ps1 -Cai'
    }
    finally { $kn.Dispose() }
    exit 0
}
catch {
    # Không in chuỗi kết nối; chỉ thông điệp lỗi.
    Thong-Bao ('Không nạp được: ' + $_.Exception.GetBaseException().Message) 'Red'
    exit 1
}
