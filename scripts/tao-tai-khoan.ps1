<#
.SYNOPSIS
    Tạo tài khoản quản trị (admin hoặc nhân viên) cho GemWorld.

.DESCRIPTION
    Băm mật khẩu bằng đúng thư viện BCrypt.Net-Next 4.2.0 của website (EnhancedHashPassword, độ khó 11)
    rồi gọi dbo.sp_TaiKhoan_Tao. Chuỗi kết nối đọc từ src/GemWorld.Web/ConnectionStrings.config.
    Mật khẩu không được ghi vào database dạng rõ, không ghi vào log.

    Cần restore NuGet trước (thư mục packages/ có BCrypt.Net-Next.4.2.0).

.EXAMPLE
    # Hỏi mật khẩu (không hiện khi gõ)
    powershell -ExecutionPolicy Bypass -File scripts/tao-tai-khoan.ps1 -TenDangNhap quanly -HoTen "Nguyễn Văn An" -VaiTro admin

.EXAMPLE
    # Tạo mật khẩu ngẫu nhiên và in ra một lần
    powershell -ExecutionPolicy Bypass -File scripts/tao-tai-khoan.ps1 -TenDangNhap nhanvien1 -HoTen "Trần Thị Bình" -VaiTro staff -TaoMatKhau
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$TenDangNhap,
    [Parameter(Mandatory = $true)][string]$HoTen,
    [Parameter(Mandatory = $true)][ValidateSet('admin', 'staff')][string]$VaiTro,
    [string]$Email,
    [string]$DienThoai,
    [string]$MatKhau,
    [switch]$TaoMatKhau
)

$ErrorActionPreference = 'Stop'
$goc = Resolve-Path (Join-Path $PSScriptRoot '..')
$dll = Join-Path $goc 'packages\BCrypt.Net-Next.4.2.0\lib\net48\BCrypt-Net-Next.dll'
$cauHinh = Join-Path $goc 'src\GemWorld.Web\ConnectionStrings.config'

if (-not (Test-Path $dll)) { throw "Chưa có $dll. Hãy Restore NuGet Packages trước." }
if (-not (Test-Path $cauHinh)) { throw "Chưa có ConnectionStrings.config. Chạy scripts/setup-local.ps1 trước." }

$ten = $TenDangNhap.Trim().ToLowerInvariant()
if ($ten -notmatch '^[a-z0-9._-]{3,50}$') { throw 'Tên đăng nhập gồm 3–50 ký tự a-z, 0-9, dấu chấm, gạch dưới, gạch ngang.' }

if ($TaoMatKhau) {
    $bytes = New-Object byte[] 12
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $MatKhau = 'Gw-' + ([Convert]::ToBase64String($bytes) -replace '[+/=]', 'x')
}
elseif (-not $MatKhau) {
    $an = Read-Host -AsSecureString "Mật khẩu cho $ten (ít nhất 10 ký tự)"
    $MatKhau = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($an))
}
if ($MatKhau.Length -lt 10 -or $MatKhau.Length -gt 128) { throw 'Mật khẩu cần từ 10 đến 128 ký tự.' }
if ($MatKhau.IndexOf($ten, [StringComparison]::OrdinalIgnoreCase) -ge 0) { throw 'Mật khẩu không được chứa tên đăng nhập.' }

# BCrypt cần System.Memory/Buffers/Unsafe/Vectors: nạp đúng bản trong packages/ (phiên bản khác bản trong GAC).
$phuThuoc = @{}
Get-ChildItem (Join-Path $goc 'packages') -Recurse -Filter *.dll |
    Where-Object { $_.FullName -match '\\lib\\(net462|net48)\\' } |
    ForEach-Object { $phuThuoc[$_.BaseName] = $_.FullName }
[AppDomain]::CurrentDomain.add_AssemblyResolve({
    param($nguon, $suKien)
    $tenNgan = ($suKien.Name -split ',')[0]
    if ($phuThuoc.ContainsKey($tenNgan)) { return [Reflection.Assembly]::LoadFrom($phuThuoc[$tenNgan]) }
    return $null
})
Add-Type -Path $dll
$bam = [BCrypt.Net.BCrypt]::EnhancedHashPassword($MatKhau, 11)

$xml = [xml](Get-Content $cauHinh -Raw -Encoding UTF8)
$chuoi = ($xml.connectionStrings.add | Where-Object { $_.name -eq 'GemWorld' }).connectionString
if (-not $chuoi) { throw 'ConnectionStrings.config không có chuỗi kết nối tên GemWorld.' }

$ketNoi = New-Object System.Data.SqlClient.SqlConnection $chuoi
try {
    $ketNoi.Open()
    $lenh = $ketNoi.CreateCommand()
    $lenh.CommandType = [System.Data.CommandType]::StoredProcedure
    $lenh.CommandText = 'dbo.sp_TaiKhoan_Tao'
    [void]$lenh.Parameters.AddWithValue('@TenDangNhap', $ten)
    [void]$lenh.Parameters.AddWithValue('@HoTen', $HoTen.Trim())
    [void]$lenh.Parameters.AddWithValue('@Email', $(if ($Email) { $Email.Trim() } else { [DBNull]::Value }))
    [void]$lenh.Parameters.AddWithValue('@DienThoai', $(if ($DienThoai) { $DienThoai.Trim() } else { [DBNull]::Value }))
    [void]$lenh.Parameters.AddWithValue('@MatKhauBam', $bam)
    [void]$lenh.Parameters.AddWithValue('@VaiTro', $VaiTro)
    $doc = $lenh.ExecuteReader()
    [void]$doc.Read()
    $ketQua = $doc['KetQua']
    $doc.Close()
}
finally {
    $ketNoi.Dispose()
}

switch ($ketQua) {
    'thanh_cong' {
        Write-Host "Đã tạo tài khoản '$ten' ($VaiTro)." -ForegroundColor Green
        if ($TaoMatKhau) { Write-Host "Mật khẩu tạm: $MatKhau  (đổi ngay sau lần đăng nhập đầu)" -ForegroundColor Yellow }
    }
    'da_ton_tai' { Write-Warning "Tên đăng nhập '$ten' đã tồn tại. Không thay đổi gì."; exit 2 }
    default { throw "Không tạo được tài khoản: $ketQua" }
}
