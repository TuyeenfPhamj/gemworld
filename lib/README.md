# Thư viện bắt buộc (v1.1)

Hai DLL lấy từ tài liệu học phần LTWEB, là yêu cầu bắt buộc của dự án (YC-01, YC-02). Website tham chiếu qua
`src/GemWorld.Web/Bin/*.dll.refresh` (đường dẫn tương đối `..\..\lib\...`), nên khi build, Visual Studio/MSBuild tự chép DLL
vào `Bin`. Không sửa, không thay bản khác: kiểm tra SHA-256 trước khi bàn giao.

| Tệp | Assembly | Phiên bản | SHA-256 | Kích thước |
| --- | --- | --- | --- | --- |
| `FreeTextBox.dll` | `FreeTextBox, PublicKeyToken=5962a4e684a48b87` | 3.1.6.34851 (2006) | `a00a90896657487e4e136d5a204e519c8fe09dd6dd824be26c6b367e19c1d2d4` | 753 664 byte |
| `SqlDataAccess.dll` | `SqlDataAccess` (không ký tên mạnh) | 1.0.0.0 (2007) | `abda7115ebfdf2f4ff5baf4897d4a75c99fb0ae4e609072efecf1ff091f3ebb8` | 24 576 byte |

```powershell
Get-FileHash lib\*.dll -Algorithm SHA256
```

## FreeTextBox 3.1.6

- Trình soạn thảo HTML cho Web Forms (`FreeTextBoxControls.FreeTextBox`), bản miễn phí của FreeTextBox.com; chỉ dùng các
  chức năng của bản miễn phí, không cần khóa giấy phép.
- Dùng ở `Admin/MoTaSanPham.aspx` để soạn mô tả sản phẩm. Thanh công cụ giới hạn: đậm, nghiêng, gạch chân, danh sách,
  liên kết, xóa định dạng, hoàn tác. Không bật chế độ HTML, không có thư viện ảnh (ảnh sản phẩm lưu trong SQL Server).
- Bản 2006 nhận diện trình duyệt theo User-Agent cũ nên bỏ thanh công cụ trên Chrome/Edge/Safari. `App_Code/TrinhSoanThao.cs`
  đánh dấu lại trình duyệt sau `OnInit` của control; `Scripts/ftb-tuong-thich.js` vá `GetParentElement` để script khởi tạo
  không lỗi khi khung soạn thảo chưa có vùng chọn.
- Nội dung gửi lên luôn đi qua `App_Code/HtmlAnToan.cs` (lọc theo danh sách cho phép) trước khi lưu và một lần nữa khi hiển thị.
  Chỉ control soạn thảo tắt request validation (`ValidateRequestMode="Disabled"`); các ô khác vẫn được ASP.NET chặn thẻ HTML.

## SqlDataAccess 1.0.0.0 ("SqlAccessLayer")

- Lớp tĩnh `DataAccess.SqlDataAccess` cùng dạng Data Access Application Block: `ExecuteDataset`, `ExecuteNonQuery`,
  `ExecuteScalar`, `ExecuteReader`, nhận chuỗi kết nối, `SqlConnection` hoặc `SqlTransaction`.
- Mọi DAO kế thừa `App_Code/DAO_CoSo.cs`; lớp này gọi `SqlDataAccess` với `CommandType.StoredProcedure` và tham số có kiểu.
  Không DAO nào tự tạo `SqlCommand`. Transaction nhiều lệnh dùng `DAO_CoSo.GiaoDich` với các overload `SqlTransaction`.
- Thời gian chờ lệnh là mặc định của thư viện (30 giây); thời gian chờ kết nối đặt trong chuỗi kết nối.
- Biên dịch cho CLR 2.0, chạy bình thường trên .NET Framework 4.8 (nạp cùng tiến trình).

Kiểm chứng: `tests/http/kiem-tra-thu-vien.py` (BS01–BS03) và `tests/unit/kiem-tra-html-an-toan.ps1`.
