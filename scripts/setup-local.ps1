<#
.SYNOPSIS
    Chuẩn bị máy phát triển GemWorld: tạo ConnectionStrings.config từ bản mẫu (nếu chưa có)
    và kiểm tra cổng IIS Express 8089.

.DESCRIPTION
    Không ghi đè cấu hình đã có, không tạo hay thay đổi database.
    ConnectionStrings.config được Git bỏ qua; sửa chuỗi kết nối trong file đó nếu máy dùng SQL Authentication.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$web = Join-Path $PSScriptRoot '..\src\GemWorld.Web' | Resolve-Path
$mau = Join-Path $web 'ConnectionStrings.example.config'
$that = Join-Path $web 'ConnectionStrings.config'

if (Test-Path $that) {
    Write-Host "Đã có ConnectionStrings.config, giữ nguyên." -ForegroundColor Yellow
}
else {
    Copy-Item $mau $that
    Write-Host "Đã tạo ConnectionStrings.config từ bản mẫu (SQL Server localhost, đăng nhập Windows)." -ForegroundColor Green
}

$dangDung = Get-NetTCPConnection -LocalPort 8089 -State Listen -ErrorAction SilentlyContinue
if ($dangDung) {
    Write-Warning "Cổng 8089 đang được tiến trình khác sử dụng (PID $($dangDung[0].OwningProcess))."
}
else {
    Write-Host "Cổng 8089 còn trống." -ForegroundColor Green
}
