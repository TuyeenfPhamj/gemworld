/*
    GemWorld 004 - Tài khoản quản trị (admin/nhân viên) và nhật ký hệ thống.
    Khách mua hàng không có tài khoản. Chạy lại an toàn: chỉ tạo phần còn thiếu.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.TAI_KHOAN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TAI_KHOAN (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_TAI_KHOAN PRIMARY KEY,
        -- Tên đăng nhập đã chuẩn hóa chữ thường; so sánh nhị phân để không trùng do khác hoa/thường hay dấu.
        TenDangNhap varchar(50) COLLATE Latin1_General_100_BIN2 NOT NULL CONSTRAINT UQ_TAI_KHOAN_TenDangNhap UNIQUE,
        HoTen nvarchar(100) NOT NULL,
        Email nvarchar(254) NULL,
        DienThoai varchar(15) NULL,
        MatKhauBam varchar(100) NOT NULL,
        VaiTro varchar(10) COLLATE Latin1_General_100_BIN2 NOT NULL,
        HoatDong bit NOT NULL CONSTRAINT DF_TAI_KHOAN_HoatDong DEFAULT 1,
        DaLuuTru bit NOT NULL CONSTRAINT DF_TAI_KHOAN_DaLuuTru DEFAULT 0,
        -- Tăng khi đổi mật khẩu, đổi quyền, khóa: mọi phiên đăng nhập cũ bị từ chối ở request kế tiếp.
        PhienBanXacThuc int NOT NULL CONSTRAINT DF_TAI_KHOAN_PhienBan DEFAULT 1,
        LanDangNhapCuoi datetime2(0) NULL,
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_TAI_KHOAN_NgayTao DEFAULT SYSUTCDATETIME(),
        NgayCapNhat datetime2(0) NOT NULL CONSTRAINT DF_TAI_KHOAN_NgayCapNhat DEFAULT SYSUTCDATETIME(),
        RowVersion rowversion NOT NULL,
        CONSTRAINT CK_TAI_KHOAN_TenDangNhap CHECK (LEN(TenDangNhap) BETWEEN 3 AND 50 AND TenDangNhap NOT LIKE '%[^a-z0-9._-]%'),
        CONSTRAINT CK_TAI_KHOAN_HoTen CHECK (LEN(LTRIM(RTRIM(HoTen))) > 0),
        CONSTRAINT CK_TAI_KHOAN_DienThoai CHECK (DienThoai IS NULL OR (LEN(DienThoai) BETWEEN 9 AND 15 AND DienThoai NOT LIKE '%[^0-9+]%')),
        CONSTRAINT CK_TAI_KHOAN_VaiTro CHECK (VaiTro IN ('admin', 'staff')),
        CONSTRAINT CK_TAI_KHOAN_PhienBan CHECK (PhienBanXacThuc >= 1),
        CONSTRAINT CK_TAI_KHOAN_MatKhauBam CHECK (LEN(MatKhauBam) >= 50)
    );
END;

IF OBJECT_ID(N'dbo.NHAT_KY_HE_THONG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.NHAT_KY_HE_THONG (
        Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_NHAT_KY_HE_THONG PRIMARY KEY,
        NguoiId int NULL CONSTRAINT FK_NHAT_KY_TAI_KHOAN REFERENCES dbo.TAI_KHOAN(Id),
        HanhDong varchar(40) NOT NULL,
        LoaiDoiTuong varchar(30) NOT NULL,
        DoiTuongId varchar(40) NULL,
        -- Ảnh chụp trước/sau dạng JSON ngắn; không ghi mật khẩu, mã băm, token hay chuỗi kết nối.
        Truoc nvarchar(2000) NULL,
        Sau nvarchar(2000) NULL,
        LyDo nvarchar(300) NULL,
        DiaChiIp varchar(45) NULL,
        ThoiDiem datetime2(0) NOT NULL CONSTRAINT DF_NHAT_KY_ThoiDiem DEFAULT SYSUTCDATETIME()
    );
    CREATE INDEX IX_NHAT_KY_DoiTuong ON dbo.NHAT_KY_HE_THONG (LoaiDoiTuong, DoiTuongId, ThoiDiem);
    CREATE INDEX IX_NHAT_KY_Nguoi ON dbo.NHAT_KY_HE_THONG (NguoiId, ThoiDiem);
END;

-- Ma trận phân quyền lưu trong database: QUYEN là danh sách thao tác, VAI_TRO_QUYEN gán thao tác cho vai trò.
IF OBJECT_ID(N'dbo.QUYEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.QUYEN (
        Ma varchar(40) COLLATE Latin1_General_100_BIN2 NOT NULL CONSTRAINT PK_QUYEN PRIMARY KEY,
        Nhom nvarchar(40) NOT NULL,
        Ten nvarchar(120) NOT NULL,
        ThuTu int NOT NULL CONSTRAINT DF_QUYEN_ThuTu DEFAULT 0,
        CONSTRAINT CK_QUYEN_Ma CHECK (Ma NOT LIKE '%[^a-z.]%')
    );
END;

IF OBJECT_ID(N'dbo.VAI_TRO_QUYEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.VAI_TRO_QUYEN (
        VaiTro varchar(10) COLLATE Latin1_General_100_BIN2 NOT NULL,
        QuyenMa varchar(40) COLLATE Latin1_General_100_BIN2 NOT NULL CONSTRAINT FK_VAI_TRO_QUYEN_QUYEN REFERENCES dbo.QUYEN(Ma),
        CONSTRAINT PK_VAI_TRO_QUYEN PRIMARY KEY (VaiTro, QuyenMa),
        CONSTRAINT CK_VAI_TRO_QUYEN_VaiTro CHECK (VaiTro IN ('admin', 'staff'))
    );
END;

DECLARE @Quyen TABLE (Ma varchar(40) COLLATE Latin1_General_100_BIN2, Nhom nvarchar(40), Ten nvarchar(120), ThuTu int, Admin bit, Staff bit);
INSERT @Quyen VALUES
    ('tongquan.xem',           N'Tổng quan',  N'Xem bảng điều khiển',                         10, 1, 1),
    ('danhmuc.xem',            N'Danh mục',   N'Xem danh sách danh mục',                      20, 1, 1),
    ('danhmuc.them',           N'Danh mục',   N'Thêm danh mục',                               21, 1, 0),
    ('danhmuc.sua',            N'Danh mục',   N'Sửa danh mục',                                22, 1, 0),
    ('danhmuc.xoa',            N'Danh mục',   N'Xóa danh mục chưa có sản phẩm',               23, 1, 0),
    ('sanpham.xem',            N'Sản phẩm',   N'Xem sản phẩm',                                30, 1, 1),
    ('sanpham.them',           N'Sản phẩm',   N'Thêm sản phẩm',                               31, 1, 1),
    ('sanpham.sua',            N'Sản phẩm',   N'Sửa sản phẩm, ảnh, giá, điều chỉnh kho',      32, 1, 1),
    ('sanpham.xoa',            N'Sản phẩm',   N'Xóa hoặc lưu trữ sản phẩm',                   33, 1, 0),
    ('taikhoan.quanly',        N'Tài khoản',  N'Quản lý tài khoản, phân quyền, khóa/mở',      40, 1, 0),
    ('donhang.xem',            N'Đơn hàng',   N'Xem đơn hàng',                                50, 1, 1),
    ('donhang.tao',            N'Đơn hàng',   N'Tạo đơn nháp tại quầy',                       51, 1, 1),
    ('donhang.sua',            N'Đơn hàng',   N'Sửa đơn chưa xác nhận',                       52, 1, 1),
    ('donhang.chuyentrangthai',N'Đơn hàng',   N'Xác nhận, giao hàng, hoàn thành',             53, 1, 1),
    ('donhang.duyethuy',       N'Đơn hàng',   N'Duyệt hủy đơn',                               54, 1, 0),
    ('donhang.xoa',            N'Đơn hàng',   N'Xóa đơn nháp thử, lưu trữ đơn',               55, 1, 0),
    ('donhang.thutien',        N'Đơn hàng',   N'Ghi nhận thu tiền và hoàn tiền',              56, 1, 0),
    ('donhang.duyethoan',      N'Đơn hàng',   N'Duyệt yêu cầu hoàn hàng',                     57, 1, 0),
    ('donhang.nhanhoan',       N'Đơn hàng',   N'Ghi nhận đã nhận hàng hoàn sau duyệt',        58, 1, 1),
    ('danhgia.xem',            N'Đánh giá',   N'Xem đánh giá',                                60, 1, 1),
    ('danhgia.duyet',          N'Đánh giá',   N'Duyệt hoặc ẩn đánh giá',                      61, 1, 1),
    ('danhgia.them',           N'Đánh giá',   N'Thêm đánh giá',                               62, 1, 0),
    ('danhgia.sua',            N'Đánh giá',   N'Sửa đánh giá',                                63, 1, 0),
    ('danhgia.xoa',            N'Đánh giá',   N'Xóa đánh giá',                                64, 1, 0),
    ('nhatky.xem',             N'Hệ thống',   N'Xem nhật ký hệ thống',                        70, 1, 0);

INSERT dbo.QUYEN (Ma, Nhom, Ten, ThuTu)
SELECT q.Ma, q.Nhom, q.Ten, q.ThuTu FROM @Quyen q
WHERE NOT EXISTS (SELECT 1 FROM dbo.QUYEN x WHERE x.Ma = q.Ma);

-- Chỉ thêm gán quyền còn thiếu; không thu hồi quyền đã được chỉnh sau khi cài.
INSERT dbo.VAI_TRO_QUYEN (VaiTro, QuyenMa)
SELECT v.VaiTro, q.Ma
FROM @Quyen q
CROSS APPLY (SELECT 'admin' AS VaiTro WHERE q.Admin = 1 UNION ALL SELECT 'staff' WHERE q.Staff = 1) v
WHERE NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO_QUYEN x WHERE x.VaiTro = v.VaiTro AND x.QuyenMa = q.Ma);

COMMIT;
GO
