/*
    GemWorld 016 - Đơn tại quầy và lưu trữ đơn (F07). Chạy sau 008 và 026. CREATE OR ALTER nên chạy lại an toàn.

    Chỉ thêm những nghiệp vụ F04 chưa có: tạo đơn nháp, xóa nháp thử, lưu trữ/bỏ lưu trữ, cấp lại khóa tra cứu.
    Gửi xử lý, xác nhận, giao, hủy, sửa đơn, thu/hoàn tiền, hoàn hàng: gọi lại procedure F04 (008, 026),
    không viết lại SQL giữ/xuất/trả tồn ở đây. Đơn nháp chưa giữ tồn nên các procedure này không chạm sổ kho.

    KetQua: thanh_cong | da_ton_tai | khong_hop_le | khong_co_quyen | khong_tim_thay | xung_dot | khong_du_ton
            | co_lich_su (nháp đã phát sinh giao dịch) | chua_ket_thuc | con_tien | dang_hoan (điều kiện lưu trữ)
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    Nhân viên tạo đơn tại quầy ở trạng thái nháp (quyền donhang.tao). Nháp chưa giữ tồn, chưa có hạn 24 giờ.
    @DanhSach: <gio><sp id="12" sl="2"/>...</gio>, có thể rỗng; dòng lấy giá hiện hành (chốt lại khi gửi xử lý).
    @MaGuiLap: mã chống gửi lặp do trang cấp; gửi lại cùng mã trả da_ton_tai và đúng đơn đã tạo.
    Kết quả: KetQua, DonHangId, Ma.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_TaoNhap
    @MaGuiLap uniqueidentifier,
    @TenNguoiNhan nvarchar(100),
    @DienThoai varchar(10),
    @DiaChi nvarchar(300),
    @GhiChu nvarchar(500),
    @DanhSach xml,
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Moi TABLE (SanPhamId int NULL, SoLuong int NULL);
    INSERT @Moi (SanPhamId, SoLuong)
    SELECT x.n.value('@id', 'int'), x.n.value('@sl', 'int') FROM @DanhSach.nodes('/gio/sp') AS x(n);

    IF @MaGuiLap IS NULL
        OR LEN(LTRIM(RTRIM(ISNULL(@TenNguoiNhan, N'')))) = 0 OR LEN(LTRIM(RTRIM(ISNULL(@DiaChi, N'')))) = 0
        OR @DienThoai IS NULL OR LEN(@DienThoai) <> 10 OR @DienThoai NOT LIKE '0%' OR @DienThoai LIKE '%[^0-9]%'
        OR EXISTS (SELECT 1 FROM @Moi WHERE SanPhamId IS NULL OR SoLuong IS NULL OR SoLuong NOT BETWEEN 1 AND 10)
        OR (SELECT COUNT(*) FROM @Moi) <> (SELECT COUNT(DISTINCT SanPhamId) FROM @Moi)
        OR (SELECT COUNT(*) FROM @Moi) > 30
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.tao') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @DonCu int, @MaCu varchar(12), @NguoiTaoCu int;
    SELECT @DonCu = Id, @MaCu = Ma, @NguoiTaoCu = NguoiTaoId
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK)
    WHERE MaGuiLap = @MaGuiLap;
    IF @DonCu IS NOT NULL
    BEGIN
        COMMIT;
        IF @NguoiTaoCu = @NguoiId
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

    -- Nháp không giữ tồn nhưng không nhận món đã ngừng bán hay vượt số còn bán lúc tạo (giống sửa nháp ở F04).
    DECLARE @SP TABLE (Id int PRIMARY KEY, Ma varchar(30) NOT NULL, Ten nvarchar(120) NOT NULL, Gia decimal(18,0) NOT NULL,
        CoTheBan int NOT NULL, RiengLe bit NOT NULL, ConBan bit NOT NULL, SoLuong int NOT NULL);
    INSERT @SP (Id, Ma, Ten, Gia, CoTheBan, RiengLe, ConBan, SoLuong)
    SELECT s.Id, s.Ma, s.Ten, s.Gia, s.TonVatLy - s.SoLuongGiu, s.QuanLyRiengLe,
        CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END, m.SoLuong
    FROM dbo.SAN_PHAM s
    INNER JOIN @Moi m ON m.SanPhamId = s.Id
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId;

    IF (SELECT COUNT(*) FROM @SP) <> (SELECT COUNT(*) FROM @Moi)
        OR EXISTS (SELECT 1 FROM @SP WHERE ConBan = 0 OR CoTheBan < SoLuong OR (RiengLe = 1 AND SoLuong > 1))
    BEGIN
        ROLLBACK;
        SELECT 'khong_du_ton' AS KetQua, CAST(NULL AS int) AS DonHangId, CAST(NULL AS varchar(12)) AS Ma;
        RETURN;
    END;

    INSERT dbo.DON_HANG (NguoiTaoId, MaGuiLap, TenNguoiNhan, DienThoai, DiaChi, GhiChu, TienHang, PhiGiao, TrangThai)
    VALUES (@NguoiId, @MaGuiLap, LTRIM(RTRIM(@TenNguoiNhan)), @DienThoai, LTRIM(RTRIM(@DiaChi)),
        LTRIM(RTRIM(ISNULL(@GhiChu, N''))), ISNULL((SELECT SUM(Gia * SoLuong) FROM @SP), 0), @PhiGiao, 'nhap');
    DECLARE @DonHangId int = SCOPE_IDENTITY();
    DECLARE @Ma varchar(12) = (SELECT Ma FROM dbo.DON_HANG WHERE Id = @DonHangId);

    INSERT dbo.CHI_TIET_DON_HANG (DonHangId, SanPhamId, MaSanPhamChot, TenSanPhamChot, ThongSoChot, DonGiaChot, SoLuong)
    SELECT @DonHangId, Id, Ma, Ten, dbo.fn_SanPham_ThongSoChot(Id), Gia, SoLuong FROM @SP;

    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, LyDo)
    VALUES (@DonHangId, NULL, 'nhap', @NguoiId, N'Tạo đơn tại cửa hàng');

    DECLARE @Sau nvarchar(2000) = (SELECT TenNguoiNhan, DienThoai, DiaChi, TienHang,
        (SELECT MaSanPhamChot AS Ma, SoLuong AS SL FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId FOR JSON PATH) AS Dong
        FROM dbo.DON_HANG WHERE Id = @DonHangId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'tao_don_nhap', @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @Sau = @Sau, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @DonHangId AS DonHangId, @Ma AS Ma;
END;
GO

/*
    Xóa vật lý đơn nháp tạo thử (quyền donhang.xoa). Chỉ khi đơn vẫn là nháp, chưa thu tiền, chưa có dòng sổ kho,
    yêu cầu hoàn hay khóa tra cứu. Đơn đã gửi xử lý thì hủy hoặc lưu trữ, không xóa.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_XoaNhap
    @DonHangId int,
    @RowVersion binary(8),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @RowVersion IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.xoa') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @TrangThai varchar(20), @RV binary(8), @Ma varchar(12), @DaThu decimal(18,0), @Khoa binary(32);
    SELECT @TrangThai = TrangThai, @RV = RowVersion, @Ma = Ma, @DaThu = DaThu, @Khoa = KhoaTraCuuBam
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @DonHangId;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @RV <> @RowVersion
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    IF @TrangThai <> 'nhap' OR @DaThu > 0 OR @Khoa IS NOT NULL
        OR EXISTS (SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN WHERE DonHangId = @DonHangId)
        OR EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO WHERE DonHangId = @DonHangId)
        OR EXISTS (SELECT 1 FROM dbo.YEU_CAU_HOAN_HANG WHERE DonHangId = @DonHangId)
    BEGIN
        ROLLBACK;
        SELECT 'co_lich_su' AS KetQua;
        RETURN;
    END;

    DECLARE @Truoc nvarchar(2000) = (SELECT TenNguoiNhan, DienThoai, DiaChi, TienHang,
        (SELECT MaSanPhamChot AS Ma, SoLuong AS SL FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId FOR JSON PATH) AS Dong
        FROM dbo.DON_HANG WHERE Id = @DonHangId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    DELETE dbo.CHI_TIET_DON_HANG WHERE DonHangId = @DonHangId;
    DELETE dbo.LICH_SU_DON_HANG WHERE DonHangId = @DonHangId;
    DELETE dbo.DON_HANG WHERE Id = @DonHangId;

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'xoa_don_nhap', @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @Truoc = @Truoc, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Lưu trữ (@LuuTru = 1) hoặc bỏ lưu trữ đơn đã kết thúc (quyền donhang.xoa). Đơn lưu trữ ẩn khỏi danh sách thường,
    khách không tra cứu được, không nhận thêm thao tác; lịch sử, sổ kho và giao dịch giữ nguyên.
    Chỉ lưu trữ đơn Hoàn thành hoặc Đã hủy; đơn hủy còn tiền chưa hoàn và đơn có yêu cầu hoàn đang mở thì chưa được.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_LuuTru
    @DonHangId int,
    @RowVersion binary(8),
    @LuuTru bit,
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @RowVersion IS NULL OR @LuuTru IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.xoa') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @TrangThai varchar(20), @RV binary(8), @Ma varchar(12), @DaLuuTru bit, @ConTien decimal(18,0);
    SELECT @TrangThai = TrangThai, @RV = RowVersion, @Ma = Ma, @DaLuuTru = DaLuuTru, @ConTien = DaThu - DaHoan
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @DonHangId;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @DaLuuTru = @LuuTru
    BEGIN
        COMMIT;
        SELECT 'da_ton_tai' AS KetQua;
        RETURN;
    END;
    IF @RV <> @RowVersion
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    IF @LuuTru = 1
    BEGIN
        DECLARE @Loi varchar(20) = CASE
            WHEN @TrangThai NOT IN ('hoan_thanh', 'da_huy') THEN 'chua_ket_thuc'
            WHEN @TrangThai = 'da_huy' AND @ConTien > 0 THEN 'con_tien'
            WHEN EXISTS (SELECT 1 FROM dbo.YEU_CAU_HOAN_HANG WHERE DonHangId = @DonHangId AND TrangThai IN ('cho_duyet', 'da_duyet'))
                THEN 'dang_hoan'
        END;
        IF @Loi IS NOT NULL
        BEGIN
            ROLLBACK;
            SELECT @Loi AS KetQua;
            RETURN;
        END;
    END;

    UPDATE dbo.DON_HANG SET DaLuuTru = @LuuTru, NgayCapNhat = SYSUTCDATETIME() WHERE Id = @DonHangId;

    DECLARE @LyDo nvarchar(300) = CASE WHEN @LuuTru = 1 THEN N'Lưu trữ đơn' ELSE N'Bỏ lưu trữ đơn' END;
    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, LyDo)
    VALUES (@DonHangId, @TrangThai, @TrangThai, @NguoiId, @LyDo);

    DECLARE @HanhDong varchar(40) = CASE WHEN @LuuTru = 1 THEN 'luu_tru_don' ELSE 'bo_luu_tru_don' END;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong, @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Cấp khóa tra cứu mới cho đơn đã gửi xử lý (quyền donhang.sua): đơn tạo tại cửa hàng chưa có liên kết,
    hoặc khách làm mất liên kết và đã được xác minh ngoài hệ thống. Liên kết cũ hết hiệu lực ngay.
    Chỉ nhận SHA-256 của khóa; khóa gốc không đi vào SQL, lịch sử hay nhật ký.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_CapKhoaTraCuu
    @DonHangId int,
    @KhoaTraCuuBam binary(32),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @KhoaTraCuuBam IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'donhang.sua') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @TrangThai varchar(20), @Ma varchar(12), @CoKhoaCu bit;
    SELECT @TrangThai = TrangThai, @Ma = Ma, @CoKhoaCu = CASE WHEN KhoaTraCuuBam IS NULL THEN 0 ELSE 1 END
    FROM dbo.DON_HANG WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @DonHangId AND DaLuuTru = 0;

    IF @TrangThai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @TrangThai = 'nhap'
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;

    UPDATE dbo.DON_HANG SET KhoaTraCuuBam = @KhoaTraCuuBam, NgayCapNhat = SYSUTCDATETIME() WHERE Id = @DonHangId;

    DECLARE @LyDo nvarchar(300) = CASE WHEN @CoKhoaCu = 1
        THEN N'Cấp lại liên kết tra cứu, liên kết cũ hết hiệu lực' ELSE N'Cấp liên kết tra cứu cho khách' END;
    INSERT dbo.LICH_SU_DON_HANG (DonHangId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, LyDo)
    VALUES (@DonHangId, @TrangThai, @TrangThai, @NguoiId, @LyDo);

    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'cap_khoa_tra_cuu', @LoaiDoiTuong = 'don_hang',
        @DoiTuongId = @Ma, @LyDo = @LyDo, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO
