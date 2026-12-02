# Đánh giá sản phẩm và kiểm duyệt (F08)

## Cách hoạt động

- **Trang sản phẩm** (`ChiTietSanPham.aspx`, user control `Controls/DanhGiaSanPham.ascx`):
  - Dưới tên sản phẩm: sao, điểm trung bình và số đánh giá, bấm vào thì tới phần đánh giá.
  - Phần “Đánh giá của khách”: điểm trung bình (một chữ số thập phân), phân bố 5→1 sao, 6 bài mỗi trang (`?dg=2`), bài mới nhất trước, phản hồi của cửa hàng ngay dưới bài, nhãn “Đã mua hàng” khi bài gắn với đơn thật.
  - **Chỉ bài đã duyệt** được hiện và tính điểm. Bài chờ duyệt hoặc đã ẩn không xuất hiện.
  - Sản phẩm chưa có đánh giá hiện lời mời gọi điện hoặc ghé cửa hàng để gửi nhận xét. V1 không có tài khoản khách nên khách không tự đăng bài trên web.
  - Tên và nội dung là văn bản thuần, luôn được mã hóa HTML khi hiển thị. Lỗi đọc đánh giá chỉ ẩn phần đánh giá, không làm hỏng trang sản phẩm.
- **Danh sách quản trị** (`Admin/DanhGia.aspx`, quyền `danhgia.xem`):
  - Thanh lọc nhanh Tất cả / Chờ duyệt / Đang hiển thị / Đã ẩn kèm số bài; tìm theo tên, nội dung, mã hoặc tên sản phẩm; lọc số sao, nguồn. Bài chờ duyệt lên đầu.
  - Nút **Duyệt**, **Ẩn**, **Hiện lại** ngay trên từng dòng (quyền `danhgia.duyet`, nhân viên dùng được). Bấm trên trang cũ khi người khác đã đổi: báo đã xử lý hoặc xung đột, không làm sai trạng thái.
- **Thêm/sửa/xóa** (`Admin/DanhGiaSua.aspx`, chỉ quản trị viên):
  - Thêm bài cửa hàng nhận qua điện thoại, Zalo, tại quầy (nguồn “Cửa hàng nhập”): sản phẩm, tên, ngày (không sau hôm nay), 1–5 sao, nội dung 10–1.000 ký tự, phản hồi, trạng thái.
  - Gắn mã đơn (không phân biệt hoa/thường): đơn phải đã giao hoặc hoàn thành và có đúng sản phẩm; mỗi dòng đơn chỉ một bài.
  - Sửa tên, số sao, nội dung hoặc sản phẩm của khách **bắt buộc ghi lý do**; nhật ký lưu nội dung trước/sau và lý do. Thêm phản hồi hay đổi trạng thái không cần lý do. Biểu mẫu cũ báo xung đột (RowVersion).
  - Xóa: bài nhập thử hoặc dữ liệu mẫu; bài gắn đơn đã mua chỉ được ẩn. Nội dung bị xóa vẫn nằm trong nhật ký.
  - HTML gõ vào biểu mẫu bị ASP.NET chặn từ đầu (400), không lưu gì.
- **Dữ liệu mẫu** (`021_reviews_seed.sql`): 180 bài; cả 60 sản phẩm đều có ít nhất một bài đã duyệt (173 bài, nhiều mức sao, có phản hồi của cửa hàng), thêm 4 bài chờ duyệt và 3 bài đã ẩn (quảng cáo, phàn nàn ngoài giờ, nội dung lặp) để trình diễn kiểm duyệt. Nguồn ghi “Dữ liệu mẫu”, không gắn đơn nên không có nhãn “Đã mua hàng”. Chạy lại không nhân bản.
- **Bảng điều khiển:** thẻ “Đánh giá chờ duyệt” dẫn tới danh sách đã lọc. Menu Đánh giá là liên kết thật; menu quản trị không còn mục “Sắp có”.

## Thay đổi ngoài F08 (cùng PR)

- `sp_QuanTriSanPham_Xoa` (011): sản phẩm đã có đánh giá không xóa được (trả `co_lich_su`, giao diện đề nghị lưu trữ).
- `sp_QuanTri_TongQuan` (024): thêm `DanhGiaChoDuyet`.
- `tests/http/kiem-tra-catalog-quan-tri.py`: ca menu đổi thành “không còn mục Sắp có”.

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-danh-gia.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **58/58 đạt**. Hồi quy: xác thực 49/49, giỏ hàng 31/31, đơn hàng 79/79, tài khoản 42/42, thư viện v1.1 35/35, liên hệ 51/51, catalog quản trị 53/53 (ca menu cập nhật), đơn quản trị 90/90, bộ lọc HTML 28/28. `aspnet_compiler` biên dịch toàn site không lỗi. Đã xem tay trên trình duyệt: phần đánh giá trên trang sản phẩm và danh sách đánh giá quản trị.

| Nhóm | Ca kiểm tra |
| --- | --- |
| Dữ liệu mẫu | Mọi sản phẩm có bài đã duyệt; có bài chờ duyệt và đã ẩn; nguồn đúng; chạy lại seed thêm 0 bài |
| Công khai | Điểm và số bài khớp SQL; dòng sao dưới tên dẫn tới phần đánh giá; bài ẩn và chờ duyệt không hiện; sản phẩm chưa có bài hiện lời mời, không có dòng sao |
| Quyền | Nhân viên xem danh sách, có Duyệt/Ẩn, không có Thêm/Sửa; trang thêm/sửa trả 403; gọi thẳng procedure thêm/xóa bị từ chối; khách chưa đăng nhập bị chuyển tới trang đăng nhập |
| Thêm | Chọn sẵn sản phẩm theo URL; số sao ngoài 1–5 bị từ chối; nội dung dưới 10 ký tự, ngày tương lai, mã đơn không có đều bị từ chối; HTML trong biểu mẫu bị chặn (400); bài mới nguồn “Cửa hàng nhập”, chờ duyệt, chưa hiện công khai |
| Duyệt/ẩn (KT11) | Nhân viên duyệt trên danh sách → hiện công khai; thêm bài 2 sao → điểm 3,5; quản trị viên ẩn → bài biến mất, điểm về 5,0; bấm ẩn lại trên trang cũ báo đã xử lý; duyệt từ trạng thái cũ là xung đột; hiện lại bài đã ẩn |
| Hiển thị an toàn | Nội dung `<script>` và tên `<b>` nhập thẳng vào SQL được mã hóa ở trang sản phẩm và danh sách quản trị |
| Phân trang | 9 bài → trang 1 có 6, trang 2 có 3; số trang sai quay về trang 1 |
| Sửa | Trang sửa hiện nguồn, người nhập, ô lý do; thêm phản hồi không cần lý do; biểu mẫu cũ báo xung đột; đổi nội dung không lý do bị từ chối; có lý do thì lưu, nhật ký có trước/sau và lý do; trang sản phẩm hiện nội dung mới và phản hồi |
| Gắn đơn | Đơn chưa giao không gắn được; đơn đang giao gắn được (mã chữ thường), trang sản phẩm có “Đã mua hàng”; một dòng đơn không có bài thứ hai; bài gắn đơn không xóa được, không có nút xóa |
| Xóa | Bài cửa hàng nhập có nút xóa; xóa xong danh sách báo đã xóa; nội dung bị xóa còn trong nhật ký |
| Liên kết | Sản phẩm đã có đánh giá không xóa được; số bài chờ duyệt trên thanh lọc khớp SQL; bộ lọc sai bị bỏ qua, `%` khớp nguyên văn; lọc theo sao; bảng điều khiển có thẻ chờ duyệt; menu không còn “Sắp có”; trang khách không có liên kết quản trị |
