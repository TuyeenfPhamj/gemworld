/*
    GemWorld 008 - Procedure đơn hàng (F04): đặt đơn COD, chuyển trạng thái, sửa đơn chưa xác nhận, dọn đơn quá hạn giữ.
    Chạy sau 007, 023, 028. CREATE OR ALTER nên chạy lại an toàn.

    Hợp đồng dùng chung (F07 gọi lại, không tự viết SQL giữ/xuất/hủy):
      KetQua: thanh_cong | da_ton_tai | gia_doi | khong_du_ton | gio_trong | khong_hop_le | khong_co_quyen
              | xung_dot | khong_tim_thay | het_han
    Thứ tự khóa cố định: đơn hàng trước, sản phẩm sau theo Id tăng dần, để hai thao tác không chờ nhau vòng tròn.
    Mọi thời điểm dùng giờ UTC của SQL Server.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

-- Tài khoản còn hoạt động và vai trò hiện tại có quyền: kiểm tra lại trong SQL, không tin vai trò gửi từ giao diện.
CREATE OR ALTER FUNCTION dbo.fn_QuanTri_CoQuyen (@NguoiId int, @Quyen varchar(40))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN EXISTS (
        SELECT 1
        FROM dbo.TAI_KHOAN t
        INNER JOIN dbo.VAI_TRO_QUYEN v ON v.VaiTro = t.VaiTro
        WHERE t.Id = @NguoiId AND t.HoatDong = 1 AND t.DaLuuTru = 0 AND v.QuyenMa = @Quyen
    ) THEN 1 ELSE 0 END;
END;
GO

-- Phí giao cho đơn mới, do server quyết định (THONG_TIN_CUA_HANG). NULL nếu chưa cấu hình.
CREATE OR ALTER FUNCTION dbo.fn_DonHang_PhiGiao ()
RETURNS decimal(18,0)
AS
BEGIN
    RETURN (SELECT PhiGiaoHang FROM dbo.THONG_TIN_CUA_HANG WHERE Id = 1);
END;
GO

-- Thông số ngắn chụp vào dòng đơn: trang sức ghi chất liệu, đá, cỡ; đá rời ghi loại, carat, giác cắt, kích thước.
CREATE OR ALTER FUNCTION dbo.fn_SanPham_ThongSoChot (@SanPhamId int)
RETURNS nvarchar(300)
AS
BEGIN
    DECLARE @KetQua nvarchar(300);
    SELECT @KetQua = LEFT(CASE WHEN s.LoaiHang = 'da_roi'
            THEN CONCAT_WS(N', ', l.Ten, FORMAT(s.Carat, '0.##', 'vi-VN') + N' ct', s.HinhDang, s.KichThuoc)
            ELSE CONCAT_WS(N', ', s.ChatLieu, l.Ten, s.KichCo) END, 300)
    FROM dbo.SAN_PHAM s
    LEFT JOIN dbo.LOAI_DA l ON l.Id = s.LoaiDaId
    WHERE s.Id = @SanPhamId;
    RETURN ISNULL(@KetQua, N'');
END;
GO

/*
    Hủy một đơn chưa xuất kho và trả lượng giữ (dùng chung cho hủy thủ công và hết hạn 24 giờ).
    Nội bộ: người gọi đã mở transaction và đã khóa dòng đơn; đơn phải đang nhap, cho_xac_nhan hoặc da_xac_nhan.
    Trả giữ đúng một lần nhờ mã tham chiếu huy:<Id> trên sổ kho. RETURN 0 khi xong.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang__Huy
    @DonHangId int,
    @NguoiId int,
    @LyDo nvarchar(300),
    @MaThaoTac uniqueidentifier = NULL,
    @HanhDong varchar(40)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Cu varchar(20), @Ma varchar(12);
    SELECT @Cu = TrangThai, @Ma = Ma FROM dbo.DON_HANG WHERE Id = @DonHangId;
    IF @Cu NOT IN ('nhap', 'cho_xac_nhan', 'da_xac_nhan')
        THROW 51001, N'Chỉ hủy được đơn chưa xuất kho.', 1;

    UPDATE dbo.DON_HANG
    SET TrangThai = 'da_huy', LyDoHuy = @LyDo, NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @DonHangId;

    -- Nháp chưa giữ tồn nên không có gì để trả.
    IF @Cu <> 'nhap'
    BEGIN
        DECLARE @Dong TABLE (SanPhamId int PRIMARY KEY, SoLuong int NOT NULL);
        INSERT @Dong (SanPhamId, SoLuong)
        SELECT SanPhamId, SoLuong FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId;

        DECLARE @Khoa int;
        SELECT @Khoa = COUNT(*) FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
        WHERE Id IN (SELECT SanPhamId FROM @Dong);

        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, DonHangId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
        SELECT SanPhamId, @DonHangId, 'tra_giu', 0, -SoLuong, @NguoiId, @LyDo, 'huy:' + CONVERT(varchar(10), @DonHangId)
        FROM @Dong;

        UPDATE s SET SoLuongGiu = s.SoLuongGiu - d.SoLuong, NgayCapNhat = SYSUTCDATETIME()
        FROM dbo.SAN_PHAM s INNER JOIN @Dong d ON d.SanPhamId = s.Id;
    END;

    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, LyDo, MaThaoTac)
    VALUES (@DonHangId, @Cu, 'da_huy', @NguoiId, @LyDo, @MaThaoTac);

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong, @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @Truoc = @Cu, @Sau = 'da_huy', @LyDo = @LyDo;
    RETURN 0;
END;
GO

/*
    Dọn đơn Chờ xác nhận đã quá hạn giữ 24 giờ: chuyển Đã hủy, trả lượng giữ, ghi lịch sử, sổ kho, nhật ký.
    Gọi định kỳ (scripts/don-het-han.ps1) và gọi trước khi đặt đơn, xác nhận, tra cứu.
    Mỗi đơn một transaction ngắn; READPAST bỏ qua đơn đang được thao tác khác khóa (thao tác đó tự kiểm tra hạn).
    RETURN số đơn đã hủy.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_HetHanGiu
    @SoDonToiDa int = 200
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @DaHuy int = 0, @Id int;
    WHILE @DaHuy < @SoDonToiDa
    BEGIN
        SET @Id = NULL;
        BEGIN TRANSACTION;
        SELECT TOP (1) @Id = Id
        FROM dbo.DON_HANG WITH (UPDLOCK, READPAST, ROWLOCK)
        WHERE TrangThai = 'cho_xac_nhan' AND HetHanGiuLuc <= SYSUTCDATETIME()
        ORDER BY HetHanGiuLuc, Id;

        IF @Id IS NULL
        BEGIN
            COMMIT;
            BREAK;
        END;

        EXEC dbo.sp_DonHang__Huy @DonHangId = @Id, @NguoiId = NULL,
            @LyDo = N'Quá 24 giờ chưa được cửa hàng xác nhận', @HanhDong = 'het_han_giu';
        COMMIT;
        SET @DaHuy += 1;
    END;
    RETURN @DaHuy;
END;
GO

/*
    Khách đặt đơn COD trên website, trong một transaction:
    kiểm tra mã chống lặp → khóa sản phẩm → đối chiếu giá khách đã xem và tồn bán → tạo đơn, dòng chốt giá,
    giữ tồn, sổ kho, lịch sử, nhật ký. Một dòng thiếu tồn hoặc đổi giá thì không ghi gì.

    @DanhSach: <gio><sp id="12" sl="2" gia="2450000"/>...</gio> (gia: đơn giá khách đã xem khi xác nhận)
    @PhiGiaoDaXem: phí giao khách đã xem; phí thật do server quyết định, khác thì trả gia_doi.
    Kết quả 1: KetQua, DonHangId, Ma.
    Kết quả 2 (khi khong_du_ton | gia_doi): SanPhamId, Ma, Ten, Gia, CoTheBan, ConBan của dòng có vấn đề.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_Dat
    @MaGuiLap uniqueidentifier,
    @MaBamNoiDung binary(32),
    @KhoaTraCuuBam binary(32),
    @TenNguoiNhan nvarchar(100),
    @DienThoai varchar(10),
    @DiaChi nvarchar(300),
    @GhiChu nvarchar(500),
    @DanhSach xml,
    @PhiGiaoDaXem decimal(18,0),
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Gio TABLE (SanPhamId int NULL, SoLuong int NULL, GiaXem decimal(18,0) NULL);
    INSERT @Gio (SanPhamId, SoLuong, GiaXem)
    SELECT x.n.value('@id', 'int'), x.n.value('@sl', 'int'), x.n.value('@gia', 'decimal(18,0)')
    FROM @DanhSach.nodes('/gio/sp') AS x(n);

    IF NOT EXISTS (SELECT 1 FROM @Gio)
    BEGIN
        SELECT 'gio_trong' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    IF @MaGuiLap IS NULL OR @MaBamNoiDung IS NULL OR @KhoaTraCuuBam IS NULL
        OR LEN(LTRIM(RTRIM(ISNULL(@TenNguoiNhan, N'')))) = 0 OR LEN(LTRIM(RTRIM(ISNULL(@DiaChi, N'')))) = 0
        OR @DienThoai IS NULL OR LEN(@DienThoai) <> 10 OR @DienThoai NOT LIKE '0%' OR @DienThoai LIKE '%[^0-9]%'
        OR EXISTS (SELECT 1 FROM @Gio WHERE SanPhamId IS NULL OR SoLuong IS NULL OR GiaXem IS NULL OR SoLuong NOT BETWEEN 1 AND 10)
        OR (SELECT COUNT(*) FROM @Gio) <> (SELECT COUNT(DISTINCT SanPhamId) FROM @Gio)
        OR (SELECT COUNT(*) FROM @Gio) > 30
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    -- Trả lượng giữ của đơn đã quá hạn trước khi tính tồn bán.
    EXEC dbo.sp_DonHang_HetHanGiu;

    BEGIN TRANSACTION;

    -- Cùng mã chống lặp: lượt gửi sau chờ lượt đầu xong rồi nhận lại đúng đơn đó.
    DECLARE @DonCu int, @MaCu varchar(12), @BamCu binary(32);
    SELECT @DonCu = Id, @MaCu = Ma, @BamCu = MaBamNoiDung
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK)
    WHERE MaGuiLap = @MaGuiLap;

    IF @DonCu IS NOT NULL
    BEGIN
        COMMIT;
        IF @BamCu = @MaBamNoiDung
            SELECT 'da_ton_tai' AS KetQua, @DonCu AS DonHangId, @MaCu AS Ma;
        ELSE
            SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    DECLARE @PhiGiao decimal(18,0) = dbo.fn_DonHang_PhiGiao();
    IF @PhiGiao IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    -- Khóa các sản phẩm trong giỏ theo Id tăng dần: đơn thứ hai đặt cùng món phải chờ đơn đầu xong
    -- và thấy lượng giữ mới, nên hai khách không giữ quá tồn.
    DECLARE @SP TABLE (
        Id int PRIMARY KEY, Ma varchar(30) NOT NULL, Ten nvarchar(120) NOT NULL, Gia decimal(18,0) NOT NULL,
        CoTheBan int NOT NULL, RiengLe bit NOT NULL, ConBan bit NOT NULL,
        SoLuong int NOT NULL, GiaXem decimal(18,0) NOT NULL);
    INSERT @SP (Id, Ma, Ten, Gia, CoTheBan, RiengLe, ConBan, SoLuong, GiaXem)
    SELECT s.Id, s.Ma, s.Ten, s.Gia, s.TonVatLy - s.SoLuongGiu, s.QuanLyRiengLe,
        CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END, g.SoLuong, g.GiaXem
    FROM dbo.SAN_PHAM s WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    INNER JOIN @Gio g ON g.SanPhamId = s.Id
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    ORDER BY s.Id;

    IF (SELECT COUNT(*) FROM @SP) <> (SELECT COUNT(*) FROM @Gio)
        OR EXISTS (SELECT 1 FROM @SP WHERE ConBan = 0 OR CoTheBan < SoLuong OR (RiengLe = 1 AND SoLuong > 1))
    BEGIN
        ROLLBACK;
        SELECT 'khong_du_ton' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        SELECT g.SanPhamId, s.Ma, s.Ten, s.Gia, ISNULL(s.TonVatLy - s.SoLuongGiu, 0) AS CoTheBan,
            CAST(CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END AS bit) AS ConBan
        FROM @Gio g
        LEFT JOIN dbo.SAN_PHAM s ON s.Id = g.SanPhamId
        LEFT JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
        WHERE s.Id IS NULL OR s.TrangThai <> 'hien_thi' OR d.HoatDong = 0 OR s.TonVatLy - s.SoLuongGiu < g.SoLuong
            OR (s.QuanLyRiengLe = 1 AND g.SoLuong > 1);
        RETURN;
    END;

    -- Giá hoặc phí giao đổi sau khi khách xem: không đặt, yêu cầu khách xem lại.
    IF EXISTS (SELECT 1 FROM @SP WHERE Gia <> GiaXem) OR @PhiGiaoDaXem IS NULL OR @PhiGiaoDaXem <> @PhiGiao
    BEGIN
        ROLLBACK;
        SELECT 'gia_doi' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        SELECT Id AS SanPhamId, Ma, Ten, Gia, CoTheBan, ConBan FROM @SP WHERE Gia <> GiaXem;
        RETURN;
    END;

    DECLARE @Bay datetime2(0) = SYSUTCDATETIME();
    DECLARE @DonHangId int;
    INSERT dbo.DON_HANG (MaGuiLap, MaBamNoiDung, KhoaTraCuuBam, TenNguoiNhan, DienThoai, DiaChi, GhiChu,
        TienHang, PhiGiao, TrangThai, NgayTao, NgayGuiXuLy, HetHanGiuLuc, NgayCapNhat)
    SELECT @MaGuiLap, @MaBamNoiDung, @KhoaTraCuuBam, LTRIM(RTRIM(@TenNguoiNhan)), @DienThoai, LTRIM(RTRIM(@DiaChi)),
        LTRIM(RTRIM(ISNULL(@GhiChu, N''))), SUM(Gia * SoLuong), @PhiGiao, 'cho_xac_nhan', @Bay, @Bay, DATEADD(HOUR, 24, @Bay), @Bay
    FROM @SP;
    SET @DonHangId = SCOPE_IDENTITY();

    INSERT dbo.CHI_TIET_DON_HANG (DonHangId, SanPhamId, MaSanPhamChot, TenSanPhamChot, ThongSoChot, DonGiaChot, SoLuong)
    SELECT @DonHangId, Id, Ma, Ten, dbo.fn_SanPham_ThongSoChot(Id), Gia, SoLuong FROM @SP;

    UPDATE s SET SoLuongGiu = s.SoLuongGiu + p.SoLuong, NgayCapNhat = @Bay
    FROM dbo.SAN_PHAM s INNER JOIN @SP p ON p.Id = s.Id
    WHERE s.TonVatLy - s.SoLuongGiu >= p.SoLuong;
    IF @@ROWCOUNT <> (SELECT COUNT(*) FROM @SP)
        THROW 51002, N'Không giữ được đủ tồn cho mọi dòng của đơn.', 1;

    INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, DonHangId, Loai, ChenhLechTon, ChenhLechGiu, LyDo, MaThamChieu)
    SELECT Id, @DonHangId, 'giu', 0, SoLuong, N'Khách đặt đơn', 'giu:' + CONVERT(varchar(10), @DonHangId) FROM @SP;

    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, LyDo)
    VALUES (@DonHangId, NULL, 'cho_xac_nhan', N'Khách đặt trên website');

    DECLARE @Ma varchar(12) = (SELECT Ma FROM dbo.DON_HANG WHERE Id = @DonHangId);
    DECLARE @Sau nvarchar(2000) = (SELECT @Ma AS Ma, TongTien, (SELECT COUNT(*) FROM @SP) AS SoDong
        FROM dbo.DON_HANG WHERE Id = @DonHangId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @HanhDong = 'dat_don', @LoaiDoiTuong = 'don_hang', @DoiTuongId = @Ma,
        @Sau = @Sau, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @DonHangId AS DonHangId, @Ma AS Ma;
END;
GO

/*
    Chuyển trạng thái đơn theo đúng chuỗi, kèm tác động tồn đúng một lần:
      nhap → cho_xac_nhan       gửi xử lý: chốt lại giá/phí, giữ tồn, bắt đầu hạn 24 giờ     (donhang.sua)
      cho_xac_nhan → da_xac_nhan                                                           (donhang.chuyentrangthai)
      da_xac_nhan → dang_giao    xuất kho: trừ tồn vật lý và lượng giữ                      (donhang.chuyentrangthai)
      dang_giao → hoan_thanh                                                               (donhang.chuyentrangthai)
      nhap | cho_xac_nhan | da_xac_nhan → da_huy   trả lượng giữ, cần lý do                (donhang.duyethuy)
    @TrangThaiCu là trạng thái người dùng đang thấy: khác hiện tại thì trả xung_dot.
    @MaThaoTac: mỗi lần bấm một mã; gửi lại cùng mã trả da_ton_tai, không xử lý lần hai.
    Đơn Chờ xác nhận đã quá hạn thì bị hủy hết hạn ngay tại đây và trả het_han (không xác nhận được).
    Kết quả: KetQua, TrangThai (trạng thái sau cùng của đơn).
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_ChuyenTrangThai
    @DonHangId int,
    @TrangThaiCu varchar(20),
    @TrangThaiMoi varchar(20),
    @NguoiId int,
    @MaThaoTac uniqueidentifier,
    @LyDo nvarchar(300) = NULL,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Quyen varchar(40) = CASE
        WHEN @TrangThaiCu = 'nhap' AND @TrangThaiMoi = 'cho_xac_nhan' THEN 'donhang.sua'
        WHEN @TrangThaiCu = 'cho_xac_nhan' AND @TrangThaiMoi = 'da_xac_nhan' THEN 'donhang.chuyentrangthai'
        WHEN @TrangThaiCu = 'da_xac_nhan' AND @TrangThaiMoi = 'dang_giao' THEN 'donhang.chuyentrangthai'
        WHEN @TrangThaiCu = 'dang_giao' AND @TrangThaiMoi = 'hoan_thanh' THEN 'donhang.chuyentrangthai'
        WHEN @TrangThaiCu IN ('nhap', 'cho_xac_nhan', 'da_xac_nhan') AND @TrangThaiMoi = 'da_huy' THEN 'donhang.duyethuy'
    END;
    SET @LyDo = NULLIF(LTRIM(RTRIM(@LyDo)), N'');

    IF @Quyen IS NULL OR @MaThaoTac IS NULL OR (@TrangThaiMoi = 'da_huy' AND @LyDo IS NULL)
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS varchar(20)) AS TrangThai;
        RETURN;
    END;

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, @Quyen) = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS varchar(20)) AS TrangThai;
        RETURN;
    END;

    -- Lần bấm đã được xử lý (mất phản hồi rồi gửi lại): trả trạng thái hiện tại, không làm lại.
    DECLARE @DonCuaMa int = (SELECT DonHangId FROM dbo.LICH_SU_DON_HANG WHERE MaThaoTac = @MaThaoTac);
    IF @DonCuaMa IS NOT NULL
    BEGIN
        IF @DonCuaMa = @DonHangId
            SELECT 'da_ton_tai' AS KetQua, TrangThai FROM dbo.DON_HANG WHERE Id = @DonHangId;
        ELSE
            SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS varchar(20)) AS TrangThai;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @HienTai varchar(20), @HetHan datetime2(0), @Ma varchar(12);
    SELECT @HienTai = TrangThai, @HetHan = HetHanGiuLuc, @Ma = Ma
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @DonHangId AND DaLuuTru = 0;

    IF @HienTai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS varchar(20)) AS TrangThai;
        RETURN;
    END;

    -- Quá hạn giữ được kiểm tra dưới khóa: dù tác vụ dọn chưa chạy, đơn quá hạn không được xác nhận.
    IF @HienTai = 'cho_xac_nhan' AND @HetHan <= SYSUTCDATETIME()
    BEGIN
        EXEC dbo.sp_DonHang__Huy @DonHangId = @DonHangId, @NguoiId = NULL,
            @LyDo = N'Quá 24 giờ chưa được cửa hàng xác nhận', @HanhDong = 'het_han_giu';
        COMMIT;
        SELECT 'het_han' AS KetQua, 'da_huy' AS TrangThai;
        RETURN;
    END;

    IF @HienTai <> @TrangThaiCu
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua, @HienTai AS TrangThai;
        RETURN;
    END;

    DECLARE @Bay datetime2(0) = SYSUTCDATETIME();
    DECLARE @Dong TABLE (SanPhamId int PRIMARY KEY, SoLuong int NOT NULL);
    INSERT @Dong (SanPhamId, SoLuong)
    SELECT SanPhamId, SoLuong FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId;

    IF @TrangThaiMoi = 'da_huy'
    BEGIN
        EXEC dbo.sp_DonHang__Huy @DonHangId = @DonHangId, @NguoiId = @NguoiId, @LyDo = @LyDo,
            @MaThaoTac = @MaThaoTac, @HanhDong = 'huy_don';
        COMMIT;
        SELECT 'thanh_cong' AS KetQua, 'da_huy' AS TrangThai;
        RETURN;
    END;

    IF @TrangThaiMoi = 'cho_xac_nhan'
    BEGIN
        -- Gửi xử lý đơn nháp: chốt lại giá và phí hiện hành, giữ tồn mọi dòng hoặc không dòng nào.
        DECLARE @PhiGiao decimal(18,0) = dbo.fn_DonHang_PhiGiao();
        DECLARE @SP TABLE (Id int PRIMARY KEY, Gia decimal(18,0) NOT NULL, CoTheBan int NOT NULL, RiengLe bit NOT NULL,
            ConBan bit NOT NULL, SoLuong int NOT NULL);
        INSERT @SP (Id, Gia, CoTheBan, RiengLe, ConBan, SoLuong)
        SELECT s.Id, s.Gia, s.TonVatLy - s.SoLuongGiu, s.QuanLyRiengLe,
            CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END, g.SoLuong
        FROM dbo.SAN_PHAM s WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
        INNER JOIN @Dong g ON g.SanPhamId = s.Id
        INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
        ORDER BY s.Id;

        IF @PhiGiao IS NULL OR NOT EXISTS (SELECT 1 FROM @SP)
        BEGIN
            ROLLBACK;
            SELECT 'khong_hop_le' AS KetQua, @HienTai AS TrangThai;
            RETURN;
        END;
        IF EXISTS (SELECT 1 FROM @SP WHERE ConBan = 0 OR CoTheBan < SoLuong OR (RiengLe = 1 AND SoLuong > 1))
        BEGIN
            ROLLBACK;
            SELECT 'khong_du_ton' AS KetQua, @HienTai AS TrangThai;
            RETURN;
        END;

        UPDATE c SET DonGiaChot = p.Gia, MaSanPhamChot = s.Ma, TenSanPhamChot = s.Ten,
            ThongSoChot = dbo.fn_SanPham_ThongSoChot(s.Id)
        FROM dbo.CHI_TIET_DON_HANG c
        INNER JOIN @SP p ON p.Id = c.SanPhamId
        INNER JOIN dbo.SAN_PHAM s ON s.Id = c.SanPhamId
        WHERE c.DonHangId = @DonHangId;

        UPDATE dbo.DON_HANG
        SET TrangThai = 'cho_xac_nhan', NgayGuiXuLy = @Bay, HetHanGiuLuc = DATEADD(HOUR, 24, @Bay), NgayCapNhat = @Bay,
            PhiGiao = @PhiGiao, TienHang = (SELECT SUM(Gia * SoLuong) FROM @SP)
        WHERE Id = @DonHangId;

        UPDATE s SET SoLuongGiu = s.SoLuongGiu + p.SoLuong, NgayCapNhat = @Bay
        FROM dbo.SAN_PHAM s INNER JOIN @SP p ON p.Id = s.Id;

        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, DonHangId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
        SELECT Id, @DonHangId, 'giu', 0, SoLuong, @NguoiId, N'Gửi xử lý đơn', 'giu:' + CONVERT(varchar(10), @DonHangId) FROM @SP;
    END
    ELSE IF @TrangThaiMoi = 'dang_giao'
    BEGIN
        -- Xuất kho đúng một lần: mã tham chiếu xuat:<Id> trên sổ kho chặn ghi lần hai.
        DECLARE @Khoa int;
        SELECT @Khoa = COUNT(*) FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
        WHERE Id IN (SELECT SanPhamId FROM @Dong);

        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, DonHangId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
        SELECT SanPhamId, @DonHangId, 'xuat', -SoLuong, -SoLuong, @NguoiId, N'Giao hàng', 'xuat:' + CONVERT(varchar(10), @DonHangId)
        FROM @Dong;

        UPDATE s SET TonVatLy = s.TonVatLy - d.SoLuong, SoLuongGiu = s.SoLuongGiu - d.SoLuong, NgayCapNhat = @Bay
        FROM dbo.SAN_PHAM s INNER JOIN @Dong d ON d.SanPhamId = s.Id;

        UPDATE dbo.DON_HANG SET TrangThai = 'dang_giao', NgayCapNhat = @Bay WHERE Id = @DonHangId;
    END
    ELSE
        UPDATE dbo.DON_HANG SET TrangThai = @TrangThaiMoi, NgayCapNhat = @Bay WHERE Id = @DonHangId;

    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, LyDo, MaThaoTac)
    VALUES (@DonHangId, @HienTai, @TrangThaiMoi, @NguoiId, @LyDo, @MaThaoTac);

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'chuyen_trang_thai', @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @Truoc = @HienTai, @Sau = @TrangThaiMoi, @LyDo = @LyDo, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @TrangThaiMoi AS TrangThai;
END;
GO

/*
    Sửa đơn chưa xác nhận (nháp hoặc Chờ xác nhận): người nhận và dòng hàng, nguyên khối.
    Dòng đã có giữ đơn giá chốt; dòng mới lấy giá hiện hành. Đơn Chờ xác nhận điều chỉnh lượng giữ theo chênh lệch
    (thiếu tồn thì không đổi gì). Không gia hạn hạn giữ. Quyền donhang.sua.
    @RowVersion: phiên bản đơn người sửa đang thấy; khác thì xung_dot.
    @DanhSach: <gio><sp id="12" sl="2"/>...</gio> (toàn bộ dòng sau khi sửa). Đơn Chờ xác nhận cần ít nhất một dòng;
    đơn nháp (F07) được để trống dòng và chỉ cần có dòng khi gửi xử lý.
    Kết quả: KetQua.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_CapNhatChuaXacNhan
    @DonHangId int,
    @RowVersion binary(8),
    @TenNguoiNhan nvarchar(100),
    @DienThoai varchar(10),
    @DiaChi nvarchar(300),
    @GhiChu nvarchar(500),
    @DanhSach xml,
    @NguoiId int,
    @MaThaoTac uniqueidentifier,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Moi TABLE (SanPhamId int NULL, SoLuong int NULL);
    INSERT @Moi (SanPhamId, SoLuong)
    SELECT x.n.value('@id', 'int'), x.n.value('@sl', 'int') FROM @DanhSach.nodes('/gio/sp') AS x(n);

    IF @MaThaoTac IS NULL OR @RowVersion IS NULL
        OR LEN(LTRIM(RTRIM(ISNULL(@TenNguoiNhan, N'')))) = 0 OR LEN(LTRIM(RTRIM(ISNULL(@DiaChi, N'')))) = 0
        OR @DienThoai IS NULL OR LEN(@DienThoai) <> 10 OR @DienThoai NOT LIKE '0%' OR @DienThoai LIKE '%[^0-9]%'
        OR EXISTS (SELECT 1 FROM @Moi WHERE SanPhamId IS NULL OR SoLuong IS NULL OR SoLuong NOT BETWEEN 1 AND 10)
        OR (SELECT COUNT(*) FROM @Moi) <> (SELECT COUNT(DISTINCT SanPhamId) FROM @Moi)
        OR (SELECT COUNT(*) FROM @Moi) > 30
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.sua') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.LICH_SU_DON_HANG WHERE MaThaoTac = @MaThaoTac)
    BEGIN
        SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.LICH_SU_DON_HANG WHERE MaThaoTac = @MaThaoTac AND DonHangId = @DonHangId)
            THEN 'da_ton_tai' ELSE 'khong_hop_le' END AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @HienTai varchar(20), @HetHan datetime2(0), @Ma varchar(12), @RV binary(8);
    SELECT @HienTai = TrangThai, @HetHan = HetHanGiuLuc, @Ma = Ma, @RV = RowVersion
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @DonHangId AND DaLuuTru = 0;

    IF @HienTai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @HienTai = 'cho_xac_nhan' AND @HetHan <= SYSUTCDATETIME()
    BEGIN
        EXEC dbo.sp_DonHang__Huy @DonHangId = @DonHangId, @NguoiId = NULL,
            @LyDo = N'Quá 24 giờ chưa được cửa hàng xác nhận', @HanhDong = 'het_han_giu';
        COMMIT;
        SELECT 'het_han' AS KetQua;
        RETURN;
    END;
    IF @HienTai NOT IN ('nhap', 'cho_xac_nhan') OR @RV <> @RowVersion
        OR (@HienTai = 'cho_xac_nhan' AND NOT EXISTS (SELECT 1 FROM @Moi))
    BEGIN
        ROLLBACK;
        SELECT CASE WHEN @RV <> @RowVersion AND @HienTai IN ('nhap', 'cho_xac_nhan') THEN 'xung_dot' ELSE 'khong_hop_le' END AS KetQua;
        RETURN;
    END;

    -- Chênh lệch theo sản phẩm (dòng bỏ đi có SoLuongMoi = 0).
    DECLARE @CL TABLE (SanPhamId int PRIMARY KEY, SoLuongCu int NOT NULL, SoLuongMoi int NOT NULL);
    INSERT @CL (SanPhamId, SoLuongCu, SoLuongMoi)
    SELECT COALESCE(c.SanPhamId, m.SanPhamId), ISNULL(c.SoLuong, 0), ISNULL(m.SoLuong, 0)
    FROM (SELECT SanPhamId, SoLuong FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId) c
    FULL OUTER JOIN @Moi m ON m.SanPhamId = c.SanPhamId;

    DECLARE @SP TABLE (Id int PRIMARY KEY, Ma varchar(30) NOT NULL, Ten nvarchar(120) NOT NULL, Gia decimal(18,0) NOT NULL,
        CoTheBan int NOT NULL, RiengLe bit NOT NULL, ConBan bit NOT NULL);
    INSERT @SP (Id, Ma, Ten, Gia, CoTheBan, RiengLe, ConBan)
    SELECT s.Id, s.Ma, s.Ten, s.Gia, s.TonVatLy - s.SoLuongGiu, s.QuanLyRiengLe,
        CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END
    FROM dbo.SAN_PHAM s WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    INNER JOIN @CL c ON c.SanPhamId = s.Id
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    ORDER BY s.Id;

    -- Món thêm mới hoặc tăng số lượng phải còn bán và đủ tồn (đơn nháp chưa giữ nên đòi đủ cả số lượng).
    IF (SELECT COUNT(*) FROM @SP) <> (SELECT COUNT(*) FROM @CL)
        OR EXISTS (SELECT 1 FROM @CL c INNER JOIN @SP p ON p.Id = c.SanPhamId
            WHERE c.SoLuongMoi > c.SoLuongCu
              AND (p.ConBan = 0 OR (p.RiengLe = 1 AND c.SoLuongMoi > 1)
                   OR p.CoTheBan < CASE WHEN @HienTai = 'cho_xac_nhan' THEN c.SoLuongMoi - c.SoLuongCu ELSE c.SoLuongMoi END))
    BEGIN
        ROLLBACK;
        SELECT 'khong_du_ton' AS KetQua;
        RETURN;
    END;

    DECLARE @Truoc nvarchar(2000) = (SELECT TenNguoiNhan, DienThoai, DiaChi, GhiChu, TienHang,
        (SELECT MaSanPhamChot AS Ma, SoLuong AS SL FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId FOR JSON PATH) AS Dong
        FROM dbo.DON_HANG WHERE Id = @DonHangId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    DELETE dbo.CHI_TIET_DON_HANG
    WHERE DonHangId = @DonHangId AND SanPhamId IN (SELECT SanPhamId FROM @CL WHERE SoLuongMoi = 0);

    UPDATE c SET SoLuong = l.SoLuongMoi
    FROM dbo.CHI_TIET_DON_HANG c INNER JOIN @CL l ON l.SanPhamId = c.SanPhamId
    WHERE c.DonHangId = @DonHangId AND l.SoLuongMoi > 0 AND l.SoLuongCu > 0;

    INSERT dbo.CHI_TIET_DON_HANG (DonHangId, SanPhamId, MaSanPhamChot, TenSanPhamChot, ThongSoChot, DonGiaChot, SoLuong)
    SELECT @DonHangId, p.Id, p.Ma, p.Ten, dbo.fn_SanPham_ThongSoChot(p.Id), p.Gia, l.SoLuongMoi
    FROM @CL l INNER JOIN @SP p ON p.Id = l.SanPhamId
    WHERE l.SoLuongCu = 0;

    DECLARE @Bay datetime2(0) = SYSUTCDATETIME();
    UPDATE dbo.DON_HANG
    SET TenNguoiNhan = LTRIM(RTRIM(@TenNguoiNhan)), DienThoai = @DienThoai, DiaChi = LTRIM(RTRIM(@DiaChi)),
        GhiChu = LTRIM(RTRIM(ISNULL(@GhiChu, N''))), NgayCapNhat = @Bay,
        TienHang = ISNULL((SELECT SUM(ThanhTien) FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId), 0)
    WHERE Id = @DonHangId;

    IF @HienTai = 'cho_xac_nhan' AND EXISTS (SELECT 1 FROM @CL WHERE SoLuongMoi <> SoLuongCu)
    BEGIN
        DECLARE @ThamChieu varchar(60) = 'sua:' + CONVERT(varchar(36), @MaThaoTac);
        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, DonHangId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
        SELECT SanPhamId, @DonHangId, CASE WHEN SoLuongMoi > SoLuongCu THEN 'giu' ELSE 'tra_giu' END, 0,
            SoLuongMoi - SoLuongCu, @NguoiId, N'Sửa đơn chưa xác nhận', @ThamChieu
        FROM @CL WHERE SoLuongMoi <> SoLuongCu;

        UPDATE s SET SoLuongGiu = s.SoLuongGiu + (l.SoLuongMoi - l.SoLuongCu), NgayCapNhat = @Bay
        FROM dbo.SAN_PHAM s INNER JOIN @CL l ON l.SanPhamId = s.Id
        WHERE l.SoLuongMoi <> l.SoLuongCu;
    END;

    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, LyDo, MaThaoTac)
    VALUES (@DonHangId, @HienTai, @HienTai, @NguoiId, N'Sửa thông tin hoặc dòng hàng', @MaThaoTac);

    DECLARE @Sau nvarchar(2000) = (SELECT TenNguoiNhan, DienThoai, DiaChi, GhiChu, TienHang,
        (SELECT MaSanPhamChot AS Ma, SoLuong AS SL FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId FOR JSON PATH) AS Dong
        FROM dbo.DON_HANG WHERE Id = @DonHangId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'sua_don', @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @Truoc = @Truoc, @Sau = @Sau, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO
