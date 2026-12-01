# Kiến trúc GemWorld

## Luồng xử lý

```text
Trang .aspx / .ascx  →  code-behind C#  →  DAO trong App_Code  →  DataAccess.SqlDataAccess (lib/SqlDataAccess.dll)  →  stored procedure  →  SQL Server (GemWorld)
```

- **Code-behind** nhận dữ liệu từ form, kiểm tra quyền và dữ liệu nhập phía máy chủ, gọi DAO và bind kết quả ra giao diện.
- **DAO** kế thừa `DAO_CoSo`: lấy kết nối `GemWorld` từ `ConnectionStrings.config` và gọi `SqlDataAccess.ExecuteDataset` / `ExecuteNonQuery` / `ExecuteScalar` với `CommandType.StoredProcedure`, tham số có kiểu. Không DAO nào tự tạo `SqlCommand`; nhóm lệnh cần đi cùng nhau dùng `GiaoDich` (overload `SqlTransaction` của thư viện). Thời gian chờ lệnh 30 giây (mặc định thư viện).
- **Stored procedure** giữ ràng buộc nghiệp vụ và transaction: đặt đơn, giữ/xuất/trả tồn, hết hạn giữ 24 giờ, thu/hoàn tiền đều đi qua một hợp đồng chung.
- Website không tự tạo database khi khởi động và không thay lỗi SQL bằng dữ liệu giả; lỗi kết nối trả thông báo chung.

## Mô tả sản phẩm có định dạng (FreeTextBox)

```text
Admin/MoTaSanPham.aspx (FTB:FreeTextBox)  →  HtmlAnToan.Loc  →  DAO_QUAN_TRI_SAN_PHAM  →  sp_QuanTri_SanPham_CapNhatMoTa (RowVersion + nhật ký)
ChiTietSanPham.aspx  ←  HtmlAnToan.TuMoTa (lọc lại khi hiển thị; mô tả chữ thuần được chia đoạn)
```

- Danh sách cho phép: `p`, `br`, `strong`/`b`, `em`/`i`, `u`, `ul`/`ol`/`li`, `h3`, `h4`, `blockquote`, `a` (chỉ `href` http/https/mailto, thêm `rel="nofollow noopener noreferrer"`). Mọi thuộc tính khác bị bỏ; `script`, `style`, `iframe`, `svg`… bị xóa cả nội dung.
- Chỉ control soạn thảo tắt request validation; HTML gửi trong ô khác trả 400 kèm lời nhắc.
- Quyền `sanpham.sua` (trang và từng lần lưu), token CSRF, PRG sau khi lưu; `SAN_PHAM.MoTa` là `nvarchar(4000)` sau khi lọc.
- Chi tiết thư viện, SHA-256 và các điểm vá tương thích trình duyệt: `lib/README.md`.

## Bố cục giao diện

| Thành phần | Tệp | Ghi chú |
| --- | --- | --- |
| Trang khách | `Site.master`, `Content/site.css`, `Scripts/site.js` | Header có ô tìm kiếm (GET tới `SanPham.aspx`) nằm ngoài form máy chủ, menu danh mục, footer thông tin cửa hàng |
| Quản trị | `Admin/Admin.master`, `Content/admin.css`, `Scripts/admin.js` | Bố cục kiểu ArchitectUI: header trắng, sidebar navy thu gọn được, tiêu đề trang có icon, card, bảng, badge trạng thái |
| Font | `Content/fonts.css`, `Content/fonts/*.woff2` | Noto Serif (tiêu đề), Be Vietnam Pro (nội dung); chỉ bộ ký tự Việt/Latin |
| Biểu tượng | `Content/icons.svg`, `App_Code/BieuTuong.cs` | Sprite Lucide; `BieuTuong.Svg("ten")` chèn `<svg><use>` có `aria-hidden` |
| Ảnh sản phẩm | `AnhSanPham.ashx`, bảng `ANH_SAN_PHAM` | Nội dung ảnh lưu trong SQL Server; handler trả ảnh của sản phẩm đang hiển thị kèm ETag, URL có phiên bản để cache 1 năm |
| Tài nguyên tĩnh | `App_Code/TaiNguyenTinh.cs` | Gắn `?v=` theo thời điểm sửa tệp để trình duyệt không giữ CSS/JS/SVG cũ |
| Thông tin cửa hàng | `App_Code/ThongTinCuaHang.cs`, bảng `THONG_TIN_CUA_HANG` | Địa chỉ, điện thoại, giờ mở cửa và kênh liên hệ đọc từ SQL (lưu đệm 5 phút; kênh `NULL` không hiển thị). Phí giao hàng là hằng số nghiệp vụ trong code |
| Điều hướng | `App_Code/DieuHuong.cs` | Liên kết tới trang của module chưa bàn giao (Tra cứu đơn, Đặt hàng) chỉ hiện khi tệp trang đã có; trước F04 giỏ hàng hiện nút gọi đặt hàng |

### Token màu

| Token | Giá trị | Vai trò |
| --- | --- | --- |
| `--gw-navy` | `#102A43` | Chữ thương hiệu, tiêu đề, footer, sidebar quản trị |
| `--gw-sapphire` | `#1E5AA8` | Nút chính, liên kết, mục đang chọn |
| `--gw-ivory` | `#FAF8F4` | Nền trang khách |
| `--gw-ice` | `#EDF3FA` | Nền nhấn nhẹ, hover |
| `--gw-champagne` | `#B79A63` | Đường kẻ trang trí; không dùng cho chữ nội dung |
| `--gw-text` / `--gw-muted` | `#1E293B` / `#526176` | Chữ chính / chữ phụ |
| `--gw-line` | `#DCE4EE` | Viền, đường chia |

Trạng thái nghiệp vụ dùng màu riêng (xanh lá hoàn thành, hổ phách chờ xử lý, đỏ lỗi/hủy) và luôn có nhãn chữ.

## Cấu hình

- `Web.config` đọc chuỗi kết nối từ `ConnectionStrings.config` (Git bỏ qua). Bản mẫu: `ConnectionStrings.example.config`; tạo nhanh bằng `scripts/setup-local.ps1`.
- Cookie xác thực `.GemWorld.Auth`, cookie phiên `GemWorld.Session`, đều HttpOnly + SameSite=Lax; timeout đăng nhập 30 phút cố định.
- Trang lỗi: lỗi 400/403/404 do trang ném ra được `Global.asax.cs` chuyển tới `Loi.aspx` / `Admin/Loi.aspx`; tệp tĩnh không có do IIS chuyển tới `Loi.aspx` (`httpErrors`, `existingResponse="Auto"`). Mọi chỗ tự đặt mã lỗi phải đặt `Response.TrySkipIisCustomErrors = true`, nếu không IIS sẽ thay bằng trang lỗi mặc định.
- Header bảo mật mặc định: `X-Content-Type-Options`, `Referrer-Policy`, `X-Frame-Options`; bỏ `X-Powered-By` và phiên bản ASP.NET.
- jQuery map qua `ScriptManager` trong `Global.asax.cs`, phục vụ từ `Scripts/vendor`, không dùng CDN.
