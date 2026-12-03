using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Web;
using System.Web.UI;

public partial class UngDung : HttpApplication
{
    protected void Application_Start(object sender, EventArgs e)
    {
        // jQuery phục vụ từ thư mục local, không phụ thuộc CDN.
        ScriptManager.ScriptResourceMapping.AddDefinition("jquery", new ScriptResourceDefinition
        {
            Path = "~/Scripts/vendor/jquery-3.7.1.min.js",
            DebugPath = "~/Scripts/vendor/jquery-3.7.1.js"
        });
    }

    /// <summary>
    /// Cookie quản trị gắn với đường dẫn "/Admin" (phân biệt hoa thường trong trình duyệt):
    /// đưa mọi biến thể như "/admin/..." về đúng dạng để cookie luôn được gửi.
    /// </summary>
    protected void Application_BeginRequest(object sender, EventArgs e)
    {
        string goc = XacThucTaiKhoan.DuongDanCookie;
        string duongDan = Request.Path;
        if (duongDan.StartsWith(goc, StringComparison.OrdinalIgnoreCase)
            && !duongDan.StartsWith(goc, StringComparison.Ordinal)
            && (duongDan.Length == goc.Length || duongDan[goc.Length] == '/'))
        {
            string moi = goc + duongDan.Substring(goc.Length) + (Request.Url.Query ?? "");
            Response.RedirectPermanent(moi, false);
            CompleteRequest();
        }
    }

    protected void Application_PostAuthenticateRequest(object sender, EventArgs e)
    {
        if (!LaKhuQuanTri()) return;
        try
        {
            XacThucTaiKhoan.NapDanhTinh(Context);
            KiemTraTruyCap();
        }
        catch (SqlException ex)
        {
            BaoLoiHeThong(ex);
        }
        catch (ConfigurationErrorsException ex)
        {
            BaoLoiHeThong(ex);
        }
    }

    /// <summary>Lỗi 400/401/403/404 ném từ trang: hiện trang báo lỗi thân thiện thay cho trang lỗi ASP.NET.</summary>
    protected void Application_Error(object sender, EventArgs e)
    {
        HttpException loi = Server.GetLastError() as HttpException;
        if (loi == null) return;
        // Request validation của ASP.NET chặn thẻ HTML ở mọi ô nhập (trừ trình soạn thảo mô tả đã tắt riêng và tự lọc):
        // trả 400 với lời nhắc dễ hiểu thay vì trang lỗi 500.
        if (loi is HttpRequestValidationException)
            loi = new HttpException(400, "Nội dung gửi lên có ký tự không được phép, ví dụ dấu < hoặc thẻ HTML. Hãy bỏ các ký tự đó rồi thử lại.");
        int ma = loi.GetHttpCode();
        if (ma == 401 && LaKhuQuanTri())
        {
            Server.ClearError();
            ChuyenDenDangNhap();
            return;
        }
        if (ma != 400 && ma != 403 && ma != 404) return;

        Server.ClearError();
        Response.Clear();
        Response.StatusCode = ma;
        Response.TrySkipIisCustomErrors = true;
        Context.Items["GemWorld.ThongBaoLoi"] = loi.Message;
        Server.Transfer(LaKhuQuanTri() ? "~/Admin/Loi.aspx" : "~/Loi.aspx");
    }

    private bool LaKhuQuanTri()
    {
        string trang = Request.AppRelativeCurrentExecutionFilePath ?? "";
        return trang.Equals("~/Admin", StringComparison.Ordinal) || trang.StartsWith("~/Admin/", StringComparison.Ordinal);
    }

    private void KiemTraTruyCap()
    {
        // Không lưu trang quản trị vào bộ đệm trình duyệt hay proxy.
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        Response.Cache.SetNoStore();

        string trang = Request.AppRelativeCurrentExecutionFilePath;
        DanhTinhTaiKhoan nguoiDung = XacThucTaiKhoan.HienTai(Context);
        bool trangDangNhap = trang.Equals("~/Admin/DangNhap.aspx", StringComparison.OrdinalIgnoreCase);

        if (trangDangNhap) return;

        if (nguoiDung == null)
        {
            ChuyenDenDangNhap();
            return;
        }

        if (!PhanQuyen.DuocMoTrang(nguoiDung, trang))
        {
            Response.StatusCode = 403;
            // Giữ trang báo lỗi của khu quản trị, không để IIS thay bằng trang 403 mặc định (httpErrors errorMode="Custom").
            Response.TrySkipIisCustomErrors = true;
            Context.Items["GemWorld.ThongBaoLoi"] = "Tài khoản của bạn không có quyền mở trang này.";
            Context.RewritePath("~/Admin/Loi.aspx", false);
        }
    }

    private void ChuyenDenDangNhap()
    {
        string tiep = Request.HttpMethod == "GET" ? Request.RawUrl : VirtualPathUtility.ToAbsolute("~/Admin/Default.aspx");
        Response.Redirect(VirtualPathUtility.ToAbsolute("~/Admin/DangNhap.aspx") + "?ReturnUrl=" + HttpUtility.UrlEncode(tiep), false);
        CompleteRequest();
    }

    private void BaoLoiHeThong(Exception ex)
    {
        Context.Trace.Warn("TaiKhoan", "Không đọc được danh tính.", ex);
        Response.StatusCode = 503;
        Response.TrySkipIisCustomErrors = true;
        Response.ContentType = "text/plain";
        Response.Write("Khu quản trị tạm thời chưa sẵn sàng. Vui lòng thử lại sau ít phút.");
        CompleteRequest();
    }
}
