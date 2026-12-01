/*
    GemWorld 002 - Procedure đọc catalog cho trang khách.
    Chỉ đọc; không thay đổi tồn kho. CREATE OR ALTER nên chạy lại an toàn.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

-- Danh mục đang hoạt động, số sản phẩm đang bán và ảnh đại diện (ảnh chính của món nổi bật nhất).
CREATE OR ALTER PROCEDURE dbo.sp_DanhMuc_DanhSachCongKhai
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.Id, d.Ma, d.Ten, d.MoTa,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.DanhMucId = d.Id AND s.TrangThai = 'hien_thi') AS SoSanPham,
        anh.Id AS AnhDaiDienId, anh.MaBam AS AnhDaiDienMaBam
    FROM dbo.DANH_MUC d
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam
        FROM dbo.SAN_PHAM s
        INNER JOIN dbo.ANH_SAN_PHAM a ON a.SanPhamId = s.Id AND a.LaAnhChinh = 1
        WHERE s.DanhMucId = d.Id AND s.TrangThai = 'hien_thi'
        ORDER BY s.NoiBat DESC, s.Id
    ) anh
    WHERE d.HoatDong = 1
    ORDER BY d.ThuTu, d.Id;
END;
GO

-- Loại đá đang hoạt động kèm số sản phẩm đang bán (trong danh mục đang lọc nếu có).
CREATE OR ALTER PROCEDURE dbo.sp_LoaiDa_DanhSachCongKhai
    @DanhMucMa varchar(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT l.Id, l.Ma, l.Ten,
        (SELECT COUNT(*)
         FROM dbo.SAN_PHAM s
         INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
         WHERE s.LoaiDaId = l.Id AND s.TrangThai = 'hien_thi' AND d.HoatDong = 1
             AND (@DanhMucMa IS NULL OR d.Ma = @DanhMucMa)) AS SoSanPham
    FROM dbo.LOAI_DA l
    WHERE l.HoatDong = 1
    ORDER BY l.ThuTu, l.Id;
END;
GO

/*
    Bảng giá: tìm theo tên hoặc mã (không phân biệt dấu, tìm chuỗi literal), lọc danh mục/loại đá/khoảng giá/còn hàng,
    sắp xếp theo danh sách cho phép và phân trang.
    Kết quả 1: Tong, Trang, SoTrang. Kết quả 2: các dòng của trang.
*/
CREATE OR ALTER PROCEDURE dbo.sp_SanPham_DanhSach
    @TuKhoa nvarchar(100) = N'',
    @DanhMucMa varchar(30) = NULL,
    @LoaiDaMa varchar(30) = NULL,
    @GiaTu decimal(18,0) = NULL,
    @GiaDen decimal(18,0) = NULL,
    @ConHang bit = 0,
    @NoiBat bit = NULL,
    @SapXep varchar(10) = 'noi_bat',
    @Trang int = 1,
    @KichThuocTrang int = 12
AS
BEGIN
    SET NOCOUNT ON;
    IF @Trang < 1 OR @KichThuocTrang NOT BETWEEN 1 AND 48
        THROW 50001, 'Invalid pagination.', 1;
    IF @SapXep NOT IN ('noi_bat', 'moi', 'gia_tang', 'gia_giam')
        OR (@GiaTu IS NOT NULL AND @GiaTu < 0) OR (@GiaDen IS NOT NULL AND @GiaDen < 0)
        OR (@GiaTu IS NOT NULL AND @GiaDen IS NOT NULL AND @GiaTu > @GiaDen)
        THROW 50002, 'Invalid catalog filter.', 1;

    SET @TuKhoa = LTRIM(RTRIM(ISNULL(@TuKhoa, N'')));
    -- Bỏ dấu bằng collation AI và quy đ/Đ về d để "nhan" khớp "Nhẫn", "dây" khớp "đây".
    DECLARE @TuKhoaChuan nvarchar(100) = REPLACE(REPLACE(@TuKhoa COLLATE Latin1_General_100_CI_AI, N'đ', N'd'), N'Đ', N'd');

    SELECT s.Id, s.Ma, s.Ten, s.LoaiHang, s.ChatLieu, s.Carat, s.HinhDang, s.Gia,
        s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe, s.NoiBat, s.NgayTao,
        d.Ma AS DanhMucMa, d.Ten AS TenDanhMuc, l.Ten AS TenLoaiDa,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam, anh.MoTaAnh
    INTO #KetQua
    FROM dbo.SAN_PHAM s
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    LEFT JOIN dbo.LOAI_DA l ON l.Id = s.LoaiDaId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam, a.MoTaAnh FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh
    WHERE s.TrangThai = 'hien_thi' AND d.HoatDong = 1
        AND (@DanhMucMa IS NULL OR d.Ma = @DanhMucMa)
        AND (@LoaiDaMa IS NULL OR l.Ma = @LoaiDaMa)
        AND (@GiaTu IS NULL OR s.Gia >= @GiaTu)
        AND (@GiaDen IS NULL OR s.Gia <= @GiaDen)
        AND (@ConHang = 0 OR s.TonVatLy - s.SoLuongGiu > 0)
        AND (@NoiBat IS NULL OR s.NoiBat = @NoiBat)
        -- CHARINDEX tìm chuỗi literal: %, _ và [ không thành ký tự đại diện.
        AND (@TuKhoa = N''
            OR CHARINDEX(@TuKhoaChuan, REPLACE(REPLACE(s.Ten COLLATE Latin1_General_100_CI_AI, N'đ', N'd'), N'Đ', N'd')) > 0
            OR CHARINDEX(@TuKhoa COLLATE Latin1_General_100_CI_AI, s.Ma COLLATE Latin1_General_100_CI_AI) > 0);

    DECLARE @Tong int = (SELECT COUNT(*) FROM #KetQua);
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE ((@Tong - 1) / @KichThuocTrang) + 1 END;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;

    SELECT @Tong AS Tong, @Trang AS Trang, @SoTrang AS SoTrang;

    SELECT * FROM #KetQua
    ORDER BY
        CASE WHEN @SapXep = 'noi_bat' THEN CASE WHEN CoTheBan > 0 THEN 0 ELSE 1 END END,
        CASE WHEN @SapXep = 'noi_bat' THEN NoiBat END DESC,
        CASE WHEN @SapXep = 'gia_tang' THEN Gia END ASC,
        CASE WHEN @SapXep = 'gia_giam' THEN Gia END DESC,
        CASE WHEN @SapXep IN ('moi', 'noi_bat') THEN NgayTao END DESC,
        Id DESC
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;
END;
GO

/*
    Chi tiết sản phẩm theo mã công khai. Chỉ trả hàng đang hiển thị (hàng nháp/ẩn/lưu trữ coi như không tồn tại).
    Kết quả 1: sản phẩm (0 hoặc 1 dòng). Kết quả 2: ảnh. Kết quả 3: tối đa 4 sản phẩm cùng danh mục.
*/
CREATE OR ALTER PROCEDURE dbo.sp_SanPham_ChiTiet
    @Ma varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id int, @DanhMucId int;
    SELECT @Id = s.Id, @DanhMucId = s.DanhMucId
    FROM dbo.SAN_PHAM s
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    WHERE s.Ma = @Ma AND s.TrangThai = 'hien_thi' AND d.HoatDong = 1;

    SELECT s.Id, s.Ma, s.Ten, s.MoTa, s.LoaiHang, s.KieuDang, s.ChatLieu, s.HamLuong, s.KichCo,
        s.Carat, s.KichThuoc, s.HinhDang, s.NguonGoc, s.XuLy, s.ChungThu, s.Gia,
        s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe,
        d.Ma AS DanhMucMa, d.Ten AS TenDanhMuc, l.Ma AS LoaiDaMa, l.Ten AS TenLoaiDa
    FROM dbo.SAN_PHAM s
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    LEFT JOIN dbo.LOAI_DA l ON l.Id = s.LoaiDaId
    WHERE s.Id = @Id;

    SELECT a.Id, a.MaBam, a.Rong, a.Cao, a.MoTaAnh, a.ThuTu, a.LaAnhChinh
    FROM dbo.ANH_SAN_PHAM a
    WHERE a.SanPhamId = @Id
    ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id;

    SELECT TOP (4) s.Id, s.Ma, s.Ten, s.LoaiHang, s.ChatLieu, s.Carat, s.HinhDang, s.Gia,
        s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe, s.NoiBat,
        d.Ma AS DanhMucMa, d.Ten AS TenDanhMuc, l.Ten AS TenLoaiDa,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam, anh.MoTaAnh
    FROM dbo.SAN_PHAM s
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    LEFT JOIN dbo.LOAI_DA l ON l.Id = s.LoaiDaId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam, a.MoTaAnh FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh
    WHERE @Id IS NOT NULL AND s.DanhMucId = @DanhMucId AND s.Id <> @Id AND s.TrangThai = 'hien_thi'
    ORDER BY CASE WHEN s.TonVatLy - s.SoLuongGiu > 0 THEN 0 ELSE 1 END, s.NoiBat DESC, s.Id;
END;
GO

-- Nội dung một ảnh cho trang khách: chỉ ảnh của sản phẩm đang hiển thị trong danh mục đang hoạt động.
CREATE OR ALTER PROCEDURE dbo.sp_AnhSanPham_DocCongKhai
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.NoiDung, a.KieuNoiDung, a.MaBam
    FROM dbo.ANH_SAN_PHAM a
    INNER JOIN dbo.SAN_PHAM s ON s.Id = a.SanPhamId
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    WHERE a.Id = @Id AND s.TrangThai = 'hien_thi' AND d.HoatDong = 1;
END;
GO
