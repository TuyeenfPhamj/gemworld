<#
.SYNOPSIS
    Đặt lại mật khẩu một tài khoản quản trị GemWorld trực tiếp trong database (khi nhận bàn giao hoặc quên mật khẩu).

.DESCRIPTION
    Dùng cho người quản lý máy chủ: ai sửa được ConnectionStrings.config và vào được database thì mới chạy được.
    Băm bằng đúng thư viện website (BCrypt.Net-Next 4.2.0, EnhancedHashPassword, độ khó 11, DLL trong src\GemWorld.Web\Bin),
    tăng PhienBanXacThuc để phiên đăng nhập cũ của tài khoản hết hiệu lực, mở khóa nếu đang bị khóa, ghi nhật ký
    'dat_lai_mat_khau'. Mật khẩu không ghi ra màn hình (trừ khi dùng -TaoMatKhau), không lưu ở đâu khác.

.EXAMPLE
    dat-lai-mat-khau.cmd quanly
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File scripts\dat-lai-mat-khau.ps1 -TenDangNhap nhanvien -TaoMatKhau
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$TenDangNhap,
    [switch]$TaoMatKhau
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$goc = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$bin = Join-Path $goc 'src\GemWorld.Web\Bin'
$cauHinh = Join-Path $goc 'src\GemWorld.Web\ConnectionStrings.config'

function Doc-MatKhau([string]$nhan) {
    $an = Read-Host -AsSecureString $nhan
    $con = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($an)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($con) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($con) }
}

try {
    if (-not (Test-Path $cauHinh)) { throw 'Chưa có src\GemWorld.Web\ConnectionStrings.config. Chạy chay-gemworld.cmd trước.' }
    $ten = $TenDangNhap.Trim().ToLowerInvariant()

    if ($TaoMatKhau) {
        $by = New-Object byte[] 12
        [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($by)
        $matKhau = 'Gw-' + ([Convert]::ToBase64String($by) -replace '[+/=]', 'x')
    }
    else {
        $matKhau = Doc-MatKhau "Mật khẩu mới cho $ten (ít nhất 10 ký tự)"
        if ($matKhau -cne (Doc-MatKhau 'Nhập lại mật khẩu')) { throw 'Hai lần nhập không khớp.' }
    }
    if ($matKhau.Length -lt 10 -or $matKhau.Length -gt 128) { throw 'Mật khẩu cần từ 10 đến 128 ký tự.' }
    if ($matKhau.IndexOf($ten, [StringComparison]::OrdinalIgnoreCase) -ge 0) { throw 'Mật khẩu không được chứa tên đăng nhập.' }

    # BCrypt cần System.Memory... nằm cùng thư mục Bin.
    [AppDomain]::CurrentDomain.add_AssemblyResolve({
        param($nguon, $suKien)
        $tep = Join-Path $bin ((($suKien.Name -split ',')[0]) + '.dll')
        if (Test-Path $tep) { return [Reflection.Assembly]::LoadFrom($tep) }
        return $null
    })
    Add-Type -Path (Join-Path $bin 'BCrypt-Net-Next.dll')
    $bam = [BCrypt.Net.BCrypt]::EnhancedHashPassword($matKhau, 11)

    [xml]$xml = Get-Content -LiteralPath $cauHinh -Raw -Encoding UTF8
    $chuoi = ($xml.connectionStrings.add | Where-Object { $_.name -eq 'GemWorld' } | Select-Object -First 1).connectionString
    $kn = New-Object System.Data.SqlClient.SqlConnection $chuoi
    $kn.Open()
    try {
        $lenh = $kn.CreateCommand()
        $lenh.CommandText = @"
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @Id int = (SELECT Id FROM dbo.TAI_KHOAN WITH (UPDLOCK, HOLDLOCK) WHERE TenDangNhap = @Ten AND DaLuuTru = 0);
IF @Id IS NULL BEGIN ROLLBACK; SELECT CAST(NULL AS int); RETURN; END;
UPDATE dbo.TAI_KHOAN SET MatKhauBam = @Bam, HoatDong = 1, PhienBanXacThuc = PhienBanXacThuc + 1, NgayCapNhat = SYSUTCDATETIME()
WHERE Id = @Id;
DECLARE @DoiTuong varchar(40) = CONVERT(varchar(40), @Id);
EXEC dbo.sp_NhatKy_Ghi @NguoiId = NULL, @HanhDong = 'dat_lai_mat_khau', @LoaiDoiTuong = 'tai_khoan', @DoiTuongId = @DoiTuong,
    @LyDo = N'Đặt lại trên máy chủ bằng scripts/dat-lai-mat-khau.ps1';
COMMIT;
SELECT @Id;
"@
        [void]$lenh.Parameters.Add('@Ten', [System.Data.SqlDbType]::VarChar, 50)
        $lenh.Parameters['@Ten'].Value = $ten
        [void]$lenh.Parameters.Add('@Bam', [System.Data.SqlDbType]::VarChar, 100)
        $lenh.Parameters['@Bam'].Value = $bam
        $id = $lenh.ExecuteScalar()
    }
    finally { $kn.Dispose() }

    if ($id -is [System.DBNull] -or $null -eq $id) { throw "Không có tài khoản '$ten' (hoặc tài khoản đã lưu trữ)." }
    Write-Host "Đã đặt lại mật khẩu cho '$ten' và mở khóa tài khoản. Phiên đăng nhập cũ của tài khoản này đã hết hiệu lực." -ForegroundColor Green
    if ($TaoMatKhau) { Write-Host "Mật khẩu mới (chỉ hiện một lần): $matKhau" -ForegroundColor Yellow }
    exit 0
}
catch {
    Write-Host ('Không đặt lại được mật khẩu: ' + $_.Exception.GetBaseException().Message) -ForegroundColor Red
    exit 1
}
