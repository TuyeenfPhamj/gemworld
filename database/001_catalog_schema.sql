/*
    GemWorld 001 - Schema catalog: DANH_MUC, LOAI_DA, SAN_PHAM, ANH_SAN_PHAM.
    Chạy lại an toàn: chỉ tạo database/bảng/ràng buộc còn thiếu, không xóa dữ liệu.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
-- Cố định collation để mọi máy (kể cả SQL Server cài collation khác) so sánh/sắp xếp tiếng Việt giống nhau.
IF DB_ID(N'GemWorld') IS NULL
    CREATE DATABASE GemWorld COLLATE Vietnamese_100_CI_AS;
GO
USE GemWorld;
GO
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.DANH_MUC', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DANH_MUC (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DANH_MUC PRIMARY KEY,
        -- Mã dùng làm đường dẫn công khai (?danhmuc=nhan): chữ thường, số và gạch ngang.
        Ma varchar(30) NOT NULL CONSTRAINT UQ_DANH_MUC_Ma UNIQUE,
        Ten nvarchar(60) NOT NULL,
        MoTa nvarchar(300) NOT NULL CONSTRAINT DF_DANH_MUC_MoTa DEFAULT N'',
        ThuTu int NOT NULL CONSTRAINT DF_DANH_MUC_ThuTu DEFAULT 0,
        HoatDong bit NOT NULL CONSTRAINT DF_DANH_MUC_HoatDong DEFAULT 1,
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_DANH_MUC_NgayTao DEFAULT SYSUTCDATETIME(),
        NgayCapNhat datetime2(0) NOT NULL CONSTRAINT DF_DANH_MUC_NgayCapNhat DEFAULT SYSUTCDATETIME(),
        RowVersion rowversion NOT NULL,
        CONSTRAINT CK_DANH_MUC_Ma CHECK (Ma <> '' AND Ma NOT LIKE '%[^a-z0-9-]%'),
        CONSTRAINT CK_DANH_MUC_Ten CHECK (LEN(LTRIM(RTRIM(Ten))) > 0)
    );
END;

IF OBJECT_ID(N'dbo.LOAI_DA', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LOAI_DA (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_LOAI_DA PRIMARY KEY,
        Ma varchar(30) NOT NULL CONSTRAINT UQ_LOAI_DA_Ma UNIQUE,
        Ten nvarchar(60) NOT NULL,
        ThuTu int NOT NULL CONSTRAINT DF_LOAI_DA_ThuTu DEFAULT 0,
        HoatDong bit NOT NULL CONSTRAINT DF_LOAI_DA_HoatDong DEFAULT 1,
        CONSTRAINT CK_LOAI_DA_Ma CHECK (Ma <> '' AND Ma NOT LIKE '%[^a-z0-9-]%'),
        CONSTRAINT CK_LOAI_DA_Ten CHECK (LEN(LTRIM(RTRIM(Ten))) > 0)
    );
END;

IF OBJECT_ID(N'dbo.SAN_PHAM', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SAN_PHAM (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_SAN_PHAM PRIMARY KEY,
        Ma varchar(30) NOT NULL CONSTRAINT UQ_SAN_PHAM_Ma UNIQUE,
        DanhMucId int NOT NULL CONSTRAINT FK_SAN_PHAM_DANH_MUC REFERENCES dbo.DANH_MUC(Id),
        Ten nvarchar(120) NOT NULL,
        MoTa nvarchar(2000) NOT NULL CONSTRAINT DF_SAN_PHAM_MoTa DEFAULT N'',
        -- trang_suc: món trang sức hoàn chỉnh; da_roi: viên đá chưa gắn.
        LoaiHang varchar(10) NOT NULL,
        KieuDang nvarchar(60) NULL,          -- Kiểu trang sức: nhẫn halo, solitaire, chuỗi...
        ChatLieu nvarchar(60) NULL,          -- Kim loại/chất liệu chính
        HamLuong nvarchar(30) NULL,          -- Hàm lượng kim loại (58,5%, 75%, 92,5%)
        KichCo nvarchar(60) NULL,            -- Ni nhẫn, độ dài dây, quy cách đôi
        LoaiDaId int NULL CONSTRAINT FK_SAN_PHAM_LOAI_DA REFERENCES dbo.LOAI_DA(Id),
        Carat decimal(6,2) NULL,
        KichThuoc nvarchar(60) NULL,         -- Kích thước viên đá (mm)
        HinhDang nvarchar(40) NULL,          -- Giác cắt/hình dạng
        NguonGoc nvarchar(60) NULL,          -- NULL hiển thị "Chưa xác định"
        XuLy nvarchar(60) NULL,
        ChungThu nvarchar(120) NULL,
        Gia decimal(18,0) NOT NULL,
        TonVatLy int NOT NULL CONSTRAINT DF_SAN_PHAM_TonVatLy DEFAULT 0,
        SoLuongGiu int NOT NULL CONSTRAINT DF_SAN_PHAM_SoLuongGiu DEFAULT 0,
        -- Món độc bản (một viên đá, một món riêng): tồn tối đa 1.
        QuanLyRiengLe bit NOT NULL CONSTRAINT DF_SAN_PHAM_QuanLyRiengLe DEFAULT 0,
        TrangThai varchar(10) NOT NULL CONSTRAINT DF_SAN_PHAM_TrangThai DEFAULT 'nhap',
        NoiBat bit NOT NULL CONSTRAINT DF_SAN_PHAM_NoiBat DEFAULT 0,
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_SAN_PHAM_NgayTao DEFAULT SYSUTCDATETIME(),
        NgayCapNhat datetime2(0) NOT NULL CONSTRAINT DF_SAN_PHAM_NgayCapNhat DEFAULT SYSUTCDATETIME(),
        RowVersion rowversion NOT NULL,
        CONSTRAINT CK_SAN_PHAM_Ma CHECK (Ma <> '' AND Ma NOT LIKE '%[^A-Z0-9-]%'),
        CONSTRAINT CK_SAN_PHAM_Ten CHECK (LEN(LTRIM(RTRIM(Ten))) > 0),
        CONSTRAINT CK_SAN_PHAM_LoaiHang CHECK (LoaiHang IN ('trang_suc', 'da_roi')),
        CONSTRAINT CK_SAN_PHAM_DaRoi CHECK (LoaiHang <> 'da_roi' OR (LoaiDaId IS NOT NULL AND Carat IS NOT NULL)),
        CONSTRAINT CK_SAN_PHAM_Carat CHECK (Carat IS NULL OR Carat > 0),
        CONSTRAINT CK_SAN_PHAM_Gia CHECK (Gia > 0),
        CONSTRAINT CK_SAN_PHAM_Ton CHECK (TonVatLy >= 0 AND SoLuongGiu >= 0 AND SoLuongGiu <= TonVatLy),
        CONSTRAINT CK_SAN_PHAM_RiengLe CHECK (QuanLyRiengLe = 0 OR TonVatLy <= 1),
        CONSTRAINT CK_SAN_PHAM_TrangThai CHECK (TrangThai IN ('nhap', 'hien_thi', 'an', 'luu_tru'))
    );
    CREATE INDEX IX_SAN_PHAM_DanhSach ON dbo.SAN_PHAM (TrangThai, DanhMucId, Gia, Id) INCLUDE (LoaiDaId, NoiBat);
    CREATE INDEX IX_SAN_PHAM_LoaiDa ON dbo.SAN_PHAM (LoaiDaId) WHERE LoaiDaId IS NOT NULL;
END;

-- Bản schema đầu (trước 02/12/2026) chỉ lưu đường dẫn tệp ảnh; ảnh giờ lưu nội dung trong database.
-- Bảng cũ chỉ chứa đường dẫn tới ảnh mẫu nên được tạo lại, ảnh được nạp từ 027_catalog_images.sql.
IF OBJECT_ID(N'dbo.ANH_SAN_PHAM', N'U') IS NOT NULL AND COL_LENGTH(N'dbo.ANH_SAN_PHAM', N'NoiDung') IS NULL
    DROP TABLE dbo.ANH_SAN_PHAM;

IF OBJECT_ID(N'dbo.ANH_SAN_PHAM', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ANH_SAN_PHAM (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_ANH_SAN_PHAM PRIMARY KEY,
        SanPhamId int NOT NULL CONSTRAINT FK_ANH_SAN_PHAM_SAN_PHAM REFERENCES dbo.SAN_PHAM(Id),
        -- Nội dung ảnh lưu ngay trong database để sao lưu/chuyển máy chỉ cần database.
        NoiDung varbinary(max) NOT NULL,
        KieuNoiDung varchar(20) NOT NULL CONSTRAINT DF_ANH_SAN_PHAM_KieuNoiDung DEFAULT 'image/jpeg',
        Rong int NOT NULL,
        Cao int NOT NULL,
        -- SHA-256 (hex) của nội dung: dùng làm ETag và tham số phiên bản trên URL để trình duyệt cache lâu dài.
        MaBam char(64) NOT NULL,
        MoTaAnh nvarchar(150) NOT NULL CONSTRAINT DF_ANH_SAN_PHAM_MoTaAnh DEFAULT N'',
        ThuTu int NOT NULL CONSTRAINT DF_ANH_SAN_PHAM_ThuTu DEFAULT 1,
        LaAnhChinh bit NOT NULL CONSTRAINT DF_ANH_SAN_PHAM_LaAnhChinh DEFAULT 0,
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_ANH_SAN_PHAM_NgayTao DEFAULT SYSUTCDATETIME(),
        CONSTRAINT CK_ANH_SAN_PHAM_KieuNoiDung CHECK (KieuNoiDung IN ('image/jpeg', 'image/png', 'image/webp')),
        CONSTRAINT CK_ANH_SAN_PHAM_KichThuoc CHECK (Rong BETWEEN 1 AND 4096 AND Cao BETWEEN 1 AND 4096 AND DATALENGTH(NoiDung) BETWEEN 1 AND 2097152),
        CONSTRAINT CK_ANH_SAN_PHAM_MaBam CHECK (MaBam NOT LIKE '%[^0-9a-f]%'),
        -- Mỗi sản phẩm tối đa 8 ảnh.
        CONSTRAINT CK_ANH_SAN_PHAM_ThuTu CHECK (ThuTu BETWEEN 1 AND 8),
        CONSTRAINT UQ_ANH_SAN_PHAM_ThuTu UNIQUE (SanPhamId, ThuTu)
    );
    CREATE UNIQUE INDEX UX_ANH_SAN_PHAM_AnhChinh ON dbo.ANH_SAN_PHAM (SanPhamId) WHERE LaAnhChinh = 1;
END;

COMMIT;
GO
