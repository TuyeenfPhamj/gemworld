# GemWorld

Website bán trang sức và đá quý: khách xem bảng giá, đặt hàng thanh toán khi nhận (COD) không cần tài khoản và theo dõi đơn bằng liên kết riêng; nhân viên và quản trị viên vận hành danh mục, sản phẩm, tài khoản, đơn hàng và đánh giá trong khu quản trị.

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
  Bin/             Chỉ commit *.dll.refresh; DLL được restore từ NuGet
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
4. Chạy các script SQL theo thứ tự trong [`database/README.md`](database/README.md), rồi tạo tài khoản quản trị đầu tiên:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/tao-tai-khoan.ps1 -TenDangNhap quanly -HoTen "Họ tên" -VaiTro admin
   ```

5. Chọn `GemWorld.Web` làm StartUp Project, `Default.aspx` làm Start Page, nhấn **Ctrl+F5**. Website chạy tại `http://localhost:8089/`; khu quản trị ở `http://localhost:8089/Admin/` (trang khách không có liên kết sang).

Build bằng dòng lệnh (biên dịch toàn bộ trang qua `aspnet_compiler`):

```powershell
& "C:\Program Files\Microsoft Visual Studio\18\Community\MSBuild\Current\Bin\MSBuild.exe" GemWorld.sln /p:Configuration=Debug
```

## Quy trình nhánh

- `main`: bản phát hành.
- `develop`: nhánh tích hợp; kế hoạch triển khai và bảng mã công việc nằm trong `docs/plans/` của nhánh này.
- `features/<tên-module>`: mỗi module một nhánh, tạo từ `develop`, gộp lại qua pull request vào `develop`.
- `release/<phiên-bản>`: tách từ `main`, đưa các thay đổi đã kiểm tra lên `main`. Check `main-no-plans` chặn thư mục `docs/plans` trên `main`.

Không commit: `ConnectionStrings.config`, `packages/`, DLL trong `Bin/`, `.vs/`, `.artifacts/`, ảnh tải lên trong `App_Data/`, file database và log.

## Giấy phép tài nguyên

- jQuery 3.7.1: MIT (`Scripts/vendor/LICENSE.jquery.txt`).
- Noto Serif, Be Vietnam Pro: SIL Open Font License 1.1 (`Content/fonts/OFL-*.txt`).
- Lucide icons: ISC (`Content/LICENSE.lucide.txt`).
