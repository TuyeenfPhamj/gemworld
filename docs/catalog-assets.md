# Ảnh sản phẩm

Ảnh sản phẩm lưu **nội dung** trong bảng `ANH_SAN_PHAM` của SQL Server, không lưu tệp trên web server. Website phục vụ ảnh qua `AnhSanPham.ashx?id=<id>&v=<mã băm>`; URL đổi khi nội dung đổi nên trình duyệt lưu đệm được lâu dài.

## Bộ ảnh hiện tại

| Thuộc tính | Giá trị |
| --- | --- |
| Số lượng | 60 sản phẩm, 237 ảnh, mỗi sản phẩm 3–6 ảnh (quy định 3–8 ảnh, CHECK `ThuTu BETWEEN 1 AND 8`) |
| Định dạng | JPEG vuông 1200 × 1200 px, chất lượng 85 |
| Bố cục | Nền trắng ngà, sản phẩm nằm chính giữa và chiếm khoảng 68% cạnh khung (`scripts/chuan-hoa-anh.ps1`); ảnh cận cảnh chỉ cắt vuông ở giữa |
| Thứ tự | Ảnh 1 là ảnh chính toàn thân; các ảnh sau là góc khác của cùng một món |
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

## Bổ sung 02/12/2026: 44 sản phẩm, 173 ảnh

Danh mục sau bổ sung: Nhẫn 10, Nhẫn cưới 8, Dây chuyền 8, Bông tai 10, Lắc tay 16, Đá rời 8 (60 sản phẩm).

- **Ảnh lấy từ mạng (40 sản phẩm):** trang sản phẩm công khai của Sophia Jewelers và Kinn (`/products.json` của Shopify). Chỉ chọn món có từ 3 ảnh chụp **cùng một món, cùng màu kim loại**, nền trơn; loại ảnh hộp đựng, ảnh người mẫu, bảng chọn đá, mặt dây khắc tên. Ảnh tải ở 1600 px, nền đưa về trắng chuẩn rồi phủ màu trắng ngà `#F6F4EF`, chuẩn hóa bằng `scripts/chuan-hoa-anh.ps1` (1200 px, sản phẩm ở giữa).
- **Ảnh tạo bằng Codex (4 viên đá rời GW-R005 – GW-R008):** đã thử ảnh đá rời của GemSelect nhưng chỉ 500 px, có logo đóng dấu, nền không đồng nhất và có ảnh chụp cả lô đá, không đạt yêu cầu sắc nét/đồng đều; Aurate, Sophia, Kinn không bán đá rời. Mỗi viên 3 ảnh tạo theo cùng phong cách với 4 viên đá rời trước.
- Tên, chất liệu, hàm lượng, loại đá, trọng lượng và mô tả viết lại bằng tiếng Việt theo thông tin của món trong ảnh; không ghi tên thương hiệu nguồn. Kim cương/đá màu nhân tạo ghi rõ “nhân tạo (lab-grown)” hoặc “tổng hợp” ở trường Nguồn gốc. Giá quy đổi tham khảo 1 USD ≈ 25.000đ, làm tròn 100.000đ.
- Ảnh chỉ dùng cho bài thi (dự án không công khai); dùng thật cho cửa hàng thì thay bằng ảnh chụp hàng thật.

| Mã | Nguồn ảnh |
| --- | --- |
| GW-N005 | https://www.sophiajewelers.com/products/oval-lab-grown-diamond-lab-created-blue-sapphire-ring-10k-white-gold-1-3-ct-tw |
| GW-N006 | https://www.sophiajewelers.com/products/oval-lab-grown-diamond-lab-created-ruby-ring-10k-white-gold-1-3-ct-tw |
| GW-N007 | https://www.sophiajewelers.com/products/oval-lab-grown-diamond-lab-created-emerald-ring-10k-white-gold-1-3-ct-tw |
| GW-N008 | https://www.sophiajewelers.com/products/sjqg-rm6347-sa-156-wld |
| GW-N009 | https://www.sophiajewelers.com/products/round-lab-grown-diamond-halo-engagement-ring-10k-two-tone-gold-5-8-ct-tw |
| GW-N010 | https://www.sophiajewelers.com/products/sjqg-rm2636e-150c-cyld |
| GW-C001 | https://www.sophiajewelers.com/products/half-round-wedding-band-10k-yellow-gold-10mm-lightweight |
| GW-C002 | https://www.sophiajewelers.com/products/mens-lab-grown-diamond-wedding-band-10k-white-gold-3-4-ct-tw |
| GW-C003 | https://www.sophiajewelers.com/products/sjqg-rm9988-032-ywld |
| GW-C004 | https://www.sophiajewelers.com/products/sjqg-rm9986-070-rld |
| GW-C005 | https://www.sophiajewelers.com/products/sjqg-rm9363-050-yld |
| GW-C006 | https://www.sophiajewelers.com/products/sjqg-rm9363-050-wld |
| GW-C007 | https://www.sophiajewelers.com/products/sjqg-rm3383b-056-wld |
| GW-C008 | https://www.sophiajewelers.com/products/sjqg-rm3286b-165-wld |
| GW-B005 | https://www.sophiajewelers.com/products/round-lab-grown-diamond-halo-stud-earrings-10k-white-gold-1-ct-tw |
| GW-B006 | https://www.sophiajewelers.com/products/four-prong-oval-lab-grown-diamond-stud-earrings-in-14k-gold-vs-si-g-1-2-6-ct-tw |
| GW-B007 | https://www.sophiajewelers.com/products/three-prong-pear-lab-grown-diamond-stud-earrings-in-14k-gold-vs-si-g-1-2-6-ct-tw |
| GW-B008 | https://www.sophiajewelers.com/products/four-prong-emerald-lab-grown-diamond-stud-earrings-in-14k-gold-vs-si-g-1-2-6-ct-tw |
| GW-B009 | https://www.sophiajewelers.com/products/four-prong-cushion-lab-grown-diamond-stud-earrings-in-14k-gold-vs-si-g-1-2-6-ct-tw |
| GW-B010 | https://www.sophiajewelers.com/products/three-prong-round-black-diamond-stud-earrings-in-14k-gold-1-4-3-4-ct-tw |
| GW-D005 | https://kinnstudio.com/products/margot-pendant-emerald-cut-diamond-necklace |
| GW-D006 | https://kinnstudio.com/products/colette-pendant-pear-diamond-necklace |
| GW-D007 | https://kinnstudio.com/products/delphine-ribbed-pendant-diamond-necklace |
| GW-D008 | https://kinnstudio.com/products/juliette-butterfly-necklace |
| GW-L001 | https://www.sophiajewelers.com/products/sjqg-sf3445 |
| GW-L002 | https://www.sophiajewelers.com/products/sjqg-sf3442 |
| GW-L003 | https://www.sophiajewelers.com/products/sjqg-sf3441 |
| GW-L004 | https://www.sophiajewelers.com/products/sjqg-sf3436 |
| GW-L005 | https://www.sophiajewelers.com/products/sjqg-sf3417 |
| GW-L006 | https://www.sophiajewelers.com/products/sjqg-sf3416 |
| GW-L007 | https://www.sophiajewelers.com/products/sjqg-x735wld |
| GW-L008 | https://www.sophiajewelers.com/products/sjqg-x735ld |
| GW-L009 | https://www.sophiajewelers.com/products/sjqg-sf3447 |
| GW-L010 | https://www.sophiajewelers.com/products/sjqg-sf3413 |
| GW-L011 | https://www.sophiajewelers.com/products/sjqg-sf3411 |
| GW-L012 | https://www.sophiajewelers.com/products/sjqg-sf3402 |
| GW-L013 | https://www.sophiajewelers.com/products/sjqg-sf3397w |
| GW-L014 | https://www.sophiajewelers.com/products/sjqg-sf3396 |
| GW-L015 | https://www.sophiajewelers.com/products/sjqg-sf3384w |
| GW-L016 | https://www.sophiajewelers.com/products/sjqg-sf3349 |
| GW-R005 | Tạo bằng Codex CLI (image generation) |
| GW-R006 | Tạo bằng Codex CLI (image generation) |
| GW-R007 | Tạo bằng Codex CLI (image generation) |
| GW-R008 | Tạo bằng Codex CLI (image generation) |
