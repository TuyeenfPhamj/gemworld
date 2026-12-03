/*
    GemWorld 028 - Thông tin cửa hàng và kênh liên hệ (F09).
    Một dòng duy nhất (Id = 1). Kênh nào để NULL thì website không hiển thị, không có liên kết trỏ vào chỗ trống.
    Chạy lại an toàn: chỉ tạo bảng/dòng khi chưa có, không ghi đè thông tin đã sửa.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

IF OBJECT_ID(N'dbo.THONG_TIN_CUA_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.THONG_TIN_CUA_HANG (
        Id tinyint NOT NULL CONSTRAINT PK_THONG_TIN_CUA_HANG PRIMARY KEY CONSTRAINT CK_THONG_TIN_CUA_HANG_MotDong CHECK (Id = 1),
        DiaChi nvarchar(200) NOT NULL,
        -- Số hiển thị, ví dụ "0962 392 723"; website tự tạo liên kết tel:+84...
        DienThoai varchar(20) NOT NULL CONSTRAINT CK_THONG_TIN_CUA_HANG_DienThoai CHECK (DienThoai NOT LIKE '%[^0-9 +.]%'),
        GioMoCua nvarchar(120) NOT NULL,
        Email nvarchar(254) NULL CONSTRAINT CK_THONG_TIN_CUA_HANG_Email CHECK (Email IS NULL OR Email LIKE '_%@_%._%'),
        -- Số điện thoại dùng Zalo (chỉ chữ số); NULL = cửa hàng chưa nhận tin qua Zalo.
        Zalo varchar(15) NULL CONSTRAINT CK_THONG_TIN_CUA_HANG_Zalo CHECK (Zalo IS NULL OR Zalo NOT LIKE '%[^0-9]%'),
        FacebookUrl varchar(300) NULL CONSTRAINT CK_THONG_TIN_CUA_HANG_Facebook CHECK (FacebookUrl IS NULL OR FacebookUrl LIKE 'https://%'),
        BanDoUrl varchar(500) NULL CONSTRAINT CK_THONG_TIN_CUA_HANG_BanDo CHECK (BanDoUrl IS NULL OR BanDoUrl LIKE 'https://%'),
        NgayCapNhat datetime2(0) NOT NULL CONSTRAINT DF_THONG_TIN_CUA_HANG_NgayCapNhat DEFAULT SYSUTCDATETIME()
    );
END;
GO

-- Phí giao hàng cho đơn mới (VND). Chốt vào DON_HANG.PhiGiao lúc đặt; đổi ở đây chỉ áp dụng cho đơn đặt sau.
IF COL_LENGTH(N'dbo.THONG_TIN_CUA_HANG', N'PhiGiaoHang') IS NULL
    ALTER TABLE dbo.THONG_TIN_CUA_HANG ADD PhiGiaoHang decimal(18,0) NOT NULL
        CONSTRAINT DF_THONG_TIN_CUA_HANG_PhiGiaoHang DEFAULT 30000
        CONSTRAINT CK_THONG_TIN_CUA_HANG_PhiGiaoHang CHECK (PhiGiaoHang >= 0);
GO

-- Thông tin do chủ cửa hàng cung cấp. Email, Zalo, Facebook, bản đồ chưa có nên để trống.
IF NOT EXISTS (SELECT 1 FROM dbo.THONG_TIN_CUA_HANG WHERE Id = 1)
    INSERT dbo.THONG_TIN_CUA_HANG (Id, DiaChi, DienThoai, GioMoCua)
    VALUES (1, N'Hạ Long, Quảng Ninh', '0962 392 723', N'9:00 – 21:00, thứ Hai đến Chủ nhật');
GO

CREATE OR ALTER PROCEDURE dbo.sp_CuaHang_ThongTin
AS
BEGIN
    SET NOCOUNT ON;
    SELECT DiaChi, DienThoai, GioMoCua, Email, Zalo, FacebookUrl, BanDoUrl, PhiGiaoHang, NgayCapNhat
    FROM dbo.THONG_TIN_CUA_HANG
    WHERE Id = 1;
END;
GO
