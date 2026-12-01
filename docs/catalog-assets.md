# Ảnh sản phẩm

Ảnh trong `src/GemWorld.Web/Images/products/` là ảnh chụp mẫu do cửa hàng tạo cho website, không lấy từ thương hiệu hoặc website khác.

| Thuộc tính | Giá trị |
| --- | --- |
| Nguồn | Tạo bằng công cụ sinh ảnh (Codex CLI, tính năng image generation) ngày 01/12/2026 theo mô tả từng sản phẩm trong `database/003_catalog_seed.sql` |
| Số lượng | 16 sản phẩm × 2 ảnh = 32 ảnh |
| Đặt tên | `<mã sản phẩm viết thường>-1.jpg` (ảnh chính, toàn thân), `-2.jpg` (góc thứ hai hoặc cận cảnh) |
| Định dạng | JPEG 1000 × 1000 px, chất lượng 84, khoảng 40–110 KB mỗi ảnh |
| Phong cách | Ảnh studio nền trắng ngà `#F6F4EF`, ánh sáng tản, sản phẩm ở giữa chiếm 60–70% khung; không chữ, logo hay đạo cụ |

## Lưu ý khi dùng

- Ảnh là ảnh minh họa cho mẫu đang bán. Khi có ảnh chụp hàng thật, thay file cùng tên hoặc tải ảnh mới trong khu quản trị (F05) rồi cập nhật bảng `ANH_SAN_PHAM`.
- Màu đá và kim loại trong ảnh khớp với thông số đã nhập (ví dụ sapphire xanh lam, vàng hồng 14K). Khi sửa thông số trong quản trị, kiểm tra lại ảnh để không mô tả sai món hàng.
- Ảnh tải lên lúc vận hành lưu trong `App_Data/Uploads` (không commit), ảnh mẫu này được commit cùng source.

## Ảnh thương hiệu

| File | Mô tả |
| --- | --- |
| `Images/brand/mark.svg`, `mark-light.svg` | Dấu hiệu GemWorld: mặt bàn giác cắt bát giác, nét sapphire và champagne |
| `Images/brand/sapphire-cut.svg` | Hình viên sapphire giác cắt tròn nhìn từ trên, vẽ bằng SVG cho phần đầu trang chủ |
