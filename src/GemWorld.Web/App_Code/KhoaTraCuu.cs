using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Web;

/// <summary>
/// Khóa tra cứu đơn cho khách ẩn danh: 32 byte ngẫu nhiên (RandomNumberGenerator), mã hóa base64url 43 ký tự.
/// Database chỉ lưu SHA-256 của khóa; khóa gốc nằm trong liên kết đưa cho khách sau khi đặt.
/// Không dùng mã đơn, Id hay số điện thoại làm bằng chứng quyền xem.
/// </summary>
public static class KhoaTraCuu
{
    private static readonly Regex DangKhoa = new Regex("^[A-Za-z0-9_-]{43}$", RegexOptions.Compiled);

    public static string Tao()
    {
        byte[] duLieu = new byte[32];
        using (RandomNumberGenerator rng = RandomNumberGenerator.Create())
            rng.GetBytes(duLieu);
        return Convert.ToBase64String(duLieu).TrimEnd('=').Replace('+', '-').Replace('/', '_');
    }

    public static bool HopLe(string khoa)
    {
        return khoa != null && DangKhoa.IsMatch(khoa);
    }

    public static byte[] Bam(string khoa)
    {
        using (SHA256 sha = SHA256.Create())
            return sha.ComputeHash(Encoding.ASCII.GetBytes(khoa));
    }

    /// <summary>Lấy khóa từ chuỗi khách dán vào: cả liên kết (…?khoa=xxx) hoặc chỉ riêng khóa.</summary>
    public static string TuChuoiDan(string chuoi)
    {
        string s = (chuoi ?? "").Trim();
        Match m = Regex.Match(s, @"[?&]khoa=([A-Za-z0-9_-]{43})(?:[&#]|$)");
        if (m.Success) return m.Groups[1].Value;
        return HopLe(s) ? s : null;
    }

    /// <summary>Liên kết tuyệt đối tới trang tra cứu của khóa, theo địa chỉ khách đang dùng.</summary>
    public static string LienKet(HttpRequest request, string khoa)
    {
        return new Uri(request.Url, VirtualPathUtility.ToAbsolute("~/TraCuuDonHang.aspx") + "?khoa=" + khoa).AbsoluteUri;
    }

    /// <summary>
    /// SHA-256 nội dung một lượt đặt (dòng hàng theo Id, đơn giá đã xem, người nhận, phí giao) để cùng mã chống lặp
    /// mà khác nội dung bị từ chối.
    /// </summary>
    public static byte[] BamNoiDung(IEnumerable<DongDatHang> dong, ThongTinNhanHang nhan, decimal phiGiao)
    {
        var sb = new StringBuilder();
        foreach (DongDatHang d in dong.OrderBy(x => x.SanPhamId))
            sb.Append(d.SanPhamId.ToString(CultureInfo.InvariantCulture)).Append(':')
              .Append(d.SoLuong.ToString(CultureInfo.InvariantCulture)).Append(':')
              .Append(d.DonGia.ToString("0", CultureInfo.InvariantCulture)).Append(';');
        sb.Append('|').Append(nhan.TenNguoiNhan).Append('|').Append(nhan.DienThoai).Append('|').Append(nhan.DiaChi)
          .Append('|').Append(nhan.GhiChu).Append('|').Append(phiGiao.ToString("0", CultureInfo.InvariantCulture));
        using (SHA256 sha = SHA256.Create())
            return sha.ComputeHash(Encoding.UTF8.GetBytes(sb.ToString()));
    }
}
