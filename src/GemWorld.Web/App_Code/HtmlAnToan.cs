using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Web;

/// <summary>
/// Lọc HTML theo danh sách cho phép, dùng cho mô tả sản phẩm soạn bằng FreeTextBox.
/// Chỉ giữ các thẻ định dạng đoạn văn (p, br, strong, em, u, ul/ol/li, h3/h4, blockquote) và liên kết http/https/mailto;
/// mọi thuộc tính khác (style, class, on*, font…) đều bị bỏ. Thẻ script/style/iframe/object… bị xóa cả nội dung.
/// Văn bản được giải mã rồi mã hóa lại, nên kết quả luôn là HTML hợp lệ, thẻ đóng mở khớp nhau.
/// Lọc khi lưu và lọc lại khi hiển thị: dữ liệu cũ hoặc sửa tay trong SQL cũng không chèn được mã.
/// </summary>
public static class HtmlAnToan
{
    /// <summary>Độ dài tối đa của chuỗi đầu vào được xét; phần thừa bị cắt trước khi lọc.</summary>
    public const int GioiHanDauVao = 50000;

    /// <summary>Chuỗi có dạng thẻ HTML (mở, đóng, chú thích); không có thì mô tả là chữ thuần.</summary>
    private static readonly Regex CoThe = new Regex(@"<\s*/?\s*[A-Za-z!]", RegexOptions.CultureInvariant);

    /// <summary>Thẻ được giữ; giá trị là tên thẻ khi xuất (gộp b → strong, i → em).</summary>
    private static readonly Dictionary<string, string> TheChoPhep = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
    {
        { "p", "p" }, { "div", "p" }, { "br", "br" },
        { "strong", "strong" }, { "b", "strong" }, { "em", "em" }, { "i", "em" }, { "u", "u" },
        { "ul", "ul" }, { "ol", "ol" }, { "li", "li" },
        { "h3", "h3" }, { "h4", "h4" }, { "blockquote", "blockquote" }, { "a", "a" }
    };

    /// <summary>Thẻ bị xóa cùng toàn bộ nội dung bên trong.</summary>
    private static readonly HashSet<string> TheXoaCaNoiDung = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
        "script", "style", "iframe", "frame", "frameset", "object", "embed", "applet", "noscript", "noembed",
        "template", "textarea", "select", "option", "svg", "math", "head", "title", "xml", "form", "button"
    };

    /// <summary>Lọc một đoạn HTML; null hoặc rỗng trả về chuỗi rỗng.</summary>
    public static string Loc(string html)
    {
        if (string.IsNullOrEmpty(html)) return "";
        if (html.Length > GioiHanDauVao) html = html.Substring(0, GioiHanDauVao);

        var ketQua = new StringBuilder(html.Length);
        var ngan = new List<string>();   // thẻ đang mở (tên xuất), "" = thẻ bị bỏ nhưng giữ nội dung
        int i = 0;
        while (i < html.Length)
        {
            int moThe = html.IndexOf('<', i);
            if (moThe < 0)
            {
                ThemVanBan(ketQua, html.Substring(i));
                break;
            }
            ThemVanBan(ketQua, html.Substring(i, moThe - i));

            if (string.CompareOrdinal(html, moThe, "<!--", 0, 4) == 0)
            {
                int hetChuThich = html.IndexOf("-->", moThe + 4, StringComparison.Ordinal);
                i = hetChuThich < 0 ? html.Length : hetChuThich + 3;
                continue;
            }

            int dongThe = TimDauDong(html, moThe + 1);
            if (dongThe < 0)
            {
                // '<' không mở thẻ nào: coi như chữ.
                ketQua.Append("&lt;");
                i = moThe + 1;
                continue;
            }

            string noiDungThe = html.Substring(moThe + 1, dongThe - moThe - 1);
            i = dongThe + 1;

            bool laTheDong = noiDungThe.StartsWith("/", StringComparison.Ordinal);
            string ten = DocTen(noiDungThe, laTheDong ? 1 : 0);
            if (ten.Length == 0)
            {
                // "<!DOCTYPE", "<?xml", "< 5" …: bỏ qua phần khai báo, giữ văn bản thường.
                if (!(noiDungThe.StartsWith("!", StringComparison.Ordinal) || noiDungThe.StartsWith("?", StringComparison.Ordinal)))
                    ThemVanBan(ketQua, "<" + noiDungThe + ">");
                continue;
            }

            if (TheXoaCaNoiDung.Contains(ten))
            {
                if (!laTheDong && !noiDungThe.EndsWith("/", StringComparison.Ordinal))
                {
                    int ketThuc = html.IndexOf("</" + ten, i, StringComparison.OrdinalIgnoreCase);
                    int hetThe = ketThuc < 0 ? -1 : TimDauDong(html, ketThuc + 2);
                    i = hetThe < 0 ? html.Length : hetThe + 1;
                }
                continue;
            }

            string tenXuat;
            if (!TheChoPhep.TryGetValue(ten, out tenXuat))
            {
                // Thẻ lạ (span, font, table…): bỏ thẻ, giữ chữ. Thẻ khối thì giữ khoảng cách.
                if (LaTheKhoi(ten)) ketQua.Append(' ');
                continue;
            }

            if (laTheDong)
            {
                DongThe(ketQua, ngan, tenXuat);
                continue;
            }

            if (tenXuat == "br")
            {
                ketQua.Append("<br>");
                continue;
            }

            if (tenXuat == "a")
            {
                string href = LienKetHopLe(DocThuocTinh(noiDungThe, ten.Length, "href"));
                if (href == null)
                {
                    ngan.Add("");
                    continue;
                }
                ketQua.Append("<a href=\"").Append(HttpUtility.HtmlAttributeEncode(href))
                      .Append("\" rel=\"nofollow noopener noreferrer\">");
                ngan.Add("a");
                continue;
            }

            if (tenXuat == "li")
                DongDenKhiGap(ketQua, ngan, "li");      // <li> không đóng: đóng cái trước
            else if (LaKhoi(tenXuat))
                DongDenKhiGap(ketQua, ngan, "p");       // khối mới (p, ul, h3…) không nằm trong <p>, như trình duyệt vẫn làm
            ketQua.Append('<').Append(tenXuat).Append('>');
            ngan.Add(tenXuat);
        }

        for (int k = ngan.Count - 1; k >= 0; k--)
            if (ngan[k].Length > 0) ketQua.Append("</").Append(ngan[k]).Append('>');

        return BoDoanRong(ketQua.ToString()).Trim();
    }

    /// <summary>
    /// HTML hiển thị cho mô tả: chuỗi không có thẻ (mô tả nhập trước khi có trình soạn thảo) được chia đoạn theo dòng trống,
    /// xuống dòng đơn thành &lt;br&gt;; chuỗi có thẻ thì đi qua <see cref="Loc"/>.
    /// </summary>
    public static string TuMoTa(string moTa)
    {
        if (string.IsNullOrWhiteSpace(moTa)) return "";
        if (!CoThe.IsMatch(moTa))
        {
            var ketQua = new StringBuilder();
            string chuan = moTa.Replace("\r\n", "\n").Replace('\r', '\n');
            foreach (string doan in chuan.Split(new[] { "\n\n" }, StringSplitOptions.RemoveEmptyEntries))
            {
                string gon = doan.Trim();
                if (gon.Length == 0) continue;
                ketQua.Append("<p>");
                string[] dong = gon.Split('\n');
                for (int k = 0; k < dong.Length; k++)
                {
                    if (k > 0) ketQua.Append("<br>");
                    MaHoa(ketQua, dong[k].Trim());
                }
                ketQua.Append("</p>");
            }
            return ketQua.ToString();
        }
        return Loc(moTa);
    }

    /// <summary>Chữ thuần của mô tả (bỏ thẻ), dùng cho thẻ meta và đoạn trích.</summary>
    public static string VanBanThuan(string moTa)
    {
        string html = TuMoTa(moTa).Replace("<br>", " ").Replace("</p>", " ").Replace("</li>", " ");
        var ketQua = new StringBuilder(html.Length);
        bool trongThe = false;
        foreach (char c in html)
        {
            if (c == '<') trongThe = true;
            else if (c == '>') trongThe = false;
            else if (!trongThe) ketQua.Append(c);
        }
        return string.Join(" ", HttpUtility.HtmlDecode(ketQua.ToString())
            .Split(new[] { ' ', '\n', '\t', ' ' }, StringSplitOptions.RemoveEmptyEntries));
    }

    private static void ThemVanBan(StringBuilder ketQua, string vanBan)
    {
        if (vanBan.Length == 0) return;
        MaHoa(ketQua, HttpUtility.HtmlDecode(vanBan));
    }

    /// <summary>Mã hóa chữ tối thiểu (&lt; &gt; &amp; &quot; ' và khoảng trắng cứng); chữ tiếng Việt giữ nguyên.</summary>
    private static void MaHoa(StringBuilder ketQua, string vanBan)
    {
        foreach (char c in vanBan)
        {
            switch (c)
            {
                case '<': ketQua.Append("&lt;"); break;
                case '>': ketQua.Append("&gt;"); break;
                case '&': ketQua.Append("&amp;"); break;
                case '"': ketQua.Append("&quot;"); break;
                case '\'': ketQua.Append("&#39;"); break;
                case ' ': ketQua.Append("&nbsp;"); break;
                default:
                    if (!char.IsControl(c) || c == '\n' || c == '\t') ketQua.Append(c);
                    break;
            }
        }
    }

    private static void DongThe(StringBuilder ketQua, List<string> ngan, string tenXuat)
    {
        for (int k = ngan.Count - 1; k >= 0; k--)
        {
            if (ngan[k] != tenXuat && !(tenXuat == "a" && ngan[k] == "")) continue;
            for (int j = ngan.Count - 1; j >= k; j--)
            {
                if (ngan[j].Length > 0) ketQua.Append("</").Append(ngan[j]).Append('>');
                ngan.RemoveAt(j);
            }
            return;
        }
        // Thẻ đóng thừa: bỏ qua.
    }

    private static void DongDenKhiGap(StringBuilder ketQua, List<string> ngan, string tenXuat)
    {
        string chan = tenXuat == "li" ? "|ul|ol|" : "|ul|ol|li|blockquote|";
        for (int k = ngan.Count - 1; k >= 0; k--)
        {
            if (chan.IndexOf("|" + ngan[k] + "|", StringComparison.Ordinal) >= 0) return;
            if (ngan[k] == tenXuat)
            {
                DongThe(ketQua, ngan, tenXuat);
                return;
            }
        }
    }

    private static int TimDauDong(string html, int batDau)
    {
        char nhay = '\0';
        for (int k = batDau; k < html.Length; k++)
        {
            char c = html[k];
            if (nhay != '\0')
            {
                if (c == nhay) nhay = '\0';
            }
            else if (c == '"' || c == '\'') nhay = c;
            else if (c == '>') return k;
            else if (c == '<') return -1;
        }
        return -1;
    }

    private static string DocTen(string noiDungThe, int batDau)
    {
        int k = batDau;
        while (k < noiDungThe.Length && (char.IsLetterOrDigit(noiDungThe[k]) || noiDungThe[k] == '-' || noiDungThe[k] == ':'))
            k++;
        if (k == batDau || !char.IsLetter(noiDungThe[batDau])) return "";
        return noiDungThe.Substring(batDau, k - batDau).ToLowerInvariant();
    }

    private static string DocThuocTinh(string noiDungThe, int batDau, string canTim)
    {
        int k = batDau;
        int n = noiDungThe.Length;
        while (k < n)
        {
            while (k < n && (char.IsWhiteSpace(noiDungThe[k]) || noiDungThe[k] == '/')) k++;
            int dauTen = k;
            while (k < n && !char.IsWhiteSpace(noiDungThe[k]) && noiDungThe[k] != '=' && noiDungThe[k] != '/') k++;
            string ten = noiDungThe.Substring(dauTen, k - dauTen);
            while (k < n && char.IsWhiteSpace(noiDungThe[k])) k++;
            string giaTri = "";
            if (k < n && noiDungThe[k] == '=')
            {
                k++;
                while (k < n && char.IsWhiteSpace(noiDungThe[k])) k++;
                if (k < n && (noiDungThe[k] == '"' || noiDungThe[k] == '\''))
                {
                    char nhay = noiDungThe[k++];
                    int het = noiDungThe.IndexOf(nhay, k);
                    if (het < 0) het = n;
                    giaTri = noiDungThe.Substring(k, het - k);
                    k = Math.Min(n, het + 1);
                }
                else
                {
                    int dau = k;
                    while (k < n && !char.IsWhiteSpace(noiDungThe[k])) k++;
                    giaTri = noiDungThe.Substring(dau, k - dau);
                }
            }
            if (ten.Length == 0) { k++; continue; }
            if (string.Equals(ten, canTim, StringComparison.OrdinalIgnoreCase)) return HttpUtility.HtmlDecode(giaTri);
        }
        return null;
    }

    /// <summary>Chỉ nhận liên kết tuyệt đối http/https hoặc mailto; trả null nếu không hợp lệ.</summary>
    private static string LienKetHopLe(string href)
    {
        if (string.IsNullOrEmpty(href)) return null;
        var gon = new StringBuilder(href.Length);
        foreach (char c in href)
            if (!char.IsControl(c)) gon.Append(c);
        string url = gon.ToString().Trim();
        if (url.Length == 0 || url.Length > 500) return null;

        if (url.StartsWith("mailto:", StringComparison.OrdinalIgnoreCase))
            return url.IndexOfAny(new[] { ' ', '<', '>', '"' }) < 0 ? url : null;

        Uri uri;
        if (!Uri.TryCreate(url, UriKind.Absolute, out uri)) return null;
        if (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps) return null;
        return uri.AbsoluteUri;
    }

    private static bool LaKhoi(string tenXuat)
    {
        switch (tenXuat)
        {
            case "p": case "ul": case "ol": case "h3": case "h4": case "blockquote":
                return true;
            default:
                return false;
        }
    }

    private static bool LaTheKhoi(string ten)
    {
        switch (ten)
        {
            case "table": case "tr": case "td": case "th": case "section": case "article":
            case "h1": case "h2": case "h5": case "h6": case "hr": case "pre": case "dl": case "dt": case "dd":
                return true;
            default:
                return false;
        }
    }

    /// <summary>Bỏ các đoạn không có chữ (FreeTextBox thường để lại &lt;p&gt;&amp;nbsp;&lt;/p&gt;).</summary>
    private static string BoDoanRong(string html)
    {
        string truoc;
        do
        {
            truoc = html;
            foreach (string the in new[] { "p", "strong", "em", "u", "li", "h3", "h4", "blockquote", "ul", "ol" })
            {
                html = html.Replace("<" + the + "></" + the + ">", "")
                           .Replace("<" + the + ">&nbsp;</" + the + ">", "")
                           .Replace("<" + the + "> </" + the + ">", "")
                           .Replace("<" + the + "><br></" + the + ">", "");
            }
        } while (html != truoc);
        return html;
    }
}
