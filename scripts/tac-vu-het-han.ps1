<#
.SYNOPSIS
    Cài, gỡ hoặc kiểm tra tác vụ Windows Task Scheduler dọn đơn Chờ xác nhận quá hạn giữ 24 giờ (GemWorld).

.DESCRIPTION
    Tác vụ "GemWorld - Don qua han giu" chạy scripts\don-het-han.ps1 mỗi phút: đơn quá hạn được hủy và trả hàng về
    tồn bán kể cả khi không ai mở website. Database lấy từ src\GemWorld.Web\ConnectionStrings.config (cùng website);
    không lưu mật khẩu SQL trong tác vụ hay tham số dòng lệnh.

    Mặc định tác vụ chạy dưới tài khoản Windows hiện tại khi tài khoản này đang đăng nhập (không cần quyền quản trị,
    không lưu mật khẩu Windows). Máy tắt hoặc chưa đăng nhập thì tác vụ chạy bù ngay khi có thể; hạn giữ nằm trong SQL
    nên đơn tồn đọng vẫn được dọn đúng một lần.
    -ChayKhiDangXuat: chạy cả khi chưa đăng nhập (kiểu S4U, không lưu mật khẩu). Cần mở PowerShell bằng quyền
    Administrator; SQL Server phải ở cùng máy nếu dùng đăng nhập Windows.

    Di chuyển thư mục repo thì chạy lại -Cai để cập nhật đường dẫn.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tac-vu-het-han.ps1 -Cai
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tac-vu-het-han.ps1 -KiemTra
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tac-vu-het-han.ps1 -Go
#>
[CmdletBinding(DefaultParameterSetName = 'KiemTra')]
param(
    [Parameter(ParameterSetName = 'Cai', Mandatory = $true)][switch]$Cai,
    [Parameter(ParameterSetName = 'Cai')][switch]$ChayKhiDangXuat,
    [Parameter(ParameterSetName = 'Go', Mandatory = $true)][switch]$Go,
    [Parameter(ParameterSetName = 'KiemTra')][switch]$KiemTra
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$TenTacVu = 'GemWorld - Don qua han giu'
$ThuMucTacVu = '\GemWorld\'
$goc = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$script = Join-Path $goc 'scripts\don-het-han.ps1'

function Doc-TacVu { Get-ScheduledTask -TaskName $TenTacVu -TaskPath $ThuMucTacVu -ErrorAction SilentlyContinue }

function In-TrangThai {
    $t = Doc-TacVu
    if (-not $t) { Write-Host 'Chưa cài tác vụ dọn đơn quá hạn. Cài: scripts\tac-vu-het-han.ps1 -Cai' -ForegroundColor Yellow; return 1 }
    $i = $t | Get-ScheduledTaskInfo
    $ketQua = switch ($i.LastTaskResult) {
        0 { 'thành công' }
        267011 { 'chưa chạy lần nào' }
        267009 { 'đang chạy' }
        2147946720 { 'bỏ qua một lượt vì lượt trước chưa xong (bình thường)' }
        default { 'mã ' + $i.LastTaskResult }
    }
    Write-Host ("Tác vụ      : {0}{1} ({2})" -f $ThuMucTacVu, $TenTacVu, $t.State)
    Write-Host ("Chạy        : {0}" -f (($t.Actions | Select-Object -First 1).Arguments))
    Write-Host ("Tài khoản   : {0} ({1})" -f $t.Principal.UserId, $t.Principal.LogonType)
    Write-Host ("Lần chạy cuối: {0}, kết quả: {1}" -f $i.LastRunTime, $ketQua)
    Write-Host ("Lần chạy tới : {0}" -f $i.NextRunTime)
    # Chạy ẩn qua conhost nên mã thoát thật của script nằm trong tệp trạng thái do don-het-han.ps1 -GhiTrangThai ghi.
    $tepTrangThai = Join-Path $env:LOCALAPPDATA 'GemWorld\don-het-han.txt'
    $trangThai = if (Test-Path $tepTrangThai) { (Get-Content $tepTrangThai -Raw -Encoding UTF8).Trim() } else { '' }
    if ($trangThai) {
        $mau = if ($trangThai -match '^\S+ \S+ OK ') { 'Green' } else { 'Red' }
        Write-Host ("Kết quả script: {0}" -f $trangThai) -ForegroundColor $mau
    }
    else { Write-Host 'Kết quả script: chưa có (tác vụ chưa chạy lần nào sau khi cài).' }
    if ($t.State -eq 'Disabled') { return 1 }
    if ($trangThai -and $trangThai -notmatch '^\S+ \S+ OK ') { return 1 }
    if ($i.LastTaskResult -notin 0, 267011, 267009, 2147946720) { return 1 }
    return 0
}

try {
    if ($Go) {
        if (Doc-TacVu) {
            Unregister-ScheduledTask -TaskName $TenTacVu -TaskPath $ThuMucTacVu -Confirm:$false
            Write-Host "Đã gỡ tác vụ $TenTacVu." -ForegroundColor Green
        }
        else { Write-Host 'Chưa cài tác vụ, không có gì để gỡ.' }
        exit 0
    }

    if ($Cai) {
        if (-not (Test-Path $script)) { throw "Không thấy $script." }
        if (-not (Test-Path (Join-Path $goc 'src\GemWorld.Web\ConnectionStrings.config'))) {
            throw 'Chưa có src\GemWorld.Web\ConnectionStrings.config. Chạy scripts\setup-local.ps1 trước.'
        }
        # Chạy thử một lần trước khi cài: cấu hình hoặc SQL sai thì báo ngay, không cài tác vụ chạy lỗi mỗi phút.
        & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $script -GhiTrangThai
        if ($LASTEXITCODE -ne 0) { throw 'Chạy thử scripts\don-het-han.ps1 không thành công; sửa cấu hình kết nối rồi cài lại.' }

        # conhost --headless: chạy PowerShell không hiện cửa sổ console mỗi phút (Windows 10 1809 trở lên).
        $thamSo = "--headless powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$script`" -GhiTrangThai"
        $hanhDong = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument $thamSo -WorkingDirectory $goc
        $bay = Get-Date
        $batDau = $bay.Date.AddHours($bay.Hour).AddMinutes($bay.Minute + 1)   # đầu phút kế tiếp, lặp mỗi phút không thời hạn
        $kichHoat = New-ScheduledTaskTrigger -Once -At $batDau -RepetitionInterval (New-TimeSpan -Minutes 1)
        $caiDat = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
            -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -Hidden
        $nguoiDung = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
        $kieu = if ($ChayKhiDangXuat) { 'S4U' } else { 'Interactive' }
        $chuThe = New-ScheduledTaskPrincipal -UserId $nguoiDung -LogonType $kieu -RunLevel Limited
        $tacVu = New-ScheduledTask -Action $hanhDong -Trigger $kichHoat -Settings $caiDat -Principal $chuThe `
            -Description 'GemWorld: mỗi phút hủy đơn Chờ xác nhận quá hạn giữ 24 giờ và trả hàng về tồn bán (scripts\don-het-han.ps1). Gỡ: scripts\tac-vu-het-han.ps1 -Go'
        Register-ScheduledTask -TaskName $TenTacVu -TaskPath $ThuMucTacVu -InputObject $tacVu -Force | Out-Null
        Write-Host ("Đã cài tác vụ {0}, chạy mỗi phút từ {1:HH:mm}." -f $TenTacVu, $batDau) -ForegroundColor Green
        Write-Host 'Kiểm tra sau vài phút: scripts\tac-vu-het-han.ps1 -KiemTra'
        exit 0
    }

    exit (In-TrangThai)
}
catch {
    $loi = $_.Exception.GetBaseException().Message
    if ($loi -match 'Access is denied|0x80070005|Truy cập bị từ chối') { $loi += ' (-ChayKhiDangXuat cần mở PowerShell bằng quyền Administrator.)' }
    Write-Host ('Không thực hiện được: ' + $loi) -ForegroundColor Red
    exit 1
}
