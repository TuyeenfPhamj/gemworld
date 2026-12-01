# Kiểm thử HTTP

Các script Python gọi website đang chạy như một trình duyệt (cookie, ViewState, token CSRF) để kiểm tra những luồng có ảnh hưởng dữ liệu và quyền. Chỉ chạy trên máy phát triển với database thử: script tạm sửa giá/tồn/trạng thái sản phẩm và khóa/mở tài khoản thử rồi trả lại.

Yêu cầu: Python 3.10+, `sqlcmd`, website chạy tại `http://localhost:8089`, database `GemWorld` trên `localhost` (đăng nhập Windows).

```powershell
python tests/http/kiem-tra-xac-thuc.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-gio-hang.py
```

`scripts/tai-khoan-thu.local.json` (Git bỏ qua) chứa tài khoản thử `quanly` (admin) và `nhanvien` (staff):

```json
{ "tai_khoan": [ { "ten_dang_nhap": "quanly", "mat_khau": "..." }, { "ten_dang_nhap": "nhanvien", "mat_khau": "..." } ] }
```

Kiểm thử giới hạn đăng nhập dùng bộ đếm trong bộ nhớ: chạy lại liên tiếp quá 40 lượt/5 phút từ cùng máy sẽ bị chặn; khởi động lại website (sửa `Web.config` hoặc restart IIS Express) để xóa bộ đếm.
