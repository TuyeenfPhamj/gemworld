/*
    GemWorld 013 - Quản trị tài khoản (F06). Chạy sau 005 và 008 (dùng fn_QuanTri_CoQuyen).
    Mọi thao tác kiểm tra quyền taikhoan.quanly của người thao tác ngay trong SQL.
    Quy tắc:
      - Không tự đổi vai trò, khóa, lưu trữ, xóa hay đặt lại mật khẩu của chính mình (dùng Hồ sơ / Đổi mật khẩu).
      - Luôn còn ít nhất một admin hoạt động: các thao tác có thể làm giảm số admin giữ khóa ứng dụng
        'GemWorld.AdminCuoi' nên hai admin thao tác đồng thời cũng không thể cùng lúc làm mất admin cuối.
      - Đổi vai trò, đặt lại mật khẩu, khóa, lưu trữ: tăng PhienBanXacThuc, phiên đang mở bị từ chối ở request kế tiếp.
      - Xóa thật chỉ với tài khoản chưa có lịch sử (chưa từng thao tác, đăng nhập, xử lý đơn/kho/tiền); còn lại lưu trữ.
    KetQua: thanh_cong | da_ton_tai | khong_hop_le | khong_co_quyen | khong_tim_thay | xung_dot | admin_cuoi
            | co_lich_su | tu_thao_tac
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO

-- Tài khoản đã để lại dấu vết (FK hoặc nhật ký do chính tài khoản thực hiện): không xóa thật, chỉ lưu trữ.
CREATE OR ALTER FUNCTION dbo.fn_TaiKhoan_CoLichSu (@Id int)
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE Id = @Id AND LanDangNhapCuoi IS NOT NULL)
        OR EXISTS (SELECT 1 FROM dbo.NHAT_KY_HE_THONG WHERE NguoiId = @Id)
        OR EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE NguoiTaoId = @Id)
        OR EXISTS (SELECT 1 FROM dbo.LICH_SU_DON_HANG WHERE NguoiThucHienId = @Id)
        OR EXISTS (SELECT 1 FROM dbo.BIEN_DONG_TON_KHO WHERE NguoiId = @Id)
        OR EXISTS (SELECT 1 FROM dbo.GIAO_DICH_THANH_TOAN WHERE NguoiXacNhanId = @Id)
        OR EXISTS (SELECT 1 FROM dbo.YEU_CAU_HOAN_HANG WHERE @Id IN (NguoiTaoId, NguoiDuyetId, NguoiNhanId))
    THEN 1 ELSE 0 END;
END;
GO

/*
    Danh sách có tìm kiếm (tên đăng nhập, họ tên, email, điện thoại; khớp nguyên văn, không diễn giải % _ [),
    lọc vai trò/trạng thái, phân trang. Không trả mã băm mật khẩu.
    @TrangThai: hoat_dong | khoa | luu_tru | NULL (mọi tài khoản chưa lưu trữ).
    Tables[0]: Tong, Trang, SoTrang. Tables[1]: các dòng của trang.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_DanhSach
    @TuKhoa nvarchar(100) = NULL,
    @VaiTro varchar(10) = NULL,
    @TrangThai varchar(10) = NULL,
    @Trang int = 1,
    @KichThuocTrang int = 20
AS
BEGIN
    SET NOCOUNT ON;
    SET @TuKhoa = NULLIF(LTRIM(RTRIM(@TuKhoa)), N'');
    IF @KichThuocTrang NOT BETWEEN 5 AND 100 SET @KichThuocTrang = 20;

    DECLARE @Loc TABLE (Id int PRIMARY KEY);
    INSERT @Loc (Id)
    SELECT t.Id
    FROM dbo.TAI_KHOAN t
    WHERE (@VaiTro IS NULL OR t.VaiTro = @VaiTro)
      AND ((@TrangThai IS NULL AND t.DaLuuTru = 0)
        OR (@TrangThai = 'hoat_dong' AND t.DaLuuTru = 0 AND t.HoatDong = 1)
        OR (@TrangThai = 'khoa' AND t.DaLuuTru = 0 AND t.HoatDong = 0)
        OR (@TrangThai = 'luu_tru' AND t.DaLuuTru = 1))
      AND (@TuKhoa IS NULL
        OR CHARINDEX(@TuKhoa, t.TenDangNhap COLLATE Vietnamese_100_CI_AS) > 0
        OR CHARINDEX(@TuKhoa, t.HoTen) > 0
        OR CHARINDEX(@TuKhoa, ISNULL(t.Email, N'')) > 0
        OR CHARINDEX(@TuKhoa, ISNULL(t.DienThoai, '')) > 0);

    DECLARE @Tong int = (SELECT COUNT(*) FROM @Loc);
    DECLARE @SoTrang int = CASE WHEN @Tong = 0 THEN 1 ELSE (@Tong + @KichThuocTrang - 1) / @KichThuocTrang END;
    IF @Trang IS NULL OR @Trang < 1 SET @Trang = 1;
    IF @Trang > @SoTrang SET @Trang = @SoTrang;

    SELECT @Tong AS Tong, @Trang AS Trang, @SoTrang AS SoTrang;

    SELECT t.Id, t.TenDangNhap, t.HoTen, t.Email, t.DienThoai, t.VaiTro, t.HoatDong, t.DaLuuTru, t.LanDangNhapCuoi, t.NgayTao
    FROM dbo.TAI_KHOAN t
    INNER JOIN @Loc l ON l.Id = t.Id
    ORDER BY t.DaLuuTru, CASE t.VaiTro WHEN 'admin' THEN 0 ELSE 1 END, t.TenDangNhap
    OFFSET (@Trang - 1) * @KichThuocTrang ROWS FETCH NEXT @KichThuocTrang ROWS ONLY;
END;
GO

-- Một tài khoản cho trang sửa (không có mã băm mật khẩu), kèm cờ có lịch sử và số admin đang hoạt động.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_ChiTiet
    @Id int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT t.Id, t.TenDangNhap, t.HoTen, t.Email, t.DienThoai, t.VaiTro, t.HoatDong, t.DaLuuTru, t.LanDangNhapCuoi,
        t.NgayTao, t.NgayCapNhat, t.RowVersion, dbo.fn_TaiKhoan_CoLichSu(t.Id) AS CoLichSu,
        (SELECT COUNT(*) FROM dbo.TAI_KHOAN a WHERE a.VaiTro = 'admin' AND a.HoatDong = 1 AND a.DaLuuTru = 0) AS SoAdminHoatDong
    FROM dbo.TAI_KHOAN t
    WHERE t.Id = @Id;
END;
GO

-- Tạo tài khoản từ module quản trị: kiểm tra quyền rồi dùng lại sp_TaiKhoan_Tao (mã băm do website tạo).
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_Tao
    @TenDangNhap varchar(50),
    @HoTen nvarchar(100),
    @Email nvarchar(254) = NULL,
    @DienThoai varchar(15) = NULL,
    @MatKhauBam varchar(100),
    @VaiTro varchar(10),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'taikhoan.quanly') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;
    IF LEN(LTRIM(RTRIM(ISNULL(@HoTen, N'')))) = 0 OR @TenDangNhap IS NULL
        OR LEN(@TenDangNhap) NOT BETWEEN 3 AND 50 OR @TenDangNhap LIKE '%[^a-z0-9._-]%' COLLATE Latin1_General_100_BIN2
    BEGIN
        SELECT 'khong_hop_le' AS KetQua, CAST(NULL AS int) AS Id;
        RETURN;
    END;
    EXEC dbo.sp_TaiKhoan_Tao @TenDangNhap = @TenDangNhap, @HoTen = @HoTen, @Email = @Email, @DienThoai = @DienThoai,
        @MatKhauBam = @MatKhauBam, @VaiTro = @VaiTro, @NguoiTaoId = @NguoiId, @DiaChiIp = @DiaChiIp;
END;
GO

/*
    Sửa họ tên, email, điện thoại, vai trò. Đổi vai trò thì tăng PhienBanXacThuc; hạ admin cuối thì từ chối.
    @RowVersion: phiên bản người sửa đang thấy.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_CapNhat
    @Id int,
    @RowVersion binary(8),
    @HoTen nvarchar(100),
    @Email nvarchar(254) = NULL,
    @DienThoai varchar(15) = NULL,
    @VaiTro varchar(10),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @HoTen = LTRIM(RTRIM(@HoTen));

    IF @RowVersion IS NULL OR LEN(ISNULL(@HoTen, N'')) = 0 OR @VaiTro NOT IN ('admin', 'staff')
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    EXEC sp_getapplock @Resource = 'GemWorld.AdminCuoi', @LockMode = 'Exclusive', @LockOwner = 'Transaction';

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'taikhoan.quanly') = 0
    BEGIN
        ROLLBACK;
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;

    DECLARE @VaiTroCu varchar(10), @HoatDong bit, @DaLuuTru bit, @RV binary(8), @Truoc nvarchar(2000);
    SELECT @VaiTroCu = VaiTro, @HoatDong = HoatDong, @DaLuuTru = DaLuuTru, @RV = RowVersion,
        @Truoc = (SELECT HoTen, Email, DienThoai, VaiTro FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM dbo.TAI_KHOAN WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @Id;

    IF @VaiTroCu IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @RV <> @RowVersion
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    IF @VaiTro <> @VaiTroCu AND @Id = @NguoiId
    BEGIN
        ROLLBACK;
        SELECT 'tu_thao_tac' AS KetQua;
        RETURN;
    END;
    IF @VaiTroCu = 'admin' AND @VaiTro <> 'admin' AND @HoatDong = 1 AND @DaLuuTru = 0
        AND NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0 AND Id <> @Id)
    BEGIN
        ROLLBACK;
        SELECT 'admin_cuoi' AS KetQua;
        RETURN;
    END;

    UPDATE dbo.TAI_KHOAN
    SET HoTen = @HoTen, Email = NULLIF(LTRIM(RTRIM(@Email)), N''), DienThoai = NULLIF(LTRIM(RTRIM(@DienThoai)), ''),
        VaiTro = @VaiTro, NgayCapNhat = SYSUTCDATETIME(),
        PhienBanXacThuc = PhienBanXacThuc + CASE WHEN @VaiTro <> @VaiTroCu THEN 1 ELSE 0 END
    WHERE Id = @Id;

    DECLARE @Sau nvarchar(2000) = (SELECT HoTen, Email, DienThoai, VaiTro FROM dbo.TAI_KHOAN WHERE Id = @Id
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'sua_tai_khoan', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @Truoc = @Truoc, @Sau = @Sau, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

-- Đặt lại mật khẩu cho tài khoản khác (mã băm BCrypt do website tạo); thu hồi mọi phiên của tài khoản đó.
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_DatMatKhau
    @Id int,
    @MatKhauBam varchar(100),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF LEN(ISNULL(@MatKhauBam, '')) < 50
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'taikhoan.quanly') = 0
    BEGIN
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;
    IF @Id = @NguoiId
    BEGIN
        SELECT 'tu_thao_tac' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    UPDATE dbo.TAI_KHOAN
    SET MatKhauBam = @MatKhauBam, PhienBanXacThuc = PhienBanXacThuc + 1, NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @Id AND DaLuuTru = 0;
    IF @@ROWCOUNT = 0
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    -- Không ghi mật khẩu hay mã băm vào nhật ký.
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'dat_lai_mat_khau', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Khóa / mở khóa / lưu trữ / khôi phục tài khoản.
      khoa      HoatDong = 0, thu hồi phiên
      mo        HoatDong = 1 (tài khoản chưa lưu trữ)
      luu_tru   DaLuuTru = 1, HoatDong = 0, thu hồi phiên (ẩn khỏi danh sách thường, không đăng nhập được)
      khoi_phuc DaLuuTru = 0, vẫn khóa cho tới khi mở
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_DatTrangThai
    @Id int,
    @RowVersion binary(8),
    @HanhDong varchar(10),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @RowVersion IS NULL OR @HanhDong NOT IN ('khoa', 'mo', 'luu_tru', 'khoi_phuc')
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    EXEC sp_getapplock @Resource = 'GemWorld.AdminCuoi', @LockMode = 'Exclusive', @LockOwner = 'Transaction';

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'taikhoan.quanly') = 0
    BEGIN
        ROLLBACK;
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;
    IF @Id = @NguoiId
    BEGIN
        ROLLBACK;
        SELECT 'tu_thao_tac' AS KetQua;
        RETURN;
    END;

    DECLARE @VaiTro varchar(10), @HoatDong bit, @DaLuuTru bit, @RV binary(8);
    SELECT @VaiTro = VaiTro, @HoatDong = HoatDong, @DaLuuTru = DaLuuTru, @RV = RowVersion
    FROM dbo.TAI_KHOAN WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @Id;

    IF @VaiTro IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @RV <> @RowVersion
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    -- Thao tác không hợp với trạng thái hiện tại (mở tài khoản đã lưu trữ, khôi phục tài khoản chưa lưu trữ...).
    IF (@HanhDong = 'khoa' AND (@DaLuuTru = 1 OR @HoatDong = 0))
        OR (@HanhDong = 'mo' AND (@DaLuuTru = 1 OR @HoatDong = 1))
        OR (@HanhDong = 'luu_tru' AND @DaLuuTru = 1)
        OR (@HanhDong = 'khoi_phuc' AND @DaLuuTru = 0)
    BEGIN
        ROLLBACK;
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;
    IF @HanhDong IN ('khoa', 'luu_tru') AND @VaiTro = 'admin' AND @HoatDong = 1 AND @DaLuuTru = 0
        AND NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0 AND Id <> @Id)
    BEGIN
        ROLLBACK;
        SELECT 'admin_cuoi' AS KetQua;
        RETURN;
    END;

    UPDATE dbo.TAI_KHOAN
    SET HoatDong = CASE @HanhDong WHEN 'mo' THEN 1 WHEN 'khoi_phuc' THEN 0 ELSE 0 END,
        DaLuuTru = CASE @HanhDong WHEN 'luu_tru' THEN 1 WHEN 'khoi_phuc' THEN 0 ELSE DaLuuTru END,
        PhienBanXacThuc = PhienBanXacThuc + CASE WHEN @HanhDong IN ('khoa', 'luu_tru') THEN 1 ELSE 0 END,
        NgayCapNhat = SYSUTCDATETIME()
    WHERE Id = @Id;

    DECLARE @NhatKy varchar(40) = 'tai_khoan_' + @HanhDong;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = @NhatKy, @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO

/*
    Xóa thật tài khoản thử: chưa có lịch sử, không phải chính mình, không làm mất admin hoạt động cuối.
    Có lịch sử thì trả co_lich_su (giao diện đề nghị lưu trữ). Kiểm tra trong transaction để không phát sinh liên kết xen giữa.
*/
CREATE OR ALTER PROCEDURE dbo.sp_QuanTriTaiKhoan_Xoa
    @Id int,
    @RowVersion binary(8),
    @NguoiId int,
    @DiaChiIp varchar(45) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @RowVersion IS NULL
    BEGIN
        SELECT 'khong_hop_le' AS KetQua;
        RETURN;
    END;

    BEGIN TRANSACTION;
    EXEC sp_getapplock @Resource = 'GemWorld.AdminCuoi', @LockMode = 'Exclusive', @LockOwner = 'Transaction';

    IF dbo.fn_QuanTri_CoQuyen(@NguoiId, 'taikhoan.quanly') = 0
    BEGIN
        ROLLBACK;
        SELECT 'khong_co_quyen' AS KetQua;
        RETURN;
    END;
    IF @Id = @NguoiId
    BEGIN
        ROLLBACK;
        SELECT 'tu_thao_tac' AS KetQua;
        RETURN;
    END;

    DECLARE @VaiTro varchar(10), @HoatDong bit, @DaLuuTru bit, @RV binary(8), @Truoc nvarchar(2000);
    SELECT @VaiTro = VaiTro, @HoatDong = HoatDong, @DaLuuTru = DaLuuTru, @RV = RowVersion,
        @Truoc = (SELECT TenDangNhap, HoTen, VaiTro FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
    FROM dbo.TAI_KHOAN WITH (UPDLOCK, HOLDLOCK, ROWLOCK)
    WHERE Id = @Id;

    IF @VaiTro IS NULL
    BEGIN
        ROLLBACK;
        SELECT 'khong_tim_thay' AS KetQua;
        RETURN;
    END;
    IF @RV <> @RowVersion
    BEGIN
        ROLLBACK;
        SELECT 'xung_dot' AS KetQua;
        RETURN;
    END;
    IF dbo.fn_TaiKhoan_CoLichSu(@Id) = 1
    BEGIN
        ROLLBACK;
        SELECT 'co_lich_su' AS KetQua;
        RETURN;
    END;
    IF @VaiTro = 'admin' AND @HoatDong = 1 AND @DaLuuTru = 0
        AND NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0 AND Id <> @Id)
    BEGIN
        ROLLBACK;
        SELECT 'admin_cuoi' AS KetQua;
        RETURN;
    END;

    DELETE dbo.TAI_KHOAN WHERE Id = @Id;
    EXEC dbo.sp_NhatKy_Ghi @NguoiId = @NguoiId, @HanhDong = 'xoa_tai_khoan', @LoaiDoiTuong = 'tai_khoan',
        @DoiTuongId = @Id, @Truoc = @Truoc, @DiaChiIp = @DiaChiIp;
    COMMIT;
    SELECT 'thanh_cong' AS KetQua;
END;
GO
