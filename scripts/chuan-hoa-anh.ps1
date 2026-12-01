<#
.SYNOPSIS
    Chuẩn hóa ảnh sản phẩm về cùng kích thước, cùng tỉ lệ và đặt sản phẩm vào chính giữa khung.

.DESCRIPTION
    Đọc mọi ảnh .png/.jpg trong -Nguon, xuất JPEG vuông -Canh px (mặc định 1200) vào -Dich, giữ tên tệp.
    Sản phẩm chiếm khoảng -TiLe (mặc định 0.68) cạnh khung; ảnh cận cảnh chỉ cắt vuông ở giữa.
    Đặt tên ảnh: <mã sản phẩm viết thường>-<thứ tự>.jpg, ví dụ gw-n001-1.jpg (ảnh 1 là ảnh chính).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/chuan-hoa-anh.ps1 -Nguon D:\anh-goc -Dich database\anh-san-pham
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Nguon,
    [Parameter(Mandatory = $true)][string]$Dich,
    [int]$Canh = 1200,
    [double]$TiLe = 0.68,
    [int]$ChatLuong = 85
)

$ErrorActionPreference = 'Stop'
Add-Type -ReferencedAssemblies System.Drawing -Path (Join-Path $PSScriptRoot 'ChuanHoaAnh.cs')
New-Item -ItemType Directory -Force $Dich | Out-Null

Get-ChildItem $Nguon -File | Where-Object { $_.Extension -in '.png', '.jpg', '.jpeg' } | Sort-Object Name | ForEach-Object {
    $ra = Join-Path (Resolve-Path $Dich) ($_.BaseName.ToLowerInvariant() + '.jpg')
    $thongTin = [ChuanHoaAnh]::XuLy($_.FullName, $ra, $Canh, $TiLe, [long]$ChatLuong)
    '{0,-16} {1}' -f $_.BaseName, $thongTin
}
