using System;
using System.Security.Cryptography;
using System.Web;
using System.Web.UI;

/// <summary>
/// Trang có thao tác ghi: mọi POST phải mang token CSRF khớp với token trong Session (so sánh thời gian hằng),
/// đồng thời gắn token vào ViewStateUserKey để ViewState của phiên khác không dùng lại được.
/// Dùng chung cho trang khách (giỏ, đặt hàng) và quản trị.
/// </summary>
public abstract class TrangCoCsrf : Page
{
    public const string KhoaCsrf = "GemWorld.Csrf";
    public const string TruongCsrf = "gemworld_csrf";

    /// <summary>Token của phiên hiện tại, tạo mới nếu chưa có. Dùng cho biểu mẫu HTML thường (không phải postback).</summary>
    public static string LayToken(HttpContext context)
    {
        string token = context.Session[KhoaCsrf] as string;
        if (token == null)
        {
            byte[] duLieu = new byte[32];
            using (RandomNumberGenerator rng = RandomNumberGenerator.Create())
                rng.GetBytes(duLieu);
            token = HttpServerUtility.UrlTokenEncode(duLieu);
            context.Session[KhoaCsrf] = token;
        }
        return token;
    }

    public static bool TokenHopLe(HttpContext context)
    {
        return BangNhau(context.Session[KhoaCsrf] as string, context.Request.Form[TruongCsrf]);
    }

    protected override void OnInit(EventArgs e)
    {
        if (Request.HttpMethod == "POST" && !TokenHopLe(Context))
            throw new HttpException(403, "Biểu mẫu đã hết hạn. Vui lòng tải lại trang rồi thử lại.");

        string token = LayToken(Context);
        ViewStateUserKey = token;
        ClientScript.RegisterHiddenField(TruongCsrf, token);
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        Response.Cache.SetNoStore();
        base.OnInit(e);
    }

    protected void ChuyenTrang(string duongDan)
    {
        Response.Redirect(ResolveUrl(duongDan), false);
        Context.ApplicationInstance.CompleteRequest();
    }

    private static bool BangNhau(string a, string b)
    {
        if (a == null || b == null || a.Length != b.Length) return false;
        int khac = 0;
        for (int i = 0; i < a.Length; i++)
            khac |= a[i] ^ b[i];
        return khac == 0;
    }
}
