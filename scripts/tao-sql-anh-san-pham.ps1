<#
.SYNOPSIS
    Tạo database/027_catalog_images.sql chứa nội dung ảnh sản phẩm từ thư mục database/anh-san-pham.

.DESCRIPTION
    Mỗi tệp <mã viết thường>-<thứ tự>.jpg (ví dụ gw-n001-1.jpg) thành một lệnh INSERT có nội dung ảnh dạng 0x...
    Ảnh thứ tự 1 là ảnh chính. Lệnh chỉ thêm ảnh còn thiếu theo (sản phẩm, thứ tự), chạy lại không nhân bản.
    Chạy lại script này mỗi khi thêm/thay ảnh trong database/anh-san-pham (sau khi chuẩn hóa bằng chuan-hoa-anh.ps1).
#>
[CmdletBinding()]
param(
    [string]$ThuMuc,
    [string]$TepRa
)

$ErrorActionPreference = 'Stop'
# PowerShell 5.1 chưa có $PSScriptRoot trong giá trị mặc định của param, nên gán ở đây.
if (-not $ThuMuc) { $ThuMuc = Join-Path $PSScriptRoot '..\database\anh-san-pham' }
if (-not $TepRa) { $TepRa = Join-Path $PSScriptRoot '..\database\027_catalog_images.sql' }
Add-Type -AssemblyName System.Drawing
$sha = [System.Security.Cryptography.SHA256]::Create()
$utf8Bom = New-Object System.Text.UTF8Encoding $true
$ra = New-Object System.IO.StreamWriter ((Resolve-Path (Split-Path $TepRa)).Path + '\' + (Split-Path $TepRa -Leaf)), $false, $utf8Bom
$ra.NewLine = "`r`n"
try {
    $ra.WriteLine('/*')
    $ra.WriteLine('    GemWorld 027 - Nội dung ảnh sản phẩm (tạo tự động bởi scripts/tao-sql-anh-san-pham.ps1, không sửa tay).')
    $ra.WriteLine('    Chạy sau 003_catalog_seed.sql. Chỉ thêm ảnh còn thiếu; không ghi đè ảnh đã thay trong quản trị.')
    $ra.WriteLine('*/')
    $ra.WriteLine('SET ANSI_NULLS ON;')
    $ra.WriteLine('SET QUOTED_IDENTIFIER ON;')
    $ra.WriteLine('GO')
    $ra.WriteLine('USE GemWorld;')
    $ra.WriteLine('GO')
    $ra.WriteLine('SET NOCOUNT ON;')
    $ra.WriteLine('GO')

    $dem = 0
    Get-ChildItem $ThuMuc -Filter *.jpg | Sort-Object Name | ForEach-Object {
        if ($_.BaseName -notmatch '^(gw-[a-z]\d{3})-([1-8])$') { throw "Tên ảnh không đúng quy ước: $($_.Name)" }
        $ma = $Matches[1].ToUpperInvariant()
        $thuTu = [int]$Matches[2]
        $byte = [System.IO.File]::ReadAllBytes($_.FullName)
        if ($byte.Length -gt 2097152) { throw "$($_.Name) vượt 2 MB" }
        $anh = [System.Drawing.Image]::FromFile($_.FullName)
        $rong = $anh.Width; $cao = $anh.Height
        $anh.Dispose()
        $bam = ([BitConverter]::ToString($sha.ComputeHash($byte)) -replace '-', '').ToLowerInvariant()
        $hex = [BitConverter]::ToString($byte) -replace '-', ''
        $moTa = if ($thuTu -eq 1) { 's.Ten' } else { "s.Ten + N', ảnh $thuTu'" }
        $chinh = if ($thuTu -eq 1) { 1 } else { 0 }
        $ra.WriteLine("INSERT dbo.ANH_SAN_PHAM (SanPhamId, NoiDung, KieuNoiDung, Rong, Cao, MaBam, MoTaAnh, ThuTu, LaAnhChinh)")
        $ra.WriteLine("SELECT s.Id, 0x$hex, 'image/jpeg', $rong, $cao, '$bam', $moTa, $thuTu, $chinh")
        $ra.WriteLine("FROM dbo.SAN_PHAM s")
        $ra.WriteLine("WHERE s.Ma = '$ma' AND NOT EXISTS (SELECT 1 FROM dbo.ANH_SAN_PHAM a WHERE a.SanPhamId = s.Id AND a.ThuTu = $thuTu);")
        $ra.WriteLine('GO')
        $dem++
    }

    $ra.WriteLine('SELECT COUNT(*) AS SoAnh, COUNT(DISTINCT SanPhamId) AS SoSanPham, MIN(SoAnhMoiSanPham) AS ItNhat, MAX(SoAnhMoiSanPham) AS NhieuNhat')
    $ra.WriteLine('FROM (SELECT SanPhamId, COUNT(*) OVER (PARTITION BY SanPhamId) AS SoAnhMoiSanPham FROM dbo.ANH_SAN_PHAM) x;')
    $ra.WriteLine('GO')
}
finally {
    $ra.Dispose()
}
Write-Host "Đã ghi $dem ảnh vào $TepRa"
