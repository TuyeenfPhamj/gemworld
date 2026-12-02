# Chuyển máy bằng một file SQL (F10, YC-03, BS04–BS12)

## Thành phần

| Thành phần | Vai trò |
| --- | --- |
| `scripts/xuat-csdl.ps1` | Máy nguồn: tạo `database/ban-giao/gemworld-day-du.sql` từ database trong `ConnectionStrings.config` |
| `database/ban-giao/gemworld-day-du.sql` | Một file: khối kiểm tra đích → schema + procedure (gộp từ các script trong `database/`, bỏ `USE`/`CREATE DATABASE`) → toàn bộ dữ liệu (giữ Id, ảnh nhị phân, HTML, mã băm mật khẩu, nhật ký) → đặt lại bộ đếm IDENTITY → đối chiếu số dòng, checksum từng bảng, mã băm ảnh → COMMIT |
| `nap-csdl.cmd` + `scripts/nap-csdl.ps1` | Máy nhận: đọc cùng `ConnectionStrings.config` với website, tạo database nếu chưa có, chỉ nạp vào database trống, chạy cả file trong một transaction |
| `tests/chuyen-may/doi-chieu-nguon-dich.ps1` | So hai database: cột, index, CHECK, DEFAULT, khóa ngoại, nội dung procedure/function, SHA-256 dữ liệu từng bảng, Id kế tiếp |
| `tests/sql/kiem-tra-nhat-quan.sql` | 18 quy tắc nhất quán: tồn/giữ = sổ kho, tiền đơn = tổng dòng, thu/hoàn = giao dịch, sổ kho từng dòng đơn khớp trạng thái, mã băm ảnh, mỗi sản phẩm có bài duyệt, còn quản trị viên... |

Thiết kế an toàn dữ liệu:

- Không có lệnh DROP hay xóa database ở đâu. Database đích có bất kỳ bảng/procedure nào thì bộ nạp và chính file SQL đều từ chối.
- File tự kiểm tra trước khi chạy: không phải database hệ thống, database trống, collation `Vietnamese_100_CI_AS`, chạy bằng bộ nạp hoặc `sqlcmd` (chặn SSMS thường, vì ở đó lỗi giữa chừng không dừng được các lô sau). Sai thì `RAISERROR` + `SET NOEXEC ON`.
- Mật khẩu SQL chỉ nằm trong `ConnectionStrings.config`; bộ nạp không nhận qua tham số, không in chuỗi kết nối.
- Dữ liệu nhiều dòng ghi bằng `NCHAR(13)`/`NCHAR(10)` nên không dòng dữ liệu nào bị hiểu nhầm là lệnh `GO`.
- Bộ nạp gửi lệnh với xuống dòng LF như `sqlcmd`, nên nội dung procedure ở máy nhận giống hệt bản cài bằng `sqlcmd`.

## Kiểm thử ngày 02/12/2026

Môi trường: nguồn SQL Server 2025 Developer `localhost` (database `GemWorld`, collation máy chủ Japanese_CI_AS); đích **instance khác** SQL Server 2025 LocalDB `(localdb)\MSSQLLocalDB` (collation máy chủ SQL_Latin1_General_CP1_CI_AS), database tên khác `GemWorld_NhanThu`. Website IIS Express `localhost:8089`.

File xuất: 16 bảng, 989 dòng, 34,7 MB; xuất mất khoảng 7 giây, nạp 147 lô lệnh mất khoảng 3 giây.

| Mã | Thao tác | Kết quả |
| --- | --- | --- |
| BS04 | Sửa `ConnectionStrings.config` sang `(localdb)\MSSQLLocalDB` / `GemWorld_NhanThu`, chạy `nap-csdl.ps1`; dựng website từ bản checkout sạch với cùng file cấu hình | **Đạt.** Bộ nạp in đúng máy chủ và database đích, tạo database mới với collation đúng. Website dùng cùng cấu hình, bộ kiểm thử đọc/ghi đúng database đích (biến `GW_MAY_CHU`, `GW_CSDL`); database `GemWorld` trên `localhost` không bị đụng tới |
| BS05 | Xuất sau khi chạy bộ demo (thêm 3 tài khoản, 8 đơn, 2 đánh giá) và sau khi bộ kiểm thử thư viện sửa mô tả HTML | **Đạt.** File chứa tài khoản, đơn, sổ kho, giao dịch, đánh giá mới và mô tả HTML hiện hành (đối chiếu SHA-256 bảng `SAN_PHAM`, `DON_HANG`, `TAI_KHOAN` khớp nguồn) |
| BS06 | Nạp vào database chưa tồn tại bằng một lệnh | **Đạt.** Không sửa tay C# hay SQL. Bộ nạp tạo database, nạp và báo 6 danh mục, 60 sản phẩm, 237 ảnh, 5 tài khoản, 9 đơn, 182 đánh giá, 307 dòng nhật ký. Cũng nạp được bằng `sqlcmd -b` vào database trống tạo sẵn |
| BS07 | `doi-chieu-nguon-dich.ps1` nguồn ↔ đích; `kiem-tra-nhat-quan.sql` trên cả hai | **Đạt, 23/23 mục khớp.** 180 cột, 45 index, 56 CHECK, 43 DEFAULT, 23 khóa ngoại, 71 procedure/function, collation; SHA-256 dữ liệu 16 bảng; Id kế tiếp từng bảng (đơn tiếp theo cùng là `DH000020`). Nhất quán 18/18 quy tắc ở cả hai nơi. Schema nguồn được nâng cấp dần qua nhiều phiên bản script, đích cài mới, vẫn khớp từng cột/index/ràng buộc |
| BS08 | Ảnh và mô tả | **Đạt.** 237 ảnh: nội dung nhị phân khớp SHA-256 cả bảng, và từng ảnh khớp cột `MaBam` (file tự kiểm tra trước COMMIT). Mô tả HTML và tiếng Việt (tên, địa chỉ, nhật ký) khớp từng byte |
| BS09 | Trên website trỏ tới đích: đăng nhập `quanly`/`nhanvien`, quyền, mở đơn cũ | **Đạt.** Bộ xác thực 49/49, tài khoản 42/42, đơn quản trị 90/90 chạy trên đích: đăng nhập, quyền nhân viên/quản trị, chi tiết đơn với giá chốt và lịch sử |
| BS10 | Nạp lại vào database đã có dữ liệu; file hỏng giữa chừng; database sai collation; `sqlcmd` vào database đã nạp; giả SSMS | **Đạt.** Đã có dữ liệu: từ chối (mã 2), báo "60 sản phẩm, 9 đơn", không đổi gì. File hỏng (CHECK `SoSao` sai ở lô 145/148): báo lỗi đúng lô/dòng, hoàn tác, database còn 0 đối tượng; nạp lại bằng file đúng thành công. Sai collation: bộ nạp và file đều từ chối, hướng dẫn tạo lại. `sqlcmd` vào database đã nạp và kết nối mang tên SSMS: khối kiểm tra chặn |
| BS11 | Database thử có đơn A đặt 25 giờ trước (hạn giữ đã qua) và đơn B còn hạn; xuất, nạp sang database khác, để tác vụ Task Scheduler chạy khi website tắt | **Đạt.** Sau khi nạp, A và B giữ nguyên giờ gửi xử lý và hạn giữ gốc (A vẫn Chờ xác nhận, chưa bị hủy trong lúc chuyển). Tác vụ chạy lúc 22:04 hủy A với lý do quá 24 giờ, người thực hiện trống (tác vụ hệ thống), trả giữ đúng một dòng sổ kho `huy:<Id>`; B không bị đụng tới. Chạy lại script: hủy 0 đơn. Nhất quán 18/18 |
| BS12 | Bản checkout sạch (git worktree) → `setup-local.ps1` (chép DLL theo `.dll.refresh`) → `aspnet_compiler` → IIS Express → toàn bộ bộ kiểm thử trên database đích | **Đạt.** Biên dịch không lỗi. Xác thực 49/49, giỏ hàng 31/31, thư viện v1.1 35/35 (FreeTextBox, SqlDataAccess), liên hệ 51/51, đơn hàng 79/79, tài khoản 42/42, catalog quản trị 53/53, đơn quản trị 90/90, đánh giá 58/58, bộ lọc HTML 28/28 |

Ghi chú:

- Lần chạy đầu bộ tài khoản trên đích đạt 41/42: ca "admin cuối" viết khi chỉ có một quản trị viên, nay bộ demo có hai. Bộ kiểm thử đã sửa (tạm khóa quản trị viên khác trong ca đó rồi mở lại), chạy lại 42/42 trên đích và trên `GemWorld`.
- Bộ nạp không cần `sqlcmd`. Package NuGet trong bản checkout sạch được chép từ thư mục `packages/` có sẵn, thay cho bước Restore NuGet của Visual Studio (máy không có `nuget.exe`).
- File cuối commit trong `database/ban-giao/` được xuất lại sau hồi quy (16 bảng, 1007 dòng, nhật ký nhiều hơn do các lượt đăng nhập của bộ kiểm thử). Đã nạp thử vào database LocalDB mới và đối chiếu lại: 23/23 mục khớp.
- Các database thử (`GemWorld_NhanThu`, `GemWorld_BS11*`, `GemWorld_CuoiCung` và bản cài từ script trên LocalDB) đã xóa sau khi kiểm thử; database `GemWorld` không bị xóa hay reset.
- Trước khi chuyển máy có thể chạy `tests/sql/kiem-tra-nhat-quan.sql` trên nguồn để chắc dữ liệu đúng; sau khi nạp chạy lại trên đích.

## Tác vụ dọn đơn quá hạn (F10.03)

`scripts/tac-vu-het-han.ps1 -Cai` chạy thử `don-het-han.ps1` rồi đăng ký `\GemWorld\GemWorld - Don qua han giu`, lặp mỗi phút.

| Kiểm tra | Kết quả |
| --- | --- |
| Website tắt (IIS Express dừng), database có đơn quá hạn | Lượt chạy kế tiếp của tác vụ hủy đơn và trả giữ một lần (BS11) |
| Chạy lại, chạy chồng | Hủy 0 đơn; lượt trùng bị Task Scheduler bỏ qua (`IgnoreNew`) |
| Máy/SQL dừng rồi chạy lại | Hạn giữ lưu bền trong SQL; tác vụ có `StartWhenAvailable` nên chạy bù, đơn tồn đọng được dọn ở lượt đầu |
| Trên database `GemWorld` (localhost) | Mỗi phút ghi `OK Đã hủy 0 đơn...` vào `%LOCALAPPDATA%\GemWorld\don-het-han.txt`; `-KiemTra` báo lần chạy cuối, lần tới và kết quả |
| LocalDB | Không chạy được từ Task Scheduler (lỗi khởi động instance LocalDB ngoài phiên đăng nhập); đã ghi giới hạn trong `database/README.md` |

Phát hiện khi kiểm thử: chạy ẩn qua `conhost --headless` thì Task Scheduler luôn nhận mã thoát 0 dù script lỗi. Đã thêm `-GhiTrangThai` cho `don-het-han.ps1` để ghi kết quả thật; `-KiemTra` đọc tệp này và báo lỗi nếu lượt cuối không `OK`.
