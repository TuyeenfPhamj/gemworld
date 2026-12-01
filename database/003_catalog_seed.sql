/*
    GemWorld 003 - Dữ liệu catalog ban đầu: 4 danh mục, 7 loại đá, 16 sản phẩm, 32 ảnh.
    Nhận diện bằng mã cố định. Chạy lại chỉ thêm phần còn thiếu: không ghi đè giá, tồn, lượng giữ,
    trạng thái hoặc nội dung đã sửa trong quản trị.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

DECLARE @DanhMuc TABLE (Ma varchar(30), Ten nvarchar(60), MoTa nvarchar(300), ThuTu int);
INSERT @DanhMuc VALUES
    ('nhan',       N'Nhẫn',       N'Nhẫn đính đá quý và kim cương trên vàng 14K, 18K và bạc 925.', 1),
    ('day-chuyen', N'Dây chuyền', N'Mặt dây chuyền và chuỗi ngọc trai, đeo hằng ngày hoặc cho dịp đặc biệt.', 2),
    ('bong-tai',   N'Bông tai',   N'Bông tai nụ, halo và giọt nước, bán theo đôi.', 3),
    ('da-roi',     N'Đá rời',     N'Viên đá quý chưa gắn, kèm đầy đủ trọng lượng, kích thước và giác cắt.', 4);

INSERT dbo.DANH_MUC (Ma, Ten, MoTa, ThuTu)
SELECT n.Ma, n.Ten, n.MoTa, n.ThuTu FROM @DanhMuc n
WHERE NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC d WHERE d.Ma = n.Ma);

DECLARE @LoaiDa TABLE (Ma varchar(30), Ten nvarchar(60), ThuTu int);
INSERT @LoaiDa VALUES
    ('sapphire', N'Sapphire', 1), ('kim-cuong', N'Kim cương', 2), ('ruby', N'Ruby', 3),
    ('ngoc-luc-bao', N'Ngọc lục bảo', 4), ('topaz', N'Topaz', 5), ('aquamarine', N'Aquamarine', 6),
    ('ngoc-trai', N'Ngọc trai', 7);

INSERT dbo.LOAI_DA (Ma, Ten, ThuTu)
SELECT n.Ma, n.Ten, n.ThuTu FROM @LoaiDa n
WHERE NOT EXISTS (SELECT 1 FROM dbo.LOAI_DA l WHERE l.Ma = n.Ma);

DECLARE @SanPham TABLE (
    Ma varchar(30), DanhMuc varchar(30), Ten nvarchar(120), LoaiHang varchar(10), KieuDang nvarchar(60),
    ChatLieu nvarchar(60), HamLuong nvarchar(30), KichCo nvarchar(60), LoaiDa varchar(30), Carat decimal(6,2),
    KichThuoc nvarchar(60), HinhDang nvarchar(40), NguonGoc nvarchar(60), XuLy nvarchar(60), Gia decimal(18,0),
    Ton int, RiengLe bit, NoiBat bit, MoTa nvarchar(2000), ThuTuTao int);

INSERT @SanPham VALUES
('GW-N001', 'nhan', N'Nhẫn halo sapphire oval vàng trắng 14K', 'trang_suc', N'Nhẫn halo',
 N'Vàng trắng 14K', N'58,5%', N'Ni 12', 'sapphire', 1.02, N'7,0 × 5,0 mm', N'Oval', NULL, NULL,
 28900000, 2, 0, 1,
 N'Viên sapphire oval xanh lam đậm được ôm bởi một vòng kim cương tấm, đai nhẫn đính đá chạy nửa vòng. Ổ chấu bốn chấu thấp, đeo hằng ngày không vướng găng tay hay áo len. Phù hợp làm nhẫn cầu hôn hoặc nhẫn kỷ niệm.', 1),
('GW-N002', 'nhan', N'Nhẫn solitaire kim cương 0.30ct vàng trắng 18K', 'trang_suc', N'Nhẫn solitaire',
 N'Vàng trắng 18K', N'75%', N'Ni 11', 'kim-cuong', 0.30, N'4,3 mm', N'Tròn', NULL, NULL,
 36500000, 3, 0, 1,
 N'Một viên kim cương giác cắt tròn 57 mặt trên ổ sáu chấu mảnh, để ánh sáng đi vào viên đá từ mọi phía. Đai nhẫn trơn vát cạnh, mặt trong bo tròn cho cảm giác đeo êm.', 2),
('GW-N003', 'nhan', N'Nhẫn ruby oval vàng hồng 14K', 'trang_suc', N'Nhẫn đá chủ',
 N'Vàng hồng 14K', N'58,5%', N'Ni 10', 'ruby', 1.20, N'7,2 × 5,4 mm', N'Oval', NULL, NULL,
 24800000, 0, 1, 0,
 N'Viên ruby oval đỏ thẫm đặt ngang thân nhẫn, hai bên điểm hai viên kim cương tấm. Vàng hồng làm sắc đỏ của ruby ấm hơn. Món độc bản, mỗi mẫu chỉ có một chiếc.', 3),
('GW-N004', 'nhan', N'Nhẫn eternity topaz xanh bạc 925', 'trang_suc', N'Nhẫn eternity',
 N'Bạc 925 mạ rhodium', N'92,5%', N'Ni 12', 'topaz', 1.10, N'2,0 mm mỗi viên', N'Tròn', NULL, NULL,
 2450000, 12, 0, 1,
 N'Một hàng topaz xanh swiss chạy trọn vòng nhẫn, tổng trọng lượng khoảng 1,10 carat. Bạc 925 phủ rhodium giữ độ sáng và hạn chế xỉn màu. Đeo riêng hoặc xếp chồng cùng nhẫn trơn đều đẹp.', 4),
('GW-D001', 'day-chuyen', N'Dây chuyền giọt nước sapphire vàng trắng 14K', 'trang_suc', N'Mặt dây giọt nước',
 N'Vàng trắng 14K', N'58,5%', N'Dây dài 45 cm, có khoen rút 40 cm', 'sapphire', 0.80, N'7,0 × 5,0 mm', N'Giọt nước', NULL, NULL,
 18600000, 4, 0, 1,
 N'Mặt dây hình giọt nước với viên sapphire xanh lam viền kim cương tấm, treo trên dây xích mắt cáp mảnh. Có khoen rút để đổi độ dài giữa 40 và 45 cm, hợp cổ áo tròn lẫn cổ chữ V.', 5),
('GW-D002', 'day-chuyen', N'Chuỗi ngọc trai Akoya 7 ly khóa vàng trắng 18K', 'trang_suc', N'Chuỗi ngọc trai',
 N'Ngọc trai Akoya, khóa vàng trắng 18K', N'75% (khóa)', N'Dài 42 cm', 'ngoc-trai', NULL, N'7,0 – 7,5 mm mỗi hạt', N'Tròn', NULL, NULL,
 14800000, 5, 0, 1,
 N'Chuỗi ngọc trai Akoya trắng ánh hồng, các hạt được chọn đồng đều về kích thước và độ bóng.', 6),
('GW-D003', 'day-chuyen', N'Dây chuyền ngọc lục bảo vàng 18K', 'trang_suc', N'Mặt dây đá chủ',
 N'Vàng 18K', N'75%', N'Dây dài 45 cm', 'ngoc-luc-bao', 1.05, N'7,0 × 5,0 mm', N'Chữ nhật cắt bậc', NULL, NULL,
 32500000, 1, 1, 0,
 N'Viên ngọc lục bảo cắt bậc màu xanh lá tươi, giữ bằng bốn chấu vàng 18K. Giác cắt bậc làm nổi chiều sâu màu của đá. Món độc bản.', 7),
('GW-D004', 'day-chuyen', N'Dây chuyền aquamarine bạc 925', 'trang_suc', N'Mặt dây đá chủ',
 N'Bạc 925 mạ rhodium', N'92,5%', N'Dây dài 42 cm, nối thêm 3 cm', 'aquamarine', 2.10, N'10 × 8 mm', N'Oval', NULL, NULL,
 3200000, 8, 0, 0,
 N'Viên aquamarine xanh nước biển nhạt trong ổ bao viền tối giản. Màu đá nhẹ, dễ phối với trang phục công sở và đồ trắng.', 8),
('GW-B001', 'bong-tai', N'Bông tai nụ kim cương 0.20ct vàng trắng 14K', 'trang_suc', N'Bông tai nụ',
 N'Vàng trắng 14K', N'58,5%', N'Một đôi, chốt bấm', 'kim-cuong', 0.20, N'3,0 mm mỗi viên', N'Tròn', NULL, NULL,
 21900000, 3, 0, 1,
 N'Đôi bông tai nụ cơ bản: mỗi bên một viên kim cương tròn 0,10 carat trên ổ bốn chấu. Chốt bấm chắc, đeo cả ngày không cần tháo.', 9),
('GW-B002', 'bong-tai', N'Bông tai ngọc trai nước ngọt bạc 925', 'trang_suc', N'Bông tai nụ',
 N'Bạc 925', N'92,5%', N'Một đôi', 'ngoc-trai', NULL, N'8,0 – 8,5 mm mỗi hạt', N'Tròn', NULL, NULL,
 1650000, 15, 0, 0,
 N'Hai hạt ngọc trai nước ngọt trắng, tròn đều, gắn trên chốt bạc 925. Món dễ đeo nhất trong hộp trang sức, hợp mọi độ tuổi.', 10),
('GW-B003', 'bong-tai', N'Bông tai halo sapphire vàng trắng 14K', 'trang_suc', N'Bông tai halo',
 N'Vàng trắng 14K', N'58,5%', N'Một đôi, chốt bấm', 'sapphire', 0.80, N'4,5 mm mỗi viên', N'Tròn', NULL, NULL,
 19400000, 2, 0, 1,
 N'Mỗi bên một viên sapphire tròn khoảng 0,40 carat viền kim cương tấm. Đi cùng nhẫn halo sapphire thành bộ.', 11),
('GW-B004', 'bong-tai', N'Bông tai giọt ruby vàng hồng 14K', 'trang_suc', N'Bông tai giọt nước',
 N'Vàng hồng 14K', N'58,5%', N'Một đôi, khóa móc', 'ruby', 1.00, N'6 × 4 mm mỗi viên', N'Giọt nước', NULL, NULL,
 16200000, 0, 0, 0,
 N'Viên ruby hình giọt nước treo dưới một viên kim cương tròn nhỏ, chuyển động nhẹ theo dáng đi.', 12),
('GW-R001', 'da-roi', N'Sapphire xanh oval 1.52ct', 'da_roi', NULL,
 NULL, NULL, NULL, 'sapphire', 1.52, N'7,6 × 5,9 × 3,9 mm', N'Oval', N'Tự nhiên', N'Nung nhiệt',
 46000000, 1, 1, 1,
 N'Viên sapphire xanh lam đậm, màu đều, sáng tốt dưới đèn trắng lẫn đèn vàng. Kích thước phù hợp làm đá chủ cho nhẫn hoặc mặt dây.', 13),
('GW-R002', 'da-roi', N'Ruby cushion 1.05ct', 'da_roi', NULL,
 NULL, NULL, NULL, 'ruby', 1.05, N'6,1 × 5,8 × 3,6 mm', N'Cushion', N'Tự nhiên', N'Nung nhiệt',
 32000000, 1, 1, 0,
 N'Viên ruby giác cushion đỏ đậm, góc bo mềm. Dáng gần vuông nên gắn ổ bốn chấu hoặc halo đều cân đối.', 14),
('GW-R003', 'da-roi', N'Ngọc lục bảo cắt bậc 0.92ct', 'da_roi', NULL,
 NULL, NULL, NULL, 'ngoc-luc-bao', 0.92, N'7,1 × 5,2 × 3,4 mm', N'Chữ nhật cắt bậc', N'Tự nhiên', N'Tẩm dầu',
 27500000, 1, 1, 0,
 N'Viên ngọc lục bảo xanh lá tươi, cắt bậc chữ nhật truyền thống của dòng đá này. Có tạp chất tự nhiên đặc trưng của ngọc lục bảo khi soi kính lúp.', 15),
('GW-R004', 'da-roi', N'Kim cương tròn 0.50ct', 'da_roi', NULL,
 NULL, NULL, NULL, 'kim-cuong', 0.50, N'5,1 × 5,1 × 3,1 mm', N'Tròn', N'Tự nhiên', N'Không xử lý',
 58000000, 1, 1, 0,
 N'Viên kim cương giác cắt tròn 57 mặt, lửa và độ chiếu sáng tốt. Kích thước phổ biến cho nhẫn cầu hôn solitaire.', 16);

INSERT dbo.SAN_PHAM (Ma, DanhMucId, Ten, MoTa, LoaiHang, KieuDang, ChatLieu, HamLuong, KichCo, LoaiDaId, Carat,
    KichThuoc, HinhDang, NguonGoc, XuLy, Gia, TonVatLy, SoLuongGiu, QuanLyRiengLe, TrangThai, NoiBat, NgayTao, NgayCapNhat)
SELECT n.Ma, d.Id, n.Ten, n.MoTa, n.LoaiHang, n.KieuDang, n.ChatLieu, n.HamLuong, n.KichCo, l.Id, n.Carat,
    n.KichThuoc, n.HinhDang, n.NguonGoc, n.XuLy, n.Gia, n.Ton, 0, n.RiengLe, 'hien_thi', n.NoiBat,
    DATEADD(MINUTE, n.ThuTuTao, '2026-11-20T02:00:00'), DATEADD(MINUTE, n.ThuTuTao, '2026-11-20T02:00:00')
FROM @SanPham n
INNER JOIN dbo.DANH_MUC d ON d.Ma = n.DanhMuc
LEFT JOIN dbo.LOAI_DA l ON l.Ma = n.LoaiDa
WHERE NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM s WHERE s.Ma = n.Ma);

-- Mỗi sản phẩm hai ảnh: ảnh 1 là ảnh chính (chụp toàn thân), ảnh 2 là góc thứ hai.
INSERT dbo.ANH_SAN_PHAM (SanPhamId, DuongDan, MoTaAnh, ThuTu, LaAnhChinh)
SELECT s.Id, N'~/Images/products/' + LOWER(s.Ma) + N'-' + CAST(v.ThuTu AS nvarchar(2)) + N'.jpg',
    s.Ten + CASE v.ThuTu WHEN 1 THEN N'' ELSE N', góc chụp thứ hai' END, v.ThuTu,
    CASE v.ThuTu WHEN 1 THEN 1 ELSE 0 END
FROM dbo.SAN_PHAM s
INNER JOIN @SanPham n ON n.Ma = s.Ma
CROSS JOIN (VALUES (1), (2)) v(ThuTu)
WHERE NOT EXISTS (SELECT 1 FROM dbo.ANH_SAN_PHAM a WHERE a.SanPhamId = s.Id AND a.ThuTu = v.ThuTu);

COMMIT;
GO

SELECT
    (SELECT COUNT(*) FROM dbo.DANH_MUC) AS DanhMuc,
    (SELECT COUNT(*) FROM dbo.LOAI_DA) AS LoaiDa,
    (SELECT COUNT(*) FROM dbo.SAN_PHAM) AS SanPham,
    (SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM) AS AnhSanPham;
GO
