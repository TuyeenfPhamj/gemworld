/*
    Kiểm tra tính nhất quán của dữ liệu GemWorld (chỉ đọc). Chạy trên database cần kiểm tra:
        sqlcmd -S localhost -E -C -f 65001 -d GemWorld -i tests\sql\kiem-tra-nhat-quan.sql
    Mỗi dòng là một quy tắc; cột SoLoi = 0 nghĩa là đạt. Dùng cho bộ demo (F10) và sau khi chuyển máy (BS07).
*/
SET NOCOUNT ON;

DECLARE @KQ TABLE (STT int IDENTITY, QuyTac nvarchar(200), SoLoi int);

-- Tồn vật lý và lượng giữ trên SAN_PHAM bằng tổng sổ kho.
INSERT @KQ SELECT N'Tồn vật lý = tổng sổ kho', COUNT(*) FROM dbo.SAN_PHAM s
WHERE s.TonVatLy <> ISNULL((SELECT SUM(ChenhLechTon) FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id), 0);
INSERT @KQ SELECT N'Lượng giữ = tổng sổ kho', COUNT(*) FROM dbo.SAN_PHAM s
WHERE s.SoLuongGiu <> ISNULL((SELECT SUM(ChenhLechGiu) FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id), 0);
INSERT @KQ SELECT N'Mỗi sản phẩm có đúng một bút toán đầu kỳ', COUNT(*) FROM dbo.SAN_PHAM s
WHERE (SELECT COUNT(*) FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id AND b.Loai = 'dau_ky') <> 1;

-- Lượng giữ = tổng số lượng của các đơn đang giữ (chờ xác nhận, đã xác nhận).
INSERT @KQ SELECT N'Lượng giữ = số lượng đơn chờ/đã xác nhận', COUNT(*) FROM dbo.SAN_PHAM s
WHERE s.SoLuongGiu <> ISNULL((SELECT SUM(c.SoLuong) FROM dbo.CHI_TIET_DON_HANG c JOIN dbo.DON_HANG d ON d.Id = c.DonHangId
                              WHERE c.SanPhamId = s.Id AND d.TrangThai IN ('cho_xac_nhan', 'da_xac_nhan')), 0);

-- Từng đơn: tiền hàng, thu/hoàn, sổ kho đúng trạng thái.
INSERT @KQ SELECT N'Tiền hàng = tổng thành tiền các dòng', COUNT(*) FROM dbo.DON_HANG d
WHERE d.TienHang <> ISNULL((SELECT SUM(ThanhTien) FROM dbo.CHI_TIET_DON_HANG c WHERE c.DonHangId = d.Id), 0);
INSERT @KQ SELECT N'Đã thu = tổng giao dịch thu', COUNT(*) FROM dbo.DON_HANG d
WHERE d.DaThu <> ISNULL((SELECT SUM(SoTien) FROM dbo.GIAO_DICH_THANH_TOAN g WHERE g.DonHangId = d.Id AND g.Loai = 'thu'), 0);
INSERT @KQ SELECT N'Đã hoàn = tổng giao dịch hoàn', COUNT(*) FROM dbo.DON_HANG d
WHERE d.DaHoan <> ISNULL((SELECT SUM(SoTien) FROM dbo.GIAO_DICH_THANH_TOAN g WHERE g.DonHangId = d.Id AND g.Loai = 'hoan'), 0);
INSERT @KQ SELECT N'Đơn đã gửi xử lý có ít nhất một dòng', COUNT(*) FROM dbo.DON_HANG d
WHERE d.TrangThai <> 'nhap' AND NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_DON_HANG c WHERE c.DonHangId = d.Id);
INSERT @KQ SELECT N'Nháp không có dòng sổ kho, hạn giữ', COUNT(*) FROM dbo.DON_HANG d
WHERE d.TrangThai = 'nhap' AND (d.HetHanGiuLuc IS NOT NULL OR EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO b WHERE b.DonHangId = d.Id));
INSERT @KQ SELECT N'Hạn giữ = gửi xử lý + 24 giờ', COUNT(*) FROM dbo.DON_HANG d
WHERE d.NgayGuiXuLy IS NOT NULL AND (d.HetHanGiuLuc IS NULL OR d.HetHanGiuLuc <> DATEADD(HOUR, 24, d.NgayGuiXuLy));
-- Theo dòng đơn: giữ còn lại (giu + tra_giu + phần giữ giảm khi xuất) và số đã xuất khớp trạng thái.
INSERT @KQ SELECT N'Sổ kho từng dòng đơn khớp trạng thái', COUNT(*)
FROM dbo.CHI_TIET_DON_HANG c JOIN dbo.DON_HANG d ON d.Id = c.DonHangId
CROSS APPLY (SELECT ISNULL(SUM(b.ChenhLechGiu), 0) AS Giu, -ISNULL(SUM(CASE WHEN b.Loai = 'xuat' THEN b.ChenhLechTon ELSE 0 END), 0) AS Xuat
             FROM dbo.BIEN_DONG_TON_KHO b WHERE b.DonHangId = d.Id AND b.SanPhamId = c.SanPhamId) k
WHERE k.Giu <> CASE WHEN d.TrangThai IN ('cho_xac_nhan', 'da_xac_nhan') THEN c.SoLuong ELSE 0 END
   OR k.Xuat <> CASE WHEN d.TrangThai IN ('dang_giao', 'hoan_thanh') THEN c.SoLuong
                     WHEN d.TrangThai = 'da_huy' AND EXISTS (SELECT 1 FROM dbo.LICH_SU_DON_HANG l WHERE l.DonHangId = d.Id AND l.TrangThaiMoi = 'dang_giao') THEN c.SoLuong
                     ELSE 0 END;
INSERT @KQ SELECT N'Lịch sử đơn kết thúc ở trạng thái hiện tại', COUNT(*) FROM dbo.DON_HANG d
WHERE d.TrangThai <> (SELECT TOP 1 l.TrangThaiMoi FROM dbo.LICH_SU_DON_HANG l WHERE l.DonHangId = d.Id ORDER BY l.ThoiDiem DESC, l.Id DESC);

-- Ảnh và đánh giá.
INSERT @KQ SELECT N'Mã băm ảnh khớp nội dung (SHA-256)', COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE MaBam <> LOWER(CONVERT(char(64), HASHBYTES('SHA2_256', NoiDung), 2));
INSERT @KQ SELECT N'Sản phẩm đang bán có 3–8 ảnh', COUNT(*) FROM dbo.SAN_PHAM s
WHERE s.TrangThai = 'hien_thi' AND (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM a WHERE a.SanPhamId = s.Id) NOT BETWEEN 3 AND 8;
INSERT @KQ SELECT N'Sản phẩm đang bán có đánh giá đã duyệt', COUNT(*) FROM dbo.SAN_PHAM s
WHERE s.TrangThai = 'hien_thi' AND NOT EXISTS (SELECT 1 FROM dbo.DANH_GIA g WHERE g.SanPhamId = s.Id AND g.TrangThai = 'da_duyet');
INSERT @KQ SELECT N'Đánh giá gắn đơn: đúng sản phẩm, đơn đã giao', COUNT(*) FROM dbo.DANH_GIA g
JOIN dbo.CHI_TIET_DON_HANG c ON c.Id = g.ChiTietDonHangId JOIN dbo.DON_HANG d ON d.Id = c.DonHangId
WHERE c.SanPhamId <> g.SanPhamId OR d.TrangThai NOT IN ('dang_giao', 'hoan_thanh');

-- Tài khoản và quyền.
INSERT @KQ SELECT N'Còn ít nhất một quản trị viên hoạt động', CASE WHEN EXISTS (SELECT 1 FROM dbo.TAI_KHOAN
    WHERE VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0) THEN 0 ELSE 1 END;
INSERT @KQ SELECT N'Mật khẩu chỉ lưu dạng băm BCrypt', COUNT(*) FROM dbo.TAI_KHOAN WHERE MatKhauBam NOT LIKE '$2_$1_$%' OR LEN(MatKhauBam) < 59;

SELECT STT, QuyTac, SoLoi, CASE WHEN SoLoi = 0 THEN N'Đạt' ELSE N'LỖI' END AS KetQua FROM @KQ ORDER BY STT;

-- Số liệu tổng (đối chiếu bộ demo và nguồn–đích).
SELECT
    (SELECT COUNT(*) FROM dbo.DANH_MUC) AS DanhMuc,
    (SELECT COUNT(*) FROM dbo.SAN_PHAM) AS SanPham,
    (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM) AS Anh,
    (SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' AND DaLuuTru = 0) AS QuanTriVien,
    (SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE VaiTro = 'staff' AND DaLuuTru = 0) AS NhanVien,
    (SELECT COUNT(*) FROM dbo.DON_HANG) AS DonHang,
    (SELECT COUNT(*) FROM dbo.DANH_GIA) AS DanhGia,
    (SELECT COUNT(*) FROM dbo.DANH_GIA WHERE TrangThai = 'da_duyet') AS DanhGiaDaDuyet;
SELECT TrangThai, COUNT(*) AS SoDon FROM dbo.DON_HANG GROUP BY TrangThai ORDER BY MIN(CASE TrangThai
    WHEN 'nhap' THEN 1 WHEN 'cho_xac_nhan' THEN 2 WHEN 'da_xac_nhan' THEN 3 WHEN 'dang_giao' THEN 4 WHEN 'hoan_thanh' THEN 5 ELSE 6 END);
