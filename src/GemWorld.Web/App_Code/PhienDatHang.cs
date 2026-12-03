using System;
using System.Collections.Generic;
using System.Web.SessionState;

/// <summary>
/// Trạng thái đặt hàng trong Session của khách.
/// <para>
/// Mỗi lần mở trang Đặt hàng, server cấp một mã chống gửi lặp (MaGuiLap, lưu trong ViewState của trang) và một khóa
/// tra cứu; Session nhớ cặp này cho vài lượt gần nhất. Bấm đặt hai lần hoặc gửi lại sau khi mất phản hồi dùng cùng
/// mã: SQL trả lại đúng đơn đã tạo và khách nhận lại cùng liên kết tra cứu.
/// </para>
/// Sau khi đặt xong, <see cref="DonVuaDat"/> giữ mã đơn và liên kết để trang "Đặt hàng thành công" hiển thị (PRG).
/// </summary>
public static class PhienDatHang
{
    private const string KhoaLuot = "GemWorld.DatHang.Luot";
    private const string KhoaDonVuaDat = "GemWorld.DatHang.DonVuaDat";
    private const int SoLuotNho = 5;

    /// <summary>Lượt đặt mới: mã chống lặp và khóa tra cứu đi kèm.</summary>
    public static Guid TaoLuot(HttpSessionState session)
    {
        Guid ma = Guid.NewGuid();
        List<KeyValuePair<Guid, string>> luot = DocLuot(session);
        luot.Add(new KeyValuePair<Guid, string>(ma, KhoaTraCuu.Tao()));
        while (luot.Count > SoLuotNho) luot.RemoveAt(0);
        return ma;
    }

    /// <summary>Khóa tra cứu đã cấp cho lượt; null nếu Session đã hết hạn hoặc mã không do phiên này cấp.</summary>
    public static string KhoaCuaLuot(HttpSessionState session, Guid maGuiLap)
    {
        foreach (KeyValuePair<Guid, string> l in DocLuot(session))
            if (l.Key == maGuiLap) return l.Value;
        return null;
    }

    public static void GhiDonVuaDat(HttpSessionState session, DonVuaDat don)
    {
        session[KhoaDonVuaDat] = don;
    }

    public static DonVuaDat DonVuaDat(HttpSessionState session)
    {
        return session == null ? null : session[KhoaDonVuaDat] as DonVuaDat;
    }

    private static List<KeyValuePair<Guid, string>> DocLuot(HttpSessionState session)
    {
        var luot = session[KhoaLuot] as List<KeyValuePair<Guid, string>>;
        if (luot == null)
        {
            luot = new List<KeyValuePair<Guid, string>>();
            session[KhoaLuot] = luot;
        }
        return luot;
    }
}

[Serializable]
public class DonVuaDat
{
    public string Ma { get; set; }
    public string Khoa { get; set; }
    public decimal TongTien { get; set; }
    public string DienThoai { get; set; }
    public DateTime HetHanGiuUtc { get; set; }
}

/// <summary>Một dòng khách đã xác nhận trên trang Đặt hàng (lưu trong ViewState).</summary>
[Serializable]
public class DongXacNhan
{
    public int SanPhamId { get; set; }
    public int SoLuong { get; set; }
    public decimal DonGia { get; set; }
    public string Ten { get; set; }
    public string Ma { get; set; }
    public int? AnhId { get; set; }
    public string AnhMaBam { get; set; }

    public decimal ThanhTien
    {
        get { return DonGia * SoLuong; }
    }
}
