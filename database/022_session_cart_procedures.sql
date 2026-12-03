/*
    GemWorld 022 - Đọc giỏ hàng: nhận danh sách sản phẩm trong giỏ (XML), trả giá, tồn được phép bán và
    trạng thái hiện tại. Chỉ đọc; thêm vào giỏ không giữ hay trừ tồn. Giỏ không có bảng riêng (nằm trong Session).
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    @DanhSach: <gio><sp id="12"/><sp id="5"/></gio>
    Trả mọi mã có trong danh sách và còn tồn tại; ConBan = 0 nếu sản phẩm bị ẩn/lưu trữ/nháp hoặc danh mục ngừng.
*/
CREATE OR ALTER PROCEDURE dbo.sp_GioHang_Doc
    @DanhSach xml
AS
BEGIN
    SET NOCOUNT ON;

    SELECT s.Id, s.Ma, s.Ten, s.LoaiHang, s.ChatLieu, s.Carat, s.HinhDang, s.Gia,
        s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe,
        CAST(CASE WHEN s.TrangThai = 'hien_thi' AND d.HoatDong = 1 THEN 1 ELSE 0 END AS bit) AS ConBan,
        d.Ten AS TenDanhMuc, l.Ten AS TenLoaiDa,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam, anh.MoTaAnh
    FROM (
        SELECT DISTINCT x.sp.value('@id', 'int') AS Id
        FROM @DanhSach.nodes('/gio/sp') AS x(sp)
    ) g
    INNER JOIN dbo.SAN_PHAM s ON s.Id = g.Id
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    LEFT JOIN dbo.LOAI_DA l ON l.Id = s.LoaiDaId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam, a.MoTaAnh FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh;
END;
GO

-- Thông tin tối thiểu khi thêm vào giỏ từ trang chi tiết (theo mã công khai).
CREATE OR ALTER PROCEDURE dbo.sp_GioHang_SanPhamTheoMa
    @Ma varchar(30)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.Id, s.Ma, s.Gia, s.TonVatLy - s.SoLuongGiu AS CoTheBan, s.QuanLyRiengLe
    FROM dbo.SAN_PHAM s
    INNER JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    WHERE s.Ma = @Ma AND s.TrangThai = 'hien_thi' AND d.HoatDong = 1;
END;
GO
