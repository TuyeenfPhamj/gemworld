# GemWorld

Website bán trang sức và đá quý (ASP.NET Web Forms, .NET Framework 4.8, SQL Server).

Cần có: **SQL Server 2017 trở lên** + **SQL Server Management Studio (SSMS)**, **Visual Studio 2022 trở lên** có workload *ASP.NET and web development* (.NET Framework 4.8).

## Chạy dự án

1. **Tải ZIP** nhánh `main` (Code → Download ZIP) và giải nén.
2. **Nạp database bằng SSMS:** kết nối SQL Server, chọn **File → Open → File…**, mở `database\ban-giao\gemworld-day-du.sql`, bấm **Execute**. File tự tạo database `GemWorld` và nạp toàn bộ dữ liệu; xong sẽ hiện dòng "đã nạp xong 16 bảng".
3. **Mở dự án bằng Visual Studio:** **File → Open → Project/Solution…**, chọn `GemWorld.sln`.
4. **Sửa kết nối:** trong Solution Explorer mở `ConnectionStrings.config`, sửa `Data Source` cho đúng tên máy chủ SQL Server (giống ô *Server name* của SSMS; dùng tài khoản SQL thì thêm `User ID`, `Password` theo mẫu trong file), lưu lại.
5. **Chạy:** chuột phải `Default.aspx` → **View in Browser** để mở cửa hàng; chuột phải `Admin/Default.aspx` → **View in Browser** để mở trang quản trị.

Tài khoản quản trị: `quanly`, `quocbao` (quản trị viên); `nhanvien`, `ngoctram`, `hoanglong` (nhân viên). Mật khẩu do người bàn giao cung cấp.

## Giấy phép tài nguyên

- jQuery 3.7.1: MIT (`src/GemWorld.Web/Scripts/vendor/LICENSE.jquery.txt`).
- Noto Serif, Be Vietnam Pro: SIL Open Font License 1.1 (`src/GemWorld.Web/Content/fonts/OFL-*.txt`).
- Lucide icons: ISC (`src/GemWorld.Web/Content/LICENSE.lucide.txt`).
- BCrypt.Net-Next 4.2.0, System.Buffers, System.Memory, System.Numerics.Vectors, System.Runtime.CompilerServices.Unsafe: MIT (NuGet).
- FreeTextBox 3.1.6 (bản miễn phí) và SqlDataAccess 1.0.0.0: thư viện của học phần LTWEB (`lib/`).
