using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Text;
using System.Web;
using System.Web.Caching;

/// <summary>
/// Thông tin cửa hàng dùng chung cho topbar, footer, trang Liên hệ và các lời nhắn "gọi cửa hàng".
/// Địa chỉ, điện thoại, giờ mở cửa và các kênh liên hệ đọc từ bảng THONG_TIN_CUA_HANG (lưu đệm 5 phút);
/// kênh nào chưa cấu hình (NULL) trả chuỗi rỗng và giao diện không hiển thị.
/// Khi database lỗi, dùng bản đọc được gần nhất trong phiên chạy; chưa từng đọc được thì để trống, không bịa số.
/// </summary>
public static class ThongTinCuaHang
{
    public const string Ten = "GemWorld";
    public const string MoTaNgan = "Trang sức và đá quý";

    /// <summary>
    /// Phí giao hàng cho đơn mới (VND), cùng nguồn với procedure đặt đơn (THONG_TIN_CUA_HANG.PhiGiaoHang);
    /// chốt vào đơn lúc đặt. 0 khi chưa đọc được: trang đặt hàng kiểm tra <see cref="DaCoPhiGiao"/> trước khi nhận đơn.
    /// </summary>
    public static decimal PhiGiaoHang { get { return HienTai().PhiGiaoHang ?? 0m; } }

    public static bool DaCoPhiGiao { get { return HienTai().PhiGiaoHang.HasValue; } }

    private const string KhoaDem = "GemWorld.ThongTinCuaHang";
    private static BanGhi ganNhat;

    public static string DiaChi { get { return HienTai().DiaChi; } }
    public static string DienThoai { get { return HienTai().DienThoai; } }
    public static string GioMoCua { get { return HienTai().GioMoCua; } }
    public static string Email { get { return HienTai().Email; } }
    public static string Zalo { get { return HienTai().Zalo; } }
    public static string FacebookUrl { get { return HienTai().FacebookUrl; } }
    public static string BanDoUrl { get { return HienTai().BanDoUrl; } }

    /// <summary>Số cho liên kết tel: dạng quốc tế (0962 392 723 → +84962392723).</summary>
    public static string DienThoaiLienKet
    {
        get { return SoQuocTe(DienThoai); }
    }

    public static string ZaloUrl
    {
        get { return Zalo.Length == 0 ? "" : "https://zalo.me/" + Zalo; }
    }

    /// <summary>" hoặc gọi 0962 392 723" để nối vào lời nhắn lỗi; rỗng khi chưa có số.</summary>
    public static string HoacGoi
    {
        get { return DienThoai.Length == 0 ? "" : " hoặc gọi " + DienThoai; }
    }

    /// <summary>Gọi sau khi quản trị sửa thông tin cửa hàng để trang cập nhật ngay.</summary>
    public static void LamMoi()
    {
        HttpRuntime.Cache.Remove(KhoaDem);
    }

    private static BanGhi HienTai()
    {
        BanGhi banGhi = HttpRuntime.Cache[KhoaDem] as BanGhi;
        if (banGhi != null) return banGhi;

        try
        {
            DataRow dong = new DAO_CUA_HANG().ThongTin();
            banGhi = dong == null ? BanGhi.Trong : new BanGhi(dong);
            ganNhat = banGhi;
            HttpRuntime.Cache.Insert(KhoaDem, banGhi, null, DateTime.UtcNow.AddMinutes(5), Cache.NoSlidingExpiration);
        }
        catch (SqlException)
        {
            banGhi = DungTam();
        }
        catch (ConfigurationErrorsException)
        {
            banGhi = DungTam();
        }
        return banGhi;
    }

    /// <summary>Database lỗi: dùng bản gần nhất, thử đọc lại sau 30 giây.</summary>
    private static BanGhi DungTam()
    {
        BanGhi banGhi = ganNhat ?? BanGhi.Trong;
        HttpRuntime.Cache.Insert(KhoaDem, banGhi, null, DateTime.UtcNow.AddSeconds(30), Cache.NoSlidingExpiration);
        return banGhi;
    }

    private static string SoQuocTe(string so)
    {
        var chuSo = new StringBuilder();
        foreach (char c in so ?? "")
            if (char.IsDigit(c)) chuSo.Append(c);
        if (chuSo.Length == 0) return "";
        string ketQua = chuSo.ToString();
        if ((so ?? "").TrimStart().StartsWith("+", StringComparison.Ordinal)) return "+" + ketQua;
        return ketQua.StartsWith("0", StringComparison.Ordinal) ? "+84" + ketQua.Substring(1) : ketQua;
    }

    private sealed class BanGhi
    {
        public static readonly BanGhi Trong = new BanGhi(null);

        public readonly string DiaChi, DienThoai, GioMoCua, Email, Zalo, FacebookUrl, BanDoUrl;
        public readonly decimal? PhiGiaoHang;

        public BanGhi(DataRow dong)
        {
            DiaChi = Doc(dong, "DiaChi");
            DienThoai = Doc(dong, "DienThoai");
            GioMoCua = Doc(dong, "GioMoCua");
            Email = Doc(dong, "Email");
            Zalo = Doc(dong, "Zalo");
            FacebookUrl = Doc(dong, "FacebookUrl");
            BanDoUrl = Doc(dong, "BanDoUrl");
            if (dong != null && dong.Table.Columns.Contains("PhiGiaoHang") && dong["PhiGiaoHang"] != DBNull.Value)
                PhiGiaoHang = Convert.ToDecimal(dong["PhiGiaoHang"]);
        }

        private static string Doc(DataRow dong, string cot)
        {
            return dong == null || dong[cot] == DBNull.Value ? "" : Convert.ToString(dong[cot]).Trim();
        }
    }
}
