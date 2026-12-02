<#
.SYNOPSIS
    Dọn đơn Chờ xác nhận đã quá hạn giữ 24 giờ (GemWorld).

.DESCRIPTION
    Gọi dbo.sp_DonHang_HetHanGiu: đơn quá hạn chuyển Đã hủy, trả lượng giữ, ghi lịch sử, sổ kho và nhật ký trong
    cùng transaction. Chạy nhiều lần hay chạy đồng thời đều không trả giữ hai lần; hạn giữ lưu trong SQL nên
    máy tắt rồi bật lại vẫn dọn đúng các đơn tồn đọng.

    Chuỗi kết nối đọc từ src/GemWorld.Web/ConnectionStrings.config (cùng cấu hình với website), không nhận mật khẩu
    qua tham số dòng lệnh và không ghi chuỗi kết nối ra màn hình/log.

    Dùng cho Windows Task Scheduler mỗi phút (F10 hướng dẫn cài/gỡ). Website không cần có người truy cập.
    Mã thoát: 0 = chạy xong, 1 = lỗi (đọc cấu hình hoặc SQL).
    -GhiTrangThai: ghi kết quả lần chạy cuối (giờ, số đơn đã hủy hoặc thông báo lỗi; không có chuỗi kết nối) vào
    %LOCALAPPDATA%\GemWorld\don-het-han.txt (ghi đè, không phình to). Tác vụ Task Scheduler dùng cờ này vì chạy ẩn
    qua conhost --headless thì Task Scheduler không nhận được mã thoát; scripts\tac-vu-het-han.ps1 -KiemTra đọc tệp này.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\don-het-han.ps1
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 5000)][int]$SoDonToiDa = 500,
    [switch]$GhiTrangThai
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Ghi-TrangThai([string]$dong) {
    if (-not $GhiTrangThai) { return }
    try {
        $thuMuc = Join-Path $env:LOCALAPPDATA 'GemWorld'
        if (-not (Test-Path $thuMuc)) { New-Item -ItemType Directory -Path $thuMuc | Out-Null }
        [System.IO.File]::WriteAllText((Join-Path $thuMuc 'don-het-han.txt'), $dong, (New-Object System.Text.UTF8Encoding($false)))
    }
    catch { }
}

try {
    $goc = Resolve-Path (Join-Path $PSScriptRoot '..')
    $cauHinh = Join-Path $goc 'src\GemWorld.Web\ConnectionStrings.config'
    if (-not (Test-Path $cauHinh)) { throw 'Chưa có ConnectionStrings.config. Chạy scripts/setup-local.ps1 trước.' }

    [xml]$xml = Get-Content -LiteralPath $cauHinh -Raw -Encoding UTF8
    $chuoi = ($xml.connectionStrings.add | Where-Object { $_.name -eq 'GemWorld' } | Select-Object -First 1).connectionString
    if (-not $chuoi) { throw 'ConnectionStrings.config không có chuỗi kết nối tên GemWorld.' }

    $ketNoi = New-Object System.Data.SqlClient.SqlConnection $chuoi
    try {
        $ketNoi.Open()
        $lenh = $ketNoi.CreateCommand()
        $lenh.CommandType = [System.Data.CommandType]::StoredProcedure
        $lenh.CommandText = 'dbo.sp_DonHang_HetHanGiu'
        $lenh.CommandTimeout = 120
        [void]$lenh.Parameters.Add('@SoDonToiDa', [System.Data.SqlDbType]::Int)
        $lenh.Parameters['@SoDonToiDa'].Value = $SoDonToiDa
        $traVe = $lenh.Parameters.Add('@RETURN_VALUE', [System.Data.SqlDbType]::Int)
        $traVe.Direction = [System.Data.ParameterDirection]::ReturnValue
        [void]$lenh.ExecuteNonQuery()
        $soDon = [int]$traVe.Value
    }
    finally {
        $ketNoi.Dispose()
    }

    $thongBao = '{0:yyyy-MM-dd HH:mm:ss} OK Đã hủy {1} đơn quá hạn giữ 24 giờ.' -f (Get-Date), $soDon
    Ghi-TrangThai $thongBao
    Write-Output $thongBao
    exit 0
}
catch {
    # Chỉ ghi thông điệp lỗi, không in chuỗi kết nối.
    $loi = $_.Exception.GetBaseException().Message -replace '\s+', ' '
    Ghi-TrangThai ('{0:yyyy-MM-dd HH:mm:ss} LOI {1}' -f (Get-Date), $loi)
    Write-Error ('Không dọn được đơn quá hạn: ' + $loi)
    exit 1
}
