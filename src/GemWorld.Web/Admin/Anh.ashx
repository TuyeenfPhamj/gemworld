<%@ WebHandler Language="C#" Class="AnhQuanTriHandler" %>

using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Globalization;
using System.Web;

/// <summary>
/// Ảnh sản phẩm cho khu quản trị: Admin/Anh.ashx?id=12&amp;v=&lt;mã băm&gt;. Khác handler công khai, phục vụ cả ảnh của
/// sản phẩm nháp/ẩn/lưu trữ. Guard của khu /Admin đã bắt đăng nhập; ở đây kiểm tra thêm quyền sanpham.xem.
/// Chỉ lưu đệm riêng tư trên trình duyệt (không cho proxy giữ).
/// </summary>
public class AnhQuanTriHandler : IHttpHandler
{
    public bool IsReusable
    {
        get { return true; }
    }

    public void ProcessRequest(HttpContext context)
    {
        HttpResponse ra = context.Response;
        if (!PhanQuyen.Co(XacThucTaiKhoan.HienTai(context), "sanpham.xem"))
        {
            KetThuc(ra, 403);
            return;
        }
        int id;
        if (!int.TryParse(context.Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) || id <= 0)
        {
            KetThuc(ra, 404);
            return;
        }

        AnhNhiPhan anh;
        try
        {
            anh = new DAO_QUAN_TRI_SAN_PHAM().DocAnh(id);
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
        ra.Cache.SetCacheability(HttpCacheability.Private);
        ra.Cache.SetETag(etag);
        ra.Cache.SetMaxAge(dungPhienBan ? TimeSpan.FromDays(30) : TimeSpan.Zero);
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
        ra.Write(ma == 404 ? "Không tìm thấy ảnh." : ma == 403 ? "Không có quyền xem ảnh." : "Ảnh tạm thời chưa tải được.");
    }
}
