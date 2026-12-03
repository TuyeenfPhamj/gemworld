/*
    GemWorld 019 - Đánh giá sản phẩm (F08). Chạy sau 007 (dòng đơn) và 004 (tài khoản).
    Chỉ tạo phần còn thiếu; chạy lại không xóa hay đổi đánh giá đã có.

    Trạng thái: cho_duyet (mới nhập, chưa công khai) | da_duyet (hiện trên trang sản phẩm, tính điểm) | an (đã ẩn).
    Nguồn: du_lieu_mau (bộ dữ liệu trình diễn) | quan_tri (cửa hàng nhập lại góp ý khách gửi qua điện thoại, Zalo, tại quầy).
    Khách không tự gửi đánh giá trên website ở V1 (không có tài khoản khách).
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.DANH_GIA', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DANH_GIA (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DANH_GIA PRIMARY KEY,
        -- Mã bền vững của bản ghi dữ liệu mẫu: chạy lại seed nhận ra bài đã có, không nhân bản.
        MaNhanDien varchar(40) NULL,
        SanPhamId int NOT NULL CONSTRAINT FK_DANH_GIA_SAN_PHAM REFERENCES dbo.SAN_PHAM(Id),
        -- Có giá trị khi đánh giá gắn với một dòng đơn thật (khách đã mua); hiện nhãn "Đã mua hàng".
        ChiTietDonHangId int NULL CONSTRAINT FK_DANH_GIA_CHI_TIET_DON_HANG REFERENCES dbo.CHI_TIET_DON_HANG(Id),
        TenNguoiGui nvarchar(60) NOT NULL,
        SoSao tinyint NOT NULL,
        NoiDung nvarchar(1000) NOT NULL,
        PhanHoiCuaHang nvarchar(500) NULL,
        TrangThai varchar(10) NOT NULL CONSTRAINT DF_DANH_GIA_TrangThai DEFAULT 'cho_duyet',
        Nguon varchar(12) NOT NULL,
        -- Ngày khách đánh giá (hiển thị công khai), giờ UTC.
        NgayDanhGia datetime2(0) NOT NULL,
        NguoiNhapId int NULL CONSTRAINT FK_DANH_GIA_NGUOI_NHAP REFERENCES dbo.TAI_KHOAN(Id),
        NguoiDuyetId int NULL CONSTRAINT FK_DANH_GIA_NGUOI_DUYET REFERENCES dbo.TAI_KHOAN(Id),
        NgayDuyet datetime2(0) NULL,
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_DANH_GIA_NgayTao DEFAULT SYSUTCDATETIME(),
        NgayCapNhat datetime2(0) NOT NULL CONSTRAINT DF_DANH_GIA_NgayCapNhat DEFAULT SYSUTCDATETIME(),
        RowVersion rowversion NOT NULL,
        CONSTRAINT CK_DANH_GIA_SoSao CHECK (SoSao BETWEEN 1 AND 5),
        CONSTRAINT CK_DANH_GIA_Ten CHECK (LEN(LTRIM(RTRIM(TenNguoiGui))) >= 2),
        CONSTRAINT CK_DANH_GIA_NoiDung CHECK (LEN(LTRIM(RTRIM(NoiDung))) >= 10),
        CONSTRAINT CK_DANH_GIA_TrangThai CHECK (TrangThai IN ('cho_duyet', 'da_duyet', 'an')),
        CONSTRAINT CK_DANH_GIA_Nguon CHECK (Nguon IN ('du_lieu_mau', 'quan_tri')),
        CONSTRAINT CK_DANH_GIA_Duyet CHECK (TrangThai = 'cho_duyet' OR NgayDuyet IS NOT NULL)
    );
    CREATE UNIQUE INDEX UX_DANH_GIA_MaNhanDien ON dbo.DANH_GIA (MaNhanDien) WHERE MaNhanDien IS NOT NULL;
    -- Mỗi dòng đơn đã mua chỉ có một đánh giá.
    CREATE UNIQUE INDEX UX_DANH_GIA_ChiTietDonHang ON dbo.DANH_GIA (ChiTietDonHangId) WHERE ChiTietDonHangId IS NOT NULL;
    -- Trang sản phẩm đọc bài đã duyệt mới nhất trước; điểm trung bình tính trên cùng chỉ mục.
    CREATE INDEX IX_DANH_GIA_SanPham ON dbo.DANH_GIA (SanPhamId, TrangThai, NgayDanhGia DESC) INCLUDE (SoSao);
    CREATE INDEX IX_DANH_GIA_TrangThai ON dbo.DANH_GIA (TrangThai, NgayTao DESC);
END;

COMMIT;
GO
