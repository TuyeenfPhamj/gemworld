# Nghiệm thu tổng thể GemWorld (F10)

Ngày kiểm tra: **02/12/2026**. Môi trường: Windows 11, SQL Server 2025 Developer (`localhost`, database `GemWorld`), SQL Server 2025 LocalDB (máy chủ thứ hai để thử chuyển máy), IIS Express `http://localhost:8089`, .NET Framework 4.8, `aspnet_compiler`. Kết quả dưới đây là kết quả chạy thật trên máy phát triển; máy khác cần chạy lại theo README.

## 1. Bộ dữ liệu demo

Nạp bằng các script trong `database/` rồi `database/demo/001_prepare_demo.sql` (hoặc một lần bằng `nap-csdl.cmd`). Đối chiếu bằng `tests/sql/kiem-tra-nhat-quan.sql`: **18/18 quy tắc đạt**.

| Nhóm | Yêu cầu tối thiểu | Có trong database | Ghi chú |
| --- | --- | --- | --- |
| Danh mục | 4 | 6 | Nhẫn, Nhẫn cưới, Dây chuyền, Bông tai, Lắc tay, Đá rời (chủ dự án yêu cầu 6–8 danh mục) |
| Sản phẩm | 16 | 60, 237 ảnh | 3–6 ảnh mỗi sản phẩm, nội dung ảnh trong `ANH_SAN_PHAM`; có hàng số lượng và món độc bản, có món hết hàng |
| Tài khoản | 2 admin + 3 staff | 2 + 3 | `quanly`, `quocbao` / `nhanvien`, `ngoctram`, `hoanglong`; chỉ lưu mã băm BCrypt |
| Đơn | 8: 1 nháp, 2 chờ xác nhận, 1 đã xác nhận, 1 đang giao, 2 hoàn thành, 1 đã hủy | 8 đơn demo đúng cơ cấu, cộng 1 đơn chủ dự án đặt thử khi duyệt F07 (đã xác nhận) | Tạo qua procedure nghiệp vụ: sổ kho, lượng giữ, lịch sử, thu tiền khớp trạng thái |
| Đánh giá | 20: 16 duyệt phủ 16 sản phẩm, 2 chờ, 2 ẩn | 182: 175 đã duyệt phủ cả 60 sản phẩm, 4 chờ duyệt, 3 đã ẩn | 2 bài gắn đơn hoàn thành có nhãn "Đã mua hàng" |

Chạy lại `001_prepare_demo.sql` lần hai: thêm 0 tài khoản, 0 đơn. Database mới cài từ script (LocalDB) cho đúng 5 tài khoản, 8 đơn và 18/18 quy tắc nhất quán.

## 2. Checklist trình diễn 13 bước

Cột "Bằng chứng" là bộ kiểm thử tự động (chạy lại ngày 02/12/2026 trên `GemWorld` sau khi nạp bộ demo) hoặc biên bản module.

| STT | Hạng mục | Kết quả | Bằng chứng |
| --- | --- | --- | --- |
| 01 | Trang chủ + bảng giá, tìm và lọc | Đạt | `docs/catalog-verification.md` (tìm không dấu, lọc danh mục/loại đá/khoảng giá, sắp xếp, phân trang giữ bộ lọc) |
| 02 | Chi tiết sản phẩm, đánh giá đã duyệt, thêm giỏ | Đạt | Giỏ hàng 31/31, đánh giá 58/58 |
| 03 | Tăng/giảm/xóa giỏ, refresh | Đạt | Giỏ hàng 31/31 |
| 04 | Mua ẩn danh, mở liên kết tra cứu | Đạt | Đơn hàng 79/79 (KT02–KT07, KT09) |
| 05 | Đăng nhập, sai mật khẩu, giới hạn thử, đăng xuất | Đạt | Xác thực 49/49 |
| 06 | Staff thử menu/URL tài khoản, POST vượt quyền | Đạt | Xác thực 49/49, tài khoản 42/42 (KT08) |
| 07 | Danh mục: danh sách → thêm → sửa → xóa bản ghi thử | Đạt | Catalog quản trị 53/53 (không xóa danh mục đang có hàng) |
| 08 | Sản phẩm: thêm ảnh/giá → sửa → xóa thử | Đạt | Catalog quản trị 53/53 (ảnh lưu trong DB, sản phẩm có lịch sử không xóa được) |
| 09 | Tài khoản: danh sách → thêm → sửa → xóa thử | Đạt | Tài khoản 42/42 (thu hồi phiên, admin cuối, hai admin khóa nhau đồng thời) |
| 10 | Đơn: danh sách → thêm nháp → sửa dòng → xóa nháp thử | Đạt | Đơn quản trị 90/90 |
| 11 | Đánh giá: thêm → sửa → xóa thử, duyệt/ẩn | Đạt | Đánh giá 58/58 (KT11) |
| 12 | Màn hình 390 / 768 / 1366 px | Đạt sau khi sửa | Mục 4 |
| 13 | Đối chiếu bộ dữ liệu, mở mọi trang chính | Đạt | Mục 1; 23 trang khách và quản trị mở được ở 3 cỡ màn hình |

## 3. Tình huống KT01–KT12

| Mã | Tình huống | Kết quả | Bằng chứng |
| --- | --- | --- | --- |
| KT01 | Trống tên, giá âm, số lượng âm, mã trùng | Đạt | Catalog quản trị 53/53; `docs/catalog-admin-verification.md` |
| KT02 | Đặt vượt tồn bán | Đạt | Đơn hàng 79/79 |
| KT03 | Hai khách cùng đặt món còn 1 | Đạt | Đơn hàng 79/79 (tranh hàng đồng thời) |
| KT04 | Giá đổi sau khi thêm giỏ | Đạt | Giỏ hàng 31/31, đơn hàng 79/79 |
| KT05 | Nhấn đặt hai lần/replay | Đạt | Đơn hàng 79/79, đơn quản trị 90/90 |
| KT06 | Hủy trước giao rồi gửi lại | Đạt | Đơn hàng 79/79 |
| KT07 | Đang giao rồi lặp | Đạt | Đơn hàng 79/79 |
| KT08 | Staff gọi thẳng xóa tài khoản | Đạt | Tài khoản 42/42 |
| KT09 | Thay mã đơn, khóa sai, đoán đơn khác | Đạt | Đơn hàng 79/79 |
| KT10 | Xóa dữ liệu đang có liên kết | Đạt | Danh mục có sản phẩm, sản phẩm có lịch sử (catalog 53/53); tài khoản có lịch sử (42/42); nháp đã phát sinh giao dịch (đơn quản trị 90/90); bài gắn đơn đã mua (đánh giá 58/58): đều chỉ được ẩn/lưu trữ |
| KT11 | Ẩn đánh giá đã duyệt | Đạt | Đánh giá 58/58 (điểm 3,5 → 5,0 khi ẩn bài 2 sao) |
| KT12 | Refresh và restart IIS | Đạt | Các bộ kiểm thử khởi động lại ứng dụng nhiều lần giữa chừng (chạm `Web.config`); ngày 02/12 dừng hẳn IIS Express hai lần, sau đó đơn, tài khoản, đánh giá còn nguyên, kiểm tra nhất quán 18/18. Giỏ Session mất khi restart (đã ghi trên trang giỏ), đơn đã đặt không mất |

Ca bổ sung 24 giờ: đơn hàng 79/79 (trước/đúng/sau mốc, xác nhận đồng thời với dọn hết hạn), đơn quản trị 90/90, và chuyển máy BS11 (`docs/data-transfer-verification.md`).

## 4. Giao diện ba cỡ màn hình

Đo tự động trong trình duyệt (iframe đúng bề rộng, so `scrollWidth` với `clientWidth`) ở 390, 768, 1366 px cho 23 trang: trang chủ, bảng giá, danh mục Nhẫn, chi tiết sản phẩm, giỏ hàng, liên hệ, tra cứu đơn; quản trị: bảng điều khiển, danh sách/chi tiết/tạo đơn, sản phẩm, sửa sản phẩm, mô tả FreeTextBox, danh mục, sửa danh mục, tài khoản, sửa tài khoản, đánh giá, sửa đánh giá, hồ sơ, đổi mật khẩu.

- Lần đo đầu: bảng điều khiển và chi tiết đơn tràn ngang ở 390 px. Nguyên nhân: ô lưới (`.grid`) không co nhỏ hơn bảng bên trong. Sửa: `.grid > * { min-width: 0; }`, bảng cuộn ngang trong khung `.table-wrap`.
- Xem tận mắt ở 375 px: ô "Đã thu / Đã hoàn / Còn phải thu" của chi tiết đơn để số tiền dài tràn sang ô bên. Sửa: dưới 480 px ba ô xếp thành một cột.
- Sau khi sửa: **69/69 lần đo không tràn ngang**.

## 5. Bổ sung v1.1 (BS01–BS12)

| Mã | Kết quả | Bằng chứng |
| --- | --- | --- |
| BS01–BS03 | Đạt | Thư viện v1.1 35/35, bộ lọc HTML 28/28 (FreeTextBox, lọc HTML, SqlDataAccess) |
| BS04–BS12 | Đạt | `docs/data-transfer-verification.md`: chuyển sang instance và database khác, đối chiếu 23/23 mục, nạp lỗi/chạy lại, hạn giữ qua mốc chuyển máy, build từ bản checkout sạch và chạy toàn bộ bộ kiểm thử trên database đích |

## 6. Hồi quy cuối F10 (database `GemWorld`, IIS Express 8089)

Xác thực 49/49, giỏ hàng 31/31, thư viện v1.1 35/35, liên hệ 51/51, đơn hàng 79/79, tài khoản 42/42, catalog quản trị 53/53, đơn quản trị 90/90, đánh giá 58/58, bộ lọc HTML 28/28. `aspnet_compiler` biên dịch toàn site không lỗi.

## 7. Giới hạn đã biết

- HTTP local, chưa cấu hình HTTPS/Secure cookie; triển khai qua Internet cần bổ sung trước.
- Giới hạn đăng nhập sai và tra cứu đơn đếm trong bộ nhớ, mất khi website khởi động lại.
- Giỏ hàng nằm trong Session nên mất khi website khởi động lại hoặc hết phiên.
- Chưa gửi email/SMS; khách mất liên kết tra cứu thì liên hệ cửa hàng để được cấp lại.
- Hoàn hàng chỉ hoàn toàn bộ đơn (phạm vi V1).
- Ma trận quyền sửa bằng SQL (`VAI_TRO_QUYEN`), chưa có màn hình.
- Tác vụ dọn đơn quá hạn mặc định chỉ chạy khi tài khoản Windows đang đăng nhập (chạy bù khi đăng nhập lại); không chạy được với LocalDB.
- Đơn web của bộ demo có khóa tra cứu không lưu lại; cấp lại trong trang chi tiết đơn khi cần trình diễn tra cứu.
