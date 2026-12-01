# Giỏ hàng (F03)

## Cách hoạt động

- Giỏ nằm trong Session của khách (không cần đăng nhập), chỉ lưu Id sản phẩm, số lượng và giá khách đã thấy lúc thêm. Thêm vào giỏ **không** giữ hay trừ tồn; hàng chỉ được giữ khi đặt hàng thành công (F04).
- Mỗi lần mở giỏ, `sp_GioHang_Doc` đọc lại giá, tồn được phép bán (`TonVatLy - SoLuongGiu`) và trạng thái. Tiền luôn tính từ giá SQL.
- Giới hạn: món độc bản tối đa 1; hàng bán theo số lượng tối đa 10 mỗi dòng và không vượt tồn bán; tối đa 30 dòng mỗi giỏ.
- Khi dữ liệu thay đổi: số lượng vượt tồn được giảm và báo “đã giảm từ N”; giá đổi được báo kèm giá cũ, khách bấm “Đồng ý giá mới” mới đặt hàng được; hàng hết hoặc ngừng bán bị đánh dấu, không tính tiền, phải xóa trước khi đặt.
- Thao tác ghi (thêm, tăng, giảm, xóa, xóa hết, đồng ý giá) là POST có token CSRF rồi chuyển hướng lại trang, tải lại không gửi lại biểu mẫu.
- Giỏ còn trong suốt phiên làm việc (60 phút không thao tác) và mất khi phiên hết hạn hoặc website khởi động lại; trang giỏ ghi rõ điều này.

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-gio-hang.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **31/31 đạt**. Hồi quy xác thực `tests/http/kiem-tra-xac-thuc.py`: 49/49 đạt. Giao diện xem ở 1366 và 390 px, console không lỗi.

| Nhóm | Ca kiểm tra |
| --- | --- |
| Thêm vào giỏ | Giỏ trống có hướng dẫn; thêm 3 rồi 2 cùng mã được cộng thành 5; số trên icon giỏ đúng; nhập 99 bị từ chối; cộng dồn dừng ở 10; món độc bản dừng ở 1 và nút chuyển “Đã có trong giỏ hàng” |
| Hết hàng | Trang chi tiết không có nút thêm; POST giả mạo thêm hàng hết không vào giỏ |
| Tiền | Tạm tính 5 × 2.450.000 = 12.250.000đ; phí giao 30.000đ và tổng 12.280.000đ hiện trước khi đặt |
| Tăng/giảm/xóa | Giảm 10 → 9, tăng 9 → 10, nút tăng khóa ở giới hạn; xóa một dòng; xóa toàn bộ giỏ |
| Phiên | Tải lại vẫn giữ giỏ; phiên trình duyệt khác có giỏ riêng |
| CSRF | POST với token giả trả 403 “Biểu mẫu đã hết hạn”, giỏ không đổi |
| Đổi giá | Báo đổi giá kèm giá cũ, khóa nút đặt hàng, tổng theo giá mới; đồng ý giá mới thì mở lại |
| Đổi tồn | Tồn còn 4 khi giỏ có 10: giảm về 4 và báo; tồn 0: đánh dấu hết hàng, khóa đặt hàng, không tính tiền dòng đó |
| Ngừng bán | Sản phẩm chuyển ẩn: dòng báo “Ngừng bán” |
| Dữ liệu | Dữ liệu sản phẩm trả lại như ban đầu; tổng `SoLuongGiu` vẫn 0 (giỏ không giữ tồn) |

Chưa kiểm tra: đặt hàng từ giỏ (F04).
