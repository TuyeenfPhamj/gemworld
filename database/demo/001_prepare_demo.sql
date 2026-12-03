/*
    GemWorld demo 001 - Bộ dữ liệu trình diễn (F10). Chạy sau toàn bộ script trong database/ (thứ tự: biến $ThuTu trong scripts/xuat-csdl.ps1).

    Thêm phần còn thiếu, không ghi đè dữ liệu vận hành:
      - 5 tài khoản quản trị: 2 quản trị viên (quanly, quocbao) + 3 nhân viên (nhanvien, ngoctram, hoanglong).
        Tài khoản đã có (theo tên đăng nhập) giữ nguyên mật khẩu, vai trò, trạng thái. Mật khẩu chỉ có dạng băm BCrypt
        (EnhancedHashPassword, độ khó 11, cùng thư viện website); mật khẩu rõ không nằm trong repo.
      - 8 đơn: 1 nháp, 2 chờ xác nhận (hạn giữ 24 giờ tính từ lúc chạy), 1 đã xác nhận, 1 đang giao, 2 hoàn thành
        (đã thu tiền), 1 đã hủy. Mỗi đơn nhận diện bằng MaGuiLap cố định; đơn đã có thì bỏ qua cả đơn, không đặt lại
        trạng thái, tồn hay tiền. Đơn đi qua đúng procedure nghiệp vụ (đặt, gửi xử lý, xác nhận, xuất kho, hoàn thành,
        hủy, thu tiền) nên lịch sử, sổ kho, giao dịch và nhật ký khớp trạng thái.
      - 2 đánh giá của khách đã mua (gắn dòng đơn hoàn thành, hiện nhãn "Đã mua hàng").
    Danh mục, sản phẩm, ảnh và 180 đánh giá mẫu nằm ở 003, 027, 021.

    Toàn bộ chạy trong một transaction: lỗi ở bất kỳ bước nào thì không ghi gì.
    Đơn web tạo ở đây có khóa tra cứu ngẫu nhiên không lưu lại; cần liên kết thì cấp lại trong trang chi tiết đơn.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
USE GemWorld;
GO
SET NOCOUNT ON;
GO
DROP PROCEDURE IF EXISTS #gw_chuyen, #gw_thu, #gw_dat_web, #gw_tao_nhap, #gw_danh_gia;
GO
-- Thủ tục tạm (chỉ sống trong phiên chạy script): gọi procedure nghiệp vụ và dừng ngay nếu kết quả khác thành công.
CREATE PROCEDURE #gw_chuyen @DonHangId int, @Cu varchar(20), @Moi varchar(20), @NguoiId int, @LyDo nvarchar(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kq TABLE (KetQua varchar(30), TrangThai varchar(20));
    DECLARE @Ma uniqueidentifier = NEWID();
    INSERT @kq EXEC dbo.sp_DonHang_ChuyenTrangThai @DonHangId = @DonHangId, @TrangThaiCu = @Cu, @TrangThaiMoi = @Moi,
        @NguoiId = @NguoiId, @MaThaoTac = @Ma, @LyDo = @LyDo;
    IF NOT EXISTS (SELECT 1 FROM @kq WHERE KetQua = 'thanh_cong' AND TrangThai = @Moi)
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Không chuyển được đơn ', @DonHangId, N' sang ', @Moi, N': ', (SELECT TOP 1 KetQua FROM @kq));
        THROW 50001, @tb, 1;
    END;
END;
GO
CREATE PROCEDURE #gw_thu @DonHangId int, @NguoiId int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @kq TABLE (KetQua varchar(30));
    DECLARE @Ma uniqueidentifier = NEWID(), @Tien decimal(18,0) = (SELECT TongTien - DaThu FROM dbo.DON_HANG WHERE Id = @DonHangId);
    INSERT @kq EXEC dbo.sp_DonHang_GhiThanhToan @DonHangId = @DonHangId, @Loai = 'thu', @SoTien = @Tien,
        @LyDo = N'Thu tiền mặt khi giao hàng (COD)', @NguoiId = @NguoiId, @MaThaoTac = @Ma;
    IF NOT EXISTS (SELECT 1 FROM @kq WHERE KetQua = 'thanh_cong')
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Không ghi được tiền thu cho đơn ', @DonHangId, N': ', (SELECT TOP 1 KetQua FROM @kq));
        THROW 50002, @tb, 1;
    END;
END;
GO
-- Đơn khách đặt trên website (sp_DonHang_Dat, giá và phí lấy đúng giá hiện hành). Trả Id đơn qua @DonHangId.
CREATE PROCEDURE #gw_dat_web @MaGuiLap uniqueidentifier, @Ten nvarchar(100), @DienThoai varchar(10), @DiaChi nvarchar(300),
    @GhiChu nvarchar(500), @Hang xml, @DonHangId int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- @Hang: <x><sp ma="GW-D004" sl="1"/>...</x>
    -- Thủ tục tạm nằm trong tempdb (collation của máy chủ) nên so mã sản phẩm phải ghi rõ collation của database.
    DECLARE @Dong TABLE (SanPhamId int, SoLuong int, Gia decimal(18,0));
    INSERT @Dong SELECT s.Id, x.n.value('@sl', 'int'), s.Gia
    FROM @Hang.nodes('/x/sp') AS x(n)
    JOIN dbo.SAN_PHAM s ON s.Ma = x.n.value('@ma', 'varchar(30)') COLLATE Vietnamese_100_CI_AS;
    IF (SELECT COUNT(*) FROM @Dong) <> @Hang.value('count(/x/sp)', 'int')
        THROW 50003, N'Thiếu sản phẩm dùng cho đơn demo (kiểm tra 003_catalog_seed.sql).', 1;
    DECLARE @xml xml = (SELECT SanPhamId AS [@id], SoLuong AS [@sl], Gia AS [@gia] FROM @Dong FOR XML PATH('sp'), ROOT('gio'), TYPE);
    DECLARE @Phi decimal(18,0) = dbo.fn_DonHang_PhiGiao();
    DECLARE @Bam binary(32) = HASHBYTES('SHA2_256', CONVERT(nvarchar(max), @xml) + @Ten + @DienThoai + @DiaChi);
    DECLARE @Khoa binary(32) = HASHBYTES('SHA2_256', CRYPT_GEN_RANDOM(32));
    DECLARE @kq TABLE (KetQua varchar(30), DonHangId int NULL, Ma varchar(12) NULL);
    INSERT @kq EXEC dbo.sp_DonHang_Dat @MaGuiLap = @MaGuiLap, @MaBamNoiDung = @Bam, @KhoaTraCuuBam = @Khoa,
        @TenNguoiNhan = @Ten, @DienThoai = @DienThoai, @DiaChi = @DiaChi, @GhiChu = @GhiChu, @DanhSach = @xml, @PhiGiaoDaXem = @Phi;
    SELECT @DonHangId = DonHangId FROM @kq WHERE KetQua = 'thanh_cong';
    IF @DonHangId IS NULL
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Không đặt được đơn demo ', @Ten, N': ', (SELECT TOP 1 KetQua FROM @kq), N' (hết hàng hoặc ngừng bán?)');
        THROW 50004, @tb, 1;
    END;
END;
GO
-- Đơn nhân viên tạo tại cửa hàng (sp_DonHang_TaoNhap, trạng thái nháp).
CREATE PROCEDURE #gw_tao_nhap @MaGuiLap uniqueidentifier, @Ten nvarchar(100), @DienThoai varchar(10), @DiaChi nvarchar(300),
    @GhiChu nvarchar(500), @Hang xml, @NguoiId int, @DonHangId int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- Thủ tục tạm nằm trong tempdb (collation của máy chủ) nên so mã sản phẩm phải ghi rõ collation của database.
    DECLARE @Dong TABLE (SanPhamId int, SoLuong int, Gia decimal(18,0));
    INSERT @Dong SELECT s.Id, x.n.value('@sl', 'int'), s.Gia
    FROM @Hang.nodes('/x/sp') AS x(n)
    JOIN dbo.SAN_PHAM s ON s.Ma = x.n.value('@ma', 'varchar(30)') COLLATE Vietnamese_100_CI_AS;
    IF (SELECT COUNT(*) FROM @Dong) <> @Hang.value('count(/x/sp)', 'int')
        THROW 50003, N'Thiếu sản phẩm dùng cho đơn demo (kiểm tra 003_catalog_seed.sql).', 1;
    DECLARE @xml xml = (SELECT SanPhamId AS [@id], SoLuong AS [@sl] FROM @Dong FOR XML PATH('sp'), ROOT('gio'), TYPE);
    DECLARE @kq TABLE (KetQua varchar(30), DonHangId int NULL, Ma varchar(12) NULL);
    INSERT @kq EXEC dbo.sp_DonHang_TaoNhap @MaGuiLap = @MaGuiLap, @TenNguoiNhan = @Ten, @DienThoai = @DienThoai, @DiaChi = @DiaChi,
        @GhiChu = @GhiChu, @DanhSach = @xml, @NguoiId = @NguoiId;
    SELECT @DonHangId = DonHangId FROM @kq WHERE KetQua = 'thanh_cong';
    IF @DonHangId IS NULL
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Không tạo được đơn nháp demo ', @Ten, N': ', (SELECT TOP 1 KetQua FROM @kq));
        THROW 50005, @tb, 1;
    END;
END;
GO
-- Đánh giá của khách đã mua, gắn đơn (bỏ qua nếu dòng đơn đã có bài).
CREATE PROCEDURE #gw_danh_gia @DonHangId int, @MaSanPham varchar(30), @Ten nvarchar(60), @SoSao tinyint,
    @NoiDung nvarchar(1000), @PhanHoi nvarchar(500), @NguoiId int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @SanPhamId int, @MaDon varchar(12) = (SELECT Ma FROM dbo.DON_HANG WHERE Id = @DonHangId);
    SELECT @SanPhamId = c.SanPhamId FROM dbo.CHI_TIET_DON_HANG c JOIN dbo.SAN_PHAM s ON s.Id = c.SanPhamId
    WHERE c.DonHangId = @DonHangId AND s.Ma = @MaSanPham COLLATE Vietnamese_100_CI_AS;
    IF EXISTS (SELECT 1 FROM dbo.DANH_GIA g JOIN dbo.CHI_TIET_DON_HANG c ON c.Id = g.ChiTietDonHangId
               WHERE c.DonHangId = @DonHangId AND c.SanPhamId = @SanPhamId) RETURN;
    DECLARE @Ngay date = CAST(SWITCHOFFSET(SYSDATETIMEOFFSET(), '+07:00') AS date);
    DECLARE @kq TABLE (KetQua varchar(30), Id int NULL);
    INSERT @kq EXEC dbo.sp_QuanTriDanhGia_Luu @SanPhamId = @SanPhamId, @MaDonHang = @MaDon, @TenNguoiGui = @Ten, @SoSao = @SoSao,
        @NoiDung = @NoiDung, @PhanHoiCuaHang = @PhanHoi, @NgayDanhGia = @Ngay, @TrangThai = 'da_duyet', @NguoiId = @NguoiId;
    IF NOT EXISTS (SELECT 1 FROM @kq WHERE KetQua = 'thanh_cong')
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Không thêm được đánh giá cho đơn ', @MaDon, N': ', (SELECT TOP 1 KetQua FROM @kq));
        THROW 50006, @tb, 1;
    END;
END;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.sp_DonHang_TaoNhap', N'P') IS NULL OR OBJECT_ID(N'dbo.sp_QuanTriDanhGia_Luu', N'P') IS NULL
    OR OBJECT_ID(N'dbo.THONG_TIN_CUA_HANG', N'U') IS NULL
    THROW 50000, N'Chưa chạy đủ script trong database/ (cần đến 024).', 1;

-------------------------------------------------------------------------------------------------------------------
-- 1. Tài khoản: 2 quản trị viên + 3 nhân viên. Thông tin liên hệ là thông tin giả của cửa hàng.
-------------------------------------------------------------------------------------------------------------------
DECLARE @TK TABLE (ThuTu int, TenDangNhap varchar(50), HoTen nvarchar(100), Email nvarchar(254), DienThoai varchar(15), VaiTro varchar(10), Bam varchar(100));
INSERT @TK VALUES
    (1, 'quanly',    N'Nguyễn Minh Anh', N'quanly@gemworld.vn',   NULL,         'admin', '$2a$11$bTiNR09J5HUUsnq06Xl61ORhJoVXxJribdIYqy/9rjXH7z.MAircG'),
    (2, 'quocbao',   N'Phạm Quốc Bảo',   N'bao.pham@gemworld.vn', '0962392723', 'admin', '$2a$11$WA2itQ2mkHiRZZCcTrPGj.eLf6rPelWEVBbqs2xuSlYHmD.wbHhQq'),
    (3, 'nhanvien',  N'Trần Thu Hà',     N'ha.tran@gemworld.vn',  '0962392723', 'staff', '$2a$11$QuwSvM9iMa1mot0.Q9mdzuJNNUlJawSJ9ISv7woOs5loOypmwZfLi'),
    (4, 'ngoctram',  N'Lê Ngọc Trâm',    N'tram.le@gemworld.vn',  '0962392723', 'staff', '$2a$11$AaaxLTol5HmBc5C8sQR2QO/.aSaOxd46c2kr39/.cAxd/rBNTa./e'),
    (5, 'hoanglong', N'Đỗ Hoàng Long',   N'long.do@gemworld.vn',  '0962392723', 'staff', '$2a$11$ypXOoan2afBuT.EyPwTvo.uzF7id6JX6VgcGi0Gd8UJ0TsOdIrfCm');

DECLARE @i int = 1, @Ten varchar(50), @HoTen nvarchar(100), @Email nvarchar(254), @DT varchar(15), @VaiTro varchar(10), @Bam varchar(100),
    @NguoiTao int, @TaiKhoanMoi int = 0;
DECLARE @kqTK TABLE (KetQua varchar(30), Id int NULL);
WHILE @i <= 5
BEGIN
    SELECT @Ten = TenDangNhap, @HoTen = HoTen, @Email = Email, @DT = DienThoai, @VaiTro = VaiTro, @Bam = Bam FROM @TK WHERE ThuTu = @i;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE TenDangNhap = @Ten)
    BEGIN
        -- Người tạo: quản trị viên đang hoạt động đầu tiên (NULL khi database chưa có tài khoản nào).
        SET @NguoiTao = (SELECT TOP 1 Id FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0 ORDER BY Id);
        DELETE @kqTK;
        INSERT @kqTK EXEC dbo.sp_TaiKhoan_Tao @TenDangNhap = @Ten, @HoTen = @HoTen, @Email = @Email, @DienThoai = @DT,
            @MatKhauBam = @Bam, @VaiTro = @VaiTro, @NguoiTaoId = @NguoiTao;
        IF NOT EXISTS (SELECT 1 FROM @kqTK WHERE KetQua = 'thanh_cong')
        BEGIN
            DECLARE @tbTK nvarchar(200) = CONCAT(N'Không tạo được tài khoản ', @Ten, N': ', (SELECT TOP 1 KetQua FROM @kqTK));
            THROW 50010, @tbTK, 1;
        END;
        SET @TaiKhoanMoi += 1;
    END;
    SET @i += 1;
END;

-- Người thao tác cho đơn demo: phải còn hoạt động và đúng vai trò (không mượn tài khoản đã khóa).
DECLARE @QuanLy int = (SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'quanly' AND VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0),
        @QuocBao int = (SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'quocbao' AND VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0),
        @ThuHa int = (SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'nhanvien' AND HoatDong = 1 AND DaLuuTru = 0),
        @NgocTram int = (SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'ngoctram' AND HoatDong = 1 AND DaLuuTru = 0),
        @HoangLong int = (SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'hoanglong' AND HoatDong = 1 AND DaLuuTru = 0);
SET @QuocBao = COALESCE(@QuocBao, @QuanLy);
SET @QuanLy = COALESCE(@QuanLy, @QuocBao);
IF @QuanLy IS NULL OR @ThuHa IS NULL OR @NgocTram IS NULL OR @HoangLong IS NULL
    THROW 50011, N'Tài khoản dùng cho đơn demo đã bị khóa, lưu trữ hoặc đổi vai trò; mở lại hoặc bỏ qua phần đơn demo.', 1;

-------------------------------------------------------------------------------------------------------------------
-- 2. Đơn hàng. Bỏ qua đơn đã có (theo MaGuiLap); đơn mới đi đủ các bước tới trạng thái đích.
-------------------------------------------------------------------------------------------------------------------
DECLARE @Don int, @DonMoi int = 0;

-- (1) Nháp tại cửa hàng: khách hẹn quay lại chọn thêm, chưa giữ hàng.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000001')
BEGIN
    EXEC #gw_tao_nhap '6f1d0c41-0a01-4c6e-9d10-000000000001', N'Vũ Thị Hồng Nhung', '0912345601',
        N'27 Lê Thánh Tông, phường Hồng Gai, Hạ Long, Quảng Ninh', N'Khách hẹn cuối tuần quay lại xem thêm bông tai cùng bộ.',
        '<x><sp ma="GW-B002" sl="2"/><sp ma="GW-N004" sl="1"/></x>', @ThuHa, @Don OUTPUT;
    SET @DonMoi += 1;
END;

-- (2) Chờ xác nhận, khách đặt trên website.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000002')
BEGIN
    EXEC #gw_dat_web '6f1d0c41-0a01-4c6e-9d10-000000000002', N'Nguyễn Hoài Thương', '0987654302',
        N'15 Trần Hưng Đạo, phường Trần Hưng Đạo, Hạ Long, Quảng Ninh', N'Gọi trước khi giao, giờ hành chính.',
        '<x><sp ma="GW-D004" sl="1"/><sp ma="GW-B002" sl="1"/></x>', @Don OUTPUT;
    SET @DonMoi += 1;
END;

-- (3) Chờ xác nhận, khách đặt trên website.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000003')
BEGIN
    EXEC #gw_dat_web '6f1d0c41-0a01-4c6e-9d10-000000000003', N'Đặng Quang Huy', '0977112203',
        N'88 Nguyễn Văn Cừ, phường Hồng Hải, Hạ Long, Quảng Ninh', N'Quà sinh nhật, nhờ gói hộp quà.',
        '<x><sp ma="GW-N005" sl="1"/></x>', @Don OUTPUT;
    SET @DonMoi += 1;
END;

-- (4) Đã xác nhận: khách web, nhân viên đã gọi xác nhận.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000004')
BEGIN
    EXEC #gw_dat_web '6f1d0c41-0a01-4c6e-9d10-000000000004', N'Trịnh Minh Châu', '0904556604',
        N'12 Cao Thắng, phường Cao Thắng, Hạ Long, Quảng Ninh', N'',
        '<x><sp ma="GW-L002" sl="1"/></x>', @Don OUTPUT;
    EXEC #gw_chuyen @Don, 'cho_xac_nhan', 'da_xac_nhan', @NgocTram;
    SET @DonMoi += 1;
END;

-- (5) Đang giao: đơn tại cửa hàng, đã xuất kho.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000005')
BEGIN
    EXEC #gw_tao_nhap '6f1d0c41-0a01-4c6e-9d10-000000000005', N'Hoàng Thu Phương', '0936778805',
        N'45 Hạ Long, phường Bãi Cháy, Hạ Long, Quảng Ninh', N'Khách chọn tại quầy, nhờ giao tận nhà.',
        '<x><sp ma="GW-B006" sl="1"/><sp ma="GW-B010" sl="1"/></x>', @HoangLong, @Don OUTPUT;
    EXEC #gw_chuyen @Don, 'nhap', 'cho_xac_nhan', @HoangLong;
    EXEC #gw_chuyen @Don, 'cho_xac_nhan', 'da_xac_nhan', @HoangLong;
    EXEC #gw_chuyen @Don, 'da_xac_nhan', 'dang_giao', @ThuHa;
    SET @DonMoi += 1;
END;

-- (6) Hoàn thành: khách web, đã giao và thu tiền, khách gửi đánh giá.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000006')
BEGIN
    EXEC #gw_dat_web '6f1d0c41-0a01-4c6e-9d10-000000000006', N'Phan Thị Mai Anh', '0915223306',
        N'102 Kênh Liêm, phường Hồng Hà, Hạ Long, Quảng Ninh', N'',
        '<x><sp ma="GW-D007" sl="1"/></x>', @Don OUTPUT;
    EXEC #gw_chuyen @Don, 'cho_xac_nhan', 'da_xac_nhan', @ThuHa;
    EXEC #gw_chuyen @Don, 'da_xac_nhan', 'dang_giao', @ThuHa;
    EXEC #gw_chuyen @Don, 'dang_giao', 'hoan_thanh', @ThuHa;
    EXEC #gw_thu @Don, @QuanLy;
    EXEC #gw_danh_gia @Don, 'GW-D007', N'Mai Anh', 5,
        N'Dây chuyền sáng và tinh xảo hơn ảnh, khóa chắc. Nhân viên gọi xác nhận nhanh, giao đúng hẹn trong ngày.',
        N'Cảm ơn chị Mai Anh đã tin chọn GemWorld. Chị nhớ ghé cửa hàng để được vệ sinh dây miễn phí nhé.', @QuanLy;
    SET @DonMoi += 1;
END;

-- (7) Hoàn thành: cặp nhẫn cưới mua tại cửa hàng.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000007')
BEGIN
    EXEC #gw_tao_nhap '6f1d0c41-0a01-4c6e-9d10-000000000007', N'Bùi Đức Thắng', '0983445507',
        N'9 Lê Lợi, phường Yết Kiêu, Hạ Long, Quảng Ninh', N'Cặp nhẫn cưới, khắc chữ T&H mặt trong.',
        '<x><sp ma="GW-C001" sl="2"/></x>', @NgocTram, @Don OUTPUT;
    EXEC #gw_chuyen @Don, 'nhap', 'cho_xac_nhan', @NgocTram;
    EXEC #gw_chuyen @Don, 'cho_xac_nhan', 'da_xac_nhan', @NgocTram;
    EXEC #gw_chuyen @Don, 'da_xac_nhan', 'dang_giao', @NgocTram;
    EXEC #gw_chuyen @Don, 'dang_giao', 'hoan_thanh', @NgocTram;
    EXEC #gw_thu @Don, @QuocBao;
    EXEC #gw_danh_gia @Don, 'GW-C001', N'Đức Thắng', 5,
        N'Hai vợ chồng rất ưng đôi nhẫn, vàng đều màu, chữ khắc đẹp. Cửa hàng đo size kỹ nên đeo vừa ngay.',
        N'Chúc anh chị trăm năm hạnh phúc. GemWorld hỗ trợ đánh bóng nhẫn miễn phí trọn đời.', @QuocBao;
    SET @DonMoi += 1;
END;

-- (8) Đã hủy: khách web gọi hủy trước khi xác nhận, hàng được trả về tồn bán.
IF NOT EXISTS (SELECT 1 FROM dbo.DON_HANG WHERE MaGuiLap = '6f1d0c41-0a01-4c6e-9d10-000000000008')
BEGIN
    EXEC #gw_dat_web '6f1d0c41-0a01-4c6e-9d10-000000000008', N'Lý Thanh Tùng', '0965889908',
        N'33 Lê Quý Đôn, phường Bạch Đằng, Hạ Long, Quảng Ninh', N'',
        '<x><sp ma="GW-R006" sl="1"/></x>', @Don OUTPUT;
    EXEC #gw_chuyen @Don, 'cho_xac_nhan', 'da_huy', @QuocBao, N'Khách gọi điện xin hủy, muốn xem trực tiếp viên đá tại cửa hàng.';
    SET @DonMoi += 1;
END;

COMMIT;

SELECT @TaiKhoanMoi AS TaiKhoanMoi, @DonMoi AS DonMoi,
    (SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE DaLuuTru = 0) AS TaiKhoan,
    (SELECT COUNT(*) FROM dbo.DON_HANG WHERE MaGuiLap LIKE '6f1d0c41-0a01-4c6e-9d10-%') AS DonDemo,
    (SELECT COUNT(*) FROM dbo.DANH_GIA WHERE TrangThai = 'da_duyet') AS DanhGiaDaDuyet;
GO
DROP PROCEDURE IF EXISTS #gw_chuyen, #gw_thu, #gw_dat_web, #gw_tao_nhap, #gw_danh_gia;
GO
