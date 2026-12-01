# Xác thực và phân quyền quản trị (F02)

## Cách hoạt động

- **Hai khu tách biệt.** Khách mua hàng không có tài khoản. Khu quản trị nằm trong `/Admin`, vào bằng đường dẫn riêng `/Admin/DangNhap.aspx`; trang khách không có liên kết nào sang đây.
- **Cookie đăng nhập** `.GemWorld.Auth` (Forms Authentication) chỉ gắn với đường dẫn `/Admin`, HttpOnly, SameSite=Lax, hết hạn cố định 30 phút. Trang khách không nhận được cookie này nên không bao giờ biết ai đang đăng nhập quản trị. Đường dẫn gõ thường như `/admin/...` được chuyển về `/Admin/...` để cookie luôn đi kèm.
- **Mỗi request quản trị** (`Global.asax.cs`, `XacThucTaiKhoan.NapDanhTinh`): giải mã vé → đọc tài khoản từ SQL → so phiên bản xác thực. Tài khoản bị khóa, lưu trữ hoặc đã đổi mật khẩu/quyền (phiên bản tăng) thì vé cũ bị xóa ngay ở request kế tiếp.
- **Phân quyền** lưu trong database: bảng `QUYEN` (25 thao tác) và `VAI_TRO_QUYEN` (admin 25 quyền, nhân viên 12 quyền). `PhanQuyen.cs` đọc ma trận (đệm 60 giây) và gắn từng trang quản trị với quyền cần có; thiếu quyền trả 403 kể cả khi gõ URL hoặc POST trực tiếp. Module sau gọi `YeuCauQuyen("sanpham.xoa")` trước mỗi thao tác ghi.
- **CSRF**: `TrangCoCsrf` cấp token ngẫu nhiên 32 byte theo phiên, kiểm tra mọi POST (so sánh thời gian hằng) và gắn vào `ViewStateUserKey`. Đăng nhập đổi token mới.
- **Mật khẩu** băm BCrypt Enhanced (độ khó 11). Tên đăng nhập sai và mật khẩu sai cùng một thông báo; tên không tồn tại vẫn chạy BCrypt với mã băm giả để thời gian phản hồi giống nhau. Giới hạn 10 lượt/tài khoản và 40 lượt/IP trong 5 phút (bộ đếm trong bộ nhớ, mất khi khởi động lại website).
- **Nhật ký** `NHAT_KY_HE_THONG`: đăng nhập, đăng xuất, sửa hồ sơ (trước/sau), đổi mật khẩu, tạo tài khoản; không ghi mật khẩu hay mã băm.

## Tạo tài khoản

```powershell
powershell -ExecutionPolicy Bypass -File scripts/tao-tai-khoan.ps1 -TenDangNhap quanly -HoTen "Họ tên" -VaiTro admin
powershell -ExecutionPolicy Bypass -File scripts/tao-tai-khoan.ps1 -TenDangNhap nhanvien1 -HoTen "Họ tên" -VaiTro staff -TaoMatKhau
```

Lệnh thứ nhất hỏi mật khẩu (không hiện khi gõ); `-TaoMatKhau` tạo mật khẩu ngẫu nhiên và in ra một lần. Cần Restore NuGet và có `ConnectionStrings.config` trước. Quản lý tài khoản trong giao diện có ở F06.

## Kiểm thử ngày 01/12/2026

Chạy bằng script HTTP tự động (cookie jar, đọc ViewState và token CSRF như trình duyệt) trên IIS Express `localhost:8089` và SQL Server `localhost`, cùng kiểm tra giao diện ở 1366 và 390 px. Kết quả **49/49 đạt**:

| Nhóm | Ca kiểm tra |
| --- | --- |
| Chưa đăng nhập | `/Admin/Default.aspx`, `/Admin/HoSo.aspx` chuyển về đăng nhập kèm `ReturnUrl`; `/admin/...` chuyển 301 về `/Admin/...` |
| Đăng nhập | Sai mật khẩu và tên không tồn tại cùng thông báo chung, không cấp cookie; tên có chữ hoa/khoảng trắng được chuẩn hóa; quay lại `ReturnUrl` nội bộ; `ReturnUrl` ngoài (`http://...`, `//...`) bị bỏ qua; đã đăng nhập mở trang đăng nhập thì về bảng điều khiển |
| Cookie | Đường dẫn `/Admin`, HttpOnly; trang quản trị `no-store`; trang chủ khách không hiện tên hay liên kết quản trị khi đang đăng nhập |
| Phân quyền | Nhân viên thấy mục Tài khoản bị khóa; gõ `/Admin/TaiKhoan.aspx`, `TaiKhoanSua.aspx`, `DanhMucSua.aspx`, `NhatKy.aspx` hoặc POST trực tiếp đều 403; admin qua được lớp kiểm tra |
| CSRF | Đăng xuất và lưu hồ sơ với token sai bị 403, phiên vẫn còn |
| Hồ sơ | Email/điện thoại sai báo lỗi cạnh ô; lưu đúng vào SQL; ghi nhật ký `sua_ho_so` |
| Mật khẩu | Sai mật khẩu hiện tại, mật khẩu mới ngắn bị từ chối; đổi thành công giữ phiên hiện tại, phiên khác bị thu hồi; mật khẩu cũ không đăng nhập được |
| Khóa tài khoản | Phiên đang mở bị thu hồi ở request kế tiếp; đăng nhập báo tài khoản bị khóa (chỉ sau khi mật khẩu đúng) |
| Đăng xuất | GET chỉ hiện trang xác nhận; POST kèm token đăng xuất và về trang đăng nhập; nhật ký có `dang_nhap`, `dang_xuat` |
| Giới hạn thử | 10 lượt sai được báo lỗi chung, lượt 11 bị chặn |
| Khách ẩn danh | Trang chủ, bảng giá, chi tiết mở bình thường không cần đăng nhập |

Chưa kiểm tra: HTTPS/Secure cookie (môi trường demo chạy HTTP local), trình đọc màn hình thật.
