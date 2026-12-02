# Kiểm thử HTTP

Các script Python gọi website đang chạy như một trình duyệt (cookie, ViewState, token CSRF) để kiểm tra những luồng có ảnh hưởng dữ liệu và quyền. Chỉ chạy trên máy phát triển với database thử: script tạm sửa giá/tồn/trạng thái sản phẩm và khóa/mở tài khoản thử rồi trả lại.

Yêu cầu: Python 3.10+, `sqlcmd`, website chạy tại `http://localhost:8089`, database `GemWorld` trên `localhost` (đăng nhập Windows).

```powershell
python tests/http/kiem-tra-xac-thuc.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-gio-hang.py
python tests/http/kiem-tra-thu-vien.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-lien-he.py
python tests/http/kiem-tra-don-hang.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-tai-khoan.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-catalog-quan-tri.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-don-quan-tri.py scripts/tai-khoan-thu.local.json
python tests/http/kiem-tra-danh-gia.py scripts/tai-khoan-thu.local.json
powershell -ExecutionPolicy Bypass -File tests/unit/kiem-tra-html-an-toan.ps1
```

`kiem-tra-thu-vien.py` (v1.1, BS01–BS03) soạn mô tả bằng FreeTextBox qua HTTP, thử HTML độc hại, sai quyền, thiếu CSRF, form cũ (RowVersion), rồi trả lại mô tả và quyền `sanpham.sua` của nhân viên; script khởi động lại website vài lần để xóa bộ đệm quyền. `kiem-tra-html-an-toan.ps1` kiểm tra bộ lọc HTML không cần website. `kiem-tra-catalog-quan-tri.py` (F05, cần Pillow) tạo danh mục `kt-*` và sản phẩm `KT-*`, tải ảnh thử (hợp lệ, PNG trong suốt, quá nhỏ, giả đuôi, quá 2 MB, GIF) rồi xóa hết. `kiem-tra-tai-khoan.py` (F06) tạo các tài khoản thử tên `kt.*`, thử quyền, vai trò, mật khẩu, khóa/lưu trữ/xóa, admin cuối và hai admin khóa nhau đồng thời; cuối bài xóa chúng và trả lại ma trận quyền. `kiem-tra-don-hang.py` (F04) đặt đơn qua website và gọi thẳng các procedure đơn hàng (tranh hàng đồng thời, gửi lặp, giá đổi, hết hạn 24 giờ bằng cách lùi mốc của đơn thử, thu/hoàn, hoàn hàng); cuối bài xóa mọi đơn thử và trả lại giá, tồn, lượng giữ. `kiem-tra-lien-he.py` (F09) tạm sửa rồi xóa dòng `THONG_TIN_CUA_HANG` để thử kênh liên hệ và trường hợp thiếu thông tin, sau đó trả lại như cũ.

`kiem-tra-don-quan-tri.py` (F07) tạo 3 sản phẩm thử `KT-DH*` có tồn riêng, đi trọn luồng đơn tại cửa hàng qua giao diện quản trị (nháp → gửi xử lý → xác nhận → giao → hoàn thành → thu tiền → hoàn hàng → lưu trữ), thử hủy, xóa nháp, hết hạn 24 giờ, xung đột, liên kết tra cứu và quyền nhân viên; cuối bài xóa đơn, sổ kho, giao dịch, sản phẩm thử và nhật ký phát sinh.

`kiem-tra-danh-gia.py` (F08) tạo sản phẩm thử `KT-DG*`, thử hiển thị công khai (điểm, phân trang, mã hóa HTML), quyền nhân viên, thêm/sửa/xóa, duyệt/ẩn, gắn đơn đã mua và chạy lại seed; cuối bài xóa bài, đơn, sản phẩm thử và nhật ký phát sinh.

Mọi script đọc/ghi database qua `csdl.py`: kết quả `sqlcmd` được ghi ra tệp UTF-8 (`-o`) rồi mới đọc. Đọc thẳng stdout của `sqlcmd` qua pipe làm tiếng Việt thành `?` (vd. `Hạ Long` → `H? Long`), và script nào đọc rồi ghi ngược lại giá trị sẽ làm hỏng dữ liệu thật. Script mới phải dùng `csdl.chay` thay cho `subprocess.run(["sqlcmd", ...])`.

`scripts/tai-khoan-thu.local.json` (Git bỏ qua) chứa tài khoản thử `quanly` (admin) và `nhanvien` (staff):

```json
{ "tai_khoan": [ { "ten_dang_nhap": "quanly", "mat_khau": "..." }, { "ten_dang_nhap": "nhanvien", "mat_khau": "..." } ] }
```

Kiểm thử giới hạn đăng nhập dùng bộ đếm trong bộ nhớ: chạy lại liên tiếp quá 40 lượt/5 phút từ cùng máy sẽ bị chặn; khởi động lại website (sửa `Web.config` hoặc restart IIS Express) để xóa bộ đếm.

## Chạy trên máy chủ/database khác

Sau khi chuyển máy (BS12) hoặc khi website trỏ tới database khác `GemWorld` trên `localhost`, đặt hai biến môi trường để `csdl.py` thay `-S localhost` và `-d GemWorld` trong mọi lệnh `sqlcmd`; giá trị phải trùng database trong `ConnectionStrings.config` của website đang chạy:

```powershell
$env:GW_MAY_CHU = '(localdb)\MSSQLLocalDB'
$env:GW_CSDL = 'GemWorld_NhanThu'
python tests/http/kiem-tra-don-hang.py scripts/tai-khoan-thu.local.json
```

Kiểm tra dữ liệu không cần website:

- `tests/sql/kiem-tra-nhat-quan.sql`: 18 quy tắc nhất quán (tồn/giữ với sổ kho, tiền đơn, thu/hoàn, mã băm ảnh, đánh giá, quản trị viên còn hoạt động).
- `tests/chuyen-may/doi-chieu-nguon-dich.ps1`: so schema, procedure và dữ liệu từng bảng giữa database nguồn và database nạp từ file SQL đầy đủ.
