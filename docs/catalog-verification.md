# Kiểm chứng catalog (F01)

Ngày kiểm tra: 01/12/2026. Môi trường: Windows 11, SQL Server 2025 Developer (`localhost`, đăng nhập Windows), Visual Studio 2026 MSBuild, IIS Express cổng 8089.

## Build và dữ liệu

| Kiểm tra | Cách làm | Kết quả |
| --- | --- | --- |
| Build Web Site | `MSBuild GemWorld.sln /p:Configuration=Debug` (aspnet_compiler biên dịch toàn bộ trang) | Đạt, 0 lỗi, 0 cảnh báo |
| Nạp 001 → 002 → 003 | `sqlcmd -f 65001` trên database mới | Đạt: 4 danh mục, 7 loại đá, 16 sản phẩm, 32 ảnh |
| Chạy lại 001 → 003 | Chạy lần hai | Đạt: số lượng giữ nguyên, không lỗi |
| Seed không ghi đè | Sửa tồn/giá GW-N004 và ẩn GW-B002, chạy lại 003 | Đạt: giá trị đã sửa giữ nguyên; trả lại dữ liệu sau kiểm tra |
| Ràng buộc SQL | Lượng giữ > tồn, tồn 2 cho món độc bản, giá 0, trùng mã danh mục | Đạt: cả bốn bị CHECK/UNIQUE chặn (chạy trong transaction rồi rollback) |
| Tìm không dấu | `sp_SanPham_DanhSach @TuKhoa = N'nhan'` | Đạt: 4 nhẫn |

Lỗi đã gặp và sửa trong lúc kiểm tra: `sqlcmd` đọc file UTF-8 không BOM theo mã ANSI làm hỏng tiếng Việt, và mặc định tắt `QUOTED_IDENTIFIER` làm lỗi index có điều kiện. Đã thêm BOM, `SET QUOTED_IDENTIFIER ON` trong script và hướng dẫn `-f 65001` trong `database/README.md`.

## Trang khách

| Đường dẫn | Mong đợi | Kết quả |
| --- | --- | --- |
| `/` | Danh mục kèm ảnh, 8 sản phẩm nổi bật | 200, đạt |
| `/SanPham.aspx` | 16 sản phẩm, 12 mỗi trang, phân trang 2 trang | 200, đạt |
| `?danhmuc=nhan` | 4 nhẫn, tiêu đề và mô tả danh mục | 200, đạt |
| `?danhmuc=khong-co` | Danh mục không tồn tại | 404 kèm nút xem tất cả |
| `?danhmuc=NHAN`, `?giatu=abc` | Tham số sai định dạng | 400 kèm thông báo |
| `?q=%` | Ký tự đặc biệt tìm literal, không thành wildcard | 200, “Không có sản phẩm phù hợp” |
| `?trang=99` | Trang vượt quá | 200, về trang cuối |
| Ô giá 20.000.000 – 30.000.000 trong Nhẫn | Chuyển hướng GET giữ danh mục | 2 sản phẩm, chip lọc đúng |
| Ô giá 50.000.000 – 1.000 | Giá từ lớn hơn giá đến | Lỗi cạnh ô, giữ giá trị đã nhập |
| Sắp xếp “Giá cao đến thấp” | Chuyển hướng giữ bộ lọc | Thứ tự giá giảm dần |
| `/ChiTietSanPham.aspx?ma=GW-N001` | Gallery 2 ảnh, giá, tồn, thông số | 200, đổi ảnh khi bấm ảnh nhỏ |
| `?ma=gw-n003` (hết hàng) | Xem được, nút đặt khóa kèm lý do | 200, đạt |
| `?ma=GW-X999`, `?ma='or1` | Không tồn tại / sai định dạng | 404 |
| GW-B002 chuyển `an` | Hàng ẩn không xem/tìm được | 404, không có trong bảng giá |
| Database không tồn tại | Đổi tạm `Initial Catalog` | Bảng giá/chi tiết 503 với thông báo chung; trang chủ vẫn mở và báo chưa tải được danh sách; không lộ lỗi SQL hay chuỗi kết nối |

## Responsive

Xem ở 1366, 768 và 390 px: không tràn ngang (`scrollWidth` bằng chiều rộng khung), lưới 4 cột desktop, 3 cột tablet, 2 cột điện thoại; bộ lọc thu vào nút “Bộ lọc” trên màn hình ≤ 860 px; console không lỗi.

## Chưa kiểm tra trong F01

- Thêm vào giỏ (F03), đánh giá trên trang chi tiết (F08), sửa sản phẩm từ quản trị (F05).
- Trình đọc màn hình thật và thao tác chỉ bằng bàn phím; mới xem cây accessibility trong trình duyệt.

## Ảnh trong database (02/12/2026)

| Kiểm tra | Kết quả |
| --- | --- |
| Nâng cấp database đang chạy: chạy lại 001 → 002 → 003 rồi 027 | Bảng ảnh cũ (chỉ đường dẫn) được tạo lại; 64 ảnh, 16 sản phẩm, mỗi sản phẩm 4 ảnh; tài khoản và dữ liệu khác giữ nguyên |
| Chạy lại 027 | Vẫn 64 ảnh, không nhân bản |
| `AnhSanPham.ashx?id=..&v=..` | 200, `image/jpeg` 1200 × 1200, `Cache-Control: public, immutable, max-age=31536000`, ETag SHA-256; gửi lại `If-None-Match` trả 304; thời gian phản hồi khoảng 3 ms |
| `id=abc`, `id=99999`, ảnh của sản phẩm đang ẩn | 404 |
| Trang chủ, bảng giá, chi tiết | Ảnh tải từ database; ô danh mục và thẻ sản phẩm vuông, ảnh hiển thị trọn, sản phẩm nằm giữa; trang chi tiết có 4 ảnh nhỏ và đổi ảnh lớn đúng |
| Responsive 1366 / 390 px | Không tràn ngang, ảnh đều |
| Hồi quy xác thực F02 | 49/49 ca vẫn đạt |

## Bổ sung dữ liệu (02/12/2026)

| Kiểm tra | Kết quả |
| --- | --- |
| Chạy 001 → 002 → 003 → 027 trên database đang có | 6 danh mục (Nhẫn 10, Nhẫn cưới 8, Dây chuyền 8, Bông tai 10, Lắc tay 16, Đá rời 8), 60 sản phẩm, 237 ảnh; mỗi sản phẩm 3–6 ảnh; không sản phẩm nào thiếu ảnh; dữ liệu cũ, tài khoản và giỏ không bị ảnh hưởng |
| Bảng giá | Tất cả 60 sản phẩm, 5 trang; lọc `nhan-cuoi` 8, `lac-tay` 16 (2 trang), loại đá `tanzanite` 1; tìm “lac tay” (không dấu) 16 |
| Chi tiết | GW-C007 6 ảnh, GW-L010 4 ảnh, GW-R007 3 ảnh, đổi ảnh đúng |
| Menu | Menu đầu trang và footer đọc danh mục từ database (đệm 5 phút), hiện đủ 6 danh mục; lưới danh mục trang chủ 3 cột |
| Hồi quy | Giỏ hàng 31/31, xác thực 49/49 |
