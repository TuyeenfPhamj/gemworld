using System;
using System.Web;
using System.Web.Caching;

/// <summary>
/// Giới hạn thử đăng nhập: tối đa 10 lượt mỗi tài khoản và 40 lượt mỗi địa chỉ IP trong 5 phút.
/// Bộ đếm lưu trong bộ nhớ ứng dụng nên mất khi khởi động lại website.
/// </summary>
public static class GioiHanDangNhap
{
    public const int SoPhut = 5;
    private const int GioiHanTaiKhoan = 10;
    private const int GioiHanIp = 40;
    private const string TienTo = "GemWorld.DangNhap.";
    private static readonly object DongBo = new object();

    public static bool ChoPhepNguon(string diaChiIp)
    {
        return ThuTang(TienTo + "ip." + (diaChiIp ?? ""), GioiHanIp);
    }

    public static bool ChoPhepTaiKhoan(string tenDangNhap)
    {
        return ThuTang(TienTo + "tk." + (tenDangNhap ?? ""), GioiHanTaiKhoan);
    }

    private static bool ThuTang(string khoa, int gioiHan)
    {
        lock (DongBo)
        {
            LuotThu luot = HttpRuntime.Cache[khoa] as LuotThu;
            if (luot == null)
            {
                luot = new LuotThu();
                HttpRuntime.Cache.Insert(khoa, luot, null, DateTime.UtcNow.AddMinutes(SoPhut), Cache.NoSlidingExpiration);
            }
            if (luot.SoLan >= gioiHan) return false;
            luot.SoLan++;
            return true;
        }
    }

    private sealed class LuotThu
    {
        public int SoLan;
    }
}
