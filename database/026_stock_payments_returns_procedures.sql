/*
    GemWorld 026 - Thu/hoàn tiền, hoàn hàng và điều chỉnh kho (F04). Chạy sau 008.
    Hợp đồng cho F05 (điều chỉnh kho) và F07 (giao diện thu/hoàn, duyệt và nhận hàng hoàn).
    Thanh toán độc lập với vận chuyển: thu/hoàn không làm đổi kho; nhận hàng hoàn không tự hoàn tiền.
    KetQua: thanh_cong | da_ton_tai | khong_hop_le | khong_co_quyen | khong_tim_thay | xung_dot | vuot_so_tien
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    Ghi nhận tiền thu (COD) hoặc tiền hoàn cho một đơn. Quyền donhang.thutien.
    Thu: đơn đã gửi xử lý và chưa hủy; số đã thu ròng không vượt tổng đơn.
    Hoàn: không vượt số đã thu ròng; được hoàn cả khi đơn đã hủy (khách đã trả trước khi hủy).
    Đơn đã lưu trữ (F07) coi như không tìm thấy: bỏ lưu trữ trước khi ghi thêm tiền.
    @MaThaoTac: gửi lại cùng mã trả da_ton_tai, không ghi khoản thứ hai.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_GhiThanhToan
    @DonHangId int,
    @Loai varchar(4),
    @SoTien decimal(18,0),
    @LyDo nvarchar(300),
    @NguoiId int,
    @MaThaoTac uniqueidentifier,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @LyDo = NULLIF(LTRIM(RTRIM(@LyDo)), N'');

    IF @Loai NOT IN ('thu', 'hoan') OR @SoTien IS NULL OR @SoTien <= 0 OR @LyDo IS NULL OR @MaThaoTac IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.thutien') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @DonCuaMa int;
    SELECT @DonCuaMa = DonHangId FROM dbo.GIAO_DICH_THANH_TOAN WITH (UPDLOCK, HOLDLOCK) WHERE MaThaoTac = @MaThaoTac;
    IF @DonCuaMa IS NOT NULL
    BEGIN
        COMMIT;
        SELECT CASE WHEN @DonCuaMa = @DonHangId THEN 'da_ton_tai' ELSE 'khong_hop_le' END AS KetQua;
        RETURN;
    END;

    DECLARE @TrangThai varchar(20), @Tong decimal(18,0), @DaThu decimal(18,0), @DaHoan decimal(18,0), @Ma varchar(12);
    SELECT @TrangThai = TrangThai, @Tong = TongTien, @DaThu = DaThu, @DaHoan = DaHoan, @Ma = Ma
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @DonHangId AND DaLuuTru = 0;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF (@Loai = 'thu' AND @TrangThai IN ('nhap', 'da_huy'))
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF (@Loai = 'thu' AND @DaThu - @DaHoan + @SoTien > @Tong) OR (@Loai = 'hoan' AND @SoTien > @DaThu - @DaHoan)
    BEGIN
        ROLLBACK;
        SELECT 'vuot_so_tien' AS KetQua;
        RETURN;
    END;

    INSERT dbo.GIAO_DICH_THANH_TOAN (DonHangId, Loai, SoTien, NguoiXacNhanId, LyDo, MaThaoTac)
    VALUES (@DonHangId, @Loai, @SoTien, @NguoiId, @LyDo, @MaThaoTac);

    UPDATE dbo.DON_HANG
    SET DaThu = DaThu + CASE WHEN @Loai = 'thu' THEN @SoTien ELSE 0 END,
        DaHoan = DaHoan + CASE WHEN @Loai = 'hoan' THEN @SoTien ELSE 0 END,
        NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @DonHangId;

    DECLARE @Sau nvarchar(2000) = (SELECT @Loai AS Loai, @SoTien AS SoTien, DaThu, DaHoan
        FROM dbo.DON_HANG WHERE Id = @DonHangId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @HanhDong varchar(40) = CASE WHEN @Loai = 'thu' THEN 'thu_tien' ELSE 'hoan_tien' END;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong,
        @LoaiDoiTuong = 'don_hang', @DoiTuongId = @Ma, @Sau = @Sau, @LyDo = @LyDo, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Ghi nhận khách yêu cầu hoàn toàn bộ đơn đã xuất kho (Đang giao hoặc Hoàn thành). Quyền donhang.chuyentrangthai.
    Chưa đổi kho. Mỗi đơn chỉ một luồng hoàn đang mở hoặc đã nhận; yêu cầu bị từ chối thì được tạo lại.
    Kết quả: KetQua, YeuCauId.
*/
CREATE OR ALTER PROCEDURE dbo.sp_HoanHang_YeuCau
    @DonHangId int,
    @LyDo nvarchar(300),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @LyDo = NULLIF(LTRIM(RTRIM(@LyDo)), N'');

    IF @LyDo IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS YeuCauId;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.chuyentrangthai') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS YeuCauId;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @TrangThai varchar(20), @Ma varchar(12);
    SELECT @TrangThai = TrangThai, @Ma = Ma FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @DonHangId AND DaLuuTru = 0;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS int) AS YeuCauId;
        RETURN;
    END;

    DECLARE @DangMo int = (SELECT Id FROM dbo.YEU_CAU_HOAN_HANG WHERE DonHangId = @DonHangId AND TrangThai <> 'tu_choi');
    IF @DangMo IS NOT NULL
    BEGIN
        COMMIT;
        SELECT 'da_ton_tai' AS KetQua, @DangMo AS YeuCauId;
        RETURN;
    END;
    -- Hoàn sau khi đã xuất; đơn chưa giao thì hủy theo đường trước xuất, không đi luồng hoàn.
    IF @TrangThai NOT IN ('dang_giao', 'hoan_thanh')
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS YeuCauId;
        RETURN;
    END;

    INSERT dbo.YEU_CAU_HOAN_HANG (DonHangId, TrangThai, LyDo, NguoiTaoId) VALUES (@DonHangId, 'cho_duyet', @LyDo, @NguoiId);
    DECLARE @YeuCauId int = SCOPE_IDENTITY();
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'yeu_cau_hoan', @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @LyDo = @LyDo, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @YeuCauId AS YeuCauId;
END;
GO

/*
    Duyệt hoặc từ chối yêu cầu hoàn hàng. Quyền donhang.duyethoan. Chỉ yêu cầu đang chờ duyệt.
*/
CREATE OR ALTER PROCEDURE dbo.sp_HoanHang_Duyet
    @YeuCauId int,
    @DongY bit,
    @GhiChu nvarchar(300),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @GhiChu = NULLIF(LTRIM(RTRIM(@GhiChu)), N'');

    IF @DongY IS NULL OR (@DongY = 0 AND @GhiChu IS NULL)
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.duyethoan') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @TrangThai varchar(10), @Ma varchar(12);
    SELECT @TrangThai = y.TrangThai, @Ma = d.Ma
    FROM dbo.YEU_CAU_HOAN_HANG y WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    INNER JOIN dbo.DON_HANG d ON d.Id = y.DonHangId
    WHERE y.Id = @YeuCauId;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @TrangThai <> 'cho_duyet'
    BEGIN
        ROLLBACK;
        SELECT CASE WHEN (@DongY = 1 AND @TrangThai IN ('da_duyet', 'da_nhan')) OR (@DongY = 0 AND @TrangThai = 'tu_choi')
            THEN 'da_ton_tai' ELSE 'xung_dot' END AS KetQua;
        RETURN;
    END;

    UPDATE dbo.YEU_CAU_HOAN_HANG
    SET TrangThai = CASE WHEN @DongY = 1 THEN 'da_duyet' ELSE 'tu_choi' END,
        NguoiDuyetId = @NguoiId, NgayDuyet = SYSUTCDATETIME(), GhiChuDuyet = @GhiChu
    WHERE Id = @YeuCauId;

    DECLARE @KetQuaDuyet nvarchar(20) = CASE WHEN @DongY = 1 THEN N'da_duyet' ELSE N'tu_choi' END;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'duyet_hoan', @LoaiDoiTuong = 'don_hang', @DoiTuongId = @Ma,
        @Sau = @KetQuaDuyet, @LyDo = @GhiChu, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Ghi nhận đã nhận hàng hoàn (sau khi được duyệt) và kết quả kiểm tra. Quyền donhang.nhanhoan.
    @BanLai = 1: cộng lại tồn vật lý đúng số lượng đã xuất (một lần, mã nhan_hoan:<YeuCauId>);
    @BanLai = 0: nhận về nhưng không đưa lại vào tồn bán. Gửi lại khi đã nhận trả da_ton_tai, không cộng lần hai.
*/
CREATE OR ALTER PROCEDURE dbo.sp_HoanHang_Nhan
    @YeuCauId int,
    @BanLai bit,
    @GhiChu nvarchar(300),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @GhiChu = NULLIF(LTRIM(RTRIM(@GhiChu)), N'');

    IF @BanLai IS NULL OR (@BanLai = 0 AND @GhiChu IS NULL)
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.nhanhoan') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @TrangThai varchar(10), @DonHangId int, @Ma varchar(12);
    SELECT @TrangThai = y.TrangThai, @DonHangId = y.DonHangId, @Ma = d.Ma
    FROM dbo.YEU_CAU_HOAN_HANG y WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    INNER JOIN dbo.DON_HANG d ON d.Id = y.DonHangId
    WHERE y.Id = @YeuCauId;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @TrangThai <> 'da_duyet'
    BEGIN
        ROLLBACK;
        SELECT CASE WHEN @TrangThai = 'da_nhan' THEN 'da_ton_tai' ELSE 'khong_hop_le' END AS KetQua;
        RETURN;
    END;

    IF @BanLai = 1
    BEGIN
        DECLARE @Dong TABLE (SanPhamId int PRIMARY KEY, SoLuong int NOT NULL);
        INSERT @Dong (SanPhamId, SoLuong) SELECT SanPhamId, SoLuong FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId;

        -- Món độc bản đã được nhập lại bằng điều chỉnh kho thì không cộng vượt 1.
        IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM s WITH (UPDLOCK, HOLDLOCK, ROWLOCK) INNER JOIN @Dong d ON d.SanPhamId = s.Id
                   WHERE s.QuanLyRiengLe = 1 AND s.TonVatLy + d.SoLuong > 1)
        BEGIN
            ROLLBACK;
            SELECT 'khong_hop_le' AS KetQua;
            RETURN;
        END;

        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, DonHangId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
        SELECT SanPhamId, @DonHangId, 'nhan_hoan', SoLuong, 0, @NguoiId, N'Nhận hàng hoàn đạt kiểm tra',
            'nhan_hoan:' + CONVERT(varchar(10), @YeuCauId)
        FROM @Dong;

        UPDATE s SET TonVatLy = s.TonVatLy + d.SoLuong, NgayCapNhat = SYSUTCDATETIME()
        FROM dbo.SAN_PHAM s INNER JOIN @Dong d ON d.SanPhamId = s.Id;
    END;

    UPDATE dbo.YEU_CAU_HOAN_HANG
    SET TrangThai = 'da_nhan', NguoiNhanId = @NguoiId, NgayNhan = SYSUTCDATETIME(),
        KetQuaKiemTra = CASE WHEN @BanLai = 1 THEN 'ban_lai' ELSE 'khong_ban_lai' END, GhiChuKiemTra = @GhiChu
    WHERE Id = @YeuCauId;

    DECLARE @KetQuaKiem nvarchar(20) = CASE WHEN @BanLai = 1 THEN N'ban_lai' ELSE N'khong_ban_lai' END;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'nhan_hoan', @LoaiDoiTuong = 'don_hang', @DoiTuongId = @Ma,
        @Sau = @KetQuaKiem, @LyDo = @GhiChu, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Điều chỉnh tồn vật lý từ quản trị (nhập hàng, kiểm kê). Quyền sanpham.sua.
    Không cho tồn vật lý thấp hơn lượng đang giữ; món độc bản tối đa 1; có lý do và mã thao tác chống lặp.
    Kết quả: KetQua, TonVatLy, SoLuongGiu sau điều chỉnh.
*/
CREATE OR ALTER PROCEDURE dbo.sp_SanPham_DieuChinhTon
    @SanPhamId int,
    @ChenhLech int,
    @LyDo nvarchar(300),
    @NguoiId int,
    @MaThaoTac uniqueidentifier,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @LyDo = NULLIF(LTRIM(RTRIM(@LyDo)), N'');

    IF @ChenhLech IS NULL OR @ChenhLech = 0 OR @LyDo IS NULL OR @MaThaoTac IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS TonVatLy, CAST(NULL AS int) AS SoLuongGiu;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'sanpham.sua') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS TonVatLy, CAST(NULL AS int) AS SoLuongGiu;
        RETURN;
    END;

    DECLARE @ThamChieu varchar(60) = 'dieu_chinh:' + CONVERT(varchar(36), @MaThaoTac);

    BEGIN TRANSACTION;
    DECLARE @Ton int, @Giu int, @RiengLe bit, @Ma varchar(30);
    SELECT @Ton = TonVatLy, @Giu = SoLuongGiu, @RiengLe = QuanLyRiengLe, @Ma = Ma
    FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @SanPhamId;

    IF @Ton IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS int) AS TonVatLy, CAST(NULL AS int) AS SoLuongGiu;
        RETURN;
    END;
    IF EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO WHERE MaThamChieu = @ThamChieu)
    BEGIN
        COMMIT;
        SELECT 'da_ton_tai' AS KetQua, @Ton AS TonVatLy, @Giu AS SoLuongGiu;
        RETURN;
    END;
    IF @Ton + @ChenhLech < @Giu OR (@RiengLe = 1 AND @Ton + @ChenhLech > 1)
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua, @Ton AS TonVatLy, @Giu AS SoLuongGiu;
        RETURN;
    END;

    -- Sản phẩm thêm sau khi có sổ kho: ghi số dư đầu kỳ trước dòng điều chỉnh đầu tiên.
    IF NOT EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO WHERE SanPhamId = @SanPhamId)
        INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, Loai, ChenhLechTon, ChenhLechGiu, LyDo, MaThamChieu)
        VALUES (@SanPhamId, 'dau_ky', @Ton, @Giu, N'Số dư khi bắt đầu ghi sổ kho', 'dau_ky');

    INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, Loai, ChenhLechTon, ChenhLechGiu, NguoiId, LyDo, MaThamChieu)
    VALUES (@SanPhamId, 'dieu_chinh', @ChenhLech, 0, @NguoiId, @LyDo, @ThamChieu);

    UPDATE dbo.SAN_PHAM SET TonVatLy = TonVatLy + @ChenhLech, NgayCapNhat = SYSUTCDATETIME() WHERE Id = @SanPhamId;

    DECLARE @TonTruoc nvarchar(20) = CONVERT(nvarchar(20), @Ton), @TonSau nvarchar(20) = CONVERT(nvarchar(20), @Ton + @ChenhLech);

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'dieu_chinh_ton', @LoaiDoiTuong = 'san_pham', @DoiTuongId = @Ma,
        @Truoc = @TonTruoc, @Sau = @TonSau, @LyDo = @LyDo, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @Ton + @ChenhLech AS TonVatLy, @Giu AS SoLuongGiu;
END;
GO
