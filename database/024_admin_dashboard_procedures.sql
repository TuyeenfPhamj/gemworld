/*
    GemWorld 024 - Số liệu bảng điều khiển quản trị (F05; F08 thêm số đánh giá chờ duyệt). Chạy sau 007, 023, 011, 019.
    Chỉ đọc số liệu có thật trong SQL (catalog, đơn, giao dịch tiền, đánh giá).
    "Hôm nay" tính theo giờ Việt Nam (UTC+7).
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

/*
    Tables[0]: một dòng chỉ số.
    Tables[1]: 8 đơn mới nhất.
    Tables[2]: tối đa 8 sản phẩm đang bán sắp hết hoặc hết hàng (ít hàng nhất trước).
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTri_TongQuan
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Bay datetime2(0) = SYSUTCDATETIME();
    DECLARE @DauNgay datetime2(0) = DATEADD(HOUR, -7, CAST(CAST(DATEADD(HOUR, 7, @Bay) AS date) AS datetime2(0)));

    SELECT
        (SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE TrangThai = 'hien_thi') AS SanPhamDangBan,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE TrangThai IN ('nhap', 'an')) AS SanPhamChuaBan,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE TrangThai = 'hien_thi' AND TonVatLy - SoLuongGiu BETWEEN 1 AND 3) AS SapHet,
        (SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE TrangThai = 'hien_thi' AND TonVatLy - SoLuongGiu <= 0) AS HetHang,
        (SELECT COUNT(*) FROM dbo.DANH_MUC WHERE HoatDong = 1) AS DanhMucHoatDong,
        (SELECT COUNT(*) FROM dbo.DON_HANG WHERE TrangThai = 'cho_xac_nhan' AND DaLuuTru = 0) AS DonChoXacNhan,
        (SELECT COUNT(*) FROM dbo.DON_HANG WHERE TrangThai = 'cho_xac_nhan' AND DaLuuTru = 0
            AND HetHanGiuLuc > @Bay AND HetHanGiuLuc <= DATEADD(HOUR, 2, @Bay)) AS DonSapHetHan,
        (SELECT COUNT(*) FROM dbo.DON_HANG WHERE TrangThai = 'da_xac_nhan' AND DaLuuTru = 0) AS DonDaXacNhan,
        (SELECT COUNT(*) FROM dbo.DON_HANG WHERE TrangThai = 'dang_giao' AND DaLuuTru = 0) AS DonDangGiao,
        (SELECT COUNT(*) FROM dbo.DON_HANG WHERE NgayTao >= @DauNgay AND TrangThai <> 'nhap') AS DonHomNay,
        (SELECT ISNULL(SUM(TongTien), 0) FROM dbo.DON_HANG WHERE NgayTao >= @DauNgay AND TrangThai NOT IN ('nhap', 'da_huy')) AS GiaTriDonHomNay,
        (SELECT ISNULL(SUM(CASE Loai WHEN 'thu' THEN SoTien ELSE -SoTien END), 0) FROM dbo.GIAO_DICH_THANH_TOAN
            WHERE ThoiDiem >= DATEADD(DAY, -30, @Bay)) AS ThuRong30Ngay,
        (SELECT COUNT(*) FROM dbo.DANH_GIA WHERE TrangThai = 'cho_duyet') AS DanhGiaChoDuyet;

    SELECT TOP (8) d.Id, d.Ma, d.NgayTao, d.TenNguoiNhan, d.TongTien, d.TrangThai, d.HetHanGiuLuc
    FROM dbo.DON_HANG d
    WHERE d.TrangThai <> 'nhap' AND d.DaLuuTru = 0
    ORDER BY d.NgayTao DESC, d.Id DESC;

    SELECT TOP (8) s.Id, s.Ma, s.Ten, s.TonVatLy, s.SoLuongGiu, s.TonVatLy - s.SoLuongGiu AS CoTheBan
    FROM dbo.SAN_PHAM s
    WHERE s.TrangThai = 'hien_thi' AND s.TonVatLy - s.SoLuongGiu <= 3
    ORDER BY s.TonVatLy - s.SoLuongGiu, s.Ma;
END;
GO
