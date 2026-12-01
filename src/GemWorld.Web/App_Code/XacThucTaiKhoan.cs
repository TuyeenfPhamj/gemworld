using System;
using System.Data;
using System.Globalization;
using System.Security.Principal;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web;
using System.Web.Security;

public enum KetQuaDangNhap
{
    ThanhCong,
    SaiThongTin,
    TaiKhoanBiKhoa,
    QuaGioiHan
}

/// <summary>
/// Xác thực khu quản trị bằng Forms Authentication.
/// Cookie đăng nhập chỉ gắn với đường dẫn ~/Admin nên trang khách không bao giờ nhận danh tính quản trị.
/// Vé chứa Id tài khoản và phiên bản xác thực; mỗi request đối chiếu lại với SQL để phiên cũ mất hiệu lực
/// ngay khi đổi mật khẩu, đổi quyền hoặc khóa tài khoản.
/// </summary>
public static class XacThucTaiKhoan
{
    private const string KhoaDanhTinh = "GemWorld.DanhTinh";
    private const int DoKhoBCrypt = 11;
    private static readonly Regex TenDangNhapHopLe = new Regex("^[a-z0-9._-]{3,50}$", RegexOptions.Compiled);
    // Mã băm giả để thời gian kiểm tra như nhau khi tên đăng nhập không tồn tại.
    private static readonly Lazy<string> BamGia = new Lazy<string>(() => Bam(Guid.NewGuid().ToString("N")));

    public static string DuongDanCookie
    {
        get { return VirtualPathUtility.ToAbsolute("~/Admin"); }
    }

    public static DanhTinhTaiKhoan HienTai(HttpContext context)
    {
        return context.Items[KhoaDanhTinh] as DanhTinhTaiKhoan;
    }

    /// <summary>Chữ thường, bỏ khoảng trắng hai đầu; null nếu không đúng dạng a-z 0-9 . _ - (3–50 ký tự).</summary>
    public static string ChuanHoaTenDangNhap(string tenDangNhap)
    {
        string ten = (tenDangNhap ?? "").Trim().ToLowerInvariant();
        return TenDangNhapHopLe.IsMatch(ten) ? ten : null;
    }

    /// <summary>Đọc vé đăng nhập (nếu có) và nạp danh tính từ SQL; vé sai/hết hạn/lệch phiên bản bị xóa.</summary>
    public static void NapDanhTinh(HttpContext context)
    {
        FormsIdentity danhTinh = context.User == null ? null : context.User.Identity as FormsIdentity;
        if (danhTinh == null || !danhTinh.IsAuthenticated) return;

        FormsAuthenticationTicket ve = danhTinh.Ticket;
        int id, phienBan;
        if (ve.Expired
            || !int.TryParse(ve.Name, NumberStyles.None, CultureInfo.InvariantCulture, out id) || id <= 0
            || !int.TryParse(ve.UserData, NumberStyles.None, CultureInfo.InvariantCulture, out phienBan))
        {
            XoaDanhTinh(context);
            return;
        }

        DanhTinhTaiKhoan taiKhoan = new DAO_TAI_KHOAN().DanhTinh(id);
        if (taiKhoan == null || taiKhoan.PhienBan != phienBan)
        {
            XoaDanhTinh(context);
            return;
        }

        context.Items[KhoaDanhTinh] = taiKhoan;
        DatPrincipal(context, new GenericPrincipal(danhTinh, new[] { taiKhoan.VaiTro }));
    }

    public static KetQuaDangNhap ThuDangNhap(HttpContext context, string tenDangNhap, string matKhau)
    {
        string diaChiIp = context.Request.UserHostAddress;
        if (!GioiHanDangNhap.ChoPhepNguon(diaChiIp))
            return KetQuaDangNhap.QuaGioiHan;

        string ten = ChuanHoaTenDangNhap(tenDangNhap);
        if (!GioiHanDangNhap.ChoPhepTaiKhoan(ten ?? (tenDangNhap ?? "").Trim().ToLowerInvariant()))
            return KetQuaDangNhap.QuaGioiHan;

        DAO_TAI_KHOAN dao = new DAO_TAI_KHOAN();
        DataRow dong = ten == null ? null : dao.TimDangNhap(ten);
        string bam = dong == null ? BamGia.Value : (string)dong["MatKhauBam"];
        bool dung = KiemTraMatKhau(matKhau ?? "", bam);
        if (dong == null || !dung)
            return KetQuaDangNhap.SaiThongTin;

        // Chỉ báo khóa sau khi mật khẩu đúng, để không lộ tài khoản nào tồn tại.
        if (!(bool)dong["HoatDong"])
            return KetQuaDangNhap.TaiKhoanBiKhoa;

        int id = (int)dong["Id"];
        PhatVe(context, id, (int)dong["PhienBanXacThuc"]);
        dao.GhiDangNhap(id, diaChiIp);
        // Đổi token CSRF khi đổi danh tính.
        if (context.Session != null) context.Session.Remove(TrangCoCsrf.KhoaCsrf);
        return KetQuaDangNhap.ThanhCong;
    }

    /// <summary>Cấp vé mới (đăng nhập, hoặc giữ phiên hiện tại sau khi đổi mật khẩu).</summary>
    public static void PhatVe(HttpContext context, int id, int phienBan)
    {
        DateTime bayGio = DateTime.Now;
        FormsAuthenticationTicket ve = new FormsAuthenticationTicket(2,
            id.ToString(CultureInfo.InvariantCulture), bayGio, bayGio.Add(FormsAuthentication.Timeout), false,
            phienBan.ToString(CultureInfo.InvariantCulture), DuongDanCookie);
        HttpCookie cookie = new HttpCookie(FormsAuthentication.FormsCookieName, FormsAuthentication.Encrypt(ve))
        {
            HttpOnly = true,
            SameSite = SameSiteMode.Lax,
            Secure = context.Request.IsSecureConnection,
            Path = DuongDanCookie
        };
        context.Response.Cookies.Set(cookie);
    }

    public static void DangXuat(HttpContext context)
    {
        DanhTinhTaiKhoan taiKhoan = HienTai(context);
        if (taiKhoan != null)
            new DAO_TAI_KHOAN().GhiDangXuat(taiKhoan.Id, context.Request.UserHostAddress);
        XoaDanhTinh(context);
        if (context.Session != null) context.Session.Remove(TrangCoCsrf.KhoaCsrf);
    }

    public static string Bam(string matKhau)
    {
        return BCrypt.Net.BCrypt.EnhancedHashPassword(matKhau, DoKhoBCrypt);
    }

    public static bool KiemTraMatKhau(string matKhau, string bam)
    {
        try
        {
            return !string.IsNullOrEmpty(bam) && BCrypt.Net.BCrypt.EnhancedVerify(matKhau, bam);
        }
        catch (BCrypt.Net.SaltParseException)
        {
            return false;
        }
    }

    /// <summary>Kiểm tra mật khẩu mới; trả thông báo lỗi hoặc null nếu hợp lệ.</summary>
    public static string LoiMatKhauMoi(string matKhau, string xacNhan, string tenDangNhap)
    {
        if (string.IsNullOrEmpty(matKhau) || matKhau.Length < 10)
            return "Mật khẩu mới cần ít nhất 10 ký tự.";
        if (matKhau.Length > 128)
            return "Mật khẩu mới tối đa 128 ký tự.";
        if (string.IsNullOrWhiteSpace(matKhau) || matKhau.Trim() != matKhau)
            return "Mật khẩu không được bắt đầu hoặc kết thúc bằng khoảng trắng.";
        if (!string.IsNullOrEmpty(tenDangNhap) && matKhau.IndexOf(tenDangNhap, StringComparison.OrdinalIgnoreCase) >= 0)
            return "Mật khẩu không được chứa tên đăng nhập.";
        if (matKhau != xacNhan)
            return "Mật khẩu nhập lại không khớp.";
        return null;
    }

    private static void XoaDanhTinh(HttpContext context)
    {
        HttpCookie het = new HttpCookie(FormsAuthentication.FormsCookieName, "")
        {
            Expires = new DateTime(2000, 1, 1),
            HttpOnly = true,
            SameSite = SameSiteMode.Lax,
            Path = DuongDanCookie
        };
        context.Response.Cookies.Set(het);
        context.Items.Remove(KhoaDanhTinh);
        DatPrincipal(context, new GenericPrincipal(new GenericIdentity(""), new string[0]));
    }

    private static void DatPrincipal(HttpContext context, IPrincipal principal)
    {
        context.User = principal;
        Thread.CurrentPrincipal = principal;
    }
}
