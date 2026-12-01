# Liên hệ và điều hướng (F09)

## Cách hoạt động

- `LienHe.aspx` hiển thị địa chỉ, điện thoại, giờ mở cửa và các kênh liên hệ đọc từ bảng `THONG_TIN_CUA_HANG` (`database/028_store_info.sql`). Kênh để `NULL` (email, Zalo, Facebook, bản đồ) thì không hiện ở trang Liên hệ lẫn footer, không có liên kết trỏ vào chỗ trống.
- Website chưa nhận lời nhắn trực tuyến (không gửi email, không lưu nội dung) nên trang không có biểu mẫu. Trang ghi rõ cửa hàng nhận liên hệ qua kênh nào thay vì hiển thị một form không gửi được hoặc báo gửi thành công giả.
- Thông tin cửa hàng lưu đệm 5 phút. Khi database lỗi, website dùng bản đọc được gần nhất; chưa từng đọc được thì để trống (không bịa số), trang Liên hệ trả 503 kèm lời nhắn tải lại.
- Đổi thông tin cửa hàng: sửa dòng `Id = 1` trong `THONG_TIN_CUA_HANG`, rồi đợi 5 phút hoặc khởi động lại website. Màn hình quản trị cho phần này chưa có trong kế hoạch.
- Điều hướng: liên kết Tra cứu đơn và Đặt hàng (F04) chỉ hiện khi tệp trang đã có (`DieuHuong`). Trước F04, giỏ hàng có nút “Gọi đặt hàng” thay cho trang đặt hàng; trang chủ trỏ về Liên hệ thay cho Tra cứu đơn.
- Trên điện thoại, menu có thêm mục “Gọi cửa hàng” (thanh trên cùng ẩn số điện thoại ở màn hình hẹp).
- Trang lỗi: 404 cho trang `.aspx`, tệp tĩnh hoặc ảnh không có đều dùng trang “Không tìm thấy trang” của cửa hàng, kèm nút về trang chủ, bảng giá và liên kết Liên hệ.
- Phía khách không có tài khoản, không có liên kết nào sang khu quản trị (theo yêu cầu tách riêng khu quản trị).

## Sửa kèm

- Trang 404 cho `.aspx` không tồn tại trước đây bị cắt cụt giữa header: khi chuyển tới trang lỗi từ `Application_Error`, request không có Session và `Page.Session` ném lỗi. Master page đổi sang `Context.Session` (trả `null` an toàn).
- Thêm `httpErrors` cho 404 làm IIS thay mọi phản hồi lỗi không đặt `TrySkipIisCustomErrors`. Trang 403 của khu quản trị (chặn quyền trong `Global.asax.cs`) và lỗi 503 ở trang đăng nhập quản trị đã đặt cờ này để giữ trang báo lỗi của ứng dụng.

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-lien-he.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **51/51 đạt**. Hồi quy: xác thực 49/49, giỏ hàng 31/31, thư viện v1.1 35/35, bộ lọc HTML 28/28. `aspnet_compiler` biên dịch toàn site không lỗi.

| Nhóm | Ca kiểm tra |
| --- | --- |
| Trang Liên hệ | Mở được; địa chỉ, điện thoại, giờ mở cửa lấy từ SQL; liên kết `tel:+84962392723`; menu đánh dấu trang đang xem; breadcrumb; thẻ meta mô tả |
| Kênh tiếp nhận | Không có biểu mẫu; ghi rõ website chưa nhận lời nhắn; kênh chưa cấu hình không hiện; cấu hình email/Zalo/Facebook/bản đồ thì hiện ở trang và footer, câu tình trạng liệt kê đúng các kênh |
| An toàn | Giá trị độc hại trong `DiaChi` được mã hóa ở trang Liên hệ và footer |
| Thiếu dữ liệu | Xóa dòng thông tin: Liên hệ trả 503 có lời nhắn; bảng giá vẫn chạy, không có `tel:` rỗng; trang lỗi không còn câu “hoặc gọi” thiếu số |
| Điều hướng | 6 trang khách mở được; không có liên kết `/Admin`; Tra cứu đơn chỉ hiện khi trang tồn tại; menu điện thoại có mục gọi cửa hàng; không có liên kết nội bộ nào trả lỗi |
| Giỏ hàng trước F04 | Có hàng trong giỏ: nút “Gọi đặt hàng 0962 392 723”, không trỏ tới `DatHang.aspx` |
| Trang lỗi | 404 cho `.aspx`, `.html`, tệp CSS không có đều dùng trang của cửa hàng; trang lỗi có Về trang chủ, Xem bảng giá, Liên hệ; sản phẩm không có trả 404 kèm liên kết bảng giá |

Xem tay trên trình duyệt: Liên hệ, trang chủ, bảng giá, chi tiết, giỏ hàng, trang 404 ở 375 px và màn hình rộng. Không trang nào tràn ngang ở 375 px, menu điện thoại mở/đóng đúng, mỗi mục cao 48 px.

Chưa kiểm tra: liên kết Tra cứu đơn và Đặt hàng khi F04 thêm trang (bộ kiểm thử tự chuyển sang kiểm tra liên kết khi tệp trang có mặt).
