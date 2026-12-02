# Vận hành đơn hàng trong khu quản trị (F07)

## Cách hoạt động

- **Danh sách đơn** (`Admin/DonHang.aspx`, quyền `donhang.xem`):
  - Thanh lọc nhanh theo trạng thái kèm số đơn: Tất cả, Chờ xác nhận, Đã xác nhận, Đang giao, Hoàn thành, Hoàn hàng (có yêu cầu hoàn đang mở), Đơn nháp, Đã hủy, Lưu trữ.
  - Tìm theo mã đơn (gõ `DH000123` hoặc `123`), tên hoặc số điện thoại người nhận (gõ kèm dấu cách, chấm, `+84` đều được); lọc theo ngày đặt tính giờ Việt Nam. Bộ lọc nằm trên URL.
  - Mỗi dòng có nguồn đơn (khách đặt trên website hay tạo tại cửa hàng bởi ai), số món, tổng tiền, tình trạng tiền (chưa thu, đã thu, cần hoàn), thời gian giữ hàng còn lại (tô vàng khi dưới 2 giờ) và trạng thái hoàn hàng.
  - Ô tìm đơn trên thanh đầu trang và các thẻ số liệu đơn ở bảng điều khiển dẫn tới danh sách đã lọc; “Đơn mới nhất” dẫn tới chi tiết đơn.
- **Tạo/sửa đơn tại cửa hàng** (`Admin/TaoDonHang.aspx`, quyền `donhang.tao`; sửa cần thêm `donhang.sua`):
  - Tìm sản phẩm đang bán theo mã/tên, thêm vào đơn, đổi số lượng (1–10, món độc bản tối đa 1), bỏ dòng. Giá và số còn bán luôn đọc lại từ SQL; dòng vượt tồn hoặc đã ngừng bán được đánh dấu đỏ.
  - Đơn mới lưu ở trạng thái **nháp**: chưa giữ hàng, chưa có hạn 24 giờ. Mã chống gửi lặp cấp lúc mở trang nên bấm Lưu hai lần không tạo hai đơn.
  - Sửa được đơn nháp và đơn Chờ xác nhận (hợp đồng F04 `CapNhatChuaXacNhan`): đơn đang giữ hàng chỉ giữ thêm/trả lại phần chênh lệch, không gia hạn. Đơn nháp được để trống dòng; đơn Chờ xác nhận phải còn ít nhất một dòng.
- **Chi tiết đơn** (`Admin/ChiTietDonHang.aspx`):
  - Sản phẩm (bản chụp lúc chốt giá), tổng tiền, người nhận, lịch sử mọi thao tác kèm người làm và lý do.
  - Nút bước tiếp theo theo đúng chuỗi trạng thái: Gửi xử lý (giữ hàng, bắt đầu hạn 24 giờ) → Xác nhận đơn → Xuất kho, giao hàng (trừ tồn) → Khách đã nhận hàng. Mọi chuyển trạng thái gọi `sp_DonHang_ChuyenTrangThai` của F04, không có SQL kho riêng.
  - Trang giữ trạng thái người dùng đang thấy: ai đó đã đổi đơn trước thì báo xung đột kèm “Tải lại đơn”. Đơn quá hạn giữ thì xác nhận bị từ chối và đơn tự hủy, trả hàng.
  - **Hủy đơn** (chỉ quản trị viên, `donhang.duyethuy`): cần lý do; trả đúng lượng hàng đang giữ. Nhân viên thấy lời nhắn báo quản trị viên duyệt hủy.
  - **Thanh toán** (chỉ quản trị viên, `donhang.thutien`): ô số tiền điền sẵn số còn phải thu (hoặc số cần hoàn với đơn đã hủy/đã nhận hàng hoàn); không thu vượt tổng, không hoàn vượt số đã thu. Nhân viên chỉ xem sổ thu/hoàn.
  - **Hoàn hàng** cho đơn đã xuất kho: nhân viên ghi nhận yêu cầu (có lý do) → quản trị viên đồng ý hoặc từ chối (từ chối cần ghi chú) → nhân viên nhận hàng, chọn “đạt, bán lại” (cộng tồn một lần) hoặc “không bán lại” (cần ghi chú). Hoàn tiền ghi riêng ở mục Thanh toán.
  - **Xóa đơn nháp** (chỉ quản trị viên, `donhang.xoa`): chỉ đơn nháp chưa gửi xử lý, chưa thu tiền, chưa có liên kết tra cứu; xóa cả dòng và lịch sử, ghi nhật ký.
  - **Lưu trữ** (chỉ quản trị viên): chỉ đơn Hoàn thành hoặc Đã hủy; chặn khi đơn hủy còn tiền chưa hoàn hoặc còn yêu cầu hoàn đang mở. Đơn lưu trữ ẩn khỏi danh sách thường, không nhận thêm thao tác (kể cả thu/hoàn tiền trong SQL), khách không tra cứu được; bỏ lưu trữ được.
  - **Liên kết tra cứu cho khách:** đơn tạo tại cửa hàng chưa có liên kết; nhân viên/quản trị viên tạo hoặc cấp lại liên kết (sau khi xác minh đúng khách). Liên kết hiện **một lần** ngay sau khi tạo, liên kết cũ hết hiệu lực. SQL chỉ nhận SHA-256 của khóa; khóa không vào lịch sử hay nhật ký.
- Mỗi nút ghi dữ liệu có mã thao tác cấp lúc mở trang: gửi lại cùng biểu mẫu (mất phản hồi, bấm lại, F5) không giữ/xuất/trả hàng hay ghi tiền lần hai. Mọi thao tác xong chuyển hướng lại trang (PRG).

## Thay đổi hợp đồng F04 (cùng PR)

- `sp_DonHang_CapNhatChuaXacNhan` (008): đơn nháp được lưu với danh sách dòng rỗng; đơn Chờ xác nhận vẫn phải có ít nhất một dòng. Tiền hàng của đơn không dòng là 0.
- `sp_DonHang_GhiThanhToan`, `sp_HoanHang_YeuCau` (026): đơn đã lưu trữ trả `khong_tim_thay`.
- `DAO_DON_HANG.XmlDong` mở thành `internal` để DAO F07 dùng chung định dạng XML dòng hàng.
- `sp_QuanTri_TongQuan` (024) trả thêm `Id` của đơn mới nhất để bảng điều khiển dẫn tới chi tiết.

## Kiểm thử ngày 02/12/2026

`tests/http/kiem-tra-don-quan-tri.py` trên IIS Express `localhost:8089`, SQL Server `localhost`: **90/90 đạt**. Hồi quy (chạy lại sau khi sửa lỗi tiếng Việt ở bên dưới): xác thực 49/49, giỏ hàng 31/31, đơn hàng F04 79/79, tài khoản 42/42, thư viện v1.1 35/35, liên hệ 51/51, catalog quản trị 53/53 (cập nhật ca menu: Đơn hàng giờ là liên kết thật), bộ lọc HTML 28/28. `aspnet_compiler` biên dịch toàn site không lỗi. Đã xem tay trên trình duyệt: danh sách đơn, tạo đơn tại cửa hàng, chi tiết đơn nháp (khổ 800 px và 1440 px).

| Nhóm | Ca kiểm tra |
| --- | --- |
| Truy cập | Chưa đăng nhập bị chuyển tới trang đăng nhập; nhân viên mở danh sách, menu Đơn hàng là liên kết thật, có nút tạo đơn |
| Tạo đơn tại cửa hàng | Tìm sản phẩm theo mã; thêm 2 món; đổi số lượng tính lại tổng; số lượng > 10 bị từ chối; điện thoại sai bị từ chối và không lưu gì; lưu tạo đơn nháp (người tạo là nhân viên, điện thoại chuẩn hóa, 2 dòng, tổng đúng, không giữ hàng); gửi lại cùng biểu mẫu trả đúng đơn cũ, không tạo đơn thứ hai |
| Quyền nhân viên | Đơn nháp: thấy Gửi xử lý và Sửa đơn, không thấy hủy/xóa/thu tiền, có lời nhắn báo quản trị viên duyệt hủy; POST giả nút xóa không làm gì; không duyệt hoàn hàng, không lưu trữ; gọi thẳng procedure hủy/xóa/lưu trữ bị từ chối |
| Sửa đơn | Bỏ dòng, thêm món độc bản (giới hạn 1); đơn đang giữ hàng chỉ giữ thêm phần chênh lệch, sổ kho khớp |
| Chuyển trạng thái | Gửi xử lý giữ hàng, hạn đúng 24 giờ, phí giao chốt theo cấu hình; gửi lại không giữ hai lần; trang cũ của nhân viên bấm xác nhận sau khi quản trị viên đã xác nhận → báo xung đột kèm “Tải lại đơn”; xuất kho trừ tồn và lượng giữ một lần; hoàn thành |
| Thu/hoàn tiền | Ô số tiền điền sẵn số còn phải thu; thu vượt tổng và thiếu ghi chú bị từ chối; thu đủ COD, gửi lại không ghi hai lần; sau khi nhận hàng hoàn, biểu mẫu mặc định hoàn tiền; hoàn đủ |
| Hoàn hàng | Yêu cầu cần lý do; nhân viên ghi nhận; từ chối cần ghi chú; quản trị viên duyệt; nhân viên nhận hàng đạt → cộng tồn một lần, gửi lại không cộng thêm |
| Hủy | Biểu mẫu hủy chỉ có ở quản trị viên; thiếu lý do bị từ chối; hủy trả đúng lượng giữ; đơn hủy hiện lý do và nút lưu trữ |
| Lưu trữ | Lưu trữ đơn đã kết thúc, đơn biến khỏi danh sách thường và hiện ở nhóm Lưu trữ; trang chi tiết chỉ còn nút bỏ lưu trữ; SQL từ chối thu tiền cho đơn lưu trữ; đơn chưa kết thúc (`chua_ket_thuc`) và đơn hủy còn tiền chưa hoàn (`con_tien`) bị chặn; danh sách hiện “Cần hoàn” |
| Xóa nháp | Quản trị viên xóa nháp thử (xóa cả lịch sử), danh sách báo đã xóa; mã giả trong URL không được hiển thị; đơn đã gửi xử lý trả `co_lich_su`; nháp rỗng: nút gửi xử lý bị khóa, sửa người nhận được, gửi xử lý bị từ chối |
| Hết hạn 24 giờ | Trang mở trước, bấm xác nhận sau khi quá hạn → báo quá 24 giờ, đơn tự hủy, trả hàng; mở danh sách đơn dọn đơn quá hạn |
| Liên kết tra cứu | Tạo liên kết, hiện đúng một lần; khách tra cứu được bằng liên kết; khóa không nằm trong nhật ký; cấp lại làm liên kết cũ hết hiệu lực |
| Danh sách | Tìm theo đuôi mã đơn, điện thoại có dấu cách, tên tiếng Việt; `%` khớp nguyên văn; lọc ngày theo giờ Việt Nam; ngày tương lai không có đơn; giá trị lọc sai bị bỏ qua; số đơn trên thanh lọc khớp SQL; nhóm Hoàn hàng |
| An toàn, liên kết | Tên người nhận `<script>` được mã hóa ở chi tiết và danh sách; Id đơn không tồn tại báo thân thiện; bảng điều khiển dẫn tới danh sách lọc và chi tiết đơn; trang khách không có liên kết quản trị; sổ kho khớp tồn |

## Sửa lỗi tiếng Việt bị thành dấu “?”

- **Hiện tượng:** địa chỉ và giờ mở cửa ở đầu trang, chân trang và trang Liên hệ hiện “H? Long, Qu?ng Ninh”, “9:00 ? 21:00, th? Hai ??n Ch? nh?t”.
- **Nguyên nhân:** không phải font. Font Be Vietnam Pro và Noto Serif có đủ bộ ký tự Việt và hiển thị đúng. Lỗi nằm ở dữ liệu: `sqlcmd` ghi kết quả ra pipe thì đổi chữ Việt thành `?`, kể cả có `-f 65001`. `kiem-tra-lien-he.py` đọc thông tin cửa hàng theo cách đó rồi ghi lại khi dọn dữ liệu, nên mỗi lần chạy kiểm thử lại làm hỏng dòng `THONG_TIN_CUA_HANG`.
- **Sửa:**
  - Khôi phục địa chỉ và giờ mở cửa đúng như `028_store_info.sql`.
  - Thêm `tests/http/csdl.py`: `sqlcmd` ghi kết quả ra tệp UTF-8 (`-o`) rồi mới đọc. Cả 8 script kiểm thử chuyển sang dùng hàm này.
  - Chạy lại bộ kiểm thử liên hệ: thông tin cửa hàng giữ nguyên tiếng Việt.
- **Phạm vi:** đã quét mọi cột `nvarchar` trong database; chỉ 2 ô của `THONG_TIN_CUA_HANG` bị hỏng. Sản phẩm, danh mục, tài khoản, đơn và nhật ký không bị ảnh hưởng. Đã quét chữ hiển thị của 10 trang khách và 13 trang quản trị: không còn ký tự `?` lạ, thực thể HTML lộ ra hay chữ lỗi mã hóa.
