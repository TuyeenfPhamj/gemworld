# Database GemWorld

Script SQL chạy trên SQL Server, database riêng `GemWorld`. Dùng SSMS, SQL Server Object Explorer hoặc `sqlcmd`.

File SQL lưu UTF-8 có BOM. Khi chạy bằng `sqlcmd`, thêm `-f 65001` để tiếng Việt không bị lỗi mã hóa:

```powershell
sqlcmd -S localhost -E -C -f 65001 -b -i database\001_catalog_schema.sql
sqlcmd -S localhost -E -C -f 65001 -b -i database\002_catalog_procedures.sql
sqlcmd -S localhost -E -C -f 65001 -b -i database\003_catalog_seed.sql
```

Database được tạo với collation `Vietnamese_100_CI_AS` cố định, không phụ thuộc collation mặc định của SQL Server trên từng máy.

Sau khi chạy đủ script, `demo/001_prepare_demo.sql` tạo 5 tài khoản quản trị và đơn mẫu (mục Dữ liệu demo). Không dùng bộ demo thì tạo tài khoản quản trị đầu tiên bằng `scripts/tao-tai-khoan.ps1` (xem `docs/auth-verification.md`).

`-E` đăng nhập Windows; dùng SQL Authentication thì thay bằng `-U <user> -P <mật khẩu>` (không lưu mật khẩu vào file trong repo). Script đã tự bật `QUOTED_IDENTIFIER` và `ANSI_NULLS` cần cho index có điều kiện.

## Các file hiện có

| File | Nội dung |
| --- | --- |
| `001_catalog_schema.sql` | Tạo database nếu chưa có; bảng `DANH_MUC`, `LOAI_DA`, `SAN_PHAM`, `ANH_SAN_PHAM` và ràng buộc giá, tồn, lượng giữ, hàng độc bản |
| `002_catalog_procedures.sql` | `sp_DanhMuc_DanhSachCongKhai`, `sp_LoaiDa_DanhSachCongKhai`, `sp_SanPham_DanhSach`, `sp_SanPham_ChiTiet` |
| `003_catalog_seed.sql` | 6 danh mục, 9 loại đá, 60 sản phẩm |
| `027_catalog_images.sql` | Nội dung ảnh sản phẩm (237 ảnh, 3–6 ảnh mỗi sản phẩm, JPEG 1200 × 1200), tạo tự động từ `anh-san-pham/` |
| `004_accounts_schema.sql` | `TAI_KHOAN`, `NHAT_KY_HE_THONG`, ma trận quyền `QUYEN` + `VAI_TRO_QUYEN` (dữ liệu quyền mặc định) |
| `022_session_cart_procedures.sql` | Đọc giá, tồn bán, trạng thái của sản phẩm trong giỏ (XML); giỏ nằm trong Session, không có bảng riêng |
| `005_accounts_procedures.sql` | Đăng nhập, danh tính, hồ sơ, đổi mật khẩu, tạo tài khoản, đọc ma trận quyền, ghi nhật ký |
| `010_admin_catalog_procedures.sql` | Nới `SAN_PHAM.MoTa` lên `nvarchar(4000)` cho database cũ; đọc/lưu mô tả sản phẩm soạn bằng FreeTextBox (kiểm tra `RowVersion`, ghi nhật ký). Chạy sau 005 |
| `028_store_info.sql` | `THONG_TIN_CUA_HANG` (một dòng): địa chỉ, điện thoại, giờ mở cửa, phí giao hàng cho đơn mới (`PhiGiaoHang`, mặc định 30.000đ) và các kênh Email/Zalo/Facebook/bản đồ; kênh để `NULL` thì website không hiển thị. Chạy lại không ghi đè thông tin đã sửa |
| `007_orders_schema.sql` | `DON_HANG` (mã `DH000001` sinh từ Id, mã chống gửi lặp + mã băm nội dung, SHA-256 khóa tra cứu, hạn giữ UTC = gửi xử lý + 24 giờ, tổng đã thu/đã hoàn), `CHI_TIET_DON_HANG` (bản chụp mã, tên, thông số, đơn giá), `LICH_SU_DON_HANG` (mã thao tác duy nhất). Gồm luôn index duy nhất của mã đơn nên không cần file 025 |
| `023_stock_payments_returns_schema.sql` | `BIEN_DONG_TON_KHO` (sổ tồn/giữ, mã tham chiếu chống ghi lặp; bút toán đầu kỳ một lần cho sản phẩm chưa có sổ), `GIAO_DICH_THANH_TOAN`, `YEU_CAU_HOAN_HANG` |
| `008_orders_procedures.sql` | Đặt đơn COD nguyên khối, chuyển trạng thái (gửi xử lý, xác nhận, xuất kho, hoàn thành, hủy), sửa đơn chưa xác nhận (đơn nháp được để trống dòng), dọn đơn quá hạn giữ 24 giờ; kiểm tra quyền trong SQL (`fn_QuanTri_CoQuyen`) |
| `026_stock_payments_returns_procedures.sql` | Thu/hoàn tiền không vượt mức, yêu cầu – duyệt – nhận hàng hoàn (chỉ cộng tồn khi hàng đạt kiểm tra), điều chỉnh tồn từ quản trị. Đơn đã lưu trữ không nhận thêm tiền hay yêu cầu hoàn |
| `011_admin_catalog_crud.sql` | Quản trị danh mục (danh sách/thêm/sửa/xóa khi chưa có sản phẩm), sản phẩm (danh sách lọc, thêm với tồn đầu kỳ, sửa, lưu trữ cần quyền xóa, xóa bản ghi thử chưa có lịch sử hay đánh giá; hiển thị cần ≥ 3 ảnh) và ảnh (thêm nội dung đã chuẩn hóa, tối đa 8, xóa/đổi thứ tự/ảnh chính, đọc cho khu quản trị). Chạy sau 008 và 023 |
| `016_admin_orders_procedures.sql` | Đơn tại cửa hàng (F07): tạo đơn nháp có mã chống gửi lặp (chưa giữ tồn), xóa nháp thử chưa phát sinh giao dịch, lưu trữ/bỏ lưu trữ đơn đã kết thúc (chặn khi còn tiền chưa hoàn hoặc đang hoàn hàng), cấp lại khóa tra cứu (chỉ nhận SHA-256). Gửi xử lý, xác nhận, giao, hủy, thu/hoàn, hoàn hàng gọi lại 008/026. Chạy sau 026 |
| `017_admin_orders_queries.sql` | Truy vấn vận hành đơn: danh sách tìm theo mã/tên/điện thoại, lọc trạng thái/ngày (giờ Việt Nam)/lưu trữ kèm số đơn từng nhóm; chi tiết (dòng, lịch sử, thu/hoàn, hoàn hàng); tìm và đọc sản phẩm đang bán để soạn đơn. Tự dọn đơn quá hạn giữ trước khi đọc |
| `019_reviews_schema.sql` | `DANH_GIA` (F08): sao 1–5, tên, nội dung văn bản thuần, phản hồi của cửa hàng, trạng thái chờ duyệt/đã duyệt/đã ẩn, nguồn (dữ liệu mẫu hoặc cửa hàng nhập), gắn dòng đơn đã mua (mỗi dòng một bài), mã nhận diện cho dữ liệu mẫu |
| `020_reviews_procedures.sql` | Đọc công khai (chỉ bài đã duyệt: điểm trung bình, phân bố sao, phân trang); quản trị: danh sách lọc, chi tiết, thêm/sửa (sửa lời khách bắt buộc lý do, ghi trước/sau vào nhật ký), duyệt/ẩn, xóa (bài gắn đơn đã mua chỉ được ẩn) |
| `021_reviews_seed.sql` | 180 đánh giá mẫu: mọi sản phẩm có ít nhất một bài đã duyệt, kèm 4 bài chờ duyệt và 3 bài đã ẩn. Chạy lại không nhân bản (theo `MaNhanDien`) |
| `024_admin_dashboard_procedures.sql` | Số liệu bảng điều khiển: sản phẩm đang bán/chưa bán/sắp hết/hết hàng, đơn theo trạng thái và sắp hết hạn giữ, đơn và tiền theo ngày giờ Việt Nam, 8 đơn mới nhất, sản phẩm cần nhập thêm, đánh giá chờ duyệt. Chạy sau 019 |
| `013_admin_accounts_procedures.sql` | Quản trị tài khoản: danh sách tìm/lọc/phân trang (không trả mã băm), tạo, sửa/đổi vai trò, đặt lại mật khẩu, khóa/mở/lưu trữ/khôi phục, xóa tài khoản thử chưa có lịch sử; bảo vệ admin hoạt động cuối bằng khóa ứng dụng; đổi quyền/khóa tăng `PhienBanXacThuc`. Chạy sau 008 |
| `009_order_lookup_procedures.sql` | Tra cứu đơn cho khách theo SHA-256 của khóa trong liên kết; không trả người thao tác hay ghi chú nội bộ |
| `demo/001_prepare_demo.sql` | Bộ demo (F10): 5 tài khoản quản trị, 8 đơn đủ trạng thái, 2 đánh giá của khách đã mua. Chạy sau 024 |
| `ban-giao/gemworld-day-du.sql` | File cài đặt đầy đủ (schema + procedure + toàn bộ dữ liệu) do `scripts/xuat-csdl.ps1` tạo; nạp bằng SSMS (Execute) hoặc `nap-csdl.cmd`. Không sửa tay |

## Thứ tự chạy

Số file thể hiện module sở hữu, không phải thứ tự sắp xếp theo tên. Thứ tự đúng khi đủ module:

```text
001 → 002 → 003 → 027 → 028 → 004 → 005 → 022 → 007 → 023 → 008 → 026 → 009 → 011 → 010 → 013 → 016 → 017 → 019 → 020 → 021 → 024 → demo/001
```

Chỉ chạy các file đang có trong thư mục; bảng trên được cập nhật cùng pull request thêm script mới. File `025` trong kế hoạch không cần: mã đơn và index duy nhất đã nằm trong `007`. Cần SQL Server 2017 trở lên (`CREATE OR ALTER`, `STRING_AGG`).

Cách nhanh hơn trên máy mới: nạp **một file** `ban-giao/gemworld-day-du.sql` bằng `nap-csdl.cmd` (mục dưới), không cần chạy từng script.

## Dữ liệu demo (`demo/001_prepare_demo.sql`)

Chạy sau 024. Thêm phần còn thiếu, không ghi đè dữ liệu vận hành; chạy lại không nhân bản.

| Nhóm | Bộ demo | Ghi chú |
| --- | --- | --- |
| Danh mục / sản phẩm / ảnh | 6 / 60 / 237 | Từ 003, 027 (vượt mức tối thiểu 4/16) |
| Tài khoản | 2 quản trị viên (`quanly`, `quocbao`) + 3 nhân viên (`nhanvien`, `ngoctram`, `hoanglong`) | Chỉ có mã băm BCrypt trong SQL. Tài khoản đã có (theo tên đăng nhập) giữ nguyên mật khẩu, vai trò, trạng thái |
| Đơn hàng | 8: 1 nháp, 2 chờ xác nhận, 1 đã xác nhận, 1 đang giao, 2 hoàn thành (đã thu tiền), 1 đã hủy | Đi qua đúng procedure đặt, gửi xử lý, xác nhận, xuất kho, hoàn thành, hủy, thu tiền nên lịch sử, sổ kho, giao dịch, nhật ký khớp trạng thái. Nhận diện bằng `MaGuiLap` cố định: đơn đã có thì bỏ qua cả đơn |
| Đánh giá | 180 bài mẫu (021) + 2 bài của khách đã mua, gắn đơn hoàn thành | Mọi sản phẩm có bài đã duyệt; có bài chờ duyệt và đã ẩn |

- Hai đơn chờ xác nhận có hạn giữ 24 giờ tính từ lúc chạy script; quá hạn thì tác vụ dọn (mục dưới) tự hủy và trả hàng.
- Đơn web do script tạo có khóa tra cứu ngẫu nhiên không lưu lại; cần liên kết cho khách thì bấm cấp lại trong trang chi tiết đơn.
- Mật khẩu tài khoản demo không nằm trong repo. Máy phát triển lưu ở `scripts/tai-khoan-thu.local.json` (Git bỏ qua); đổi bằng trang Đổi mật khẩu, hoặc quản trị viên đặt lại trong trang Tài khoản.
- Kiểm tra tính nhất quán (tồn = sổ kho, lượng giữ = đơn đang giữ, tiền đơn = tổng dòng, thu/hoàn = giao dịch, mã băm ảnh...): `sqlcmd -S localhost -E -C -f 65001 -d GemWorld -i tests\sql\kiem-tra-nhat-quan.sql`, mọi dòng phải là `Đạt`.

## Chuyển sang máy khác: một file SQL đầy đủ

`ban-giao/gemworld-day-du.sql` chứa schema, procedure và **toàn bộ dữ liệu** tại lúc xuất: nội dung ảnh, mô tả HTML, tài khoản (mật khẩu đã băm), ma trận quyền, đơn, lịch sử, sổ kho, giao dịch, đánh giá, nhật ký. Id giữ nguyên; đơn tiếp theo có cùng mã như ở máy nguồn.

**Nạp trên máy nhận:**

1. Tạo `src/GemWorld.Web/ConnectionStrings.config` (`scripts/setup-local.ps1` chép từ bản mẫu), sửa `Data Source`, `Initial Catalog` (tên database muốn dùng) và cách đăng nhập. Website và bộ nạp dùng chung file này.
2. Chạy `nap-csdl.cmd` ở thư mục gốc repo (nhấp đúp hoặc chạy trong cmd/PowerShell). Bộ nạp:
   - in máy chủ, tên database và hỏi xác nhận (không in mật khẩu);
   - tạo database với collation `Vietnamese_100_CI_AS` nếu chưa có (tài khoản cần quyền tạo database; nếu không, nhờ quản trị SQL tạo database trống rồi chạy lại);
   - **từ chối** nếu database đã có bảng/procedure (kể cả GemWorld nạp lần trước): không xóa, không ghi đè, không nạp trùng;
   - chạy cả file trong một transaction; lỗi ở đâu thì hoàn tác, database vẫn trống;
   - đối chiếu số dòng, checksum từng bảng và mã băm từng ảnh với nguồn trước khi COMMIT.
3. Chạy website, đăng nhập bằng tài khoản của máy nguồn, cài tác vụ dọn đơn quá hạn (mục dưới).

Mã thoát của `nap-csdl.cmd`: 0 xong; 1 lỗi (đã hoàn tác); 2 từ chối (cấu hình, database không trống, sai collation); 3 người dùng không đồng ý. Chạy tự động không hỏi: `nap-csdl.cmd -KhongHoi`.

**Nạp bằng SSMS** (cách của bản phát hành trên `main`): kết nối SQL Server, **File → Open → File…** chọn `gemworld-day-du.sql`, bấm **Execute**. File tự tạo database `GemWorld` (collation `Vietnamese_100_CI_AS`) nếu chưa có rồi chuyển sang đó; hai lô này đánh dấu `GW:CHI-SSMS` và `nap-csdl.cmd` bỏ qua chúng. File tự chặn khi database không trống hoặc sai collation. Lỗi ở một lô: transaction bị hủy, lô chốt kế tiếp báo lỗi và bật `NOEXEC` nên SSMS không chạy tiếp, database vẫn trống. Muốn tên database khác thì sửa chữ `GemWorld` ở hai lô `GW:CHI-SSMS` và `Initial Catalog` cho giống nhau.

LocalDB: dùng `Data Source=(localdb)\MSSQLLocalDB;...;Encrypt=False` (LocalDB không nhận kết nối mã hóa từ `System.Data.SqlClient`).

**Xuất lại trên máy nguồn** (sau khi thêm/sửa dữ liệu): `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\xuat-csdl.ps1`. Nguồn là database trong `ConnectionStrings.config`; dữ liệu đọc trong một transaction SERIALIZABLE nên nhất quán giữa các bảng (thao tác ghi trên website chờ vài giây). Schema lấy từ các script trong thư mục này nên script phải khớp database đang chạy; `tests/chuyen-may/doi-chieu-nguon-dich.ps1` so schema, procedure và dữ liệu từng bảng giữa hai database.

**Sao lưu định kỳ** vẫn nên dùng backup của SQL Server (SSMS → Tasks → Back Up, hoặc `BACKUP DATABASE`); file `.bak` không commit vào repo. Ảnh nằm trong database nên không cần sao lưu thư mục ảnh riêng.

## Dọn đơn quá hạn giữ 24 giờ

`scripts/don-het-han.ps1` gọi `sp_DonHang_HetHanGiu` (đọc chuỗi kết nối từ `ConnectionStrings.config`, không nhận mật khẩu qua tham số). Tác vụ Windows Task Scheduler chạy script mỗi phút để đơn quá hạn được trả hàng cả khi không ai mở website; đặt đơn, xác nhận và tra cứu cũng tự dọn trước khi tính tồn.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tac-vu-het-han.ps1 -Cai       # cài (chạy thử một lần trước)
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tac-vu-het-han.ps1 -KiemTra   # lần chạy cuối, kết quả, lần tới
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\tac-vu-het-han.ps1 -Go        # gỡ
```

- Tác vụ `\GemWorld\GemWorld - Don qua han giu` chạy dưới tài khoản Windows đang dùng, ẩn cửa sổ (`conhost --headless`), không cần quyền quản trị, không lưu mật khẩu. Kết quả lần chạy cuối ghi ở `%LOCALAPPDATA%\GemWorld\don-het-han.txt`; `-KiemTra` đọc tệp này vì chạy ẩn thì Task Scheduler luôn thấy mã thoát 0.
- Mặc định tác vụ chỉ chạy khi tài khoản đang đăng nhập; máy tắt hay chưa đăng nhập thì chạy bù ngay khi có thể. Hạn giữ lưu trong SQL nên đơn tồn đọng vẫn được hủy đúng một lần. Muốn chạy cả khi chưa đăng nhập: mở PowerShell bằng quyền Administrator và thêm `-ChayKhiDangXuat`.
- LocalDB không chạy được từ Task Scheduler (instance LocalDB gắn với phiên đăng nhập); máy dùng LocalDB thì website vẫn tự dọn khi có truy cập, hoặc dùng SQL Server Express/Developer.
- Di chuyển thư mục repo thì chạy lại `-Cai`.
- Chạy tay một lần: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\don-het-han.ps1`.

## Ảnh sản phẩm

Ảnh lưu **nội dung** trong bảng `ANH_SAN_PHAM` (không lưu tệp trên web server), nên sao lưu hoặc chuyển máy chỉ cần database. Website đọc ảnh qua `AnhSanPham.ashx?id=`.

Thêm hoặc thay ảnh mẫu:

1. Đặt ảnh gốc vào một thư mục, đặt tên `<mã sản phẩm viết thường>-<thứ tự 1–8>.jpg/.png` (ảnh 1 là ảnh chính).
2. Chuẩn hóa: `powershell -ExecutionPolicy Bypass -File scripts/chuan-hoa-anh.ps1 -Nguon <thư mục> -Dich database/anh-san-pham` (JPEG vuông 1200 px, sản phẩm nằm giữa, cùng tỉ lệ).
3. Tạo lại SQL: `powershell -ExecutionPolicy Bypass -File scripts/tao-sql-anh-san-pham.ps1`, rồi chạy `027_catalog_images.sql`.

## Nguyên tắc

- Schema chỉ tạo phần còn thiếu; procedure dùng `CREATE OR ALTER`; seed nhận diện bằng mã cố định và không nhân bản khi chạy lại.
- Chạy lại seed không ghi đè giá, tồn kho, lượng giữ, trạng thái hoặc nội dung đã sửa trong quản trị.
- Không commit file `.mdf`, `.ldf`, `.bak`.
