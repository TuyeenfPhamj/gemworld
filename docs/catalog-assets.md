# Ảnh sản phẩm

Ảnh sản phẩm lưu **nội dung** trong bảng `ANH_SAN_PHAM` của SQL Server, không lưu tệp trên web server. Website phục vụ ảnh qua `AnhSanPham.ashx?id=<id>&v=<mã băm>`; URL đổi khi nội dung đổi nên trình duyệt lưu đệm được lâu dài.

## Bộ ảnh hiện tại

| Thuộc tính | Giá trị |
| --- | --- |
| Số lượng | 16 sản phẩm × 4 ảnh = 64 ảnh (quy định 3–8 ảnh mỗi sản phẩm, CHECK `ThuTu BETWEEN 1 AND 8`) |
| Định dạng | JPEG vuông 1200 × 1200 px, chất lượng 85 |
| Bố cục | Nền trắng ngà, sản phẩm nằm chính giữa và chiếm khoảng 68% cạnh khung (`scripts/chuan-hoa-anh.ps1`); ảnh cận cảnh chỉ cắt vuông ở giữa |
| Thứ tự | 1 ảnh chính toàn thân, 2 góc thứ hai, 3 và 4 cận cảnh hoặc góc chụp từ trên |
| Tệp nguồn | `database/anh-san-pham/<mã>-<thứ tự>.jpg`; SQL nạp ảnh `database/027_catalog_images.sql` tạo bởi `scripts/tao-sql-anh-san-pham.ps1` |

## Nguồn ảnh

Quy tắc của cửa hàng: ưu tiên ảnh lấy từ nguồn trên mạng có giấy phép sử dụng; mỗi sản phẩm phải có 3–8 ảnh **của cùng một món**, cùng độ phân giải và tỉ lệ, sắc nét, sản phẩm nằm giữa. Chỉ khi nguồn mạng không đáp ứng được mới tạo ảnh bằng công cụ sinh ảnh.

Ngày 02/12/2026 đã thử tìm qua Openverse (tổng hợp Wikimedia Commons và Flickr) cho các từ khóa nhẫn sapphire, chuỗi ngọc trai, bông tai kim cương, ruby rời:

- Ảnh do nhiều người chụp, nền và ánh sáng khác nhau, phần lớn chỉ khoảng 1024 px.
- Hầu như không có bộ 3 góc trở lên cho cùng một món; ruby rời không có kết quả.
- Một số ảnh là sản phẩm của thương hiệu khác hoặc giấy phép chia sẻ tương tự (CC BY-SA).

Vì không đáp ứng được yêu cầu đồng đều và số lượng góc, toàn bộ 64 ảnh được tạo bằng Codex CLI (tính năng image generation): ảnh 1–2 tạo ngày 01/12/2026 theo mô tả trong `003_catalog_seed.sql`, ảnh 3–4 tạo ngày 02/12/2026 lấy ảnh 1 làm mẫu để giữ đúng cùng một món. Ảnh là ảnh minh họa cho mẫu đang bán; khi có ảnh chụp hàng thật, thay ảnh trong quản trị (F05) hoặc thay tệp nguồn rồi tạo lại `027`.

## Ảnh thương hiệu

| File | Mô tả |
| --- | --- |
| `Images/brand/mark.svg`, `mark-light.svg` | Dấu hiệu GemWorld: mặt bàn giác cắt bát giác, nét sapphire và champagne |
| `Images/brand/sapphire-cut.svg` | Hình viên sapphire giác cắt tròn nhìn từ trên, vẽ bằng SVG cho phần đầu trang chủ |
