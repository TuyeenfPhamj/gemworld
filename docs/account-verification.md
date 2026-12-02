# Quản trị tài khoản (F06)

## Cách hoạt động

- **Tài khoản** (`Admin/TaiKhoan.aspx`, chỉ quyền `taikhoan.quanly`):
  - Danh sách quản trị viên và nhân viên, tìm theo tên đăng nhập/họ tên/email/điện thoại (khớp nguyên văn).
  - Lọc theo vai trò và trạng thái (hoạt động, đang khóa, đã lưu trữ), 20 dòng mỗi trang.
  - Bộ lọc nằm trên URL nên tải lại hay gửi liên kết vẫn giữ kết quả. Không hiển thị mã băm mật khẩu.
- **Thêm/sửa** (`Admin/TaiKhoanSua.aspx`):
  - Tên đăng nhập được chuẩn hóa chữ thường và không đổi sau khi tạo; ngoài ra sửa được họ tên, email, điện thoại, vai trò.
  - Mật khẩu ít nhất 10 ký tự, không chứa tên đăng nhập, băm BCrypt trước khi vào SQL.
  - Mỗi lần lưu xong đều chuyển hướng lại trang (PRG). Lưu từ trang đã cũ (người khác vừa sửa) thì báo xung đột.
- **Đặt lại mật khẩu, đổi vai trò, khóa, lưu trữ:** tài khoản đó bị đăng xuất khỏi mọi thiết bị ở request kế tiếp (`PhienBanXacThuc` tăng).
- **Xóa và lưu trữ:**
  - Xóa thật chỉ với tài khoản tạo nhầm/tạo thử chưa có lịch sử: chưa đăng nhập, chưa thao tác đơn, kho, tiền hay nhật ký.
  - Tài khoản đã có lịch sử không có nút xóa, mà được khóa hoặc lưu trữ.
  - Lưu trữ ẩn tài khoản khỏi danh sách thường và chặn đăng nhập. Khôi phục đưa tài khoản về trạng thái khóa, mở khi cần dùng lại.
- **An toàn:**
  - Không tự đổi vai trò, khóa, xóa hay đặt lại mật khẩu của chính mình (làm ở Hồ sơ / Đổi mật khẩu).
  - Luôn còn ít nhất một quản trị viên hoạt động, kể cả khi hai người thao tác cùng lúc.
- Nhân viên không mở được mục Tài khoản (menu hiện khóa). URL trực tiếp, POST tự tạo hay gọi thẳng procedure đều bị từ chối.

## Sửa kèm

- `tests/http/kiem-tra-xac-thuc.py`: ca "admin qua guard trang Tài khoản" giờ mong 200 (trước F06 trang chưa có nên là 404).
- `tests/http/kiem-tra-don-hang.py`: ca "điều chỉnh tồn xuống dưới lượng giữ" tự tạo một đơn giữ hàng thay vì dựa vào đơn có sẵn.

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-tai-khoan.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **42/42 đạt**. Hồi quy: xác thực 49/49, giỏ hàng 31/31, đơn hàng 79/79, thư viện v1.1 35/35, liên hệ 51/51, bộ lọc HTML 28/28. Trên trình duyệt đã thử tay: tạo tài khoản nhân viên, khóa, xóa tài khoản thử.

| Nhóm | Ca kiểm tra |
| --- | --- |
| Quyền (KT08) | Chưa đăng nhập: chuyển trang đăng nhập; nhân viên nhận 403 ở danh sách, trang sửa và POST trực tiếp; nhân viên gọi thẳng procedure xóa/khóa bị từ chối; nhân viên không tự nâng vai trò |
| Danh sách | Hiện đủ tài khoản; không có mã băm; tìm theo tên đăng nhập; lọc vai trò; tìm `%` khớp nguyên văn (không có kết quả, không lỗi) |
| Thêm | Trùng tên đăng nhập bị từ chối; mật khẩu yếu bị từ chối, không tạo; tên được chuẩn hóa (`KT.NhanVien ` → `kt.nhanvien`), chuyển sang trang sửa; mật khẩu lưu dạng BCrypt; có nhật ký tạo |
| Vai trò | Tài khoản mới đăng nhập được, không vào được mục Tài khoản; nâng lên quản trị viên; phiên đang mở bị thu hồi; lưu từ form cũ báo xung đột |
| Mật khẩu | Đặt lại mật khẩu cho tài khoản khác; phiên đang mở bị thu hồi; mật khẩu cũ không còn dùng được, mật khẩu mới dùng được; nhật ký không chứa mã băm |
| Khóa/mở | Khóa: phiên bị thu hồi, đăng nhập báo "đang bị khóa"; khóa lại tài khoản đã khóa bị từ chối; mở khóa đăng nhập lại được |
| Xóa/lưu trữ | Tài khoản có lịch sử không có nút xóa và procedure trả `co_lich_su`; lưu trữ: ẩn khỏi danh sách thường, hiện ở bộ lọc lưu trữ, không đăng nhập được; khôi phục vẫn khóa; tài khoản tạo nhầm có nút xóa, xóa xong có nhật ký |
| Chính mình | Trang tài khoản của mình ẩn khóa/đặt mật khẩu, khóa ô vai trò; POST giả mạo không tự hạ vai trò được; procedure từ chối tự khóa/xóa/đặt mật khẩu |
| Admin cuối | Hai quản trị viên khóa nhau cùng lúc: đúng một thành công, còn một người hoạt động; cấp tạm quyền cho nhân viên rồi thử khóa/hạ/lưu trữ quản trị viên hoạt động cuối: đều `admin_cuoi`, không đổi dữ liệu |
| Dữ liệu | Xóa các tài khoản thử `kt.*` và nhật ký liên quan; ma trận quyền và hai tài khoản gốc trở lại như trước |

Ngoài phạm vi F06: màn hình sửa ma trận quyền theo vai trò (đang đọc từ `VAI_TRO_QUYEN`, chỉnh bằng SQL).
