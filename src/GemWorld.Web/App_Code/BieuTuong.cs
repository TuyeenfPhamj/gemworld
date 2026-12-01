using System.Text.RegularExpressions;

/// <summary>
/// Chèn biểu tượng nét (Lucide, ISC) từ sprite Content/icons.svg.
/// Biểu tượng chỉ để trang trí nên luôn có aria-hidden; nghĩa phải nằm ở chữ đi kèm hoặc aria-label của phần tử cha.
/// </summary>
public static class BieuTuong
{
    private static readonly Regex TenHopLe = new Regex("^[a-z0-9-]+$", RegexOptions.Compiled);

    public static string Svg(string ten)
    {
        return Svg(ten, null);
    }

    public static string Svg(string ten, string lopThem)
    {
        if (string.IsNullOrEmpty(ten) || !TenHopLe.IsMatch(ten))
            return string.Empty;

        string lop = string.IsNullOrEmpty(lopThem) ? "icon" : "icon " + lopThem;
        return "<svg class=\"" + lop + "\" aria-hidden=\"true\" focusable=\"false\"><use href=\""
            + TaiNguyenTinh.Url("~/Content/icons.svg") + "#i-" + ten + "\"></use></svg>";
    }
}
