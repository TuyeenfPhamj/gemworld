# Database GemWorld

Script SQL chạy trên SQL Server, database riêng `GemWorld`. Dùng SSMS, SQL Server Object Explorer hoặc `sqlcmd`.

File SQL lưu UTF-8 có BOM. Khi chạy bằng `sqlcmd`, thêm `-f 65001` để tiếng Việt không bị lỗi mã hóa:

```powershell
sqlcmd -S localhost -E -C -f 65001 -b -i database\001_catalog_schema.sql
sqlcmd -S localhost -E -C -f 65001 -b -i database\002_catalog_procedures.sql
sqlcmd -S localhost -E -C -f 65001 -b -i database\003_catalog_seed.sql
```

Database được tạo với collation `Vietnamese_100_CI_AS` cố định, không phụ thuộc collation mặc định của SQL Server trên từng máy.

Sau khi chạy 004–005, tạo tài khoản quản trị đầu tiên bằng `scripts/tao-tai-khoan.ps1` (xem `docs/auth-verification.md`).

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

## Thứ tự chạy

Số file thể hiện module sở hữu, không phải thứ tự sắp xếp theo tên. Thứ tự đúng khi đủ module:

```text
001 → 002 → 003 → 027 → 028 → 004 → 005 → 022 → 007 → 023 → 008 → 026 → 009 → 011 → 010 → 013 → 016 → 017 → 019 → 020 → 021 → 024 → demo
```

Chỉ chạy các file đang có trong thư mục; bảng trên được cập nhật cùng pull request thêm script mới. File `025` trong kế hoạch không cần: mã đơn và index duy nhất đã nằm trong `007`.

## Dọn đơn quá hạn giữ 24 giờ

`scripts/don-het-han.ps1` gọi `sp_DonHang_HetHanGiu` (đọc chuỗi kết nối từ `ConnectionStrings.config`, không nhận mật khẩu qua tham số). Đặt lịch chạy mỗi phút bằng Windows Task Scheduler để đơn quá hạn được trả hàng cả khi không ai mở website; đặt đơn, xác nhận và tra cứu cũng tự dọn trước khi tính tồn.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\don-het-han.ps1
```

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
