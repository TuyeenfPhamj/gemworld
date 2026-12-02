/*
    GemWorld 007 - Đơn hàng COD (F04): đơn, dòng hàng chốt giá, lịch sử trạng thái.
    Chạy sau 001–005 và 022. Chỉ tạo phần còn thiếu, không xóa hay đặt lại đơn đã có.

    Trạng thái đơn:
      nhap          đơn tạo tại quầy (F07), chưa giữ tồn, chưa có hạn
      cho_xac_nhan  đã giữ tồn, hạn giữ HetHanGiuLuc = NgayGuiXuLy + 24 giờ (UTC)
      da_xac_nhan   cửa hàng đã nhận đơn, vẫn giữ tồn
      dang_giao     đã xuất kho (trừ tồn vật lý và lượng giữ)
      hoan_thanh    khách đã nhận
      da_huy        hủy trước khi xuất hoặc quá hạn giữ; lượng giữ đã trả
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.DON_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DON_HANG (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_DON_HANG PRIMARY KEY,
        -- Mã công khai sinh từ Id: không tái sử dụng, không cần khóa riêng để cấp; từ triệu đơn thứ nhất vẫn đủ chữ số.
        Ma AS CONVERT(varchar(12), 'DH' + REPLICATE('0', CASE WHEN LEN(CONVERT(varchar(10), Id)) < 6
            THEN 6 - LEN(CONVERT(varchar(10), Id)) ELSE 0 END) + CONVERT(varchar(10), Id)) PERSISTED,
        -- NULL: khách đặt trên website; có giá trị: nhân viên tạo đơn tại quầy (F07).
        NguoiTaoId int NULL CONSTRAINT FK_DON_HANG_NGUOI_TAO REFERENCES dbo.TAI_KHOAN(Id),
        -- Mã chống gửi lặp do server cấp cho mỗi lượt đặt; gửi lại cùng mã trả về đúng đơn đã tạo.
        MaGuiLap uniqueidentifier NOT NULL,
        -- SHA-256 nội dung lượt đặt (dòng hàng, giá đã xem, người nhận): cùng mã mà khác nội dung thì bị từ chối.
        MaBamNoiDung binary(32) NULL,
        -- SHA-256 của khóa tra cứu; khóa gốc chỉ nằm trong liên kết đưa cho khách.
        KhoaTraCuuBam binary(32) NULL,
        TenNguoiNhan nvarchar(100) NOT NULL,
        DienThoai varchar(10) NOT NULL,
        DiaChi nvarchar(300) NOT NULL,
        GhiChu nvarchar(500) NOT NULL CONSTRAINT DF_DON_HANG_GhiChu DEFAULT N'',
        TienHang decimal(18,0) NOT NULL,
        PhiGiao decimal(18,0) NOT NULL,
        TongTien AS (TienHang + PhiGiao) PERSISTED,
        -- Tổng đã thu và đã hoàn, cập nhật cùng transaction với GIAO_DICH_THANH_TOAN (sổ giao dịch là nguồn đối chiếu).
        DaThu decimal(18,0) NOT NULL CONSTRAINT DF_DON_HANG_DaThu DEFAULT 0,
        DaHoan decimal(18,0) NOT NULL CONSTRAINT DF_DON_HANG_DaHoan DEFAULT 0,
        TrangThai varchar(20) NOT NULL,
        DaLuuTru bit NOT NULL CONSTRAINT DF_DON_HANG_DaLuuTru DEFAULT 0,
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_DON_HANG_NgayTao DEFAULT SYSUTCDATETIME(),
        NgayGuiXuLy datetime2(0) NULL,
        HetHanGiuLuc datetime2(0) NULL,
        NgayCapNhat datetime2(0) NOT NULL CONSTRAINT DF_DON_HANG_NgayCapNhat DEFAULT SYSUTCDATETIME(),
        LyDoHuy nvarchar(300) NULL,
        RowVersion rowversion NOT NULL,
        CONSTRAINT UQ_DON_HANG_MaGuiLap UNIQUE (MaGuiLap),
        CONSTRAINT CK_DON_HANG_TrangThai CHECK (TrangThai IN ('nhap', 'cho_xac_nhan', 'da_xac_nhan', 'dang_giao', 'hoan_thanh', 'da_huy')),
        CONSTRAINT CK_DON_HANG_Ten CHECK (LEN(LTRIM(RTRIM(TenNguoiNhan))) > 0),
        CONSTRAINT CK_DON_HANG_DiaChi CHECK (LEN(LTRIM(RTRIM(DiaChi))) > 0),
        CONSTRAINT CK_DON_HANG_DienThoai CHECK (LEN(DienThoai) = 10 AND DienThoai LIKE '0%' AND DienThoai NOT LIKE '%[^0-9]%'),
        CONSTRAINT CK_DON_HANG_Tien CHECK (TienHang >= 0 AND PhiGiao >= 0),
        CONSTRAINT CK_DON_HANG_ThuHoan CHECK (DaThu >= 0 AND DaHoan >= 0 AND DaHoan <= DaThu AND DaThu - DaHoan <= TienHang + PhiGiao),
        -- Đơn đã gửi xử lý luôn có mốc gửi và hạn giữ đúng 24 giờ; nháp (hoặc nháp bị hủy) thì chưa có.
        CONSTRAINT CK_DON_HANG_HanGiu CHECK (
            (NgayGuiXuLy IS NULL AND HetHanGiuLuc IS NULL AND TrangThai IN ('nhap', 'da_huy'))
            OR (NgayGuiXuLy IS NOT NULL AND HetHanGiuLuc = DATEADD(HOUR, 24, NgayGuiXuLy) AND TrangThai <> 'nhap'))
    );
    CREATE UNIQUE INDEX UX_DON_HANG_Ma ON dbo.DON_HANG (Ma);
    CREATE UNIQUE INDEX UX_DON_HANG_KhoaTraCuu ON dbo.DON_HANG (KhoaTraCuuBam) WHERE KhoaTraCuuBam IS NOT NULL;
    CREATE INDEX IX_DON_HANG_TrangThai ON dbo.DON_HANG (TrangThai, NgayTao DESC);
    -- Dọn đơn quá hạn giữ chỉ quét đơn đang chờ xác nhận.
    CREATE INDEX IX_DON_HANG_HetHan ON dbo.DON_HANG (HetHanGiuLuc) INCLUDE (TrangThai) WHERE TrangThai = 'cho_xac_nhan';
END;

IF OBJECT_ID(N'dbo.CHI_TIET_DON_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHI_TIET_DON_HANG (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_CHI_TIET_DON_HANG PRIMARY KEY,
        DonHangId int NOT NULL CONSTRAINT FK_CHI_TIET_DON_HANG_DON_HANG REFERENCES dbo.DON_HANG(Id),
        SanPhamId int NOT NULL CONSTRAINT FK_CHI_TIET_DON_HANG_SAN_PHAM REFERENCES dbo.SAN_PHAM(Id),
        -- Bản chụp lúc chốt giá: sửa sản phẩm sau này không làm đổi đơn cũ.
        MaSanPhamChot varchar(30) NOT NULL,
        TenSanPhamChot nvarchar(120) NOT NULL,
        ThongSoChot nvarchar(300) NOT NULL CONSTRAINT DF_CHI_TIET_DON_HANG_ThongSo DEFAULT N'',
        DonGiaChot decimal(18,0) NOT NULL,
        SoLuong int NOT NULL,
        ThanhTien AS (DonGiaChot * SoLuong) PERSISTED,
        CONSTRAINT UQ_CHI_TIET_DON_HANG UNIQUE (DonHangId, SanPhamId),
        CONSTRAINT CK_CHI_TIET_DON_HANG_SoLuong CHECK (SoLuong > 0),
        CONSTRAINT CK_CHI_TIET_DON_HANG_Gia CHECK (DonGiaChot > 0)
    );
    CREATE INDEX IX_CHI_TIET_DON_HANG_SanPham ON dbo.CHI_TIET_DON_HANG (SanPhamId);
END;

IF OBJECT_ID(N'dbo.LICH_SU_DON_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LICH_SU_DON_HANG (
        Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_LICH_SU_DON_HANG PRIMARY KEY,
        DonHangId int NOT NULL CONSTRAINT FK_LICH_SU_DON_HANG_DON_HANG REFERENCES dbo.DON_HANG(Id),
        TrangThaiCu varchar(20) NULL,
        TrangThaiMoi varchar(20) NOT NULL,
        -- NULL: khách đặt hoặc hệ thống (hết hạn giữ).
        NguoiThucHienId int NULL CONSTRAINT FK_LICH_SU_DON_HANG_NGUOI REFERENCES dbo.TAI_KHOAN(Id),
        ThoiDiem datetime2(0) NOT NULL CONSTRAINT DF_LICH_SU_DON_HANG_ThoiDiem DEFAULT SYSUTCDATETIME(),
        LyDo nvarchar(300) NULL,
        -- Mã thao tác do giao diện cấp cho mỗi lần bấm: gửi lại cùng mã không xử lý lần hai.
        MaThaoTac uniqueidentifier NULL
    );
    CREATE INDEX IX_LICH_SU_DON_HANG_Don ON dbo.LICH_SU_DON_HANG (DonHangId, ThoiDiem);
    CREATE UNIQUE INDEX UX_LICH_SU_DON_HANG_MaThaoTac ON dbo.LICH_SU_DON_HANG (MaThaoTac) WHERE MaThaoTac IS NOT NULL;
END;

COMMIT;
GO
