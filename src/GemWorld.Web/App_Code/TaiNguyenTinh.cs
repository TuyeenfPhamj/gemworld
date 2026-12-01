using System;
using System.IO;
using System.Web;
using System.Web.Hosting;

/// <summary>
/// URL tệp tĩnh kèm phiên bản theo thời điểm sửa tệp (?v=...), để trình duyệt tải lại CSS/JS/SVG ngay khi tệp đổi
/// thay vì dùng bản cũ trong cache.
/// </summary>
public static class TaiNguyenTinh
{
    public static string Url(string duongDanAo)
    {
        string url = VirtualPathUtility.ToAbsolute(duongDanAo);
        string tep = HostingEnvironment.MapPath(duongDanAo);
        if (tep == null || !File.Exists(tep))
            return url;
        return url + "?v=" + File.GetLastWriteTimeUtc(tep).Ticks.ToString("x");
    }
}
