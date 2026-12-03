/*
    GemWorld 005 - Procedure xác thực, hồ sơ, đổi mật khẩu và nhật ký.
    Mật khẩu chỉ đi vào đây dưới dạng mã băm BCrypt do website hoặc scripts/tao-tai-khoan.ps1 tạo.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

CREATE OR ALTER PROCEDURE dbo.sp_NhatKy_Ghi
    @NguoiId int = NULL,
    @HanhDong varchar(40),
    @LoaiDoiTuong varchar(30),
    @DoiTuongId varchar(40) = NULL,
    @Truoc nvarchar(2000) = NULL,
    @Sau nvarchar(2000) = NULL,
    @LyDo nvarchar(300) = NULL,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.NHAT_KY_HE_THONG (NguoiId, HanhDong, LoaiDoiTuong, DoiTuongId, Truoc, Sau, LyDo, DiaChiIp)
    VALUES (@NguoiId, @HanhDong, @LoaiDoiTuong, @DoiTuongId, @Truoc, @Sau, @LyDo, @DiaChiIp);
END;
GO

-- Toàn bộ ma trận quyền (vai trò → mã quyền). Website đọc và lưu đệm ngắn hạn.
CREATE OR ALTER PROCEDURE dbo.sp_PhanQuyen_DanhSach
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.VaiTro, v.QuyenMa
    FROM dbo.VAI_TRO_QUYEN v
    INNER JOIN dbo.QUYEN q ON q.Ma = v.QuyenMa
    ORDER BY v.VaiTro, q.ThuTu;
END;
GO

-- Tìm theo tên đăng nhập (đã chuẩn hóa). Trả cả tài khoản bị khóa để báo đúng sau khi mật khẩu khớp.
CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_TimDangNhap
    @TenDangNhap varchar(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, MatKhauBam, PhienBanXacThuc, HoatDong
    FROM dbo.TAI_KHOAN
    WHERE TenDangNhap = @TenDangNhap AND DaLuuTru = 0;
END;
GO

-- Danh tính cho mỗi request quản trị; chỉ tài khoản đang hoạt động.
CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_DanhTinh
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, TenDangNhap, HoTen, Email, DienThoai, VaiTro, PhienBanXacThuc, LanDangNhapCuoi
    FROM dbo.TAI_KHOAN
    WHERE Id = @Id AND HoatDong = 1 AND DaLuuTru = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_GhiDangNhap
    @Id int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    UPDATE dbo.TAI_KHOAN SET LanDangNhapCuoi = SYSUTCDATETIME() WHERE Id = @Id;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @Id, @HanhDong = 'dang_nhap', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @DiaChiIp = @DiaChiIp;
    COMMIT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_GhiDangXuat
    @Id int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @Id, @HanhDong = 'dang_xuat', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @DiaChiIp = @DiaChiIp;
END;
GO

-- Sửa hồ sơ bản thân (không đổi tên đăng nhập, vai trò). Trả 1 nếu cập nhật được.
CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_CapNhatHoSo
    @Id int,
    @PhienBan int,
    @HoTen nvarchar(100),
    @Email nvarchar(254) = NULL,
    @DienThoai varchar(15) = NULL,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    DECLARE @Truoc nvarchar(2000);
    SELECT @Truoc = (SELECT HoTen, Email, DienThoai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM dbo.TAI_KHOAN WITH (UPDLOCK, HOLDLOCK)
    WHERE Id = @Id AND PhienBanXacThuc = @PhienBan AND HoatDong = 1 AND DaLuuTru = 0;

    IF @Truoc IS NULL
    BEGIN
        ROLLBACK;
        SELECT 0 AS KetQua;
        RETURN;
    END;

    UPDATE dbo.TAI_KHOAN
    SET HoTen = @HoTen, Email = @Email, DienThoai = @DienThoai, NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @Id;

    DECLARE @Sau nvarchar(2000) = (SELECT @HoTen AS HoTen, @Email AS Email, @DienThoai AS DienThoai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @Id, @HanhDong = 'sua_ho_so', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @Truoc = @Truoc, @Sau = @Sau, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 1 AS KetQua;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_MatKhau
    @Id int,
    @PhienBan int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MatKhauBam FROM dbo.TAI_KHOAN
    WHERE Id = @Id AND PhienBanXacThuc = @PhienBan AND HoatDong = 1 AND DaLuuTru = 0;
END;
GO

-- Đổi mật khẩu bản thân: tăng phiên bản xác thực để các phiên khác hết hiệu lực. Trả phiên bản mới, 0 nếu thất bại.
CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_DoiMatKhau
    @Id int,
    @PhienBan int,
    @MatKhauBam varchar(100),
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    UPDATE dbo.TAI_KHOAN
    SET MatKhauBam = @MatKhauBam, PhienBanXacThuc = PhienBanXacThuc + 1, NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @Id AND PhienBanXacThuc = @PhienBan AND HoatDong = 1 AND DaLuuTru = 0;

    IF @@ROWCOUNT = 0
    BEGIN
        ROLLBACK;
        SELECT 0 AS PhienBanMoi;
        RETURN;
    END;

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @Id, @HanhDong = 'doi_mat_khau', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT @PhienBan + 1 AS PhienBanMoi;
END;
GO

/*
    Tạo tài khoản quản trị. Dùng cho công cụ khởi tạo (scripts/tao-tai-khoan.ps1) và module Tài khoản (F06).
    Kết quả: thanh_cong + Id, hoặc da_ton_tai / khong_hop_le.
*/
CREATE OR ALTER PROCEDURE dbo.sp_TaiKhoan_Tao
    @TenDangNhap varchar(50),
    @HoTen nvarchar(100),
    @Email nvarchar(254) = NULL,
    @DienThoai varchar(15) = NULL,
    @MatKhauBam varchar(100),
    @VaiTro varchar(10),
    @NguoiTaoId int = NULL,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @VaiTro NOT IN ('admin', 'staff') OR LEN(ISNULL(@MatKhauBam, '')) < 50
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WITH (UPDLOCK, HOLDLOCK) WHERE TenDangNhap = @TenDangNhap)
    BEGIN
        ROLLBACK;
        SELECT 'da_ton_tai' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    INSERT dbo.TAI_KHOAN (TenDangNhap, HoTen, Email, DienThoai, MatKhauBam, VaiTro)
    VALUES (@TenDangNhap, @HoTen, @Email, @DienThoai, @MatKhauBam, @VaiTro);
    DECLARE @Id int = SCOPE_IDENTITY();

    DECLARE @Sau nvarchar(2000) = (SELECT @TenDangNhap AS TenDangNhap, @HoTen AS HoTen, @VaiTro AS VaiTro FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiTaoId, @HanhDong = 'tao_tai_khoan', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @Sau = @Sau, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @Id AS Id;
END;
GO
