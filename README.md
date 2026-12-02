# GemWorld

Website bán trang sức và đá quý: khách xem bảng giá, đặt hàng thanh toán khi nhận (COD) không cần tài khoản và theo dõi đơn bằng liên kết riêng; nhân viên và quản trị viên vận hành danh mục, sản phẩm, tài khoản, đơn hàng và đánh giá trong khu quản trị.

## Chạy nhanh trên máy mới (tải ZIP, một lệnh)

Cần có: Windows 10/11, **SQL Server 2017 trở lên** (Express, Developer hoặc LocalDB) và **IIS Express** (cài kèm Visual Studio, hoặc tải riêng "IIS 10.0 Express" của Microsoft). Không cần Visual Studio, không cần Restore NuGet: các DLL đã có sẵn trong `src/GemWorld.Web/Bin`, toàn bộ dữ liệu (sản phẩm, ảnh, tài khoản, đơn, đánh giá, nhật ký) nằm trong `database/ban-giao/gemworld-day-du.sql`.

1. Trên GitHub bấm **Code → Download ZIP**, giải nén ra một thư mục (vd. `D:\gemworld`).
2. Nhấp đúp **`chay-gemworld.cmd`**. Lần đầu script:
   - tạo `src\GemWorld.Web\ConnectionStrings.config` và mở bằng Notepad để sửa kết nối (mặc định: SQL Server `localhost`, đăng nhập Windows, database `GemWorld`). Lưu, đóng Notepad để chạy tiếp;
   - thử kết nối; sai thì báo cách sửa (sửa file rồi chạy lại `chay-gemworld.cmd`);
   - tạo database và nạp toàn bộ dữ liệu (chỉ khi database chưa có hoặc trống, không bao giờ xóa/ghi đè);
   - hỏi cài tác vụ Windows dọn đơn quá hạn giữ 24 giờ mỗi phút;
   - chạy website bằng IIS Express và mở trình duyệt: cửa hàng `http://localhost:8089/`, quản trị `http://localhost:8089/Admin/`.
3. Lần sau chỉ cần nhấp đúp `chay-gemworld.cmd` (dùng luôn database đã nạp). Đóng cửa sổ để tắt website.

Đăng nhập quản trị: `quanly`, `quocbao` (quản trị viên); `nhanvien`, `ngoctram`, `hoanglong` (nhân viên). Mật khẩu không nằm trong repo: người bàn giao gửi riêng, hoặc người quản lý máy tự đặt lại bằng `dat-lai-mat-khau.cmd quanly`.

Mẫu kết nối trong `ConnectionStrings.config` (sửa phần `connectionString`):

```text
SQL Server trên máy, đăng nhập Windows : Data Source=localhost;Initial Catalog=GemWorld;Integrated Security=True;Encrypt=True;TrustServerCertificate=True
SQL Server Express                     : Data Source=.\SQLEXPRESS;Initial Catalog=GemWorld;Integrated Security=True;Encrypt=True;TrustServerCertificate=True
Tài khoản SQL                          : Data Source=localhost;Initial Catalog=GemWorld;User ID=<tài khoản>;Password=<mật khẩu>;Encrypt=True;TrustServerCertificate=True
LocalDB                                : Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=GemWorld;Integrated Security=True;Encrypt=False
```

Tùy chọn: `chay-gemworld.cmd -Cong 8090` (đổi cổng), `-KhongChayWeb` (chỉ chuẩn bị database). Khi tải file từ Internet, Windows có thể hỏi "Windows protected your PC": chọn **More info → Run anyway**.

Tài liệu Word cho người nhận dự án (thư mục `docs/ban-giao`):

- [`Huong-dan-cai-dat-va-chay-GemWorld.docx`](docs/ban-giao/Huong-dan-cai-dat-va-chay-GemWorld.docx): hướng dẫn từng bước có hình, từ file ZIP đến đăng nhập quản trị, kèm bảng xử lý lỗi thường gặp.
- [`Gioi-thieu-website-GemWorld.docx`](docs/ban-giao/Gioi-thieu-website-GemWorld.docx): giới thiệu website, chức năng cho khách và khu quản trị, phân quyền, ảnh chụp màn hình.

## Công nghệ

| Thành phần | Lựa chọn |
| --- | --- |
| Dạng dự án | ASP.NET Web Forms **Web Site** (không có `.csproj`) |
| Nền tảng | .NET Framework 4.8, C# |
| Dữ liệu | SQL Server, ADO.NET `System.Data.SqlClient`, DAO + stored procedure |
| Bảo mật | Forms Authentication, BCrypt.Net-Next 4.2.0, CSRF token cho thao tác ghi |
| Giao diện | HTML/CSS thuần, jQuery 3.7.1 local, font Noto Serif + Be Vietnam Pro tự lưu trữ, biểu tượng Lucide |
| Chạy local | Visual Studio 2022 trở lên, IIS Express, cổng `8089` |

Luồng xử lý: **trang ASPX → code-behind → DAO (`App_Code`) → stored procedure → SQL Server**.

## Cấu trúc thư mục

```text
GemWorld.sln
NuGet.Config
src/GemWorld.Web/
  App_Code/        DAO, helper, kiểm tra dữ liệu, phân quyền
  Admin/           Khu quản trị (Admin.master + các module)
  App_Data/        Ảnh tải lên lúc chạy (không commit)
  Bin/             DLL website (commit sẵn để chạy không cần NuGet) + *.dll.refresh
  Content/         site.css, admin.css, fonts/, icons.svg
  Controls/        User Control dùng lại
  Images/          Ảnh thương hiệu và ảnh sản phẩm
  Scripts/         site.js, admin.js, vendor/jQuery
  Site.master      Bố cục trang khách
database/          Script SQL đánh số theo thứ tự chạy
scripts/           Công cụ chuẩn bị môi trường
docs/              Kiến trúc và tài liệu vận hành
```

## Cài đặt trên máy phát triển

Yêu cầu: Windows, Visual Studio (workload **ASP.NET and web development**), .NET Framework 4.8 Developer Pack, IIS Express, SQL Server.

1. Clone repo, mở `GemWorld.sln`.
2. Chuột phải solution → **Restore NuGet Packages** (hoặc `nuget restore src/GemWorld.Web/packages.config -PackagesDirectory packages`).
3. Tạo cấu hình kết nối riêng cho máy:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/setup-local.ps1
   ```

   Lệnh tạo `src/GemWorld.Web/ConnectionStrings.config` từ bản mẫu (SQL Server `localhost`, đăng nhập Windows, database `GemWorld`). Dùng SQL Authentication thì sửa chuỗi kết nối trong file đó. File này đã được Git bỏ qua, không commit mật khẩu.
   Lệnh cũng chép DLL vào `Bin/` theo các file `*.dll.refresh` (cần khi build bằng dòng lệnh; Visual Studio tự làm việc này).
4. Tạo database, chọn một trong hai cách:
   - **Nạp bản đầy đủ** (dữ liệu giống máy nguồn, gồm tài khoản, đơn, đánh giá, ảnh): chạy `nap-csdl.cmd` ở thư mục gốc. Bộ nạp đọc `ConnectionStrings.config`, tạo database nếu chưa có, không ghi đè database đang có dữ liệu. Chi tiết: [`database/README.md`](database/README.md#chuyển-sang-máy-khác-một-file-sql-đầy-đủ).
   - **Cài từ script**: chạy các script SQL theo thứ tự trong [`database/README.md`](database/README.md), kết thúc bằng `database/demo/001_prepare_demo.sql` (5 tài khoản quản trị, 8 đơn mẫu). Không dùng bộ demo thì tạo tài khoản quản trị đầu tiên:

     ```powershell
     powershell -ExecutionPolicy Bypass -File scripts/tao-tai-khoan.ps1 -TenDangNhap quanly -HoTen "Họ tên" -VaiTro admin
     ```

5. Chọn `GemWorld.Web` làm StartUp Project, `Default.aspx` làm Start Page, nhấn **Ctrl+F5**. Website chạy tại `http://localhost:8089/`; khu quản trị ở `http://localhost:8089/Admin/` (trang khách không có liên kết sang).
6. Cài tác vụ dọn đơn quá hạn giữ 24 giờ (chạy mỗi phút, kể cả khi không ai mở website):

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts/tac-vu-het-han.ps1 -Cai
   ```

   Kiểm tra: `-KiemTra`; gỡ: `-Go`.

Tài khoản bộ demo: quản trị viên `quanly`, `quocbao`; nhân viên `nhanvien`, `ngoctram`, `hoanglong`. Mật khẩu không nằm trong repo (máy phát triển lưu ở `scripts/tai-khoan-thu.local.json`, Git bỏ qua); quản trị viên đặt lại mật khẩu cho người khác trong trang Tài khoản.

## Sao lưu và chuyển máy

- Mọi dữ liệu, kể cả nội dung ảnh sản phẩm, nằm trong database, nên sao lưu chỉ cần database (SSMS → Tasks → Back Up). Không commit file `.bak`.
- Chuyển sang máy khác: `scripts/xuat-csdl.ps1` trên máy nguồn tạo `database/ban-giao/gemworld-day-du.sql`; trên máy nhận sửa `ConnectionStrings.config` rồi chạy `nap-csdl.cmd`. Biên bản thử chuyển máy: [`docs/data-transfer-verification.md`](docs/data-transfer-verification.md).
- Nghiệm thu tổng thể (bộ demo, 13 bước trình diễn, KT01–KT12, BS01–BS12): [`docs/demo-acceptance.md`](docs/demo-acceptance.md).

Build bằng dòng lệnh (biên dịch toàn bộ trang qua `aspnet_compiler`):

```powershell
& "C:\Program Files\Microsoft Visual Studio\18\Community\MSBuild\Current\Bin\MSBuild.exe" GemWorld.sln /p:Configuration=Debug
```

## Quy trình nhánh

- `main`: bản phát hành.
- `develop`: nhánh tích hợp; kế hoạch triển khai và bảng mã công việc nằm trong `docs/plans/` của nhánh này.
- `features/<tên-module>`: mỗi module một nhánh, tạo từ `develop`, gộp lại qua pull request vào `develop`.
- `release/<phiên-bản>`: tách từ `main`, đưa các thay đổi đã kiểm tra lên `main`. Check `main-no-plans` chặn thư mục `docs/plans` trên `main`.

Không commit: `ConnectionStrings.config`, `packages/`, `.vs/`, `.artifacts/`, ảnh tải lên trong `App_Data/`, file database và log.

## Giấy phép tài nguyên

- jQuery 3.7.1: MIT (`Scripts/vendor/LICENSE.jquery.txt`).
- Noto Serif, Be Vietnam Pro: SIL Open Font License 1.1 (`Content/fonts/OFL-*.txt`).
- Lucide icons: ISC (`Content/LICENSE.lucide.txt`).
- DLL trong `src/GemWorld.Web/Bin`: BCrypt.Net-Next 4.2.0 và System.Buffers/Memory/Numerics.Vectors/Runtime.CompilerServices.Unsafe: MIT (NuGet, cùng phiên bản `packages.config`); FreeTextBox 3.1.6 bản miễn phí và SqlDataAccess 1.0.0.0 từ LTWEB (`lib/README.md`).
