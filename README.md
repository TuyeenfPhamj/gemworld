# GemWorld

Website bán trang sức và đá quý (ASP.NET Web Forms, .NET Framework 4.8, SQL Server).

## Chạy trên máy

Cần có Windows 10/11, **SQL Server 2017 trở lên** (Express, Developer hoặc LocalDB) và **IIS Express**.

1. Giải nén file ZIP ra một thư mục, ví dụ `D:\gemworld`.
2. Nhấp đúp **`chay-gemworld.cmd`**. Nếu Windows hỏi "Windows protected your PC", chọn **More info → Run anyway**.
3. Notepad mở file kết nối: sửa phần `connectionString` nếu cần, lưu và đóng Notepad. Script tự tạo database, nạp dữ liệu và mở website.

Cửa hàng: `http://localhost:8089/`. Quản trị: `http://localhost:8089/Admin/`.
Đặt mật khẩu cho tài khoản quản trị: `dat-lai-mat-khau.cmd quanly`.
Lần sau chỉ cần nhấp đúp `chay-gemworld.cmd`.

Mẫu chuỗi kết nối:

```text
SQL Server, đăng nhập Windows : Data Source=localhost;Initial Catalog=GemWorld;Integrated Security=True;Encrypt=True;TrustServerCertificate=True
SQL Server Express            : Data Source=.\SQLEXPRESS;Initial Catalog=GemWorld;Integrated Security=True;Encrypt=True;TrustServerCertificate=True
Tài khoản SQL                 : Data Source=localhost;Initial Catalog=GemWorld;User ID=<tài khoản>;Password=<mật khẩu>;Encrypt=True;TrustServerCertificate=True
LocalDB                       : Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=GemWorld;Integrated Security=True;Encrypt=False
```

## Giấy phép tài nguyên

- jQuery 3.7.1: MIT (`src/GemWorld.Web/Scripts/vendor/LICENSE.jquery.txt`).
- Noto Serif, Be Vietnam Pro: SIL Open Font License 1.1 (`src/GemWorld.Web/Content/fonts/OFL-*.txt`).
- Lucide icons: ISC (`src/GemWorld.Web/Content/LICENSE.lucide.txt`).
- BCrypt.Net-Next 4.2.0, System.Buffers, System.Memory, System.Numerics.Vectors, System.Runtime.CompilerServices.Unsafe: MIT (NuGet).
- FreeTextBox 3.1.6 (bản miễn phí) và SqlDataAccess 1.0.0.0: thư viện của học phần LTWEB (`lib/`).
