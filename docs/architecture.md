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

## Đơn hàng COD (F04)

```text
GioHang.aspx → DatHang.aspx (bản chụp dòng + đơn giá đã xem + mã chống lặp trong ViewState)
  → DAO_DON_HANG.Dat → sp_DonHang_Dat (khóa sản phẩm theo Id, đối chiếu giá/tồn, tạo đơn + dòng chốt giá + giữ tồn + sổ kho + lịch sử + nhật ký trong một transaction)
  → DatHangThanhCong.aspx (mã đơn, hạn giữ, liên kết riêng + nút sao chép)
TraCuuDonHang.aspx?khoa=… → sp_DonHang_TraCuu (so SHA-256 của khóa)
```

- **Trạng thái:** `nhap → cho_xac_nhan → da_xac_nhan → dang_giao → hoan_thanh`; hủy được trước khi xuất kho. Tác động kho: đặt/gửi xử lý tăng lượng giữ, xuất kho trừ tồn vật lý và lượng giữ, hủy hoặc hết hạn trả lượng giữ. Mỗi tác động ghi một dòng `BIEN_DONG_TON_KHO` có mã tham chiếu duy nhất, nên bấm lặp hay chạy đồng thời không ghi hai lần.
- **Hợp đồng dùng chung:** `DAO_DON_HANG` (`ChuyenTrangThai`, `CapNhatChuaXacNhan`, `GhiThanhToan`, `YeuCauHoan`, `DuyetHoan`, `NhanHoan`, `HetHanGiu`) và `DAO_QUAN_TRI_SAN_PHAM.DieuChinhTon`. F05/F07 gọi các hàm này, không tự cập nhật `SoLuongGiu`. Procedure tự kiểm tra quyền của người thao tác theo `VAI_TRO_QUYEN`; mã kết quả và lời nhắn ở `KetQuaDonHang`.
- **Chống gửi lặp:** mỗi lần mở trang Đặt hàng server cấp `MaGuiLap` và khóa tra cứu (Session nhớ vài lượt gần nhất). Gửi lại cùng mã trả đúng đơn cũ; cùng mã mà khác nội dung (so `MaBamNoiDung`) bị từ chối.
- **Giá và phí:** procedure đọc lại giá dưới khóa; khác giá khách đã xem thì trả `gia_doi`, trang hiện giá mới để khách bấm lại. Phí giao do server quyết định (`THONG_TIN_CUA_HANG.PhiGiaoHang`) và chốt vào đơn.
- **Hạn giữ 24 giờ:** `HetHanGiuLuc = NgayGuiXuLy + 24 giờ` (UTC, ràng buộc CHECK). `sp_DonHang_HetHanGiu` hủy đơn quá hạn và trả hàng; được gọi bởi `scripts/don-het-han.ps1` (Task Scheduler mỗi phút), trước khi đặt đơn, xác nhận và tra cứu. Xác nhận sát hạn kiểm tra lại dưới khóa nên đơn quá hạn không xác nhận được.
- **Khóa tra cứu:** 32 byte ngẫu nhiên (`KhoaTraCuu`), database chỉ lưu SHA-256. Trang tra cứu không lưu đệm, không gửi Referer, giới hạn 30 lượt/5 phút mỗi IP; khóa sai trả cùng một thông báo, chỉ biết mã đơn thì không xem được gì. Khóa nằm trong query string nên có thể xuất hiện trong log truy cập của IIS; không chia sẻ log đó.
- **Thanh toán và hoàn hàng:** thu/hoàn tiền độc lập với giao hàng, không vượt tổng đơn hay số đã thu. Hoàn hàng V1 là hoàn toàn đơn: yêu cầu → admin duyệt → nhận hàng; chỉ cộng lại tồn khi hàng đạt kiểm tra, một lần.

## Quản trị danh mục, sản phẩm, ảnh và bảng điều khiển (F05)

- `Admin/DanhMuc.aspx`, `Admin/DanhMucSua.aspx`: GridView, lọc trên URL, thêm/sửa (mã duy nhất, RowVersion), xóa khi danh mục chưa có sản phẩm nào; lưu xong gọi `MenuDanhMuc.LamMoi()`.
- `Admin/SanPham.aspx`, `Admin/SanPhamSua.aspx`: lọc theo danh mục/trạng thái/tồn; thông tin và thông số lưu qua `sp_QuanTriSanPham_Luu`. Tồn ban đầu ghi bút toán đầu kỳ, sau đó chỉ đổi qua `DieuChinhTon` (hợp đồng kho F04, mã thao tác chống lặp cấp khi tải trang). Hiển thị cần ít nhất 3 ảnh; lưu trữ và xóa cần `sanpham.xoa`; chỉ xóa thật sản phẩm nháp, tồn 0, chưa có đơn hay biến động kho. Mô tả soạn ở `Admin/MoTaSanPham.aspx` (FreeTextBox), mở từ trang sửa.
- Ảnh: `FileUpload` (nhiều tệp, giới hạn 17 MB riêng cho `SanPhamSua.aspx` trong `Admin/Web.config`) → `TaiAnhSanPham`: JPEG/PNG ≤ 2 MB, đuôi khớp chữ ký tệp, giải mã được, cạnh 600–4096 px; xoay theo EXIF, ghép nền trắng, cắt vuông quanh sản phẩm, xuất JPEG 1200 × 1200 → nội dung lưu vào `ANH_SAN_PHAM` (không lưu tệp). Tối đa 8 ảnh/sản phẩm; trùng nội dung bị phát hiện qua SHA-256. Khu quản trị xem ảnh (kể cả sản phẩm nháp) qua `Admin/Anh.ashx` (cần đăng nhập, cache riêng tư); cửa hàng vẫn dùng `AnhSanPham.ashx` chỉ cho sản phẩm đang bán.
- `Admin/Default.aspx`: số liệu thật từ `sp_QuanTri_TongQuan`, hiện theo quyền; SQL lỗi thì báo lỗi, không hiện số bịa. Menu quản trị hiện “Sắp có” cho trang của module chưa bàn giao.

## Quản trị tài khoản (F06)

- `Admin/TaiKhoan.aspx` (GridView, tìm/lọc trên URL, phân trang ở SQL) và `Admin/TaiKhoanSua.aspx` (thêm/sửa, vai trò, đặt lại mật khẩu, khóa/mở, lưu trữ/khôi phục, xóa). Chỉ quyền `taikhoan.quanly`: guard trang, `YeuCauQuyen` ở từng thao tác ghi và procedure kiểm tra lại.
- Mật khẩu băm BCrypt ở website (`XacThucTaiKhoan.Bam`), SQL chỉ nhận mã băm; danh sách và nhật ký không chứa mã băm.
- Đổi vai trò, đặt lại mật khẩu, khóa, lưu trữ tăng `PhienBanXacThuc`: phiên đang mở của tài khoản đó bị từ chối ở request kế tiếp.
- Không tự đổi vai trò, khóa, xóa hay đặt lại mật khẩu của chính mình (dùng Hồ sơ / Đổi mật khẩu). Luôn còn ít nhất một admin hoạt động: thao tác có thể giảm số admin giữ khóa ứng dụng `GemWorld.AdminCuoi`, nên hai admin thao tác đồng thời không cùng làm mất admin cuối.
- Xóa thật chỉ với tài khoản chưa có lịch sử (`fn_TaiKhoan_CoLichSu`: chưa đăng nhập, chưa thao tác đơn/kho/tiền/nhật ký); còn lại khóa hoặc lưu trữ để giữ dấu vết.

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
