/*
    GemWorld 009 - Tra cứu đơn cho khách ẩn danh (F04). Chạy sau 008.
    Khách chỉ có khóa tra cứu (32 byte ngẫu nhiên trong liên kết); database lưu và so SHA-256 của khóa.
    Biết mã đơn hay số điện thoại không đủ để xem đơn. Không trả người thao tác, ghi chú nội bộ hay lý do hủy thủ công.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    Kết quả 1: thông tin đơn (rỗng nếu khóa không đúng).
    Kết quả 2: dòng hàng (bản chụp lúc đặt) kèm ảnh hiện tại nếu sản phẩm còn hiển thị.
    Kết quả 3: các mốc trạng thái (không gồm lần sửa đơn).
*/
CREATE OR ALTER PROCEDURE dbo.sp_DonHang_TraCuu
    @KhoaTraCuuBam binary(32)
AS
BEGIN
    SET NOCOUNT ON;

    -- Đơn quá hạn mà tác vụ dọn chưa chạy vẫn hiển thị đúng trạng thái đã hủy.
    EXEC dbo.sp_DonHang_HetHanGiu;

    DECLARE @Id int = (SELECT Id FROM dbo.DON_HANG WHERE KhoaTraCuuBam = @KhoaTraCuuBam AND DaLuuTru = 0);

    SELECT d.Ma, d.NgayTao, d.TrangThai, d.HetHanGiuLuc, d.TenNguoiNhan, d.DienThoai, d.DiaChi, d.GhiChu,
        d.TienHang, d.PhiGiao, d.TongTien, d.DaThu - d.DaHoan AS DaThanhToan,
        CAST(CASE WHEN d.TrangThai = 'da_huy' AND d.NgayGuiXuLy IS NOT NULL
            AND EXISTS (SELECT 1 FROM dbo.LICH_SU_DON_HANG l WHERE l.DonHangId = d.Id AND l.TrangThaiMoi = 'da_huy'
                        AND l.NguoiThucHienId IS NULL) THEN 1 ELSE 0 END AS bit) AS HuyDoHetHan,
        (SELECT TOP (1) y.TrangThai FROM dbo.YEU_CAU_HOAN_HANG y WHERE y.DonHangId = d.Id ORDER BY y.Id DESC) AS TrangThaiHoan
    FROM dbo.DON_HANG d
    WHERE d.Id = @Id;

    SELECT c.MaSanPhamChot AS Ma, c.TenSanPhamChot AS Ten, c.ThongSoChot AS ThongSo, c.DonGiaChot AS DonGia,
        c.SoLuong, c.ThanhTien,
        CASE WHEN s.TrangThai = 'hien_thi' THEN s.Ma END AS MaConBan,
        anh.Id AS AnhId, anh.MaBam AS AnhMaBam
    FROM dbo.CHI_TIET_DON_HANG c
    INNER JOIN dbo.SAN_PHAM s ON s.Id = c.SanPhamId
    OUTER APPLY (
        SELECT TOP (1) a.Id, a.MaBam FROM dbo.ANH_SAN_PHAM a
        WHERE a.SanPhamId = s.Id AND s.TrangThai = 'hien_thi'
        ORDER BY a.LaAnhChinh DESC, a.ThuTu, a.Id
    ) anh
    WHERE c.DonHangId = @Id
    ORDER BY c.Id;

    SELECT l.TrangThaiMoi AS TrangThai, l.ThoiDiem
    FROM dbo.LICH_SU_DON_HANG l
    WHERE l.DonHangId = @Id AND (l.TrangThaiCu IS NULL OR l.TrangThaiCu <> l.TrangThaiMoi)
    ORDER BY l.ThoiDiem, l.Id;
END;
GO
