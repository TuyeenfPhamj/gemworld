# Database GemWorld

Script SQL được thêm theo từng module và chạy trên SQL Server, database riêng `GemWorld`. Chạy bằng SSMS, SQL Server Object Explorer hoặc `sqlcmd` (các file có lệnh `GO`).

Tạo database lần đầu:

```sql
IF DB_ID(N'GemWorld') IS NULL CREATE DATABASE GemWorld;
```

## Thứ tự chạy

Số file thể hiện module sở hữu, không phải thứ tự sắp xếp theo tên. Thứ tự đúng khi đủ module:

```text
001 → 002 → 003 → 004 → 005 → 022 → 007 → 023 → 025 → 008 → 026 → 009 → 011 → 010 → 013 → 016 → 017 → 019 → 020 → 021 → 024 → demo
```

Chỉ chạy các file đang có trong thư mục; bảng này được cập nhật cùng pull request thêm script mới.

## Nguyên tắc

- Schema chỉ tạo phần còn thiếu; procedure dùng `CREATE OR ALTER`; seed nhận diện bằng mã cố định và không nhân bản khi chạy lại.
- Chạy lại script không đặt lại tồn kho, trạng thái đơn hoặc mật khẩu đã đổi.
- Không commit file `.mdf`, `.ldf`, `.bak`.
