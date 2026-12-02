/*
    GemWorld 017 - Truy vấn vận hành đơn hàng cho khu quản trị (F07). Chạy sau 016. Chỉ đọc
    (trừ việc gọi sp_DonHang_HetHanGiu trước khi đọc để đơn quá hạn hiển thị đúng trạng thái đã hủy).
    Ngày lọc theo giờ Việt Nam (UTC+7); thời điểm trả về là UTC.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    @TuKhoa: mã đơn (DH000123 hoặc 123), tên hoặc số điện thoại người nhận.
    @TrangThai: một trạng thái đơn | hoan_hang (có yêu cầu hoàn đang mở) | NULL (tất cả).
    @LuuTru: 0 danh sách thường, 1 đơn đã lưu trữ.
    Tables[0]: Tong, Trang, SoTrang. Tables[1]: đơn của trang. Tables[2]: số đơn chưa lưu trữ theo từng nhóm (cho thanh lọc nhanh).
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDonHang_DanhSach
    @TuKhoa nvarchar(60) = NULL,
    @TrangThai varchar(20) = NULL,
    @TuNgay date = NULL,
    @DenNgay date = NULL,
    @LuuTru bit = 0,
    @Trang int = 1,
    @KichThuocTrang int = 20
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_DonHang_HetHanGiu;

    IF @KichThuocTrang NOT BETWEEN 5 AND 100 SET @KichThuocTrang = 20;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    SET @LuuTru = ISNULL(@LuuTru, 0);

    DECLARE @Mau nvarchar(200) = N'%' + REPLACE(REPLACE(REPLACE(@TuKhoa, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';
    -- Số điện thoại có thể gõ kèm dấu cách, chấm, gạch hoặc +84.
    DECLARE @So varchar(60) = REPLACE(REPLACE(REPLACE(REPLACE(CONVERT(varchar(60), @TuKhoa), ' ', ''), '.', ''), '-', ''), '+84', '0');
    DECLARE @MauSo varchar(70) = CASE WHEN LEN(@So) >= 3 AND @So NOT LIKE '%[^0-9]%' THEN '%' + @So + '%' END;
    DECLARE @Tu datetime2(0) = DATEADD(HOUR, -7, CAST(@TuNgay AS datetime2(0)));
    DECLARE @Den datetime2(0) = DATEADD(HOUR, -7, DATEADD(DAY, 1, CAST(@DenNgay AS datetime2(0))));

    DECLARE @Loc TABLE (Id int PRIMARY KEY);
    INSERT @Loc (Id)
    SELECT d.Id
    FROM dbo.DON_HANG d
    WHERE d.DaLuuTru = @LuuTru
      AND (@TuKhoa IS NULL OR d.Ma LIKE @Mau OR d.TenNguoiNhan LIKE @Mau OR d.DienThoai LIKE @MauSo)
      AND (@TrangThai IS NULL OR d.TrangThai = @TrangThai
           OR (@TrangThai = 'hoan_hang' AND EXISTS (SELECT 1 FROM dbo.YEU_CAU_HOAN_HANG y
                                                   WHERE y.DonHangId = d.Id AND y.TrangThai IN ('cho_duyet', 'da_duyet'))))
      AND (@Tu IS NULL OR d.NgayTao >= @Tu)
      AND (@Den IS NULL OR d.NgayTao < @Den);

    DECLARE @Tong int = (SELECT COUNT(*) FROM @Loc);
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong + @KichThuocTrang - 1) / @KichThuocTrang END;
    IF @Trang IS NULL OR @Trang < 1 SET @Trang = 1;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;
    SELECT @Tong AS Tong, @Trang AS Trang, @SoTrang AS SoTrang;

    SELECT d.Id, d.Ma, d.NgayTao, d.TenNguoiNhan, d.DienThoai, d.TongTien, d.DaThu, d.DaHoan, d.TrangThai,
        d.HetHanGiuLuc, d.DaLuuTru, t.HoTen AS NguoiTao,
        ISNULL((SELECT SUM(c.SoLuong) FROM dbo.CHI_TIET_DON_HANG c WHERE c.DonHangId = d.Id), 0) AS SoMon,
        (SELECT TOP (1) y.TrangThai FROM dbo.YEU_CAU_HOAN_HANG y WHERE y.DonHangId = d.Id ORDER BY y.Id DESC) AS TrangThaiHoan
    FROM @Loc l
    INNER JOIN dbo.DON_HANG d ON d.Id = l.Id
    LEFT JOIN dbo.TAI_KHOAN t ON t.Id = d.NguoiTaoId
    ORDER BY d.NgayTao DESC, d.Id DESC
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;

    SELECT x.Nhom, x.SoDon
    FROM (
        SELECT TrangThai AS Nhom, COUNT(*) AS SoDon FROM dbo.DON_HANG WHERE DaLuuTru = 0 GROUP BY TrangThai
        UNION ALL
        SELECT 'hoan_hang', COUNT(DISTINCT y.DonHangId)
        FROM dbo.YEU_CAU_HOAN_HANG y INNER JOIN dbo.DON_HANG d ON d.Id = y.DonHangId
        WHERE y.TrangThai IN ('cho_duyet', 'da_duyet') AND d.DaLuuTru = 0
        UNION ALL
        SELECT 'luu_tru', COUNT(*) FROM dbo.DON_HANG WHERE DaLuuTru = 1
    ) x;
END;
GO

/*
    Chi tiết một đơn cho khu quản trị (kể cả đơn đã lưu trữ).
    Tables[0]: đơn (RowVersion, người tạo, cờ có liên kết tra cứu, cờ xóa được).
    Tables[1]: dòng hàng (bản chụp) kèm thông tin hiện hành của sản phẩm.
    Tables[2]: lịch sử trạng thái/thao tác. Tables[3]: giao dịch thu/hoàn. Tables[4]: yêu cầu hoàn hàng.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDonHang_ChiTiet
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_DonHang_HetHanGiu;

    SELECT d.Id, d.Ma, d.NguoiTaoId, t.HoTen AS NguoiTao, d.TenNguoiNhan, d.DienThoai, d.DiaChi, d.GhiChu,
        d.TienHang, d.PhiGiao, d.TongTien, d.DaThu, d.DaHoan, d.TrangThai, d.DaLuuTru, d.NgayTao, d.NgayGuiXuLy,
        d.HetHanGiuLuc, d.NgayCapNhat, d.LyDoHuy, d.RowVersion,
        CAST(CASE WHEN d.KhoaTraCuuBam IS NULL THEN 0 ELSE 1 END AS bit) AS CoKhoaTraCuu,
        CAST(CASE WHEN d.TrangThai = 'nhap' AND d.DaThu = 0 AND d.KhoaTraCuuBam IS NULL
            AND NOT EXISTS (SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN g WHERE g.DonHangId = d.Id)
            AND NOT EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO b WHERE b.DonHangId = d.Id)
            AND NOT EXISTS (SELECT 1 FROM dbo.YEU_CAU_HOAN_HANG y WHERE y.DonHangId = d.Id)
            THEN 1 ELSE 0 END AS bit) AS XoaDuoc,
        CAST(CASE WHEN d.TrangThai = 'da_huy' AND d.NgayGuiXuLy IS NOT NULL
            AND EXISTS (SELECT 1 FROM dbo.LICH_SU_DON_HANG l WHERE l.DonHangId = d.Id AND l.TrangThaiMoi = 'da_huy'
                        AND l.NguoiThucHienId IS NULL) THEN 1 ELSE 0 END AS bit) AS HuyDoHetHan
    FROM dbo.DON_HANG d
    LEFT JOIN dbo.TAI_KHOAN t ON t.Id = d.NguoiTaoId
    WHERE d.Id = @Id;

    SELECT c.Id, c.SanPhamId, c.MaSanPhamChot, c.TenSanPhamChot, c.ThongSoChot, c.DonGiaChot, c.SoLuong, c.ThanhTien,
        s.Ma AS MaHienTai, s.Gia AS GiaHienTai, s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.TrangThai AS TrangThaiSanPham,
        s.QuanLyRiengLe, CAST(CASE WHEN s.TrangThai = 'hien_thi' AND dm.HoatDong = 1 THEN 1 ELSE 0 END AS bit) AS ConBan,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam
    FROM dbo.CHI_TIET_DON_HANG c
    INNER JOIN dbo.SAN_PHAM s ON s.Id = c.SanPhamId
    INNER JOIN dbo.DANH_MUC dm ON dm.Id = s.DanhMucId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id
        ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh
    WHERE c.DonHangId = @Id
    ORDER BY c.Id;

    SELECT l.TrangThaiCu, l.TrangThaiMoi, l.ThoiDiem, l.LyDo, t.HoTen AS NguoiThucHien
    FROM dbo.LICH_SU_DON_HANG l
    LEFT JOIN dbo.TAI_KHOAN t ON t.Id = l.NguoiThucHienId
    WHERE l.DonHangId = @Id
    ORDER BY l.ThoiDiem DESC, l.Id DESC;

    SELECT g.Loai, g.SoTien, g.ThoiDiem, g.LyDo, t.HoTen AS NguoiXacNhan
    FROM dbo.GIAO_DICH_THANH_TOAN g
    INNER JOIN dbo.TAI_KHOAN t ON t.Id = g.NguoiXacNhanId
    WHERE g.DonHangId = @Id
    ORDER BY g.ThoiDiem DESC, g.Id DESC;

    SELECT y.Id, y.TrangThai, y.LyDo, y.NgayTao, tt.HoTen AS NguoiTao, y.NgayDuyet, td.HoTen AS NguoiDuyet, y.GhiChuDuyet,
        y.NgayNhan, tn.HoTen AS NguoiNhan, y.KetQuaKiemTra, y.GhiChuKiemTra
    FROM dbo.YEU_CAU_HOAN_HANG y
    INNER JOIN dbo.TAI_KHOAN tt ON tt.Id = y.NguoiTaoId
    LEFT JOIN dbo.TAI_KHOAN td ON td.Id = y.NguoiDuyetId
    LEFT JOIN dbo.TAI_KHOAN tn ON tn.Id = y.NguoiNhanId
    WHERE y.DonHangId = @Id
    ORDER BY y.Id DESC;
END;
GO

/*
    Tìm sản phẩm đang bán để thêm vào đơn tại cửa hàng: theo mã hoặc tên, tối đa 12 món, món còn hàng trước.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDonHang_TimSanPham
    @TuKhoa nvarchar(60)
AS
BEGIN
    SET NOCOUNT ON;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    DECLARE @Mau nvarchar(200) = N'%' + REPLACE(REPLACE(REPLACE(@TuKhoa, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]') + N'%';

    SELECT TOP (12) s.Id, s.Ma, s.Ten, s.Gia, s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe,
        dbo.fn_SanPham_ThongSoChot(s.Id) AS ThongSo, anh.Id AS AnhId, anh.MaBam AS AnhMaBam
    FROM dbo.SAN_PHAM s
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id
        ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh
    WHERE s.TrangThai = 'hien_thi' AND d.HoatDong = 1
      AND (@TuKhoa IS NULL OR s.Ma LIKE @Mau OR s.Ten LIKE @Mau)
    ORDER BY CASE WHEN s.TonVatLy - s.SoLuongGiu > 0 THEN 0 ELSE 1 END, s.Ten, s.Id;
END;
GO

/*
    Thông tin hiện hành của các sản phẩm đang có trong đơn đang soạn (giá, còn bán, còn kinh doanh).
    @DanhSach: <gio><sp id="12" sl="1"/>...</gio>; sl không dùng ở đây.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriDonHang_DocSanPham
    @DanhSach xml
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id TABLE (Id int PRIMARY KEY);
    INSERT @Id (Id)
    SELECT DISTINCT x.n.value('@id', 'int') FROM @DanhSach.nodes('/gio/sp') AS x(n) WHERE x.n.value('@id', 'int') IS NOT NULL;

    SELECT s.Id, s.Ma, s.Ten, s.Gia, s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe,
        CAST(CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END AS bit) AS ConBan,
        dbo.fn_SanPham_ThongSoChot(s.Id) AS ThongSo, anh.Id AS AnhId, anh.MaBam AS AnhMaBam
    FROM @Id i
    INNER JOIN dbo.SAN_PHAM s ON s.Id = i.Id
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id
        ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh;
END;
GO
