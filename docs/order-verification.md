# Đơn hàng COD (F04)

## Cách hoạt động

- Khách đặt hàng không cần tài khoản: `DatHang.aspx` kiểm tra thông tin nhận hàng (họ tên, số điện thoại 10 số chuẩn hóa từ `+84`/khoảng trắng/dấu chấm, địa chỉ, ghi chú), hiển thị dòng hàng, phí giao và tổng lấy từ SQL. Kiểm tra trên trình duyệt chỉ để khách sửa nhanh; server và SQL kiểm tra lại.
- Bấm Đặt hàng: procedure đọc lại giá và tồn dưới khóa, tạo đơn Chờ xác nhận, chụp mã/tên/thông số/đơn giá vào dòng đơn, giữ tồn, ghi sổ kho, lịch sử và nhật ký trong một transaction. Thiếu tồn hoặc đổi giá thì không ghi gì; trang báo món nào và cập nhật giá/số lượng để khách xác nhận lại.
- Đặt xong: trang “Cảm ơn bạn đã đặt hàng” hiện mã đơn, hạn giữ (giờ Việt Nam) và liên kết theo dõi riêng có nút sao chép. Các dòng đã đặt được bỏ khỏi giỏ.
- Hàng được giữ 24 giờ. Quá hạn mà cửa hàng chưa xác nhận, đơn tự hủy và trả hàng về kho (`scripts/don-het-han.ps1` chạy định kỳ; đặt đơn, xác nhận và tra cứu cũng dọn trước).
- `TraCuuDonHang.aspx?khoa=…` hiện trạng thái, tiến trình, dòng hàng, tổng, tình trạng thanh toán và hoàn hàng của đúng đơn gắn với khóa; số điện thoại che bớt.
- Giao diện quản trị đơn hàng thuộc F07; F04 cung cấp hợp đồng (`DAO_DON_HANG`, procedure 008/026) và kiểm thử trực tiếp hợp đồng đó.

## Sửa kèm

- Validator phía trình duyệt của WebForms không chạy trên mọi trang: chế độ unobtrusive cần jQuery có sẵn khi script validation nạp, nhưng jQuery được ScriptManager chèn sau. `Site.master` và `Admin.master` nạp jQuery trong `<head>`; ánh xạ `jquery` trong `Global.asax.cs` vẫn giữ.
- Phí giao chuyển vào `THONG_TIN_CUA_HANG.PhiGiaoHang` để trang hiển thị và procedure đặt đơn dùng cùng một nguồn.
- `tests/http/kiem-tra-gio-hang.py`: ca “giỏ không đổi lượng giữ” so trước/sau thay vì đòi tổng lượng giữ bằng 0 (đã có đơn thật giữ hàng).

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-don-hang.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **79/79 đạt**. Hồi quy: xác thực 49/49, giỏ hàng 31/31, thư viện v1.1 35/35, liên hệ 51/51, bộ lọc HTML 28/28. `aspnet_compiler` biên dịch toàn site không lỗi. Đặt đơn tay trên trình duyệt (validator chặn khi bỏ trống, đặt thành công, mở liên kết theo dõi) và xem các trang mới ở 375 px không tràn ngang.

| Nhóm | Ca kiểm tra |
| --- | --- |
| Đặt đơn | Giỏ trống chuyển về giỏ; trang hiện phí 30.000đ và tổng đúng; server chặn số điện thoại/địa chỉ sai, không tạo đơn; đặt hợp lệ chuyển trang (PRG); đơn Chờ xác nhận, số điện thoại chuẩn hóa, tổng = dòng + phí, hạn giữ đúng 86.400 giây, có SHA-256 khóa; giữ tồn, tồn vật lý không đổi; có sổ kho, lịch sử, nhật ký; dòng chụp mã/tên/thông số/giá |
| Trang thành công | Mã đơn, số điện thoại che, liên kết riêng; `no-store`, `no-referrer`; giỏ đã bỏ dòng vừa đặt |
| KT05 gửi lặp | Gửi lại đúng biểu mẫu: vẫn một đơn, không giữ lần hai; cùng mã lượt đặt mà khác nội dung bị từ chối |
| KT09 tra cứu | Khóa đúng chỉ hiện đúng đơn, không lộ người thao tác; `no-store`, `no-referrer`, `noindex`; khóa sai/sai định dạng/sửa một ký tự cùng trả 404 chung; chỉ có mã đơn không xem được gì; quá 30 lượt/5 phút trả 429 |
| KT04 giá đổi | Đổi giá sau khi mở trang: không đặt, báo giá mới; bấm lại đặt theo giá mới; trả giá cũ thì đơn vẫn giữ giá đã chốt |
| KT02 thiếu tồn | Tồn bán giảm sau khi mở trang: báo món thiếu, không tạo đơn, không giữ một phần |
| Nguyên khối | Hai dòng, một dòng thiếu tồn: rollback toàn bộ, dòng còn lại không bị giữ; sản phẩm ẩn không đặt được |
| KT03 tranh hàng | Hai luồng cùng đặt món độc bản cuối: đúng một đơn thành công; món độc bản không đặt số lượng 2 |
| Chuyển trạng thái | Nhân viên không hủy được (thiếu `donhang.duyethuy`); hủy thiếu lý do, nhảy bước bị từ chối; trạng thái cũ trên giao diện → `xung_dot`; nhân viên xác nhận, bấm lặp cùng mã → `da_ton_tai` |
| KT07 xuất kho | Đang giao trừ tồn vật lý và lượng giữ đúng một lần; bấm lặp (cùng mã hay mã mới) không trừ thêm, sổ có một dòng `xuat`; hủy sau khi xuất bị từ chối; hoàn thành; tra cứu hiện trạng thái mới |
| KT06 hủy | Admin hủy đơn chưa xác nhận: trả lượng giữ, tồn vật lý giữ nguyên; hủy lặp không trả hai lần |
| Sửa đơn | Nhân viên đổi số lượng đơn Chờ xác nhận: lượng giữ đổi theo chênh lệch, tổng tính lại; `RowVersion` cũ → `xung_dot`; không gia hạn hạn giữ |
| Hết hạn 24 giờ | 2 phút trước mốc: vẫn giữ; quá mốc: script dọn hủy đơn với lý do hết hạn, trả giữ, tồn vật lý không đổi; chạy dọn lại không trả hai lần; lịch sử ghi hệ thống (không có người) và nhật ký; xác nhận sau hạn (trước khi dọn) → `het_han`, đơn hủy; đơn đã xác nhận không bị dọn; gửi lại lượt đặt cũ sau khi hết hạn trả đơn cũ, không tạo đơn mới |
| Thu/hoàn tiền | Nhân viên không ghi được; admin thu một phần, ghi lặp cùng mã không thu hai lần; thu vượt tổng, hoàn vượt số đã thu bị chặn; không thu trên đơn đã hủy; tra cứu hiện “Đã thanh toán” |
| Hoàn hàng | Yêu cầu hoàn cho đơn chưa xuất bị từ chối; yêu cầu lần hai khi đang mở → `da_ton_tai`; nhận trước khi duyệt bị chặn; nhân viên không duyệt được; admin duyệt; nhân viên nhận hàng đạt kiểm tra cộng lại tồn một lần, nhận lặp không cộng thêm; hoàn tiền ghi riêng |
| Điều chỉnh kho | +5 bằng quyền `sanpham.sua`; ghi lặp cùng mã không cộng thêm; không cho tồn thấp hơn lượng giữ |
| Sổ kho | Trước, trong và sau bài kiểm thử: tổng sổ của mọi sản phẩm khớp tồn vật lý và lượng giữ |
| Dữ liệu | Xóa mọi đơn, dòng sổ, giao dịch, nhật ký tạo khi kiểm thử; giá, tồn, lượng giữ, trạng thái sản phẩm trả lại như trước |

Chưa kiểm tra: giao diện quản trị đơn hàng (F07); cài tác vụ dọn mỗi phút trên Task Scheduler (F10). Script đã chạy tay thành công.
