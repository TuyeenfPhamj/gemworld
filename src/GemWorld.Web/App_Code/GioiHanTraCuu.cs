using System;
using System.Web;
using System.Web.Caching;

/// <summary>
/// Giới hạn tra cứu đơn: tối đa 30 lượt mỗi địa chỉ IP trong 5 phút, để không dò khóa hàng loạt.
/// Bộ đếm lưu trong bộ nhớ ứng dụng (giới hạn demo, mất khi khởi động lại website), giống giới hạn đăng nhập.
/// </summary>
public static class GioiHanTraCuu
{
    public const int SoPhut = 5;
    public const int GioiHanIp = 30;
    private const string TienTo = "GemWorld.TraCuu.ip.";
    private static readonly object DongBo = new object();

    public static bool ChoPhep(string diaChiIp)
    {
        string khoa = TienTo + (diaChiIp ?? "");
        lock (DongBo)
        {
            LuotThu luot = HttpRuntime.Cache[khoa] as LuotThu;
            if (luot == null)
            {
                luot = new LuotThu();
                HttpRuntime.Cache.Insert(khoa, luot, null, DateTime.UtcNow.AddMinutes(SoPhut), Cache.NoSlidingExpiration);
            }
            if (luot.SoLan >= GioiHanIp) return false;
            luot.SoLan++;
            return true;
        }
    }

    private sealed class LuotThu
    {
        public int SoLan;
    }
}
