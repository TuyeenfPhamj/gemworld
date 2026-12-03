/*
    GemWorld 020 - Đọc và quản trị đánh giá sản phẩm (F08). Chạy sau 019 và 008 (fn_QuanTri_CoQuyen).
    Quyền kiểm tra trong SQL: danhgia.xem (đọc quản trị), danhgia.duyet (duyệt/ẩn), danhgia.them, danhgia.sua, danhgia.xoa.
    Chỉ bài da_duyet được hiện công khai và tính số lượng, điểm trung bình.
    KetQua: thanh_cong | da_ton_tai | khong_hop_le | khong_co_quyen | khong_tim_thay | xung_dot | co_lich_su
            | thieu_ly_do (sửa lời khách mà không ghi lý do) | don_khong_hop_le | don_da_danh_gia
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    Đánh giá công khai của một sản phẩm.
    Tables[0]: SoDanhGia, DiemTrungBinh (1 chữ số thập phân), Sao1..Sao5, Trang, SoTrang.
    Tables[1]: bài đã duyệt của trang, mới nhất trước.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DanhGia_CongKhai
    @SanPhamId int,
    @Trang int = 1,
    @KichThuocTrang int = 6
AS
BEGIN
    SET NOCOUNT ON;
    IF @KichThuocTrang NOT BETWEEN 1 AND 50 SET @KichThuocTrang = 6;

    DECLARE @Tong int = (SELECT COUNT(*) FROM dbo.DANH_GIA WHERE SanPhamId = @SanPhamId AND TrangThai = 'da_duyet');
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong + @KichThuocTrang - 1) / @KichThuocTrang END;
    IF @Trang IS NULL OR @Trang < 1 SET @Trang = 1;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;

    SELECT @Tong AS SoDanhGia,
        CAST(ISNULL(ROUND(AVG(CAST(SoSao AS decimal(5,2))), 1), 0) AS decimal(3,1)) AS DiemTrungBinh,
        SUM(CASE WHEN SoSao = 5 THEN 1 ELSE 0 END) AS Sao5, SUM(CASE WHEN SoSao = 4 THEN 1 ELSE 0 END) AS Sao4,
        SUM(CASE WHEN SoSao = 3 THEN 1 ELSE 0 END) AS Sao3, SUM(CASE WHEN SoSao = 2 THEN 1 ELSE 0 END) AS Sao2,
        SUM(CASE WHEN SoSao = 1 THEN 1 ELSE 0 END) AS Sao1,
        @Trang AS Trang, @SoTrang AS SoTrang
    FROM dbo.DANH_GIA
    WHERE SanPhamId = @SanPhamId AND TrangThai = 'da_duyet';

    SELECT TenNguoiGui, SoSao, NoiDung, PhanHoiCuaHang, NgayDanhGia,
        CAST(CASE WHEN ChiTietDonHangId IS NULL THEN 0 ELSE 1 END AS bit) AS DaMuaHang
    FROM dbo.DANH_GIA
    WHERE SanPhamId = @SanPhamId AND TrangThai = 'da_duyet'
    ORDER BY NgayDanhGia DESC, Id DESC
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;
END;
GO

/*
    Danh sách quản trị. @TuKhoa: tên người gửi, nội dung, mã hoặc tên sản phẩm. @TrangThai/@Nguon/@SoSao/@SanPhamId NULL = tất cả.
    Tables[0]: Tong, Trang, SoTrang. Tables[1]: bài của trang. Tables[2]: TrangThai, SoBai (đếm cho thanh lọc nhanh).
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhGia_DanhSach
    @TuKhoa nvarchar(60) = NULL,
    @TrangThai varchar(10) = NULL,
    @SoSao tinyint = NULL,
    @Nguon varchar(12) = NULL,
    @SanPhamId int = NULL,
    @Trang int = 1,
    @KichThuocTrang int = 20
AS
BEGIN
    SET NOCOUNT ON;
    IF @KichThuocTrang NOT BETWEEN 5 AND 100 SET @KichThuocTrang = 20;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    DECLARE @Mau nvarchar(200) = N'%' + REPLACE(REPLACE(REPLACE(@TuKhoa, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';

    DECLARE @Loc TABLE (Id int PRIMARY KEY);
    INSERT @Loc (Id)
    SELECT d.Id
    FROM dbo.DANH_GIA d
    INNER JOIN dbo.SAN_PHAM s ON s.Id = d.SanPhamId
    WHERE (@TuKhoa IS NULL OR d.TenNguoiGui LIKE @Mau OR d.NoiDung LIKE @Mau OR s.Ma LIKE @Mau OR s.Ten LIKE @Mau)
      AND (@TrangThai IS NULL OR d.TrangThai = @TrangThai)
      AND (@SoSao IS NULL OR d.SoSao = @SoSao)
      AND (@Nguon IS NULL OR d.Nguon = @Nguon)
      AND (@SanPhamId IS NULL OR d.SanPhamId = @SanPhamId);

    DECLARE @Tong int = (SELECT COUNT(*) FROM @Loc);
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong + @KichThuocTrang - 1) / @KichThuocTrang END;
    IF @Trang IS NULL OR @Trang < 1 SET @Trang = 1;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;
    SELECT @Tong AS Tong, @Trang AS Trang, @SoTrang AS SoTrang;

    SELECT d.Id, d.SanPhamId, s.Ma AS MaSanPham, s.Ten AS TenSanPham, d.TenNguoiGui, d.SoSao, d.NoiDung,
        d.PhanHoiCuaHang, d.TrangThai, d.Nguon, d.NgayDanhGia,
        CAST(CASE WHEN d.ChiTietDonHangId IS NULL THEN 0 ELSE 1 END AS bit) AS DaMuaHang,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam
    FROM @Loc l
    INNER JOIN dbo.DANH_GIA d ON d.Id = l.Id
    INNER JOIN dbo.SAN_PHAM s ON s.Id = d.SanPhamId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh
    ORDER BY CASE WHEN d.TrangThai = 'cho_duyet' THEN 0 ELSE 1 END, d.NgayTao DESC, d.Id DESC
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;

    SELECT TrangThai, COUNT(*) AS SoBai FROM dbo.DANH_GIA GROUP BY TrangThai;
END;
GO

/* Một đánh giá cho trang sửa: kèm sản phẩm, mã đơn đã gắn, người nhập/duyệt, RowVersion. */
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhGia_ChiTiet
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.Id, d.SanPhamId, s.Ma AS MaSanPham, s.Ten AS TenSanPham, s.TrangThai AS TrangThaiSanPham,
        d.TenNguoiGui, d.SoSao, d.NoiDung, d.PhanHoiCuaHang, d.TrangThai, d.Nguon, d.NgayDanhGia,
        dh.Ma AS MaDonHang, d.NgayTao, d.NgayCapNhat, tn.HoTen AS NguoiNhap, d.NgayDuyet, td.HoTen AS NguoiDuyet, d.RowVersion
    FROM dbo.DANH_GIA d
    INNER JOIN dbo.SAN_PHAM s ON s.Id = d.SanPhamId
    LEFT JOIN dbo.CHI_TIET_DON_HANG c ON c.Id = d.ChiTietDonHangId
    LEFT JOIN dbo.DON_HANG dh ON dh.Id = c.DonHangId
    LEFT JOIN dbo.TAI_KHOAN tn ON tn.Id = d.NguoiNhapId
    LEFT JOIN dbo.TAI_KHOAN td ON td.Id = d.NguoiDuyetId
    WHERE d.Id = @Id;
END;
GO

/* Sản phẩm để chọn khi nhập đánh giá (mọi trạng thái trừ lưu trữ). */
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhGia_SanPham
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.Id, s.Ma + N' · ' + s.Ten AS Ten
    FROM dbo.SAN_PHAM s
    WHERE s.TrangThai <> 'luu_tru'
    ORDER BY s.Ma;
END;
GO

/*
    Thêm (@Id NULL, quyền danhgia.them) hoặc sửa (quyền danhgia.sua) đánh giá.
    - Bài mới có nguồn quan_tri (góp ý khách gửi qua điện thoại, Zalo, tại cửa hàng); sửa giữ nguyên nguồn.
    - Sửa tên, số sao hoặc nội dung của khách bắt buộc có @LyDoSua; trước/sau ghi vào nhật ký.
    - @MaDonHang: gắn với dòng đơn đã giao/hoàn thành của đúng sản phẩm (nhãn "Đã mua hàng"); rỗng = không gắn.
    - @NgayDanhGia: ngày theo giờ Việt Nam, không ở tương lai. @TrangThai khác cho_duyet cần thêm quyền danhgia.duyet.
    Kết quả: KetQua, Id.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhGia_Luu
    @Id int = NULL,
    @RowVersion binary(8) = NULL,
    @SanPhamId int,
    @MaDonHang varchar(12) = NULL,
    @TenNguoiGui nvarchar(60),
    @SoSao tinyint,
    @NoiDung nvarchar(1000),
    @PhanHoiCuaHang nvarchar(500) = NULL,
    @NgayDanhGia date,
    @TrangThai varchar(10),
    @LyDoSua nvarchar(300) = NULL,
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @TenNguoiGui = LTRIM(RTRIM(@TenNguoiGui));
    SET @NoiDung = LTRIM(RTRIM(@NoiDung));
    SET @PhanHoiCuaHang = NULLIF(LTRIM(RTRIM(@PhanHoiCuaHang)), N'');
    SET @LyDoSua = NULLIF(LTRIM(RTRIM(@LyDoSua)), N'');
    SET @MaDonHang = NULLIF(UPPER(LTRIM(RTRIM(@MaDonHang))), '');
    DECLARE @HomNay date = CAST(DATEADD(HOUR, 7, SYSUTCDATETIME()) AS date);

    IF LEN(ISNULL(@TenNguoiGui, N'')) < 2 OR LEN(ISNULL(@NoiDung, N'')) < 10 OR @SoSao NOT BETWEEN 1 AND 5 OR @SoSao IS NULL
        OR @TrangThai IS NULL OR @TrangThai NOT IN ('cho_duyet', 'da_duyet', 'an')
        OR @NgayDanhGia IS NULL OR @NgayDanhGia > @HomNay OR @NgayDanhGia < '2020-01-01'
        OR (@Id IS NOT NULL AND @RowVersion IS NULL)
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, CASE WHEN @Id IS NULL THEN 'danhgia.them' ELSE 'danhgia.sua' END) = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    BEGIN TRANSACTION;

    DECLARE @Cu TABLE (SanPhamId int, ChiTietDonHangId int NULL, TenNguoiGui nvarchar(60), SoSao tinyint, NoiDung nvarchar(1000),
        PhanHoiCuaHang nvarchar(500) NULL, TrangThai varchar(10), NgayDanhGia datetime2(0), RowVersion binary(8));
    IF @Id IS NOT NULL
    BEGIN
        INSERT @Cu
        SELECT SanPhamId, ChiTietDonHangId, TenNguoiGui, SoSao, NoiDung, PhanHoiCuaHang, TrangThai, NgayDanhGia, RowVersion
        FROM dbo.DANH_GIA WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @Id;
        IF NOT EXISTS (SELECT 1 FROM @Cu)
        BEGIN
            ROLLBACK;
            SELECT 'khong_tim_thay' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
        IF (SELECT RowVersion FROM @Cu) <> @RowVersion
        BEGIN
            ROLLBACK;
            SELECT 'xung_dot' AS KetQua, @Id AS Id;
            RETURN;
        END;
    END;

    -- Đổi trạng thái (duyệt/ẩn) khi lưu cần quyền duyệt riêng.
    DECLARE @TrangThaiCu varchar(10) = ISNULL((SELECT TrangThai FROM @Cu), 'cho_duyet');
    IF @TrangThai <> @TrangThaiCu AND dbo.fn_QuanTri_CoQuyen(@NguoiId, 'danhgia.duyet') = 0
    BEGIN
        ROLLBACK;
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE Id = @SanPhamId AND TrangThai <> 'luu_tru')
        AND NOT EXISTS (SELECT 1 FROM @Cu WHERE SanPhamId = @SanPhamId)
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;

    -- Gắn dòng đơn: đơn đã giao hoặc hoàn thành, có đúng sản phẩm, dòng chưa có đánh giá khác.
    DECLARE @ChiTiet int = NULL;
    IF @MaDonHang IS NOT NULL
    BEGIN
        SELECT @ChiTiet = c.Id
        FROM dbo.DON_HANG d
        INNER JOIN dbo.CHI_TIET_DON_HANG c ON c.DonHangId = d.Id AND c.SanPhamId = @SanPhamId
        WHERE d.Ma = @MaDonHang AND d.TrangThai IN ('dang_giao', 'hoan_thanh');
        IF @ChiTiet IS NULL
        BEGIN
            ROLLBACK;
            SELECT 'don_khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
        IF EXISTS (SELECT 1 FROM dbo.DANH_GIA WITH (UPDLOCK, HOLDLOCK) WHERE ChiTietDonHangId = @ChiTiet AND (@Id IS NULL OR Id <> @Id))
        BEGIN
            ROLLBACK;
            SELECT 'don_da_danh_gia' AS KetQua, CAST(NULL AS int) AS Id;
            RETURN;
        END;
    END;

    -- Không đổi lời khách mà không để lại dấu vết.
    IF @Id IS NOT NULL AND @LyDoSua IS NULL AND EXISTS (SELECT 1 FROM @Cu
        WHERE TenNguoiGui <> @TenNguoiGui OR SoSao <> @SoSao OR NoiDung <> @NoiDung COLLATE Latin1_General_BIN
              OR SanPhamId <> @SanPhamId)
    BEGIN
        ROLLBACK;
        SELECT 'thieu_ly_do' AS KetQua, @Id AS Id;
        RETURN;
    END;

    DECLARE @Bay datetime2(0) = SYSUTCDATETIME();
    -- Giữ nguyên thời điểm cũ nếu không đổi ngày; ngày mới lưu 12:00 giờ Việt Nam.
    DECLARE @ThoiDiem datetime2(0) = (SELECT NgayDanhGia FROM @Cu WHERE CAST(DATEADD(HOUR, 7, NgayDanhGia) AS date) = @NgayDanhGia);
    IF @ThoiDiem IS NULL SET @ThoiDiem = DATEADD(HOUR, 5, CAST(@NgayDanhGia AS datetime2(0)));

    DECLARE @Truoc nvarchar(2000) = (SELECT SanPhamId, TenNguoiGui, SoSao, NoiDung, PhanHoiCuaHang, TrangThai FROM @Cu
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);

    IF @Id IS NULL
    BEGIN
        INSERT dbo.DANH_GIA (SanPhamId, ChiTietDonHangId, TenNguoiGui, SoSao, NoiDung, PhanHoiCuaHang, TrangThai, Nguon,
            NgayDanhGia, NguoiNhapId, NguoiDuyetId, NgayDuyet)
        VALUES (@SanPhamId, @ChiTiet, @TenNguoiGui, @SoSao, @NoiDung, @PhanHoiCuaHang, @TrangThai, 'quan_tri', @ThoiDiem, @NguoiId,
            CASE WHEN @TrangThai <> 'cho_duyet' THEN @NguoiId END, CASE WHEN @TrangThai <> 'cho_duyet' THEN @Bay END);
        SET @Id = SCOPE_IDENTITY();
    END
    ELSE
        UPDATE dbo.DANH_GIA
        SET SanPhamId = @SanPhamId, ChiTietDonHangId = @ChiTiet, TenNguoiGui = @TenNguoiGui, SoSao = @SoSao, NoiDung = @NoiDung,
            PhanHoiCuaHang = @PhanHoiCuaHang, TrangThai = @TrangThai, NgayDanhGia = @ThoiDiem, NgayCapNhat = @Bay,
            NguoiDuyetId = CASE WHEN @TrangThai <> TrangThai THEN @NguoiId ELSE NguoiDuyetId END,
            NgayDuyet = CASE WHEN @TrangThai <> TrangThai THEN @Bay ELSE NgayDuyet END
        WHERE Id = @Id;

    DECLARE @Sau nvarchar(2000) = (SELECT SanPhamId, TenNguoiGui, SoSao, NoiDung, PhanHoiCuaHang, TrangThai FROM dbo.DANH_GIA
        WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @HanhDong varchar(40) = CASE WHEN @Truoc IS NULL THEN 'them_danh_gia' ELSE 'sua_danh_gia' END;
    DECLARE @DoiTuong varchar(40) = CONVERT(varchar(40), @Id);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong, @LoaiDoiTuong = 'danh_gia', @DoiTuongId = @DoiTuong,
        @Truoc = @Truoc, @Sau = @Sau, @LyDo = @LyDoSua, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 'thanh_cong' AS KetQua, @Id AS Id;
END;
GO

/*
    Duyệt / ẩn / hiện lại (quyền danhgia.duyet, nhân viên dùng được). @TrangThaiCu: trạng thái người dùng đang thấy.
    Đã ở trạng thái đích: da_ton_tai. Khác trạng thái đang thấy: xung_dot.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhGia_DoiTrangThai
    @Id int,
    @TrangThaiCu varchar(10),
    @TrangThaiMoi varchar(10),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @TrangThaiMoi NOT IN ('da_duyet', 'an') OR @TrangThaiCu NOT IN ('cho_duyet', 'da_duyet', 'an')
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'danhgia.duyet') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @HienTai varchar(10) = (SELECT TrangThai FROM dbo.DANH_GIA WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @Id);
    IF @HienTai IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @HienTai = @TrangThaiMoi
    BEGIN
        COMMIT;
        SELECT 'da_ton_tai' AS KetQua;
        RETURN;
    END;
    IF @HienTai <> @TrangThaiCu
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;

    UPDATE dbo.DANH_GIA
    SET TrangThai = @TrangThaiMoi, NguoiDuyetId = @NguoiId, NgayDuyet = SYSUTCDATETIME(), NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @Id;

    DECLARE @HanhDong varchar(40) = CASE WHEN @TrangThaiMoi = 'da_duyet' THEN 'duyet_danh_gia' ELSE 'an_danh_gia' END;
    DECLARE @DoiTuong varchar(40) = CONVERT(varchar(40), @Id);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @HanhDong, @LoaiDoiTuong = 'danh_gia', @DoiTuongId = @DoiTuong,
        @Truoc = @HienTai, @Sau = @TrangThaiMoi, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Xóa đánh giá (quyền danhgia.xoa): bài nhập thử hoặc dữ liệu mẫu. Bài gắn với đơn khách đã mua chỉ được ẩn (co_lich_su).
    Nội dung bị xóa được chụp vào nhật ký.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDanhGia_Xoa
    @Id int,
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
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'danhgia.xoa') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    DECLARE @RV binary(8), @ChiTiet int, @Co bit = 0;
    SELECT @Co = 1, @RV = RowVersion, @ChiTiet = ChiTietDonHangId FROM dbo.DANH_GIA WITH (UPDLOCK, HOLDLOCK, ROWLOCK) WHERE Id = @Id;
    IF @Co = 0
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
    IF @ChiTiet IS NOT NULL
    BEGIN
        ROLLBACK;
        SELECT 'co_lich_su' AS KetQua;
        RETURN;
    END;

    DECLARE @Truoc nvarchar(2000) = (SELECT SanPhamId, TenNguoiGui, SoSao, NoiDung, PhanHoiCuaHang, TrangThai, Nguon
        FROM dbo.DANH_GIA WHERE Id = @Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DELETE dbo.DANH_GIA WHERE Id = @Id;

    DECLARE @DoiTuong varchar(40) = CONVERT(varchar(40), @Id);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'xoa_danh_gia', @LoaiDoiTuong = 'danh_gia', @DoiTuongId = @DoiTuong,
        @Truoc = @Truoc, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO
