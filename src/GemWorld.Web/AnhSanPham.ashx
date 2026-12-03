<%@ WebHandler Language="C#" Class="AnhSanPhamHandler" %>

using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Globalization;
using System.Web;

/// <summary>
/// Phục vụ ảnh sản phẩm lưu trong database: AnhSanPham.ashx?id=12&amp;v=&lt;12 ký tự đầu mã băm&gt;.
/// Chỉ ảnh của sản phẩm đang hiển thị. Có ETag theo SHA-256; URL đúng phiên bản được cache 1 năm.
/// </summary>
public class AnhSanPhamHandler : IHttpHandler
{
    public bool IsReusable
    {
        get { return true; }
    }

    public void ProcessRequest(HttpContext context)
    {
        HttpResponse ra = context.Response;
        int id;
        if (!int.TryParse(context.Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) || id <= 0)
        {
            KetThuc(ra, 404);
            return;
        }

        AnhNhiPhan anh;
        try
        {
            anh = new DAO_SAN_PHAM().DocAnhCongKhai(id);
        }
        catch (SqlException)
        {
            KetThuc(ra, 503);
            return;
        }
        catch (ConfigurationErrorsException)
        {
            KetThuc(ra, 503);
            return;
        }
        if (anh == null)
        {
            KetThuc(ra, 404);
            return;
        }

        string etag = "\"" + anh.MaBam + "\"";
        string phienBan = context.Request.QueryString["v"];
        bool dungPhienBan = !string.IsNullOrEmpty(phienBan) && anh.MaBam.StartsWith(phienBan, StringComparison.Ordinal);

        ra.Cache.SetCacheability(HttpCacheability.Public);
        ra.Cache.SetETag(etag);
        ra.Cache.SetMaxAge(dungPhienBan ? TimeSpan.FromDays(365) : TimeSpan.FromHours(1));
        if (dungPhienBan) ra.Cache.AppendCacheExtension("immutable");

        if (context.Request.Headers["If-None-Match"] == etag)
        {
            ra.StatusCode = 304;
            ra.SuppressContent = true;
            return;
        }

        ra.ContentType = anh.KieuNoiDung;
        ra.AppendHeader("Content-Length", anh.NoiDung.Length.ToString(CultureInfo.InvariantCulture));
        ra.BinaryWrite(anh.NoiDung);
    }

    private static void KetThuc(HttpResponse ra, int ma)
    {
        ra.StatusCode = ma;
        ra.TrySkipIisCustomErrors = true;
        ra.Cache.SetCacheability(HttpCacheability.NoCache);
        ra.ContentType = "text/plain";
        ra.Write(ma == 404 ? "Không tìm thấy ảnh." : "Ảnh tạm thời chưa tải được.");
    }
}
