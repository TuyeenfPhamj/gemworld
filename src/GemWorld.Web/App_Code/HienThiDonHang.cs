using System;
using System.Globalization;

/// <summary>Định dạng dữ liệu đơn hàng để hiển thị: tên trạng thái, giờ Việt Nam, số điện thoại che bớt.</summary>
public static class HienThiDonHang
{
    private static readonly TimeZoneInfo GioVietNam = TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time");

    public static string TenTrangThai(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "nhap": return "Đơn nháp";
            case "cho_xac_nhan": return "Chờ xác nhận";
            case "da_xac_nhan": return "Đã xác nhận";
            case "dang_giao": return "Đang giao";
            case "hoan_thanh": return "Hoàn thành";
            case "da_huy": return "Đã hủy";
            default: return Convert.ToString(trangThai);
        }
    }

    /// <summary>Lớp CSS của nhãn trạng thái (xanh: hoàn thành, hổ phách: đang xử lý, đỏ: hủy).</summary>
    public static string LopTrangThai(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "hoan_thanh": return "order-badge order-badge-ok";
            case "da_huy": return "order-badge order-badge-off";
            case "dang_giao":
            case "da_xac_nhan": return "order-badge order-badge-info";
            default: return "order-badge order-badge-wait";
        }
    }

    public static string TenTrangThaiHoan(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "cho_duyet": return "Cửa hàng đã nhận yêu cầu hoàn hàng, đang xem xét";
            case "da_duyet": return "Yêu cầu hoàn hàng đã được chấp nhận, chờ cửa hàng nhận lại hàng";
            case "tu_choi": return "Yêu cầu hoàn hàng chưa được chấp nhận";
            case "da_nhan": return "Cửa hàng đã nhận lại hàng hoàn";
            default: return "";
        }
    }

    /// <summary>Giờ UTC từ SQL → "14:05, 02/12/2026" giờ Việt Nam.</summary>
    public static string Gio(object utc)
    {
        if (utc == null || utc == DBNull.Value) return "";
        DateTime gio = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(Convert.ToDateTime(utc), DateTimeKind.Utc), GioVietNam);
        return gio.ToString("HH:mm, dd/MM/yyyy", CultureInfo.InvariantCulture);
    }

    /// <summary>"0912345678" → "0912 *** 678": đủ để khách nhận ra, không lộ trọn số khi liên kết bị chia sẻ nhầm.</summary>
    public static string CheDienThoai(object dienThoai)
    {
        string so = Convert.ToString(dienThoai);
        return so.Length == 10 ? so.Substring(0, 4) + " *** " + so.Substring(7) : "";
    }

    /// <summary>Nhãn trạng thái trong khu quản trị (badge của admin.css).</summary>
    public static string NhanQuanTri(object trangThai)
    {
        string lop;
        switch (Convert.ToString(trangThai))
        {
            case "hoan_thanh": lop = "badge-success"; break;
            case "da_huy": lop = "badge-muted"; break;
            case "cho_xac_nhan": lop = "badge-warning"; break;
            case "nhap": lop = "badge-primary"; break;
            default: lop = "badge-info"; break;
        }
        return "<span class=\"badge " + lop + "\">" + TenTrangThai(trangThai) + "</span>";
    }

    /// <summary>Tên ngắn của yêu cầu hoàn hàng cho khu quản trị.</summary>
    public static string TenHoanQuanTri(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "cho_duyet": return "Hoàn hàng: chờ duyệt";
            case "da_duyet": return "Hoàn hàng: đã duyệt, chờ nhận";
            case "tu_choi": return "Hoàn hàng: đã từ chối";
            case "da_nhan": return "Hoàn hàng: đã nhận lại";
            default: return "";
        }
    }

    /// <summary>Thời gian còn lại tới mốc UTC: "còn 5 giờ 12 phút", "còn 8 phút", "đã quá hạn".</summary>
    public static string ConLai(object hetHanUtc)
    {
        if (hetHanUtc == null || hetHanUtc == DBNull.Value) return "";
        TimeSpan con = DateTime.SpecifyKind(Convert.ToDateTime(hetHanUtc), DateTimeKind.Utc) - DateTime.UtcNow;
        if (con <= TimeSpan.Zero) return "đã quá hạn";
        int gio = (int)con.TotalHours, phut = con.Minutes;
        return "còn " + (gio > 0 ? gio + " giờ " + phut + " phút" : Math.Max(phut, 1) + " phút");
    }

    /// <summary>Hạn giữ còn dưới 2 giờ: cần xác nhận gấp.</summary>
    public static bool SapHetHan(object hetHanUtc)
    {
        if (hetHanUtc == null || hetHanUtc == DBNull.Value) return false;
        TimeSpan con = DateTime.SpecifyKind(Convert.ToDateTime(hetHanUtc), DateTimeKind.Utc) - DateTime.UtcNow;
        return con > TimeSpan.Zero && con <= TimeSpan.FromHours(2);
    }

    public static string TrangThaiThanhToan(decimal daThanhToan, decimal tongTien)
    {
        if (daThanhToan <= 0) return "Chưa thanh toán (trả khi nhận hàng)";
        if (daThanhToan >= tongTien) return "Đã thanh toán";
        return "Đã thanh toán một phần " + HienThiSanPham.Gia(daThanhToan);
    }
}
