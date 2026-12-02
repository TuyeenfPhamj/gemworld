# Quản trị danh mục, sản phẩm và bảng điều khiển (F05)

## Cách hoạt động

- **Danh mục** (`Admin/DanhMuc.aspx`):
  - Danh sách có tìm theo mã/tên và lọc đang dùng/đã tắt. Nhân viên chỉ xem; quản trị viên thêm, sửa, xóa.
  - Mã danh mục chữ thường không dấu, duy nhất (dùng trong đường dẫn cửa hàng). Tắt danh mục thì danh mục và sản phẩm của nó ẩn khỏi cửa hàng.
  - Chỉ xóa được danh mục chưa có sản phẩm nào. Menu cửa hàng cập nhật ngay sau khi lưu.
- **Sản phẩm** (`Admin/SanPham.aspx`): lọc theo danh mục, trạng thái (đang bán, nháp, ẩn, lưu trữ) và tồn kho (sắp hết, hết hàng).
- **Trang sửa sản phẩm** gồm thông tin bán hàng, thông số, mô tả (mở trình soạn FreeTextBox), tồn kho và ảnh:
  - Sản phẩm mới bắt đầu ở trạng thái nháp, kèm tồn ban đầu (ghi bút toán đầu kỳ).
  - Muốn chuyển sang Đang bán cần ít nhất 3 ảnh.
  - Đổi giá không ảnh hưởng đơn đã đặt.
- **Tồn kho:** chỉ đổi qua ô “Điều chỉnh” (nhập thêm hoặc giảm, có lý do), dùng hợp đồng kho của F04. Không giảm được dưới số đang giữ cho đơn. Gửi lại cùng biểu mẫu không ghi sổ hai lần.
- **Ảnh** (chọn nhiều tệp một lần):
  - Chỉ nhận JPEG/PNG đúng định dạng, tối đa 2 MB, cạnh ngắn từ 600 px.
  - Ảnh được xoay theo EXIF, ghép nền trắng nếu trong suốt, cắt vuông 1200 px với sản phẩm nằm giữa, rồi lưu nội dung vào cơ sở dữ liệu.
  - Mỗi sản phẩm tối đa 8 ảnh; ảnh trùng bị phát hiện. Đổi được thứ tự, ảnh chính, xóa ảnh (sản phẩm đang bán giữ tối thiểu 3).
  - Tệp không đạt được báo lý do từng tệp.
- **Phân quyền xóa:**
  - Nhân viên thêm và sửa sản phẩm, không lưu trữ hay xóa.
  - Quản trị viên lưu trữ sản phẩm ngừng kinh doanh.
  - Chỉ xóa thật sản phẩm nháp, tồn 0, chưa có đơn hay biến động kho (bản ghi tạo nhầm).
- **Bảng điều khiển** (`Admin/Default.aspx`):
  - Số liệu đọc trực tiếp từ SQL: đơn theo trạng thái, đơn sắp hết hạn giữ, đơn và giá trị hôm nay, thực thu 30 ngày; sản phẩm đang bán, nháp/ẩn, sắp hết, hết hàng.
  - Kèm 8 đơn mới nhất và danh sách cần nhập thêm. Phần hiện ra tùy quyền người xem.
- **Menu quản trị:** mục của module chưa làm (Đơn hàng, Đánh giá) hiện “Sắp có” thay vì dẫn tới trang lỗi.

## Sửa kèm

- Ảnh của sản phẩm nháp không hiện trong quản trị vì handler công khai chỉ phục vụ sản phẩm đang bán. Đã thêm `Admin/Anh.ashx` (cần đăng nhập, quyền `sanpham.xem`, cache riêng tư).
- Mã thao tác điều chỉnh kho ban đầu sinh lúc postback nên gửi lại biểu mẫu bị cộng hai lần. Giờ mã được cấp khi tải trang.
- Nút “Thêm sản phẩm” chỉ hiện khi có cả quyền thêm và quyền sửa (trang tạo/sửa dùng chung quyền sửa).
- `tests/http/kiem-tra-thu-vien.py`: ca menu “Mô tả sản phẩm” đổi thành kiểm tra không có liên kết sửa sản phẩm (mục menu đã bỏ, mô tả mở từ trang sửa).

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-catalog-quan-tri.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **53/53 đạt**. Hồi quy: xác thực 49/49, giỏ hàng 31/31, đơn hàng 79/79, tài khoản 42/42, thư viện v1.1 35/35, liên hệ 51/51, bộ lọc HTML 28/28. `aspnet_compiler` biên dịch toàn site không lỗi. Đã xem tay trên trình duyệt: bảng điều khiển, danh sách và trang sửa sản phẩm.

| Nhóm | Ca kiểm tra |
| --- | --- |
| Quyền danh mục | Nhân viên xem danh sách, không có liên kết thêm/sửa; trang sửa và POST trả 403; nhân viên gọi thẳng procedure xóa bị từ chối |
| Danh mục | Mã trùng, mã sai định dạng bị từ chối; tạo (mã chuẩn hóa chữ thường), sửa và tắt; form cũ báo xung đột; danh mục có sản phẩm không xóa được; xóa danh mục thử |
| Danh sách sản phẩm | Nhân viên xem được; tìm `%` khớp nguyên văn; lọc hết hàng đúng |
| Tạo sản phẩm (KT01) | Form tạo không cho chọn Đang bán hay Lưu trữ; tên trống/giá âm, mã trùng, đá rời thiếu loại đá/carat bị từ chối; nhân viên tạo nháp; giá “12.500.000” và carat “0,50” đọc đúng; tồn ban đầu thành bút toán đầu kỳ; đăng bán khi chưa đủ 3 ảnh bị từ chối; nhân viên không lưu trữ được |
| Ảnh | Ảnh quá nhỏ, tệp giả `.jpg`, tệp quá 2 MB, GIF, PNG đặt đuôi sai đều bị từ chối kèm lý do, không lưu; 3 ảnh hợp lệ được lưu, chuẩn hóa 1200 × 1200 JPEG ≤ 2 MB, ảnh đầu là ảnh chính; ảnh sản phẩm nháp không phục vụ công khai; handler quản trị bắt đăng nhập; PNG trong suốt thành nền trắng; ảnh trùng bị phát hiện |
| Đăng bán và ảnh | Đủ 3 ảnh thì đăng bán và đổi giá được; sản phẩm hiện trên cửa hàng kèm ảnh; có nhật ký sửa; sản phẩm đang bán không xóa xuống dưới 3 ảnh; đổi thứ tự, không đưa ảnh đầu lên được nữa; đặt ảnh chính (chỉ một); tối đa 8 ảnh, ô tải lên ẩn khi đủ; xóa ảnh chính thì ảnh đầu thành ảnh chính, thứ tự liền mạch |
| Tồn kho | Nhập thêm 3 qua điều chỉnh, gửi lại cùng biểu mẫu không cộng lần hai; giảm quá số còn bị từ chối; lưu thông tin sản phẩm không đổi tồn |
| Xóa/lưu trữ | Sản phẩm có tồn/lịch sử không có nút xóa, procedure trả `co_lich_su`; quản trị viên lưu trữ, sản phẩm biến khỏi danh sách thường và cửa hàng (404); sản phẩm tạo nhầm (nháp, tồn 0) có nút xóa, nhân viên không xóa được, quản trị viên xóa cùng ảnh |
| Bảng điều khiển | Số đang bán và sắp hết khớp SQL; danh sách cần nhập thêm có liên kết sửa; menu hiện “Sắp có”, không có liên kết 404 |
| Dữ liệu | Xóa danh mục, sản phẩm, ảnh, sổ kho, nhật ký tạo khi kiểm thử; sổ kho vẫn khớp tồn |

Chưa kiểm tra: tải ảnh thật qua hộp chọn tệp trên trình duyệt (công cụ trình duyệt không chọn được tệp; luồng upload đã kiểm bằng yêu cầu multipart y hệt trình duyệt gửi).
