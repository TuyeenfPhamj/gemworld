/*
    GemWorld 011 - Quản trị danh mục, sản phẩm và ảnh sản phẩm (F05). Chạy sau 008 và 023.
    Quyền kiểm tra trong SQL (fn_QuanTri_CoQuyen): danhmuc.them/sua/xoa, sanpham.them/sua/xoa.
    Tồn kho không sửa trực tiếp ở đây: tồn ban đầu ghi bút toán đầu kỳ khi tạo, sau đó chỉ qua sp_SanPham_DieuChinhTon (F04).
    KetQua: thanh_cong | da_ton_tai | khong_hop_le | khong_co_quyen | khong_tim_thay | xung_dot | co_san_pham
            | co_lich_su | thieu_anh | du_anh
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/* ===================== Danh mục ===================== */

-- Danh sách danh mục cho quản trị (kể cả ngừng dùng), tìm theo mã/tên (nguyên văn), kèm số sản phẩm.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhMuc_DanhSach
    @TuKhoa nvarchar(100) = NULL,
    @HoatDong bit = NULL,
    @Trang int = 1,
    @KichThuocTrang int = 20
AS
BEGIN
    SET NOCOUNT ON;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    IF @KichThuocTrang NOT BETWEEN 5 AND 100 SET @KichThuocTrang = 20;

    DECLARE @Loc TABLE (Id int PRIMARY KEY);
    INSERT @Loc (Id)
    SELECT d.Id FROM dbo.DANH_MUC d
    WHERE (@HoatDong IS NULL OR d.HoatDong = @HoatDong)
      AND (@TuKhoa IS NULL OR CHARINDEX(@TuKhoa, d.Ma COLLATE Vietnamese_100_CI_AS) > 0 OR CHARINDEX(@TuKhoa, d.Ten) > 0);

    DECLARE @Tong int = (SELECT COUNT(*) FROM @Loc);
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong + @KichThuocTrang - 1) / @KichThuocTrang END;
    IF @Trang IS NULL OR @Trang < 1 SET @Trang = 1;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;
    SELECT @Tong AS Tong, @Trang AS Trang, @SoTrang AS SoTrang;

    SELECT d.Id, d.Ma, d.Ten, d.MoTa, d.ThuTu, d.HoatDong, d.NgayCapNhat,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.DanhMucId = d.Id AND s.TrangThai <> 'luu_tru') AS SoSanPham,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.DanhMucId = d.Id AND s.TrangThai = 'hien_thi') AS SoDangBan
    FROM dbo.DANH_MUC d
    INNER JOIN @Loc l ON l.Id = d.Id
    ORDER BY d.ThuTu, d.Ten
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhMuc_ChiTiet
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.Id, d.Ma, d.Ten, d.MoTa, d.ThuTu, d.HoatDong, d.NgayTao, d.NgayCapNhat, d.RowVersion,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.DanhMucId = d.Id) AS SoSanPham,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.DanhMucId = d.Id AND s.TrangThai = 'hien_thi') AS SoDangBan
    FROM dbo.DANH_MUC d
    WHERE d.Id = @Id;
END;
GO

-- Danh mục cho ô chọn của form sản phẩm (cả danh mục ngừng dùng, để sửa sản phẩm cũ).
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhMuc_DanhSachChon
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Ma, Ten, HoatDong FROM dbo.DANH_MUC ORDER BY HoatDong DESC, ThuTu, Ten;
    SELECT Id, Ma, Ten FROM dbo.LOAI_DA WHERE HoatDong = 1 ORDER BY ThuTu, Ten;
END;
GO

/*
    Thêm (@Id NULL, quyền danhmuc.them) hoặc sửa (quyền danhmuc.sua, kiểm tra RowVersion) danh mục.
    Mã: chữ thường không dấu, số, gạch ngang; duy nhất. Kết quả: KetQua, Id.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhMuc_Luu
    @Id int = NULL,
    @RowVersion binary(8) = NULL,
    @Ma varchar(30),
    @Ten nvarchar(60),
    @MoTa nvarchar(300) = N'',
    @ThuTu int = 0,
    @HoatDong bit = 1,
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Ma = LOWER(LTRIM(RTRIM(@Ma)));
    SET @Ten = LTRIM(RTRIM(@Ten));
    SET @MoTa = LTRIM(RTRIM(ISNULL(@MoTa, N'')));

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, CASE WHEN @Id IS NULL THEN 'danhmuc.them' ELSE 'danhmuc.sua' END) = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;
    IF @Ma IS NULL OR LEN(@Ma) NOT BETWEEN 2 AND 30 OR @Ma LIKE '%[^a-z0-9-]%' COLLATE Latin1_General_100_BIN2
        OR LEN(ISNULL(@Ten, N'')) = 0 OR @ThuTu NOT BETWEEN 0 AND 999 OR @HoatDong IS NULL
        OR (@Id IS NOT NULL AND @RowVersion IS NULL)
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.DANH_MUC WITH (UPDLOCK, HOLDLOCK) WHERE Ma = @Ma AND (@Id IS NULL OR Id <> @Id))
    BEGIN
        ROLLBACK;
        SELECT 'da_ton_tai' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    DECLARE @Truoc nvarchar(2000), @HanhDong varchar(40);
    IF @Id IS NULL
    BEGIN
        INSERT dbo.DANH_MUC (Ma, Ten, MoTa, ThuTu, HoatDong) VALUES (@Ma, @Ten, @MoTa, @ThuTu, @HoatDong);
        SET @Id = SCOPE_IDENTITY();
        SET @HanhDong = 'tao_danh_muc';
    END
    ELSE
    BEGIN
        DECLARE @RV binary(8);
        SELECT @RV = RowVersion, @Truoc = (SELECT Ma, Ten, ThuTu, HoatDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM dbo.DANH_MUC WITH (UPDLOCK, HOLDLOCK) WHERE Id = @Id;
        IF @RV IS NULL
        BEGIN
            ROLLBACK;
            SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
        IF @RV <> @RowVersion
        BEGIN
            ROLLBACK;
            SELECT 'xung_dot' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
        UPDATE dbo.DANH_MUC
        SET Ma = @Ma, Ten = @Ten, MoTa = @MoTa, ThuTu = @ThuTu, HoatDong = @HoatDong, NgayCapNhat = SYSUTCDATETIME()
        WHERE Id = @Id;
        SET @HanhDong = 'sua_danh_muc';
    END;

    DECLARE @Sau nvarchar(2000) = (SELECT @Ma AS Ma, @Ten AS Ten, @ThuTu AS ThuTu, @HoatDong AS HoatDong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @DoiTuong varchar(40) = CONVERT(varchar(40), @Id);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong, @LoaiDoiTuong = 'danh_muc',
        @DoiTuongId = @DoiTuong, @Truoc = @Truoc, @Sau = @Sau, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @Id AS Id;
END;
GO

-- Xóa danh mục chưa có sản phẩm nào (kể cả sản phẩm đã lưu trữ). Có sản phẩm thì trả co_san_pham.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhMuc_Xoa
    @Id int,
    @RowVersion binary(8),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'danhmuc.xoa') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @RV binary(8), @Truoc nvarchar(2000);
    SELECT @RV = RowVersion, @Truoc = (SELECT Ma, Ten FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM dbo.DANH_MUC WITH (UPDLOCK, HOLDLOCK) WHERE Id = @Id;
    IF @RV IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @RV <> ISNULL(@RowVersion, 0x)
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    -- Khóa phạm vi sản phẩm của danh mục để không có sản phẩm mới chen vào giữa lúc kiểm tra và xóa.
    IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK) WHERE DanhMucId = @Id)
    BEGIN
        ROLLBACK;
        SELECT 'co_san_pham' AS KetQua;
        RETURN;
    END;

    DELETE dbo.DANH_MUC WHERE Id = @Id;
    DECLARE @DoiTuong varchar(40) = CONVERT(varchar(40), @Id);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'xoa_danh_muc', @LoaiDoiTuong = 'danh_muc',
        @DoiTuongId = @DoiTuong, @Truoc = @Truoc, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/* ===================== Sản phẩm ===================== */

/*
    Danh sách sản phẩm cho quản trị: tìm mã/tên (nguyên văn), lọc danh mục, trạng thái, tồn kho, phân trang.
    @TonKho: het (còn bán 0) | sap_het (1–3) | NULL.  @TrangThai NULL = mọi trạng thái trừ lưu trữ.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriSanPham_DanhSach
    @TuKhoa nvarchar(100) = NULL,
    @DanhMucId int = NULL,
    @TrangThai varchar(10) = NULL,
    @TonKho varchar(10) = NULL,
    @Trang int = 1,
    @KichThuocTrang int = 20
AS
BEGIN
    SET NOCOUNT ON;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    IF @KichThuocTrang NOT BETWEEN 5 AND 100 SET @KichThuocTrang = 20;

    DECLARE @Loc TABLE (Id int PRIMARY KEY);
    INSERT @Loc (Id)
    SELECT s.Id FROM dbo.SAN_PHAM s
    WHERE (@DanhMucId IS NULL OR s.DanhMucId = @DanhMucId)
      AND ((@TrangThai IS NULL AND s.TrangThai <> 'luu_tru') OR s.TrangThai = @TrangThai)
      AND (@TonKho IS NULL OR (@TonKho = 'het' AND s.TonVatLy - s.SoLuongGiu <= 0)
           OR (@TonKho = 'sap_het' AND s.TonVatLy - s.SoLuongGiu BETWEEN 1 AND 3))
      AND (@TuKhoa IS NULL OR CHARINDEX(@TuKhoa, s.Ma COLLATE Vietnamese_100_CI_AS) > 0 OR CHARINDEX(@TuKhoa, s.Ten) > 0);

    DECLARE @Tong int = (SELECT COUNT(*) FROM @Loc);
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong + @KichThuocTrang - 1) / @KichThuocTrang END;
    IF @Trang IS NULL OR @Trang < 1 SET @Trang = 1;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;
    SELECT @Tong AS Tong, @Trang AS Trang, @SoTrang AS SoTrang;

    SELECT s.Id, s.Ma, s.Ten, d.Ten AS TenDanhMuc, s.Gia, s.TonVatLy, s.SoLuongGiu, s.TonVatLy - s.SoLuongGiu AS CoTheBan,
        s.TrangThai, s.NoiBat, s.NgayCapNhat,
        (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM a WHERE a.SanPhamId = s.Id) AS SoAnh,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam
    FROM dbo.SAN_PHAM s
    INNER JOIN @Loc l ON l.Id = s.Id
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    OUTER APPLY (SELECT TOP (1) a.Id, a.MaBam FROM dbo.ANH_SAN_PHAM a WHERE a.SanPhamId = s.Id ORDER BY a.LaAnhChinh DESC, a.ThuTu) anh
    ORDER BY s.NgayCapNhat DESC, s.Id DESC
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;
END;
GO

/*
    Một sản phẩm cho trang sửa. Tables[0]: thông tin + RowVersion + CoLichSu (đã có đơn hoặc biến động kho ngoài đầu kỳ);
    Tables[1]: ảnh theo thứ tự (không trả nội dung).
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriSanPham_ChiTiet
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.*, s.TonVatLy - s.SoLuongGiu AS CoTheBan,
        CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG c WHERE c.SanPhamId = s.Id)
              OR EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id AND NOT (b.Loai = 'dau_ky' AND b.ChenhLechTon = 0 AND b.ChenhLechGiu = 0))
            THEN 1 ELSE 0 END AS bit) AS CoLichSu
    FROM dbo.SAN_PHAM s
    WHERE s.Id = @Id;

    SELECT a.Id, a.MaBam, a.ThuTu, a.LaAnhChinh, a.MoTaAnh, a.Rong, a.Cao, DATALENGTH(a.NoiDung) AS SoByte
    FROM dbo.ANH_SAN_PHAM a
    WHERE a.SanPhamId = @Id
    ORDER BY a.ThuTu;
END;
GO

/*
    Thêm (@Id NULL, quyền sanpham.them) hoặc sửa (quyền sanpham.sua, kiểm tra RowVersion) sản phẩm.
    - Không đổi tồn ở đây (dùng sp_SanPham_DieuChinhTon); tạo mới nhận @TonBanDau và ghi bút toán đầu kỳ.
    - Chuyển sang/khỏi lưu trữ cần quyền sanpham.xoa.
    - Hiển thị trên cửa hàng cần ít nhất 3 ảnh (thieu_anh).
    - Món độc bản: tồn tối đa 1; đá rời: bắt buộc loại đá và carat.
    Kết quả: KetQua, Id.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriSanPham_Luu
    @Id int = NULL,
    @RowVersion binary(8) = NULL,
    @Ma varchar(30),
    @DanhMucId int,
    @Ten nvarchar(120),
    @LoaiHang varchar(10),
    @KieuDang nvarchar(60) = NULL,
    @ChatLieu nvarchar(60) = NULL,
    @HamLuong nvarchar(30) = NULL,
    @KichCo nvarchar(60) = NULL,
    @LoaiDaId int = NULL,
    @Carat decimal(6,2) = NULL,
    @KichThuoc nvarchar(60) = NULL,
    @HinhDang nvarchar(40) = NULL,
    @NguonGoc nvarchar(60) = NULL,
    @XuLy nvarchar(60) = NULL,
    @ChungThu nvarchar(120) = NULL,
    @Gia decimal(18,0),
    @QuanLyRiengLe bit = 0,
    @TrangThai varchar(10),
    @NoiBat bit = 0,
    @TonBanDau int = 0,
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Ma = UPPER(LTRIM(RTRIM(@Ma)));
    SET @Ten = LTRIM(RTRIM(@Ten));

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, CASE WHEN @Id IS NULL THEN 'sanpham.them' ELSE 'sanpham.sua' END) = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;
    IF @Ma IS NULL OR LEN(@Ma) NOT BETWEEN 3 AND 30 OR @Ma LIKE '%[^A-Z0-9-]%' COLLATE Latin1_General_100_BIN2
        OR LEN(ISNULL(@Ten, N'')) = 0 OR @LoaiHang NOT IN ('trang_suc', 'da_roi')
        OR @TrangThai NOT IN ('nhap', 'hien_thi', 'an', 'luu_tru')
        OR @Gia IS NULL OR @Gia <= 0 OR @Gia > 99999999999
        OR (@Carat IS NOT NULL AND @Carat <= 0)
        OR (@LoaiHang = 'da_roi' AND (@LoaiDaId IS NULL OR @Carat IS NULL))
        OR (@Id IS NULL AND (@TonBanDau IS NULL OR @TonBanDau < 0 OR @TonBanDau > 100000))
        OR (@Id IS NULL AND ISNULL(@QuanLyRiengLe, 0) = 1 AND @TonBanDau > 1)
        OR (@Id IS NOT NULL AND @RowVersion IS NULL)
        OR NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE Id = @DanhMucId)
        OR (@LoaiDaId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.LOAI_DA WHERE Id = @LoaiDaId))
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK) WHERE Ma = @Ma AND (@Id IS NULL OR Id <> @Id))
    BEGIN
        ROLLBACK;
        SELECT 'da_ton_tai' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    DECLARE @TrangThaiCu varchar(10), @Truoc nvarchar(2000), @HanhDong varchar(40);
    IF @Id IS NOT NULL
    BEGIN
        DECLARE @RV binary(8), @Ton int;
        SELECT @RV = RowVersion, @TrangThaiCu = TrangThai, @Ton = TonVatLy,
            @Truoc = (SELECT Ma, Ten, Gia, TrangThai, DanhMucId, NoiBat FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @Id;
        IF @RV IS NULL
        BEGIN
            ROLLBACK;
            SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
        IF @RV <> @RowVersion
        BEGIN
            ROLLBACK;
            SELECT 'xung_dot' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
        IF ISNULL(@QuanLyRiengLe, 0) = 1 AND @Ton > 1
        BEGIN
            ROLLBACK;
            SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
    END;

    -- Lưu trữ hoặc khôi phục từ lưu trữ là thao tác xóa mềm: cần quyền xóa.
    IF (@TrangThai = 'luu_tru' OR @TrangThaiCu = 'luu_tru') AND ISNULL(@TrangThaiCu, '') <> @TrangThai
        AND dbo.fn_QuanTri_CoQuyen(@NguoiId, 'sanpham.xoa') = 0
    BEGIN
        ROLLBACK;
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;
    IF @TrangThai = 'hien_thi' AND (@Id IS NULL OR (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = @Id) < 3)
    BEGIN
        ROLLBACK;
        SELECT 'thieu_anh' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    IF @Id IS NULL
    BEGIN
        INSERT dbo.SAN_PHAM (Ma, DanhMucId, Ten, LoaiHang, KieuDang, ChatLieu, HamLuong, KichCo, LoaiDaId, Carat, KichThuoc,
            HinhDang, NguonGoc, XuLy, ChungThu, Gia, TonVatLy, SoLuongGiu, QuanLyRiengLe, TrangThai, NoiBat)
        VALUES (@Ma, @DanhMucId, @Ten, @LoaiHang, NULLIF(LTRIM(RTRIM(@KieuDang)), N''), NULLIF(LTRIM(RTRIM(@ChatLieu)), N''),
            NULLIF(LTRIM(RTRIM(@HamLuong)), N''), NULLIF(LTRIM(RTRIM(@KichCo)), N''), @LoaiDaId, @Carat,
            NULLIF(LTRIM(RTRIM(@KichThuoc)), N''), NULLIF(LTRIM(RTRIM(@HinhDang)), N''), NULLIF(LTRIM(RTRIM(@NguonGoc)), N''),
            NULLIF(LTRIM(RTRIM(@XuLy)), N''), NULLIF(LTRIM(RTRIM(@ChungThu)), N''), @Gia, @TonBanDau, 0,
            ISNULL(@QuanLyRiengLe, 0), @TrangThai, ISNULL(@NoiBat, 0));
        SET @Id = SCOPE_IDENTITY();

        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
        VALUES (@Id, 'dau_ky', @TonBanDau, 0, @NguoiId, N'Tồn ban đầu khi tạo sản phẩm', 'dau_ky');
        SET @HanhDong = 'tao_san_pham';
    END
    ELSE
    BEGIN
        UPDATE dbo.SAN_PHAM
        SET Ma = @Ma, DanhMucId = @DanhMucId, Ten = @Ten, LoaiHang = @LoaiHang,
            KieuDang = NULLIF(LTRIM(RTRIM(@KieuDang)), N''), ChatLieu = NULLIF(LTRIM(RTRIM(@ChatLieu)), N''),
            HamLuong = NULLIF(LTRIM(RTRIM(@HamLuong)), N''), KichCo = NULLIF(LTRIM(RTRIM(@KichCo)), N''),
            LoaiDaId = @LoaiDaId, Carat = @Carat, KichThuoc = NULLIF(LTRIM(RTRIM(@KichThuoc)), N''),
            HinhDang = NULLIF(LTRIM(RTRIM(@HinhDang)), N''), NguonGoc = NULLIF(LTRIM(RTRIM(@NguonGoc)), N''),
            XuLy = NULLIF(LTRIM(RTRIM(@XuLy)), N''), ChungThu = NULLIF(LTRIM(RTRIM(@ChungThu)), N''),
            Gia = @Gia, QuanLyRiengLe = ISNULL(@QuanLyRiengLe, 0), TrangThai = @TrangThai, NoiBat = ISNULL(@NoiBat, 0),
            NgayCapNhat = SYSUTCDATETIME()
        WHERE Id = @Id;
        SET @HanhDong = 'sua_san_pham';
    END;

    DECLARE @Sau nvarchar(2000) = (SELECT Ma, Ten, Gia, TrangThai, DanhMucId, NoiBat FROM dbo.SAN_PHAM WHERE Id = @Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong, @LoaiDoiTuong = 'san_pham',
        @DoiTuongId = @Ma, @Truoc = @Truoc, @Sau = @Sau, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @Id AS Id;
END;
GO

/*
    Xóa thật sản phẩm thử: đang nháp, tồn 0, chưa có đơn, đánh giá hay biến động kho ngoài đầu kỳ 0. Quyền sanpham.xoa.
    Ảnh của sản phẩm bị xóa cùng. Còn lại trả co_lich_su (giao diện đề nghị lưu trữ).
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriSanPham_Xoa
    @Id int,
    @RowVersion binary(8),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'sanpham.xoa') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @RV binary(8), @TrangThai varchar(10), @Ton int, @Giu int, @Ma varchar(30);
    SELECT @RV = RowVersion, @TrangThai = TrangThai, @Ton = TonVatLy, @Giu = SoLuongGiu, @Ma = Ma
    FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @Id;
    IF @RV IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @RV <> ISNULL(@RowVersion, 0x)
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    IF @TrangThai <> 'nhap' OR @Ton <> 0 OR @Giu <> 0
        OR EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG WITH (UPDLOCK, HOLDLOCK) WHERE SanPhamId = @Id)
        OR EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO WITH (UPDLOCK, HOLDLOCK) WHERE SanPhamId = @Id
                   AND NOT (Loai = 'dau_ky' AND ChenhLechTon = 0 AND ChenhLechGiu = 0))
        -- Đánh giá (F08, bảng tạo ở 019): sản phẩm đã có đánh giá thì lưu trữ, không xóa.
        OR (OBJECT_ID(N'dbo.DANH_GIA', N'U') IS NOT NULL
            AND EXISTS (SELECT 1 FROM dbo.DANH_GIA WITH (UPDLOCK, HOLDLOCK) WHERE SanPhamId = @Id))
    BEGIN
        ROLLBACK;
        SELECT 'co_lich_su' AS KetQua;
        RETURN;
    END;

    DELETE dbo.ANH_SAN_PHAM WHERE SanPhamId = @Id;
    DELETE dbo.BIEN_DONG_TON_KHO WHERE SanPhamId = @Id;
    DELETE dbo.SAN_PHAM WHERE Id = @Id;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'xoa_san_pham', @LoaiDoiTuong = 'san_pham',
        @DoiTuongId = @Ma, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/* ===================== Ảnh sản phẩm ===================== */

-- Nội dung một ảnh cho khu quản trị (mọi trạng thái sản phẩm, kể cả nháp/ẩn). Website kiểm tra đăng nhập và quyền.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriAnh_Doc
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NoiDung, KieuNoiDung, MaBam FROM dbo.ANH_SAN_PHAM WHERE Id = @Id;
END;
GO

/*
    Thêm một ảnh đã kiểm tra và chuẩn hóa ở website (JPEG vuông). Tối đa 8 ảnh; ảnh đầu tiên là ảnh chính;
    cùng nội dung (MaBam) trên cùng sản phẩm thì da_ton_tai. Quyền sanpham.sua. Kết quả: KetQua, AnhId.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriAnh_Them
    @SanPhamId int,
    @NoiDung varbinary(max),
    @KieuNoiDung varchar(20),
    @Rong int,
    @Cao int,
    @MaBam char(64),
    @MoTaAnh nvarchar(150) = NULL,
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'sanpham.sua') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS AnhId;
        RETURN;
    END;
    IF @NoiDung IS NULL OR DATALENGTH(@NoiDung) NOT BETWEEN 1 AND 2097152 OR @KieuNoiDung NOT IN ('image/jpeg', 'image/png')
        OR @Rong NOT BETWEEN 1 AND 4096 OR @Cao NOT BETWEEN 1 AND 4096 OR @MaBam IS NULL OR @MaBam LIKE '%[^0-9a-f]%'
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS AnhId;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @Ma varchar(30), @Ten nvarchar(120);
    SELECT @Ma = Ma, @Ten = Ten FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @SanPhamId;
    IF @Ma IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS int) AS AnhId;
        RETURN;
    END;
    IF EXISTS (SELECT 1 FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = @SanPhamId AND MaBam = @MaBam)
    BEGIN
        ROLLBACK;
        SELECT 'da_ton_tai' AS KetQua, CAST(NULL AS int) AS AnhId;
        RETURN;
    END;
    DECLARE @SoAnh int = (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = @SanPhamId);
    IF @SoAnh >= 8
    BEGIN
        ROLLBACK;
        SELECT 'du_anh' AS KetQua, CAST(NULL AS int) AS AnhId;
        RETURN;
    END;

    INSERT dbo.ANH_SAN_PHAM (SanPhamId, NoiDung, KieuNoiDung, Rong, Cao, MaBam, MoTaAnh, ThuTu, LaAnhChinh)
    VALUES (@SanPhamId, @NoiDung, @KieuNoiDung, @Rong, @Cao, @MaBam,
        LEFT(ISNULL(NULLIF(LTRIM(RTRIM(@MoTaAnh)), N''), @Ten + N' - ảnh ' + CONVERT(nvarchar(2), @SoAnh + 1)), 150),
        @SoAnh + 1, CASE WHEN @SoAnh = 0 THEN 1 ELSE 0 END);
    DECLARE @AnhId int = SCOPE_IDENTITY();
    UPDATE dbo.SAN_PHAM SET NgayCapNhat = SYSUTCDATETIME() WHERE Id = @SanPhamId;

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'them_anh', @LoaiDoiTuong = 'san_pham',
        @DoiTuongId = @Ma, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @AnhId AS AnhId;
END;
GO

/*
    Thao tác trên một ảnh: xoa | chinh (đặt làm ảnh chính) | len | xuong (đổi thứ tự với ảnh kề).
    Sản phẩm đang hiển thị phải còn ít nhất 3 ảnh (thieu_anh). Quyền sanpham.sua.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriAnh_ThaoTac
    @AnhId int,
    @HanhDong varchar(6),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @HanhDong NOT IN ('xoa', 'chinh', 'len', 'xuong')
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'sanpham.sua') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @SanPhamId int = (SELECT SanPhamId FROM dbo.ANH_SAN_PHAM WHERE Id = @AnhId);
    DECLARE @TrangThai varchar(10), @Ma varchar(30);
    SELECT @TrangThai = TrangThai, @Ma = Ma FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @SanPhamId;
    DECLARE @ThuTu int, @LaChinh bit;
    SELECT @ThuTu = ThuTu, @LaChinh = LaAnhChinh FROM dbo.ANH_SAN_PHAM WHERE Id = @AnhId;
    IF @SanPhamId IS NULL OR @ThuTu IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    DECLARE @SoAnh int = (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = @SanPhamId);

    IF @HanhDong = 'xoa'
    BEGIN
        IF @TrangThai = 'hien_thi' AND @SoAnh <= 3
        BEGIN
            ROLLBACK;
            SELECT 'thieu_anh' AS KetQua;
            RETURN;
        END;
        DELETE dbo.ANH_SAN_PHAM WHERE Id = @AnhId;
        UPDATE dbo.ANH_SAN_PHAM SET ThuTu = ThuTu - 1 WHERE SanPhamId = @SanPhamId AND ThuTu > @ThuTu;
        IF @LaChinh = 1
            UPDATE dbo.ANH_SAN_PHAM SET LaAnhChinh = 1 WHERE SanPhamId = @SanPhamId AND ThuTu = 1;
    END
    ELSE IF @HanhDong = 'chinh'
    BEGIN
        UPDATE dbo.ANH_SAN_PHAM SET LaAnhChinh = 0 WHERE SanPhamId = @SanPhamId AND LaAnhChinh = 1;
        UPDATE dbo.ANH_SAN_PHAM SET LaAnhChinh = 1 WHERE Id = @AnhId;
    END
    ELSE
    BEGIN
        DECLARE @Ke int = @ThuTu + CASE WHEN @HanhDong = 'len' THEN -1 ELSE 1 END;
        IF @Ke < 1 OR @Ke > @SoAnh
        BEGIN
            ROLLBACK;
            SELECT 'khong_hop_le' AS KetQua;
            RETURN;
        END;
        -- Đổi chỗ hai ảnh trong một câu lệnh (chỉ mục duy nhất SanPhamId + ThuTu được kiểm tra cuối câu lệnh).
        UPDATE dbo.ANH_SAN_PHAM
        SET ThuTu = CASE WHEN ThuTu = @ThuTu THEN @Ke ELSE @ThuTu END
        WHERE SanPhamId = @SanPhamId AND ThuTu IN (@ThuTu, @Ke);
    END;

    UPDATE dbo.SAN_PHAM SET NgayCapNhat = SYSUTCDATETIME() WHERE Id = @SanPhamId;
    DECLARE @NhatKy varchar(40) = 'anh_' + @HanhDong;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @NhatKy, @LoaiDoiTuong = 'san_pham',
        @DoiTuongId = @Ma, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO
