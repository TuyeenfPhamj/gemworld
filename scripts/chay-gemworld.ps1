<#
.SYNOPSIS
    Chạy GemWorld trên máy mới bằng một lệnh: chuẩn bị cấu hình, nạp database (lần đầu), cài tác vụ dọn đơn quá hạn,
    mở website bằng IIS Express. Dùng qua chay-gemworld.cmd ở thư mục gốc.

.DESCRIPTION
    Dành cho bản tải về (Download ZIP trên GitHub hoặc git clone), không cần Visual Studio hay Restore NuGet:
      1. Gỡ nhãn "tải từ Internet" khỏi các tệp trong thư mục (để PowerShell/.NET không chặn script và DLL).
      2. src\GemWorld.Web\ConnectionStrings.config: chưa có thì tạo từ bản mẫu (SQL Server localhost, đăng nhập Windows)
         và mở Notepad để sửa máy chủ, tên database, tài khoản SQL.
      3. Thử kết nối SQL Server; lỗi thì báo cách sửa cấu hình rồi dừng.
      4. Database: chưa có hoặc trống thì nạp database\ban-giao\gemworld-day-du.sql (scripts\nap-csdl.ps1); đã có dữ liệu
         GemWorld thì dùng luôn. Không bao giờ xóa hay ghi đè database.
      5. Hỏi cài tác vụ Windows dọn đơn quá hạn giữ 24 giờ mỗi phút (bỏ qua với LocalDB).
      6. Chạy IIS Express ở cổng 8089 và mở trình duyệt. Đóng cửa sổ (hoặc Ctrl+C) để tắt website.
    Chạy lại bao nhiêu lần cũng được: bước nào đã xong thì bỏ qua.

    Cần có: Windows 10/11 (.NET Framework 4.8), SQL Server 2017 trở lên (Express/Developer/LocalDB), IIS Express
    (cài kèm Visual Studio hoặc tải riêng từ Microsoft).

.PARAMETER Cong
    Cổng IIS Express, mặc định 8089.
.PARAMETER KhongHoi
    Không hỏi gì: không mở Notepad, không cài tác vụ (trừ khi có -CaiTacVu), không mở trình duyệt. Dùng khi chạy tự động.
.PARAMETER CaiTacVu
    Cài tác vụ dọn đơn quá hạn mà không hỏi.
.PARAMETER KhongChayWeb
    Chỉ chuẩn bị cấu hình và database, không chạy IIS Express.
#>
[CmdletBinding()]
param(
    [ValidateRange(1024, 65535)][int]$Cong = 8089,
    [switch]$KhongHoi,
    [switch]$CaiTacVu,
    [switch]$KhongChayWeb
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$goc = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$web = Join-Path $goc 'src\GemWorld.Web'
$cauHinh = Join-Path $web 'ConnectionStrings.config'

function Buoc([string]$s) { Write-Host ''; Write-Host $s -ForegroundColor Cyan }
function Dung([string]$s) { Write-Host ''; Write-Host $s -ForegroundColor Red; exit 1 }
function Hoi([string]$cauHoi, [bool]$macDinh) {
    if ($KhongHoi) { return $false }
    $goiY = if ($macDinh) { 'C/k' } else { 'c/K' }
    $tl = Read-Host "$cauHoi ($goiY)"
    if ([string]::IsNullOrWhiteSpace($tl)) { return $macDinh }
    return $tl -match '^[cCyY]'
}

Write-Host 'GemWorld - chạy website trên máy này' -ForegroundColor Cyan
Write-Host "Thư mục: $goc"

# 1. Tệp tải từ Internet mang nhãn Zone.Identifier: PowerShell có thể chặn script, .NET có thể chặn DLL.
Get-ChildItem -LiteralPath $goc -Recurse -File -Include *.ps1, *.cmd, *.dll -ErrorAction SilentlyContinue |
    Unblock-File -ErrorAction SilentlyContinue

# 2. Cấu hình kết nối.
Buoc '[1/5] Cấu hình kết nối SQL Server'
if (-not (Test-Path $cauHinh)) {
    Copy-Item (Join-Path $web 'ConnectionStrings.example.config') $cauHinh
    Write-Host "Đã tạo $cauHinh"
    Write-Host 'Mặc định: SQL Server trên máy này (localhost), đăng nhập Windows, database GemWorld.'
    if (Hoi 'Mở file bằng Notepad để sửa máy chủ / tên database / tài khoản SQL?' $true) {
        Write-Host 'Sửa xong thì LƯU file và ĐÓNG Notepad để tiếp tục...' -ForegroundColor Yellow
        Start-Process notepad.exe -ArgumentList "`"$cauHinh`"" -Wait
    }
}
[xml]$xml = Get-Content -LiteralPath $cauHinh -Raw -Encoding UTF8
$chuoi = ($xml.connectionStrings.add | Where-Object { $_.name -eq 'GemWorld' } | Select-Object -First 1).connectionString
if (-not $chuoi) { Dung "Trong $cauHinh không có dòng <add name=`"GemWorld`" connectionString=`"...`" />. Xóa file rồi chạy lại để tạo bản mẫu." }
$b = New-Object System.Data.SqlClient.SqlConnectionStringBuilder $chuoi
$may = $b['Data Source']; $db = $b['Initial Catalog']
$laLocalDb = ([string]$may).ToLowerInvariant().StartsWith('(localdb)')
Write-Host ("Máy chủ: {0}   Database: {1}   Đăng nhập: {2}" -f $may, $db, $(if ($b['Integrated Security']) { 'Windows' } else { 'SQL, tài khoản ' + $b['User ID'] }))

# 3. Thử kết nối tới máy chủ (master), không cần database đã có.
$bThu = New-Object System.Data.SqlClient.SqlConnectionStringBuilder $b.ConnectionString
$bThu['Initial Catalog'] = 'master'; $bThu['Connect Timeout'] = 15; $bThu['Pooling'] = $false
try {
    $kn = New-Object System.Data.SqlClient.SqlConnection $bThu.ConnectionString
    $kn.Open()
    $lenh = $kn.CreateCommand(); $lenh.CommandText = "SELECT CONVERT(int, SERVERPROPERTY('ProductMajorVersion'))"
    $phienBan = [int]$lenh.ExecuteScalar()
    $kn.Dispose()
}
catch {
    $loi = $_.Exception.GetBaseException().Message
    $goiY = @('Kiểm tra trong ' + $cauHinh + ':',
        '  - Data Source: tên máy chủ SQL (vd. localhost, .\SQLEXPRESS, (localdb)\MSSQLLocalDB). Xem trong SQL Server Management Studio, ô "Server name".',
        '  - Đăng nhập Windows: Integrated Security=True. Tài khoản SQL: bỏ Integrated Security, thêm User ID=...;Password=...',
        '  - LocalDB: đặt Encrypt=False.',
        '  - Dịch vụ SQL Server đang chạy (services.msc).')
    if ($loi -match 'Login failed|Đăng nhập') { $goiY += '  - Tài khoản không đăng nhập được vào máy chủ (đăng nhập Windows cần được cấp quyền trong SQL Server).' }
    Dung ("Không kết nối được SQL Server: $loi`r`n" + ($goiY -join "`r`n") + "`r`nSửa xong chạy lại chay-gemworld.cmd.")
}
if ($phienBan -lt 14) { Dung "SQL Server quá cũ (phiên bản $phienBan). GemWorld cần SQL Server 2017 trở lên." }
Write-Host 'Kết nối được.' -ForegroundColor Green

# 4. Database: nạp lần đầu, lần sau dùng luôn.
Buoc '[2/5] Database'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $goc 'scripts\nap-csdl.ps1') -KhongHoi -BoQuaNeuDaCo
if ($LASTEXITCODE -ne 0) { Dung 'Chưa chuẩn bị được database (xem thông báo phía trên). Sửa rồi chạy lại chay-gemworld.cmd.' }

# 5. DLL website (đã commit sẵn trong Bin; kiểm tra để báo lỗi rõ nếu thiếu).
Buoc '[3/5] Thư viện website'
$thieu = Get-ChildItem (Join-Path $web 'Bin') -Filter *.dll.refresh | ForEach-Object { $_.Name -replace '\.refresh$', '' } |
    Where-Object { -not (Test-Path (Join-Path $web "Bin\$_")) }
if ($thieu) { Dung ("Thiếu DLL trong src\GemWorld.Web\Bin: " + ($thieu -join ', ') + '. Tải lại toàn bộ repo (Download ZIP) hoặc mở GemWorld.sln trong Visual Studio và Restore NuGet.') }
Write-Host 'Đủ DLL (BCrypt.Net-Next, FreeTextBox, SqlDataAccess, System.*).' -ForegroundColor Green

# 6. Tác vụ dọn đơn quá hạn.
Buoc '[4/5] Tác vụ dọn đơn quá hạn giữ 24 giờ'
$tacVu = Join-Path $goc 'scripts\tac-vu-het-han.ps1'
$daCai = Get-ScheduledTask -TaskPath '\GemWorld\' -TaskName 'GemWorld - Don qua han giu' -ErrorAction SilentlyContinue
$dungThuMuc = $daCai -and (($daCai.Actions | Select-Object -First 1).Arguments -like "*$goc\scripts\don-het-han.ps1*")
if ($laLocalDb) {
    Write-Host 'Bỏ qua: LocalDB không chạy được từ Task Scheduler. Website vẫn tự dọn đơn quá hạn khi có người truy cập.'
}
elseif ($dungThuMuc) {
    Write-Host 'Đã cài trước đó (chạy mỗi phút).' -ForegroundColor Green
}
elseif ($CaiTacVu -or (Hoi 'Cài tác vụ Windows chạy mỗi phút để hủy đơn quá 24 giờ chưa xác nhận và trả hàng về kho?' $true)) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tacVu -Cai
    if ($LASTEXITCODE -ne 0) { Write-Host 'Chưa cài được tác vụ; website vẫn chạy. Thử lại sau: scripts\tac-vu-het-han.ps1 -Cai' -ForegroundColor Yellow }
}
else { Write-Host 'Không cài. Cài sau bằng: scripts\tac-vu-het-han.ps1 -Cai' }

if ($KhongChayWeb) { Write-Host ''; Write-Host 'Đã chuẩn bị xong (không chạy website theo yêu cầu).' -ForegroundColor Green; exit 0 }

# 7. IIS Express.
Buoc '[5/5] Chạy website'
$iis = @("$env:ProgramFiles\IIS Express\iisexpress.exe", "${env:ProgramFiles(x86)}\IIS Express\iisexpress.exe") |
    Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iis) {
    Dung ("Chưa có IIS Express. Cài một trong hai:`r`n" +
        "  - Visual Studio (workload ASP.NET and web development) rồi mở GemWorld.sln, nhấn Ctrl+F5; hoặc`r`n" +
        "  - IIS Express 10 từ trang tải của Microsoft (tìm 'IIS 10.0 Express'), rồi chạy lại chay-gemworld.cmd.")
}
if (Get-NetTCPConnection -LocalPort $Cong -State Listen -ErrorAction SilentlyContinue) {
    try { $dangChay = (Invoke-WebRequest "http://localhost:$Cong/" -UseBasicParsing -TimeoutSec 10).Content -match 'GemWorld' } catch { $dangChay = $false }
    if ($dangChay) { Write-Host "GemWorld đã chạy sẵn ở http://localhost:$Cong/" -ForegroundColor Green; if (-not $KhongHoi) { Start-Process "http://localhost:$Cong/" }; exit 0 }
    Dung "Cổng $Cong đang bị chương trình khác dùng. Tắt chương trình đó, hoặc chạy: chay-gemworld.cmd -Cong 8090"
}

$p = Start-Process -FilePath $iis -ArgumentList "/path:`"$web`"", "/port:$Cong", '/clr:v4.0', '/trace:error' -NoNewWindow -PassThru
$url = "http://localhost:$Cong/"
Write-Host 'Đang khởi động (lần đầu ASP.NET biên dịch trang, mất khoảng 10–30 giây)...'
$sanSang = $false
for ($i = 0; $i -lt 90 -and -not $p.HasExited; $i++) {
    try { if ((Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 60).StatusCode -eq 200) { $sanSang = $true; break } } catch { Start-Sleep -Seconds 1 }
}
if (-not $sanSang) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }; Dung 'Website không khởi động được (xem thông báo IIS Express phía trên).' }

Write-Host ''
Write-Host '=====================================================================' -ForegroundColor Green
Write-Host " Cửa hàng : $url" -ForegroundColor Green
Write-Host " Quản trị : ${url}Admin/" -ForegroundColor Green
Write-Host ' Tài khoản: quản trị viên quanly, quocbao; nhân viên nhanvien, ngoctram, hoanglong' -ForegroundColor Green
Write-Host '            Mật khẩu: người bàn giao cung cấp, hoặc tự đặt lại: dat-lai-mat-khau.cmd quanly' -ForegroundColor Green
Write-Host ' Đóng cửa sổ này hoặc nhấn Ctrl+C để tắt website.' -ForegroundColor Green
Write-Host '=====================================================================' -ForegroundColor Green
if (-not $KhongHoi) { Start-Process $url }
Wait-Process -Id $p.Id
