/*
    GemWorld 023 - Sổ biến động tồn kho, giao dịch thu/hoàn tiền, yêu cầu hoàn hàng (F04).
    Chạy sau 007. Chỉ tạo phần còn thiếu; bút toán đầu kỳ ghi một lần cho mỗi sản phẩm chưa có dòng sổ nào,
    chạy lại không đặt lại tồn hay làm mất chênh lệch đã phát sinh.

    Bất biến: với mỗi sản phẩm, SUM(ChenhLechTon) = SAN_PHAM.TonVatLy và SUM(ChenhLechGiu) = SAN_PHAM.SoLuongGiu.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.BIEN_DONG_TON_KHO', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BIEN_DONG_TON_KHO (
        Id bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_BIEN_DONG_TON_KHO PRIMARY KEY,
        SanPhamId int NOT NULL CONSTRAINT FK_BIEN_DONG_TON_KHO_SAN_PHAM REFERENCES dbo.SAN_PHAM(Id),
        DonHangId int NULL CONSTRAINT FK_BIEN_DONG_TON_KHO_DON_HANG REFERENCES dbo.DON_HANG(Id),
        -- dau_ky: số dư khi bắt đầu ghi sổ; giu/tra_giu: lượng giữ của đơn; xuat: giao hàng;
        -- nhan_hoan: nhận lại hàng hoàn còn bán được; dieu_chinh: kiểm kê/nhập hàng từ quản trị.
        Loai varchar(12) NOT NULL,
        ChenhLechTon int NOT NULL,
        ChenhLechGiu int NOT NULL,
        NguoiId int NULL CONSTRAINT FK_BIEN_DONG_TON_KHO_NGUOI REFERENCES dbo.TAI_KHOAN(Id),
        ThoiDiem datetime2(0) NOT NULL CONSTRAINT DF_BIEN_DONG_TON_KHO_ThoiDiem DEFAULT SYSUTCDATETIME(),
        LyDo nvarchar(300) NULL,
        -- Mã của tác động (vd. giu:15, xuat:15, huy:15, nhan_hoan:3): cùng mã trên cùng sản phẩm không ghi hai lần.
        MaThamChieu varchar(60) NOT NULL,
        CONSTRAINT CK_BIEN_DONG_TON_KHO_Loai CHECK (Loai IN ('dau_ky', 'giu', 'tra_giu', 'xuat', 'nhan_hoan', 'dieu_chinh')),
        CONSTRAINT CK_BIEN_DONG_TON_KHO_KhacKhong CHECK (ChenhLechTon <> 0 OR ChenhLechGiu <> 0 OR Loai = 'dau_ky')
    );
    CREATE UNIQUE INDEX UX_BIEN_DONG_TON_KHO_ThamChieu ON dbo.BIEN_DONG_TON_KHO (MaThamChieu, SanPhamId);
    CREATE INDEX IX_BIEN_DONG_TON_KHO_SanPham ON dbo.BIEN_DONG_TON_KHO (SanPhamId, ThoiDiem);
    CREATE INDEX IX_BIEN_DONG_TON_KHO_Don ON dbo.BIEN_DONG_TON_KHO (DonHangId) WHERE DonHangId IS NOT NULL;
END;

IF OBJECT_ID(N'dbo.GIAO_DICH_THANH_TOAN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GIAO_DICH_THANH_TOAN (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_GIAO_DICH_THANH_TOAN PRIMARY KEY,
        DonHangId int NOT NULL CONSTRAINT FK_GIAO_DICH_THANH_TOAN_DON_HANG REFERENCES dbo.DON_HANG(Id),
        Loai varchar(4) NOT NULL,
        SoTien decimal(18,0) NOT NULL,
        NguoiXacNhanId int NOT NULL CONSTRAINT FK_GIAO_DICH_THANH_TOAN_NGUOI REFERENCES dbo.TAI_KHOAN(Id),
        ThoiDiem datetime2(0) NOT NULL CONSTRAINT DF_GIAO_DICH_THANH_TOAN_ThoiDiem DEFAULT SYSUTCDATETIME(),
        LyDo nvarchar(300) NOT NULL,
        MaThaoTac uniqueidentifier NOT NULL CONSTRAINT UQ_GIAO_DICH_THANH_TOAN_MaThaoTac UNIQUE,
        CONSTRAINT CK_GIAO_DICH_THANH_TOAN_Loai CHECK (Loai IN ('thu', 'hoan')),
        CONSTRAINT CK_GIAO_DICH_THANH_TOAN_SoTien CHECK (SoTien > 0),
        CONSTRAINT CK_GIAO_DICH_THANH_TOAN_LyDo CHECK (LEN(LTRIM(RTRIM(LyDo))) > 0)
    );
    CREATE INDEX IX_GIAO_DICH_THANH_TOAN_Don ON dbo.GIAO_DICH_THANH_TOAN (DonHangId, ThoiDiem);
END;

IF OBJECT_ID(N'dbo.YEU_CAU_HOAN_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.YEU_CAU_HOAN_HANG (
        Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_YEU_CAU_HOAN_HANG PRIMARY KEY,
        DonHangId int NOT NULL CONSTRAINT FK_YEU_CAU_HOAN_HANG_DON_HANG REFERENCES dbo.DON_HANG(Id),
        -- V1 hoàn toàn bộ đơn. cho_duyet → da_duyet → da_nhan, hoặc cho_duyet → tu_choi.
        TrangThai varchar(10) NOT NULL,
        LyDo nvarchar(300) NOT NULL,
        NguoiTaoId int NOT NULL CONSTRAINT FK_YEU_CAU_HOAN_HANG_NGUOI_TAO REFERENCES dbo.TAI_KHOAN(Id),
        NgayTao datetime2(0) NOT NULL CONSTRAINT DF_YEU_CAU_HOAN_HANG_NgayTao DEFAULT SYSUTCDATETIME(),
        NguoiDuyetId int NULL CONSTRAINT FK_YEU_CAU_HOAN_HANG_NGUOI_DUYET REFERENCES dbo.TAI_KHOAN(Id),
        NgayDuyet datetime2(0) NULL,
        GhiChuDuyet nvarchar(300) NULL,
        NguoiNhanId int NULL CONSTRAINT FK_YEU_CAU_HOAN_HANG_NGUOI_NHAN REFERENCES dbo.TAI_KHOAN(Id),
        NgayNhan datetime2(0) NULL,
        -- ban_lai: hàng kiểm tra đạt, cộng lại tồn; khong_ban_lai: nhận về nhưng không đưa lại vào tồn bán.
        KetQuaKiemTra varchar(14) NULL,
        GhiChuKiemTra nvarchar(300) NULL,
        RowVersion rowversion NOT NULL,
        CONSTRAINT CK_YEU_CAU_HOAN_HANG_TrangThai CHECK (TrangThai IN ('cho_duyet', 'da_duyet', 'tu_choi', 'da_nhan')),
        CONSTRAINT CK_YEU_CAU_HOAN_HANG_LyDo CHECK (LEN(LTRIM(RTRIM(LyDo))) > 0),
        CONSTRAINT CK_YEU_CAU_HOAN_HANG_KetQua CHECK (
            (TrangThai = 'da_nhan' AND KetQuaKiemTra IN ('ban_lai', 'khong_ban_lai') AND NguoiNhanId IS NOT NULL AND NgayNhan IS NOT NULL)
            OR (TrangThai <> 'da_nhan' AND KetQuaKiemTra IS NULL AND NguoiNhanId IS NULL AND NgayNhan IS NULL)),
        CONSTRAINT CK_YEU_CAU_HOAN_HANG_Duyet CHECK (TrangThai = 'cho_duyet' OR (NguoiDuyetId IS NOT NULL AND NgayDuyet IS NOT NULL))
    );
    -- Mỗi đơn chỉ có một luồng hoàn đang mở hoặc đã nhận; bị từ chối thì có thể tạo yêu cầu mới.
    CREATE UNIQUE INDEX UX_YEU_CAU_HOAN_HANG_Don ON dbo.YEU_CAU_HOAN_HANG (DonHangId) WHERE TrangThai <> 'tu_choi';
END;

-- Bút toán đầu kỳ: số dư hiện tại của sản phẩm chưa có dòng sổ nào (catalog đã seed trước khi có sổ, hoặc thêm sau).
INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, Loai, ChenhLechTon, ChenhLechGiu, LyDo, MaThamChieu)
SELECT s.Id, 'dau_ky', s.TonVatLy, s.SoLuongGiu, N'Số dư khi bắt đầu ghi sổ kho', 'dau_ky'
FROM dbo.SAN_PHAM s WITH (UPDLOCK, HOLDLOCK)
WHERE NOT EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id);

COMMIT;
GO
