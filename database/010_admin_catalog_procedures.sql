/*
    GemWorld 010 - Procedure quản trị catalog: soạn mô tả sản phẩm bằng trình soạn thảo FreeTextBox.
    Website lọc HTML (HtmlAnToan) trước khi gọi; procedure chỉ lưu, kiểm tra phiên bản dòng và ghi nhật ký.
    CREATE OR ALTER và ALTER có điều kiện nên chạy lại an toàn, không xóa dữ liệu.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

-- Mô tả có định dạng cần chỗ hơn chữ thuần: nới SAN_PHAM.MoTa lên nvarchar(4000) cho database tạo trước bản 1.1.
IF EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.SAN_PHAM') AND name = N'MoTa' AND max_length <> -1 AND max_length < 8000
)
    ALTER TABLE dbo.SAN_PHAM ALTER COLUMN MoTa nvarchar(4000) NOT NULL;
GO

-- Danh sách chọn sản phẩm cho các trang quản trị (trừ hàng đã lưu trữ).
CREATE OR ALTER PROCEDURE dbo.sp_QuanTri_SanPham_DanhSachChon
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.Id, s.Ma, s.Ten, d.Ten AS TenDanhMuc, s.TrangThai
    FROM dbo.SAN_PHAM s
    JOIN dbo.DANH_MUC d ON d.Id = s.DanhMucId
    WHERE s.TrangThai <> 'luu_tru'
    ORDER BY d.ThuTu, d.Ten, s.Ma;
END;
GO

-- Mô tả hiện tại và phiên bản dòng để chống ghi đè khi hai người cùng sửa.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTri_SanPham_DocMoTa
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.Id, s.Ma, s.Ten, s.MoTa, s.TrangThai, s.NgayCapNhat, s.RowVersion
    FROM dbo.SAN_PHAM s
    WHERE s.Id = @Id AND s.TrangThai <> 'luu_tru';
END;
GO

-- Lưu mô tả đã lọc. KetQua: 1 = đã lưu, 0 = sản phẩm vừa được người khác sửa hoặc không còn sửa được.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTri_SanPham_CapNhatMoTa
    @Id int,
    @RowVersion binary(8),
    @MoTa nvarchar(4000),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;

    DECLARE @MoTaCu nvarchar(4000);
    SELECT @MoTaCu = MoTa
    FROM dbo.SAN_PHAM WITH (UPDLOCK, HOLDLOCK)
    WHERE Id = @Id AND RowVersion = @RowVersion AND TrangThai <> 'luu_tru';

    IF @@ROWCOUNT = 0
    BEGIN
        ROLLBACK;
        SELECT 0 AS KetQua;
        RETURN;
    END;

    UPDATE dbo.SAN_PHAM
    SET MoTa = @MoTa, NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @Id;

    -- Nhật ký chỉ ghi độ dài và mã băm, không chép cả đoạn HTML.
    DECLARE @Truoc nvarchar(2000) = (SELECT LEN(@MoTaCu) AS DoDai,
        CONVERT(varchar(16), HASHBYTES('SHA2_256', @MoTaCu), 2) AS MaBam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @Sau nvarchar(2000) = (SELECT LEN(@MoTa) AS DoDai,
        CONVERT(varchar(16), HASHBYTES('SHA2_256', @MoTa), 2) AS MaBam FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'sua_mo_ta', @LoaiDoiTuong = 'san_pham',
        @DoiTuongId = @Id, @Truoc = @Truoc, @Sau = @Sau, @DiaChiIp = @DiaChiIp;

    COMMIT;
    SELECT 1 AS KetQua;
END;
GO
