# Database GemWorld

Script SQL chạy trên SQL Server, database riêng `GemWorld`. Dùng SSMS, SQL Server Object Explorer hoặc `sqlcmd`.

File SQL lưu UTF-8 có BOM. Khi chạy bằng `sqlcmd`, thêm `-f 65001` để tiếng Việt không bị lỗi mã hóa:

```powershell
sqlcmd -S localhost -E -C -f 65001 -b -i database\001_catalog_schema.sql
sqlcmd -S localhost -E -C -f 65001 -b -i database\002_catalog_procedures.sql
sqlcmd -S localhost -E -C -f 65001 -b -i database\003_catalog_seed.sql
```

`-E` đăng nhập Windows; dùng SQL Authentication thì thay bằng `-U <user> -P <mật khẩu>` (không lưu mật khẩu vào file trong repo). Script đã tự bật `QUOTED_IDENTIFIER` và `ANSI_NULLS` cần cho index có điều kiện.

## Các file hiện có

| File | Nội dung |
| --- | --- |
| `001_catalog_schema.sql` | Tạo database nếu chưa có; bảng `DANH_MUC`, `LOAI_DA`, `SAN_PHAM`, `ANH_SAN_PHAM` và ràng buộc giá, tồn, lượng giữ, hàng độc bản |
| `002_catalog_procedures.sql` | `sp_DanhMuc_DanhSachCongKhai`, `sp_LoaiDa_DanhSachCongKhai`, `sp_SanPham_DanhSach`, `sp_SanPham_ChiTiet` |
| `003_catalog_seed.sql` | 4 danh mục, 7 loại đá, 16 sản phẩm, 32 ảnh |

## Thứ tự chạy

Số file thể hiện module sở hữu, không phải thứ tự sắp xếp theo tên. Thứ tự đúng khi đủ module:

```text
001 → 002 → 003 → 004 → 005 → 022 → 007 → 023 → 025 → 008 → 026 → 009 → 011 → 010 → 013 → 016 → 017 → 019 → 020 → 021 → 024 → demo
```

Chỉ chạy các file đang có trong thư mục; bảng trên được cập nhật cùng pull request thêm script mới.

## Nguyên tắc

- Schema chỉ tạo phần còn thiếu; procedure dùng `CREATE OR ALTER`; seed nhận diện bằng mã cố định và không nhân bản khi chạy lại.
- Chạy lại seed không ghi đè giá, tồn kho, lượng giữ, trạng thái hoặc nội dung đã sửa trong quản trị.
- Không commit file `.mdf`, `.ldf`, `.bak`.
