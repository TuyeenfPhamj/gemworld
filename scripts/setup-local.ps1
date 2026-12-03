<#
.SYNOPSIS
    Chuẩn bị máy phát triển GemWorld: tạo ConnectionStrings.config từ bản mẫu (nếu chưa có), chép DLL vào Bin theo
    các file *.dll.refresh và kiểm tra cổng IIS Express 8089.

.DESCRIPTION
    Không ghi đè cấu hình đã có, không tạo hay thay đổi database.
    Visual Studio tự chép DLL theo *.dll.refresh khi build; bước chép ở đây để build bằng dòng lệnh (aspnet_compiler)
    từ bản checkout mới. Package NuGet phải được restore trước (thư mục packages/).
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

# DLL tham chiếu: Bin chỉ commit *.dll.refresh (đường dẫn tới packages/ hoặc lib/).
$thieu = @()
Get-ChildItem (Join-Path $web 'Bin') -Filter *.dll.refresh | ForEach-Object {
    $nguon = Join-Path $web ((Get-Content $_.FullName -TotalCount 1).Trim())
    $dich = Join-Path $_.DirectoryName ($_.Name -replace '\.refresh$', '')
    if (-not (Test-Path $nguon)) { $thieu += $_.Name -replace '\.refresh$', '' }
    elseif (-not (Test-Path $dich) -or (Get-FileHash $nguon).Hash -ne (Get-FileHash $dich).Hash) { Copy-Item $nguon $dich -Force }
}
if ($thieu.Count) {
    Write-Warning ("Chưa có {0}. Restore NuGet (Visual Studio: chuột phải solution > Restore NuGet Packages) rồi chạy lại." -f ($thieu -join ', '))
}
else {
    Write-Host "Bin đã đủ DLL theo *.dll.refresh." -ForegroundColor Green
}

$dangDung = Get-NetTCPConnection -LocalPort 8089 -State Listen -ErrorAction SilentlyContinue
if ($dangDung) {
    Write-Warning "Cổng 8089 đang được tiến trình khác sử dụng (PID $($dangDung[0].OwningProcess))."
}
else {
    Write-Host "Cổng 8089 còn trống." -ForegroundColor Green
}
