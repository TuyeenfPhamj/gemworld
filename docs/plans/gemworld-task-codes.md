# Bảng mã công việc GemWorld

Phiên bản bàn giao **01/12/2026**. Dùng bảng này để giao việc bằng mã; không cần chia lại các giai đoạn hoặc viết lại yêu cầu mỗi lần giao.

## Cách giao bằng mã

- **`F01` đến `F10`**: giao toàn bộ module/gói đã có trong kế hoạch, gồm các việc con của mã đó.
- **`F01.01`, `F01.02`…**: giao một việc cụ thể, không mặc nhiên giao cả module.
- **`P00`**: nền source trước F01. `P00.01` tạo repo đã xong; phần còn lại bắt đầu từ `P00.02`.
- Có thể gõ `F1` thay `F01`, `F4.3` thay `F04.03`; AI chuẩn hóa sang mã có hai chữ số khi báo cáo.
- Các mã con dùng **chung nhánh của module cha**. Không tạo hàng chục nhánh con nếu chưa được yêu cầu; kiểm tra và giữ công việc của người khác trên nhánh đó.
- Một việc con phải thỏa **phụ thuộc của module cha** trong bảng nhánh và các phụ thuộc riêng ở dòng của nó. Không nhận một mã để tự làm thêm mã khác chưa được giao; báo dependency thiếu trước phần bị chặn.
- Mã cha chỉ hoàn thành khi tất cả mã con đã đạt và có bằng chứng build/kiểm tra/tích hợp tương ứng. Viết xong file chưa đồng nghĩa đã nghiệm thu.

Ví dụ giao việc:

```text
Thực hiện P00.02 theo bộ bàn giao GemWorld.
Thực hiện F01.04; chỉ làm đúng việc này, kiểm tra dependency trước.
Thực hiện toàn bộ F03 trên nhánh features/session-cart.
Kiểm tra F04.05 và báo bằng chứng hết hạn giữ tồn sau 24 giờ.
Báo tiến độ F01: từng mã con, commit/PR, đã chạy gì và còn thiếu gì.
```

## Nhánh và phụ thuộc của module cha

| Mã cha | Phạm vi | Nhánh | Phụ thuộc trước khi triển khai |
| --- | --- | --- | --- |
| P00 | Nền source, cấu hình và quy trình Git | Khởi tạo main/develop theo kế hoạch | Nhận chỉ dẫn triển khai từ chủ dự án; repo trống đã có |
| F01 | Catalog và nền dữ liệu sản phẩm | `features/product-catalog` | P00 |
| F02 | Xác thực và phân quyền | `features/accounts-auth` | F01 |
| F03 | Giỏ hàng Session có số lượng | `features/session-cart` | F01; tích hợp CSRF chung khi F02.03 sẵn sàng |
| F04 | Checkout, đơn hàng và giao dịch tồn/tiền | `features/cod-orders` | F01, F02, F03 |
| F05 | Quản trị danh mục/sản phẩm, tổng quan | `features/admin-catalog` | F01, F02, F04 |
| F06 | Quản trị tài khoản | `features/admin-accounts` | F02 |
| F07 | Quản trị vận hành đơn hàng | `features/admin-orders` | F02, F04, F05 |
| F08 | Đánh giá và kiểm duyệt | `features/product-reviews` | F01, F02, F04, F07 |
| F09 | Liên hệ và điều hướng | `features/contact-form` | F01; điều hướng danh tính đồng bộ khi F02 sẵn sàng |
| F10 | Demo, kiểm tra tích hợp và bàn giao | `features/demo-acceptance` | F01–F09 |

Giữ thứ tự ở mục 9.3 của [kế hoạch tổng hợp](gemworld-implementation.md). Danh sách dưới đây chi tiết hóa công việc trong các gói đó, không thêm giai đoạn phát triển mới.

## Bảng mã việc cụ thể

Trạng thái ban đầu: **MỚI** = chưa bắt đầu; **XONG** = có bằng chứng đã thực hiện. Chỉ `P00.01` đã xong. Khi triển khai có thể dùng thêm `ĐANG LÀM`, `CHỜ KIỂM TRA`, `CHỜ MERGE`, `ĐÃ TÍCH HỢP`, `BỊ CHẶN: lý do` theo kế hoạch.

| Mã giao việc | Module / việc cụ thể | Đầu ra và điều kiện hoàn thành | Phụ thuộc riêng ngoài điều kiện module cha | Trạng thái |
| --- | --- | --- | --- | --- |
| P00.01 | Tạo repo mới | Repo TuyeenfPhamj/gemworld, Private, trống; đã xác minh bằng UI GitHub, không có file/commit | Không | XONG |
| P00.02 | Chuẩn bị checkout GemWorld | Checkout riêng, đúng remote, kiểm tra trạng thái/nhánh, không đụng repo PetDream; giữ mọi thay đổi mới nếu repo đã có người làm | P00.01 | XONG |
| P00.03 | Dựng solution và dependency | GemWorld.sln dạng Web Site net48, src/GemWorld.Web, DAO_CoSo, packages.config, NuGet.Config, DLL refresh; đường dẫn tương đối đúng; **v1.1:** thêm `lib/FreeTextBox.dll` 3.1.6 và `lib/SqlDataAccess.dll` 1.0.0.0 (nguồn LTWEB, SHA-256, giấy phép) qua `Bin/*.dll.refresh`; kiểm chứng trên .NET 4.8 | P00.02 | XONG (v1.1: 2 DLL qua `lib/` + `Bin/*.dll.refresh`, SHA-256 trong `lib/README.md`) |
| P00.04 | Tạo khung trang khách/quản trị | Site.master, Admin.master, Default.aspx và CSS khung theo sapphire; chưa giả lập chức năng nghiệp vụ | P00.03 | XONG |
| P00.05 | Cấu hình và quản lý Git | Config mẫu không có bí mật, ignore, main/develop, plan chỉ develop, main-no-plans; commit docs/source tách, README theo nhánh không hỏng link | P00.03, P00.04 | XONG (giới hạn: repo Private gói Free không bật được branch protection) |
| P00.06 | Kiểm chứng khung | Restore/Build GemWorld và mở trang khung IIS Express; hướng dẫn máy khác, kết quả thật và giới hạn ghi rõ | P00.05 | XONG |
| F01.01 | Schema catalog | DANH_MUC, LOAI_DA, SAN_PHAM, ANH_SAN_PHAM; kiểu tiền/tồn/thông số, FK/UNIQUE/CHECK và migration chạy lại an toàn | Không | XONG |
| F01.02 | Procedure đọc và DAO sản phẩm | Đọc danh mục/danh sách/chi tiết qua ADO.NET; tìm tên/mã, lọc danh mục/đá/giá, sort, phân trang, tham số có kiểu; **v1.1:** DAO đi qua `DataAccess.SqlDataAccess`; rà lại DAO của F01–F03 đã làm | F01.01 | XONG (v1.1: mọi DAO đi qua `DataAccess.SqlDataAccess`) |
| F01.03 | Dữ liệu và asset sản phẩm | 4 danh mục, 16 sản phẩm, ảnh đúng nguồn, thông số/giá minh họa, font local/license; seed không đặt lại tồn đã phát sinh | F01.01 | XONG |
| F01.04 | Trang chủ và Bảng giá | Default.aspx, SanPham.aspx và control thẻ; SQL thật, theme mục 5.4, tìm/lọc/sort/phân trang và empty state dùng được | F01.02, F01.03 | XONG |
| F01.05 | Chi tiết sản phẩm | Gallery, thông số đúng loại, giá/tồn, hàng liên quan; hết hàng vẫn xem được; hàng ẩn trả đúng lỗi; điểm nối đánh giá dành cho F08 | F01.02, F01.03 | XONG |
| F01.06 | Kiểm tra catalog và ghi bằng chứng | Build, bộ lọc sai/rỗng/ID sai/SQL lỗi, dữ liệu không nhân khi nạp lại, responsive 390/768/1366; docs kiểm chứng | F01.04, F01.05 | XONG |
| F02.01 | Schema tài khoản và nhật ký nền | TAI_KHOAN admin/staff, username chuẩn hóa duy nhất, hash, phiên bản xác thực và NHAT_KY_HE_THONG | Không | XONG |
| F02.02 | Đăng nhập quản trị | `Admin/DangNhap.aspx` (đường dẫn riêng, trang khách không liên kết tới); login bằng username, BCrypt Enhanced, Forms Authentication, timeout và giới hạn thử; thông báo lỗi chung | F02.01 | XONG |
| F02.03 | Guard, principal và CSRF dùng chung | Kiểm tra quyền server trong pipeline/trang; token thao tác ghi; công bố API dùng chung; checkout khách vẫn ẩn danh | F02.02 | XONG |
| F02.04 | Hồ sơ, mật khẩu và đăng xuất | `Admin/HoSo.aspx`, `Admin/DoiMatKhau.aspx`, `Admin/DangXuat.aspx`; chỉ sửa hồ sơ bản thân; đổi mật khẩu tăng phiên bản; logout POST; phiên cũ mất hiệu lực | F02.03 | XONG |
| F02.05 | Kiểm tra xác thực/phân quyền | Sai mật khẩu, khóa/hết phiên, CSRF sai, truy cập URL/POST vượt quyền và hồi quy khách ẩn danh; ghi bằng chứng | F02.04 | XONG |
| F03.01 | Lõi giỏ Session | ID → số lượng; thêm/cộng/tăng/giảm/xóa; giới hạn món riêng lẻ bằng 1; giỏ không giữ tồn | Không | XONG |
| F03.02 | Đọc giá/tồn giỏ từ SQL | Procedure 022 và DAO/helper đọc danh sách XML, trả thông tin hiện tại; không tin giá từ client | F03.01 | XONG |
| F03.03 | Giao diện Giỏ hàng | GioHang.aspx, dòng hàng và tổng tạm tính; đổi lượng/xóa/giỏ rỗng/giá đổi/hết hàng; nối tới checkout | F03.02 | XONG |
| F03.04 | Tích hợp CSRF và kiểm tra giỏ | Dùng CSRF F02, giữ giỏ qua refresh trong phiên, nhập lượng sai bị chặn; minh bạch Session hết hạn | F03.03, F02.03 | XONG |
| F04.01 | Schema đơn và giao dịch | DON_HANG/chi tiết/lịch sử, snapshot, khóa tra cứu hash, chống lặp, deadline UTC, sổ tồn và cấu trúc thu/hoàn/hoàn hàng | Không | XONG |
| F04.02 | Transaction tạo đơn COD | Procedure/DAO tạo đơn ẩn danh, chốt giá/phí, kiểm tra tồn, giữ mọi dòng nguyên khối và idempotency; lỗi thì rollback | F04.01 | XONG |
| F04.03 | Checkout và tra cứu khách | DatHang.aspx và TraCuuDonHang.aspx; form nhận hàng, xác nhận giá/phí, liên kết khóa riêng/nút sao chép; không bắt đăng nhập, không lộ đơn khác | F04.02 | XONG |
| F04.04 | Hợp đồng chuyển trạng thái/tồn | Xác nhận/xuất/giao/hủy/sửa đơn trước xác nhận; nhật ký và tác động tồn một lần; công bố để F05/F07 gọi chung | F04.02 | XONG |
| F04.05 | Hết hạn giữ tồn sau 24 giờ | Procedure dọn quá hạn, trả giữ một lần, tranh chấp với xác nhận an toàn; script gọi procedure; restart không đổi deadline | F04.04 | XONG |
| F04.06 | Lõi thu tiền, hoàn tiền, nhận hoàn | Procedure/DAO giữ tiền độc lập vận chuyển, không thu/hoàn vượt; hoàn toàn đơn, chỉ cộng kho sau nhận/kiểm tra, không ghi lặp | F04.04 | XONG |
| F04.07 | Kiểm tra giao dịch SQL | Hai khách cùng tranh hàng, nhiều dòng thiếu tồn, gửi lặp, giá đổi, hủy/xuất/hoàn lặp, mốc 24 giờ, khóa tra cứu; kết quả SQL thật | F04.03, F04.05, F04.06 | XONG |
| F05.01 | CRUD Danh mục | DanhMuc.aspx/DanhMucSua.aspx, tìm/lọc/phân trang; xóa thật bản ghi thử chưa liên kết, chặn danh mục đang có hàng | Không | XONG |
| F05.02 | CRUD Sản phẩm | SanPham.aspx/SanPhamSua.aspx, thông số/giá/tồn/trạng thái; staff không xóa; điều chỉnh kho gọi hợp đồng F04; **v1.1:** mô tả dùng FreeTextBox, lọc HTML theo danh sách cho phép, hiển thị định dạng đã kiểm soát ở trang khách | F05.01, F05.03 | XONG |
| F05.03 | Upload và phục vụ ảnh | TaiAnhSanPham; JPEG/PNG 2MB, kiểm tra nội dung/kích thước, chuẩn hóa vuông 1200 px; **lưu nội dung vào ANH_SAN_PHAM** (không lưu tệp), 3–8 ảnh/sản phẩm; **v1.1:** dùng `FileUpload`, lưu nội dung vào `ANH_SAN_PHAM`, handler đọc từ DB | F05.01 | XONG |
| F05.04 | Tổng quan quản trị | Admin/Default.aspx và procedure 024 đọc số liệu catalog/đơn hiện có; không bịa số liệu hoặc phụ thuộc F08 chưa xong | F05.01 | XONG |
| F05.05 | Kiểm tra catalog quản trị | CRUD thật trên bản ghi thử, FK/lịch sử/tồn, upload sai/quá cỡ, gọi URL/POST sai quyền và giao diện theo style | F05.02, F05.04 | XONG |
| F06.01 | Danh sách và biểu mẫu tài khoản | TaiKhoan.aspx/TaiKhoanSua.aspx, tìm/lọc/phân trang, xem danh tính/role/trạng thái; không hiển thị hash | Không | XONG |
| F06.02 | Thêm/sửa/phân quyền | Procedure/DAO tạo hash và cập nhật role/thông tin; duy nhất username, thu hồi ticket khi đổi quyền | F06.01 | XONG |
| F06.03 | Khóa/mở/xóa và admin cuối | Xóa thật account thử không có lịch sử hoặc khóa/lưu trữ theo điều kiện; luôn còn admin hoạt động kể cả đồng thời | F06.02 | XONG |
| F06.04 | Kiểm tra quản trị tài khoản | Staff POST trực tiếp bị chặn, không tự tăng quyền; hai admin thao tác đồng thời; ticket cũ bị thu hồi; ghi bằng chứng | F06.03 | XONG |
| F07.01 | Danh sách/chi tiết đơn quản trị | Tìm mã/tên/điện thoại, lọc ngày/trạng thái, phân trang; chi tiết dòng/snapshot/lịch sử/thu-hoàn | Không | XONG |
| F07.02 | CRUD đơn nháp và gửi xử lý | Tạo nháp, sửa dòng/địa chỉ, xóa nháp thử đủ điều kiện; gửi xử lý mới giữ tồn và bắt đầu hạn 24 giờ | F07.01 | XONG |
| F07.03 | Xác nhận và giao hàng | UI chuyển trạng thái đúng chuỗi, version còn hợp lệ; đơn quá hạn không xác nhận; gọi hợp đồng F04, không ghi tồn riêng | F07.02 | XONG |
| F07.04 | Hủy và lưu trữ đơn | Admin duyệt hủy; staff chỉ xử lý phần được duyệt; lý do/log, trả giữ một lần; không xóa vật lý đơn đã giao dịch | F07.03 | XONG |
| F07.05 | Giao diện thu/hoàn và nhận hàng hoàn | Admin ghi nhận tiền/duyệt hoàn; staff nhận hoàn sau duyệt; gọi F04.06, hiển thị tiền/tồn/lịch sử thống nhất | F07.03 | XONG |
| F07.06 | Kiểm tra đơn quản trị | Đủ CRUD nháp, quyền từng thao tác, giữ/xuất/hủy/hoàn không lặp, bản chụp đơn cũ còn nguyên; đối chiếu khách tra cứu | F07.04, F07.05 | XONG |
| F08.01 | Schema và truy vấn đánh giá | DANH_GIA và DAO/procedure; sao 1–5, nguồn/actor, FK khi có, chỉ bài duyệt tính số lượng/điểm trung bình | Không | XONG |
| F08.02 | Admin CRUD đánh giá | DanhGia.aspx/DanhGiaSua.aspx; đủ danh sách/thêm/sửa/xóa thử, tên/nội dung/nguồn/lý do chỉnh sửa, nhật ký | F08.01 | XONG |
| F08.03 | Duyệt/ẩn và tích hợp công khai | Staff duyệt/ẩn đúng quyền; cập nhật đánh giá ở chi tiết sản phẩm, điểm trung bình tính đúng; không tạo đăng ký khách | F08.02 | XONG |
| F08.04 | Kiểm tra đánh giá | Sao ngoài miền, nội dung XSS, bài chưa duyệt, ẩn/xóa/sửa và điểm công khai, quyền staff/admin; ghi bằng chứng | F08.03 | XONG |
| F09.01 | Trang liên hệ | LienHe.aspx, thông tin cửa hàng và tình trạng kênh tiếp nhận; chưa gửi email/lưu lời nhắn, không báo thành công giả | Không | XONG |
| F09.02 | Điều hướng và responsive hỗ trợ | Header/footer/menu, liên kết quay lại và trạng thái trống/lỗi nhất quán; đồng bộ link tài khoản khi F02 có | F09.01 | XONG |
| F10.01 | Dữ liệu demo tích hợp | Bộ 4/16/5/8/20, 16 bài duyệt phủ đủ hàng; 2 admin + 3 staff; trạng thái đơn/tồn/tiền nhất quán, seed chạy lại không reset | Không | XONG |
| F10.02 | Công cụ nạp mẫu và tài liệu chạy | Scripts + database/README + README IDE; connection local không secret; backup/restore DB và upload đã kiểm tra trên bản test; **v1.1:** xuất một file SQL schema + toàn bộ dữ liệu; `nap-csdl.cmd` đọc `ConnectionStrings.config`, không DROP DB có sẵn, dừng khi lỗi | F10.01 | XONG |
| F10.03 | Cài và kiểm tra tác vụ hết hạn | Windows Task Scheduler gọi hợp đồng F04.05 mỗi phút; web không có truy cập vẫn xử lý, restart dọn tồn đọng, có hướng dẫn cài/gỡ | F10.02 | XONG |
| F10.04 | Nghiệm thu xuyên suốt | Đủ 13 dòng trình diễn, KT01–KT12 và ca bổ sung 24 giờ, CRUD 5 module, responsive 390/768/1366, bằng chứng thật; **v1.1:** thêm BS01–BS12 và round-trip trên instance/database đích khác | F10.01, F10.03 | XONG |
| F10.05 | Release và gói bàn giao cuối | Nhánh release theo kế hoạch, kiểm tra main-no-plans, source/SQL/asset/docs/checklist/giới hạn; chỉ merge main khi được giao phát hành; **v1.1:** bàn giao source, file SQL cuối, bộ nạp, cấu hình mẫu, DLL kèm nguồn/version, biên bản đối chiếu | F10.04 | XONG 03/12/2026 (PR #18, Release v1.0; PR #20, Release v1.1 chạy bằng SSMS + Visual Studio) |

## Kết quả AI phải trả sau mỗi mã

```text
Mã đã nhận:
Phạm vi thực hiện:
Nhánh / commit nền:
Dependency đã đủ / còn thiếu:
File và SQL/asset thay đổi:
Kiểm tra đã chạy + kết quả:
Kiểm tra chưa chạy:
Commit / PR:
Trạng thái thật:
Lỗi còn lại và mã tiếp theo có thể nhận:
```

Khi cập nhật tiến độ, dùng bảng chuẩn này và mục 9 của kế hoạch trên `develop`. Không coi trạng thái trong bản ZIP cũ là trạng thái GitHub hiện tại; kiểm tra repo trước khi nhận việc. Không ghi “XONG” nếu chỉ mới tạo file hoặc chưa kiểm tra phần có ảnh hưởng dữ liệu/quyền.

## Nhật ký tiến độ

### P00 — nền source (01/12/2026)

- Checkout `D:\DUAN\gemworld`, remote `TuyeenfPhamj/gemworld`; repo trống trước khi làm, không đụng PetDream.
- Solution `GemWorld.sln` (Web Site net48, cổng 8089), `src/GemWorld.Web`, `DAO_CoSo`, `TaiNguyenTinh`, `BieuTuong`, `ThongTinCuaHang`, `Global.asax` map jQuery local.
- NuGet restore bằng `nuget.exe restore src/GemWorld.Web/packages.config -PackagesDirectory packages`: đủ 6 package đúng phiên bản; 5 `.dll.refresh` trỏ đúng `packages/`.
- `Site.master`, `Admin/Admin.master` (kiểu ArchitectUI, CSS tự viết), `Default.aspx`, `Admin/Default.aspx`; font WOFF2 + OFL, sprite Lucide + ISC.
- `Web.config` đọc `ConnectionStrings.config` (ignore); bản mẫu `ConnectionStrings.example.config`; `scripts/setup-local.ps1`.
- Build: `MSBuild GemWorld.sln /p:Configuration=Debug` → aspnet_compiler, 0 lỗi, 0 cảnh báo.
- IIS Express `http://localhost:8089/`: `/` và `/Admin/Default.aspx` trả 200, font `font/woff2`, header bảo mật có mặt; xem ở 1366/768/390 px, menu mobile và sidebar quản trị đóng/mở hoạt động, console không lỗi.
- Nhánh mặc định đổi sang `develop`. Bật branch protection/required check cho `main` bị GitHub từ chối (HTTP 403: repo Private cần GitHub Pro). Workflow `main-no-plans` vẫn chạy trên PR/push vào `main` nhưng không bắt buộc; khi release phải tự kiểm tra check này xanh trước khi merge.
- PR #1 (merge `de9f729`): đăng nhập/hồ sơ/đổi mật khẩu quản trị chuyển vào `/Admin`, trang khách không liên kết sang quản trị; thông tin cửa hàng Hạ Long, Quảng Ninh, 0962 392 723.
- Khu `/Admin` chưa có xác thực — thuộc F02.

### F01 — catalog (01/12/2026, nhánh `features/product-catalog`)

- SQL: `001_catalog_schema.sql`, `002_catalog_procedures.sql`, `003_catalog_seed.sql` (UTF-8 BOM, `QUOTED_IDENTIFIER ON`; chạy `sqlcmd -f 65001`).
- C#: `DAO_SAN_PHAM`, `BoLocSanPham`, `HienThiSanPham`, `DAO_CoSo.DocDuLieu`; control `Controls/TheSanPham.ascx`.
- Trang: `Default.aspx` (danh mục + 8 nổi bật), `SanPham.aspx` (tìm/lọc danh mục, loại đá, khoảng giá, còn hàng; sắp xếp; 12 sản phẩm/trang), `ChiTietSanPham.aspx?ma=` (gallery, thông số, cùng danh mục).
- Ảnh: 32 ảnh studio tạo bằng Codex image generation, ghi nguồn trong `docs/catalog-assets.md`.
- Bằng chứng: `docs/catalog-verification.md` (build, seed chạy lại, ràng buộc, 400/404/503, responsive 1366/768/390).
- Điểm nối: nút Thêm vào giỏ (`pnl_mua`) chờ F03; đánh giá (`ph_danhgia`) chờ F08. Tạm thời trang chi tiết có nút gọi đặt hàng.
- Khác kế hoạch: bảng giá 12 sản phẩm/trang thay vì 10 để lưới 4/3/2 cột không lẻ dòng.

### F02 — xác thực và phân quyền (01/12/2026, nhánh `features/accounts-auth`)

- SQL: `004_accounts_schema.sql` (TAI_KHOAN, NHAT_KY_HE_THONG, QUYEN, VAI_TRO_QUYEN + ma trận mặc định), `005_accounts_procedures.sql`.
- C#: `XacThucTaiKhoan`, `PhanQuyen` (đọc ma trận từ SQL), `GioiHanDangNhap`, `TrangCoCsrf`, `TrangQuanTri`, `DAO_TAI_KHOAN`; guard trong `Global.asax.cs`; `Admin/Web.config`.
- Trang: `Admin/DangNhap.aspx`, `Admin/DangXuat.aspx` (POST), `Admin/HoSo.aspx`, `Admin/DoiMatKhau.aspx`, `Admin/Loi.aspx`, `Loi.aspx`.
- Công cụ: `scripts/tao-tai-khoan.ps1` (BCrypt đúng thư viện website).
- Bằng chứng: `docs/auth-verification.md`, 49/49 ca HTTP tự động đạt.
- API cho module sau: `TrangQuanTri.YeuCauQuyen("ma.quyen")`, `PhanQuyen.Co(nguoiDung, "ma.quyen")`, `TrangCoCsrf.LayToken/TokenHopLe` cho biểu mẫu HTML thường; mã quyền trong bảng `QUYEN`.
- Collation database cố định `Vietnamese_100_CI_AS` trong 001 (máy phát triển có collation server Japanese_CI_AS).

### F01 bổ sung — ảnh trong database (02/12/2026, nhánh `features/product-catalog`)

- `ANH_SAN_PHAM` lưu nội dung ảnh (`NoiDung varbinary`, kiểu, kích thước, SHA-256), tối đa 8 ảnh/sản phẩm; bảng cũ chỉ có đường dẫn được tạo lại trong 001.
- `027_catalog_images.sql` (tạo bởi `scripts/tao-sql-anh-san-pham.ps1` từ `database/anh-san-pham/`): 64 ảnh, 4 ảnh mỗi sản phẩm, JPEG 1200 px đã chuẩn hóa căn giữa bằng `scripts/chuan-hoa-anh.ps1`.
- `AnhSanPham.ashx` phục vụ ảnh sản phẩm đang hiển thị, ETag + cache theo phiên bản; bỏ thư mục `Images/products`.
- Nguồn ảnh: đã thử nguồn mạng có giấy phép (Openverse) nhưng không đủ 3–8 góc đồng đều cho cùng một món; ảnh tạo bằng Codex theo quy tắc dự phòng của chủ dự án (`docs/catalog-assets.md`).
- F05 (upload ảnh) phải ghi vào cùng bảng, không lưu tệp trong `App_Data/Uploads`; F10 gộp toàn bộ SQL kể cả ảnh vào một file cài đặt.

### F03 — giỏ hàng Session (02/12/2026, nhánh `features/session-cart`)

- SQL: `022_session_cart_procedures.sql` (`sp_GioHang_Doc` nhận XML, `sp_GioHang_SanPhamTheoMa`).
- C#: `GioHangPhien` (Session: Id, số lượng, giá đã xem), `GioHangHienTai` (ghép giá/tồn/trạng thái SQL, tự giảm số lượng vượt tồn, cờ đổi giá/hết hàng/ngừng bán), `DAO_GIO_HANG`.
- Trang: nút Thêm vào giỏ ở `ChiTietSanPham.aspx` (chọn số lượng, món độc bản tối đa 1, hàng thường tối đa 10/dòng và không vượt tồn bán), `GioHang.aspx` (tăng/giảm/xóa/xóa hết, đồng ý giá mới, tóm tắt kèm phí giao 30.000đ), số lượng trên icon giỏ ở header.
- Mọi thao tác ghi là POST có CSRF (`TrangCoCsrf` của F02) rồi chuyển hướng (PRG).
- Hợp đồng cho F04: `GioHangHienTai.Nap(Session)`, `SanSangDat`, `GiaDaXem` từng dòng; `GioHangPhien.XoaHet` sau khi đặt thành công.
- Bằng chứng: `docs/cart-verification.md`; `tests/http/kiem-tra-gio-hang.py` 31/31 đạt; hồi quy F02 49/49.
- Nút “Tiến hành đặt hàng” trỏ `DatHang.aspx` (F04).

### Cập nhật v1.1 (02/12/2026)

- Đọc `GemWorld_Yeu_cau_cap_nhat_v1.1.docx` và `LTWEB.rar`; ghi vào mục 1.5, 2.1 và 13.5 của kế hoạch.
- P00.03 và F01.02 mở lại (ĐANG LÀM) vì phải thêm `FreeTextBox.dll`, `SqlDataAccess.dll` và chuyển DAO F01–F03 sang `DataAccess.SqlDataAccess`.
- Dữ liệu catalog: chủ dự án yêu cầu 6–8 danh mục, mỗi danh mục 8–20 sản phẩm, mỗi sản phẩm 3–8 ảnh (ưu tiên ảnh lấy từ mạng); đang thực hiện trên `features/product-catalog`.

### Bổ sung dữ liệu catalog (02/12/2026, nhánh `features/product-catalog`)

- 6 danh mục / 60 sản phẩm / 237 ảnh (mỗi sản phẩm 3–6 ảnh, nội dung ảnh trong `ANH_SAN_PHAM`). Thêm danh mục `nhan-cuoi`, `lac-tay`; loại đá `tanzanite`, `onyx`.
- Ảnh 40 sản phẩm lấy từ trang Sophia Jewelers và Kinn; 4 viên đá rời tạo bằng Codex vì nguồn mạng không đạt độ nét/đồng đều. Nguồn từng mã ghi trong `docs/catalog-assets.md`.
- Menu danh mục đầu trang/footer đọc từ DB (`MenuDanhMuc`), F05 gọi `MenuDanhMuc.LamMoi()` sau khi sửa danh mục.
- Bộ dữ liệu tối thiểu 4/16 của đặc tả vẫn thỏa (vượt mức); bộ đánh giá 20 bài (F08/F10) cần phủ đủ sản phẩm theo quy định khi làm.

### Tích hợp 2 thư viện v1.1 (02/12/2026, nhánh `features/v11-thu-vien`)

- `lib/FreeTextBox.dll` 3.1.6.34851 và `lib/SqlDataAccess.dll` 1.0.0.0 chép nguyên từ LTWEB, tham chiếu qua `Bin/*.dll.refresh`; nguồn, SHA-256, cách dùng trong `lib/README.md`.
- YC-02: `DAO_CoSo` gọi `SqlDataAccess.ExecuteDataset/ExecuteNonQuery/ExecuteScalar` (StoredProcedure) và có `GiaoDich` dùng overload `SqlTransaction`; bỏ `SqlCommand`/`SqlDataReader` tự viết trong `DAO_SAN_PHAM`, `DAO_TAI_KHOAN`.
- YC-01: `Admin/MoTaSanPham.aspx` soạn mô tả bằng `FTB:FreeTextBox` (DropDownList + RequiredFieldValidator `InitialValue` theo mẫu LTWEB), lọc HTML bằng `HtmlAnToan` khi lưu và khi hiển thị, kiểm tra `RowVersion`, ghi nhật ký; quyền `sanpham.sua`. `database/010_admin_catalog_procedures.sql` nới `SAN_PHAM.MoTa` lên `nvarchar(4000)`.
- FreeTextBox 2006 không nhận ra trình duyệt hiện tại: `TrinhSoanThao.BatCheDoSoanThao` + `Scripts/ftb-tuong-thich.js`; đã thử soạn đậm/danh sách và lưu trên Edge (Chromium).
- Request validation: chỉ control soạn thảo tắt; HTML ở ô khác trả 400.
- Bằng chứng: `tests/http/kiem-tra-thu-vien.py` 35/35 (BS01–BS03), `tests/unit/kiem-tra-html-an-toan.ps1` 28/28; hồi quy F02 49/49, F03 31/31.
- `GiaoDich` chưa có nghiệp vụ dùng (sẽ dùng ở F04/F05 khi có đơn hàng).

### F09 Liên hệ và điều hướng (02/12/2026, nhánh `features/contact-form`)

- `LienHe.aspx`: địa chỉ, điện thoại, giờ mở cửa, kênh liên hệ đọc từ `THONG_TIN_CUA_HANG` (`database/028_store_info.sql`, chạy sau 027); kênh `NULL` không hiển thị. Không có biểu mẫu, ghi rõ website chưa nhận lời nhắn (không báo thành công giả).
- `ThongTinCuaHang` đọc SQL qua `DAO_CUA_HANG` (lưu đệm 5 phút, giữ bản gần nhất khi DB lỗi, không bịa số); phí giao vẫn là hằng số nghiệp vụ.
- Điều hướng: `DieuHuong` chỉ hiện Tra cứu đơn/Đặt hàng khi trang F04 có; giỏ có nút gọi đặt hàng trước F04; menu điện thoại có mục gọi; trang lỗi thống nhất (IIS `httpErrors` cho 404 tĩnh, thêm nút về trang chủ/bảng giá/liên hệ). Phía khách không có tài khoản nên không có link tài khoản (khu quản trị tách riêng theo yêu cầu chủ dự án).
- Sửa kèm: trang 404 `.aspx` bị cắt cụt do `Page.Session` (đổi sang `Context.Session`); trang 403 quản trị và 503 đăng nhập đặt `TrySkipIisCustomErrors`.
- Bằng chứng: `docs/contact-verification.md`; `tests/http/kiem-tra-lien-he.py` 51/51; hồi quy F02 49/49, F03 31/31 (cập nhật điều kiện nút đặt hàng), v1.1 35/35, bộ lọc HTML 28/28.

### F04 Đơn hàng COD (02/12/2026, nhánh `features/cod-orders`)

- SQL: `007` (đơn, dòng chốt giá, lịch sử; mã `DH000001` và index duy nhất nên bỏ `025`), `023` (sổ tồn/giữ có mã tham chiếu chống ghi lặp + đầu kỳ một lần, thu/hoàn, hoàn hàng), `008` (đặt đơn nguyên khối, chuyển trạng thái, sửa đơn chưa xác nhận, dọn hết hạn 24 giờ), `026` (thu/hoàn tiền, yêu cầu–duyệt–nhận hoàn, điều chỉnh kho), `009` (tra cứu theo SHA-256 khóa). Quyền kiểm tra trong SQL theo `VAI_TRO_QUYEN`. Phí giao chuyển vào `THONG_TIN_CUA_HANG.PhiGiaoHang` (`028`).
- Hợp đồng cho F05/F07: `DAO_DON_HANG` (`ChuyenTrangThai`, `CapNhatChuaXacNhan`, `GhiThanhToan`, `YeuCauHoan`, `DuyetHoan`, `NhanHoan`, `HetHanGiu`), `DAO_QUAN_TRI_SAN_PHAM.DieuChinhTon`, mã kết quả `KetQuaDonHang`.
- Trang khách: `DatHang.aspx` (bản chụp dòng/giá + mã chống lặp trong ViewState, validator kiểu LTWEB + kiểm tra server), `DatHangThanhCong.aspx` (liên kết riêng, nút sao chép), `TraCuuDonHang.aspx` (no-store, no-referrer, 30 lượt/5 phút/IP). Script `scripts/don-het-han.ps1` cho tác vụ mỗi phút (F10 cài Task Scheduler).
- Sửa kèm: validator trình duyệt của WebForms trước đây không chạy (jQuery nạp sau script validation) — hai master nạp jQuery trong `<head>`.
- Bằng chứng: `docs/order-verification.md`; `tests/http/kiem-tra-don-hang.py` 79/79 (KT02–KT07, KT09, mốc 24 giờ, thu/hoàn, hoàn hàng, sổ kho); hồi quy F02 49/49, F03 31/31, v1.1 35/35, F09 51/51, bộ lọc HTML 28/28.

### F06 Quản trị tài khoản (02/12/2026, nhánh `features/admin-accounts`)

- SQL `013_admin_accounts_procedures.sql`: danh sách tìm (nguyên văn)/lọc/phân trang không trả mã băm; tạo (dùng lại `sp_TaiKhoan_Tao`), sửa/đổi vai trò, đặt lại mật khẩu, khóa/mở/lưu trữ/khôi phục, xóa tài khoản thử chưa có lịch sử (`fn_TaiKhoan_CoLichSu`). Quyền `taikhoan.quanly` kiểm tra trong SQL; khóa ứng dụng `GemWorld.AdminCuoi` bảo đảm luôn còn admin hoạt động khi thao tác đồng thời; đổi quyền/mật khẩu/khóa/lưu trữ tăng `PhienBanXacThuc`.
- Trang `Admin/TaiKhoan.aspx` (GridView, bộ lọc GET, phân trang) và `Admin/TaiKhoanSua.aspx` (validator kiểu LTWEB + kiểm tra server, PRG, `RowVersion`); không tự thao tác lên chính mình.
- Bằng chứng: `docs/account-verification.md`; `tests/http/kiem-tra-tai-khoan.py` 42/42 (KT08, thu hồi phiên, admin cuối, hai admin khóa nhau đồng thời); hồi quy F02 49/49 (cập nhật ca trang Tài khoản giờ đã có), F03 31/31, F04 79/79 (ca điều chỉnh kho tự tạo lượng giữ), v1.1 35/35, F09 51/51, bộ lọc HTML 28/28.
- Ngoài phạm vi: màn hình sửa ma trận quyền theo vai trò (đang đọc từ `VAI_TRO_QUYEN`, sửa bằng SQL).

### F05 Quản trị danh mục/sản phẩm và tổng quan (02/12/2026, nhánh `features/admin-catalog`)

- SQL `011_admin_catalog_crud.sql` (danh mục, sản phẩm, ảnh; quyền kiểm tra trong SQL) và `024_admin_dashboard_procedures.sql` (số liệu bảng điều khiển). Không cần file `012`.
- Trang `Admin/DanhMuc.aspx`, `DanhMucSua.aspx`, `SanPham.aspx`, `SanPhamSua.aspx` (GridView, bộ lọc GET, phân trang, validator kiểu LTWEB + kiểm tra server, PRG, RowVersion); `Admin/Default.aspx` số liệu thật; `Admin/Anh.ashx` ảnh cho khu quản trị.
- Ảnh: `FileUpload` → `TaiAnhSanPham` (JPEG/PNG ≤ 2 MB, chữ ký tệp, giải mã, 600–4096 px, xoay EXIF, nền trắng cho PNG trong suốt, cắt vuông 1200 px) → nội dung lưu vào `ANH_SAN_PHAM`; 3–8 ảnh, ≥ 3 ảnh mới bán được.
- Tồn kho: tạo mới ghi đầu kỳ; sau đó chỉ qua `DieuChinhTon` (F04). Mô tả FreeTextBox mở từ trang sửa sản phẩm; mục "Mô tả sản phẩm" bỏ khỏi menu.
- Bằng chứng: `docs/catalog-admin-verification.md`; `tests/http/kiem-tra-catalog-quan-tri.py` 53/53; hồi quy F02 49/49, F03 31/31, F04 79/79, F06 42/42, v1.1 35/35 (cập nhật ca menu), F09 51/51, bộ lọc HTML 28/28.

### F07 Vận hành đơn hàng (02/12/2026, nhánh `features/admin-orders`)

- SQL `016_admin_orders_procedures.sql` (tạo nháp tại cửa hàng, xóa nháp thử, lưu trữ, cấp lại khóa tra cứu) và `017_admin_orders_queries.sql` (danh sách, chi tiết, tìm/đọc sản phẩm). Không cần `018`. Hợp đồng F04 chỉnh: nháp được để trống dòng; đơn lưu trữ không nhận thu/hoàn hay yêu cầu hoàn.
- Trang `Admin/DonHang.aspx`, `TaoDonHang.aspx`, `ChiTietDonHang.aspx`; mọi giữ/xuất/trả tồn và thu/hoàn gọi `DAO_DON_HANG` (F04). Bảng điều khiển dẫn tới trang đơn.
- Sửa lỗi chữ Việt thành “?”: `sqlcmd` đọc qua pipe làm hỏng tiếng Việt và bộ kiểm thử liên hệ ghi ngược vào `THONG_TIN_CUA_HANG`. Đã khôi phục dữ liệu; mọi script kiểm thử dùng `tests/http/csdl.py` (đọc qua tệp UTF-8).
- Bằng chứng: `docs/order-admin-verification.md`; `tests/http/kiem-tra-don-quan-tri.py` 90/90; hồi quy F02 49/49, F03 31/31, F04 79/79, F05 53/53, F06 42/42, v1.1 35/35, F09 51/51, bộ lọc HTML 28/28.

### F08 Đánh giá sản phẩm và kiểm duyệt (02/12/2026, nhánh `features/product-reviews`)

- SQL `019_reviews_schema.sql`, `020_reviews_procedures.sql`, `021_reviews_seed.sql` (180 bài mẫu, cả 60 sản phẩm có bài đã duyệt; 4 chờ duyệt, 3 đã ẩn). Sản phẩm có đánh giá không xóa được (011); bảng điều khiển đếm bài chờ duyệt (024).
- Trang sản phẩm: dòng sao dưới tên và user control `Controls/DanhGiaSanPham.ascx` (chỉ bài đã duyệt, điểm, phân bố sao, phân trang). Quản trị: `Admin/DanhGia.aspx` (nhân viên duyệt/ẩn) và `Admin/DanhGiaSua.aspx` (quản trị viên thêm/sửa/xóa; sửa lời khách cần lý do, nhật ký trước/sau; gắn đơn đã giao).
- Bằng chứng: `docs/review-verification.md`; `tests/http/kiem-tra-danh-gia.py` 58/58; hồi quy F02 49/49, F03 31/31, F04 79/79, F05 53/53, F06 42/42, F07 90/90, v1.1 35/35, F09 51/51, bộ lọc HTML 28/28.

### F10 Demo, nghiệm thu và bàn giao (02/12/2026, nhánh `features/demo-acceptance`, PR #14)

- Demo `database/demo/001_prepare_demo.sql`: 2 admin (`quanly`, `quocbao`) + 3 staff (`nhanvien`, `ngoctram`, `hoanglong`) bằng mã băm BCrypt; 8 đơn (1 nháp, 2 chờ xác nhận, 1 đã xác nhận, 1 đang giao, 2 hoàn thành có thu tiền, 1 hủy) qua procedure nghiệp vụ; 2 đánh giá gắn đơn đã mua. Chạy lại không nhân bản. Catalog 6/60/237 ảnh và 180 đánh giá từ seed trước vượt bộ 4/16/20. Mật khẩu chỉ ở `scripts/tai-khoan-thu.local.json`.
- YC-03: `scripts/xuat-csdl.ps1` → `database/ban-giao/gemworld-day-du.sql` (schema/procedure gộp từ `database/` + toàn bộ dữ liệu giữ Id, reseed IDENTITY, tự đối chiếu số dòng/checksum/mã băm ảnh trong một transaction). Bộ nạp `nap-csdl.cmd` + `scripts/nap-csdl.ps1` đọc `ConnectionStrings.config`, tạo database nếu chưa có, từ chối database không trống, không DROP, không đưa mật khẩu vào tham số.
- F10.03: `scripts/tac-vu-het-han.ps1 -Cai/-KiemTra/-Go` (Task Scheduler mỗi phút, `conhost --headless`, tài khoản đang đăng nhập; kết quả thật ghi `%LOCALAPPDATA%\GemWorld\don-het-han.txt` vì conhost luôn trả 0). Đã cài trên máy phát triển, trỏ `GemWorld`. LocalDB không chạy được từ Task Scheduler.
- Công cụ: `tests/sql/kiem-tra-nhat-quan.sql` (18 quy tắc), `tests/chuyen-may/doi-chieu-nguon-dich.ps1`, `csdl.py` nhận `GW_MAY_CHU`/`GW_CSDL`, `setup-local.ps1` chép DLL theo `.dll.refresh`.
- Sửa kèm: admin.css (ô lưới co dưới bảng, ô tiền một cột < 480 px); ca admin cuối của `kiem-tra-tai-khoan.py` tạm khóa admin khác.
- Bằng chứng: `docs/demo-acceptance.md` (13 dòng trình diễn, KT01–KT12, 23 trang × 3 cỡ màn hình), `docs/data-transfer-verification.md` (BS04–BS12: round-trip sang LocalDB, 23/23 mục khớp; nạp lỗi/chạy lại; hạn giữ qua mốc chuyển máy; checkout sạch chạy đủ bộ kiểm thử trên database đích). Hồi quy trên `GemWorld`: 49, 31, 35, 51, 79, 42, 53, 90, 58, HTML 28 — tất cả đạt; nhất quán 18/18.
- F10.05 xong ngày 03/12/2026, xem mục "F10.05 Release 1.0" bên dưới.

### F10.05 Release 1.0 (03/12/2026, nhánh `release/1.0`, PR #18)

- Chủ dự án duyệt phát hành theo yêu cầu của trưởng nhóm: `main` (và file ZIP khách tải) chỉ chứa dự án thuần, không có kế hoạch, tài liệu hay file hướng dẫn.
- PR #17 (vào develop): `nap-csdl.cmd`, `database/demo/001_prepare_demo.sql`, `scripts/xuat-csdl.ps1` bỏ câu nhắc `database/README.md` (không có trên main); thứ tự cài đặt nằm ở biến `$ThuTu` trong `scripts/xuat-csdl.ps1`.
- `release/1.0` tách từ `main` (`6bfa193`), lấy cây file của develop `ef8fd67` rồi bỏ `docs/`, `tests/`, `database/README.md`, `lib/README.md`; `README.md` rút gọn còn 3 bước chạy, mẫu chuỗi kết nối và giấy phép tài nguyên. Code `src/`, `database/`, `scripts/`, `lib/*.dll` giống hệt develop. Một commit `8bc01c0`, merge `ea3deaf` (PR #18).
- Kiểm tra trước khi merge: `git archive` nhánh release thành ZIP, giải nén vào thư mục có dấu cách, `chay-gemworld.cmd -KhongHoi -Cong 8091` trên database mới `GemWorld_PhatHanh` (nạp và tự đối chiếu 6/60/237/5/9/182); trang chủ, bảng giá, chi tiết, ảnh, giỏ, liên hệ, tra cứu, đăng nhập quản trị 200, `/Admin/` 302, trang không có 404; `aspnet_compiler` toàn site 0 lỗi. Database thử đã xóa.
- Check `main-no-plans`: GitHub Actions bật nhưng repo chưa từng có lượt chạy nào (0 run, kể cả PR #18), nên đã chạy lệnh tương đương ở máy: `git ls-tree -r release/1.0 -- docs/plans` rỗng, `docs/` và `tests/` 0 tệp.
- GitHub Release **v1.0** (tag trỏ `ea3deaf` trên `main`). Nhánh mặc định đổi từ `develop` sang `main`, nên nút Download ZIP tải bản sạch. Repo đang ở chế độ Public.
- Quy trình phát hành của 1.0 đã được thay bằng quy trình 1.1 ở mục dưới.

### Release 1.1 (03/12/2026, nhánh `release/1.1`, PR #19 vào develop, PR #20 vào main)

- Chủ dự án chốt quy trình chạy cho người nhận, không dùng file `.cmd` hay câu lệnh nào: (1) tải ZIP nhánh `main`; (2) SSMS mở `database\ban-giao\gemworld-day-du.sql`, bấm Execute; (3) Visual Studio mở `GemWorld.sln`; (4) sửa `ConnectionStrings.config` cho đúng SQL Server; (5) chuột phải `Default.aspx` / `Admin/Default.aspx` → View in Browser.
- PR #19 (develop): file SQL chạy thẳng trong SSMS. Hai lô đánh dấu `-- GW:CHI-SSMS` tạo database `GemWorld` (Vietnamese_100_CI_AS) và `USE` nó; `SET NOEXEC OFF` ở đầu; sau mỗi `GO` từ mục 2 tới mục 5 có lô chốt `IF @@TRANCOUNT = 0 ... SET NOEXEC ON` để SSMS không chạy tiếp sau lỗi. `nap-csdl.ps1` bỏ qua lô `GW:CHI-SSMS`. Muốn tên database khác: sửa hai lô đó và `Initial Catalog`.
- `main` 1.1 chỉ còn: `src/`, `lib/*.dll`, `database/ban-giao/gemworld-day-du.sql`, `GemWorld.sln`, `NuGet.Config`, `README.md` 5 bước, các file cấu hình repo (`.editorconfig`, `.gitattributes`, `.gitignore`, workflow `main-no-plans`). Đã bỏ: các `.cmd`, `scripts/`, `database/migrations`, `database/demo`, `ConnectionStrings.example.config`, 5 file NuGet `.dll.refresh` (trỏ tới `packages/` không có, gây cảnh báo MSB3030; DLL đã nằm sẵn trong `Bin`).
- Ngoại lệ có chủ đích: `main` có `src/GemWorld.Web/ConnectionStrings.config` (force-add) với chuỗi mặc định `Data Source=localhost;Initial Catalog=GemWorld;Integrated Security=True;...` và mẫu tài khoản SQL/LocalDB trong chú thích, **không có mật khẩu**. Trên develop file này vẫn bị gitignore, mật khẩu thật chỉ nằm ở máy.
- Kiểm tra trước khi merge: ZIP giải nén vào thư mục có dấu cách, đổi tên database thử thành `GemWorld_VS`; SSMS 22 thật Execute → "đã nạp xong 16 bảng, 1008 dòng"; Visual Studio thật mở `GemWorld.sln`, File → View in Browser → `Default.aspx`, `SanPham.aspx`, `Admin/Default.aspx` 200, phiên `Application Name=GemWorld` nằm trên `GemWorld_VS`; MSBuild 0 cảnh báo, 0 lỗi. Lỗi giữa chừng → database vẫn trống; chạy lần hai → bị từ chối. Database thử đã xóa.
- `git ls-tree -r release/1.1 -- docs/plans` rỗng; cây `main` sau merge (`88a0052`) giống hệt `release/1.1`. GitHub Release **v1.1** (Latest) trỏ `88a0052`.
- Quy trình cho lần phát hành sau: tạo `release/<phiên bản>` từ `main`; lấy `src/`, `lib/*.dll`, `database/ban-giao/gemworld-day-du.sql` từ develop (xuất lại bằng `scripts/xuat-csdl.ps1` nếu database đổi); giữ `README.md`, `ConnectionStrings.config` của main; xóa lại `.dll.refresh` NuGet và `ConnectionStrings.example.config`; thử lại đúng 5 bước bằng SSMS + Visual Studio trước khi merge. Không merge thẳng develop vào main.
- Còn lưu ý: main không có công cụ đặt lại mật khẩu quản trị (README ghi mật khẩu do người bàn giao cung cấp); tác vụ hết hạn theo lịch (F10.03) không có trên main, đơn vẫn hết hạn khi đặt/xác nhận/tra cứu; tài liệu Word trên develop vẫn tả quy trình cũ bằng `.cmd`.
