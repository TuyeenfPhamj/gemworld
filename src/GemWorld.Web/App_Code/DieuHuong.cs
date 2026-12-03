using System.Web.Hosting;

/// <summary>
/// Liên kết tới trang của module chưa bàn giao (Tra cứu đơn, Đặt hàng thuộc F04) chỉ hiện khi tệp trang đã có,
/// để khách không bấm vào trang 404. Khi F04 thêm trang, liên kết tự xuất hiện, không phải sửa lại menu.
/// </summary>
public static class DieuHuong
{
    public static bool CoTrang(string duongDanAo)
    {
        return HostingEnvironment.VirtualPathProvider.FileExists(duongDanAo);
    }

    public static bool CoTraCuuDon
    {
        get { return CoTrang("~/TraCuuDonHang.aspx"); }
    }

    public static bool CoDatHang
    {
        get { return CoTrang("~/DatHang.aspx"); }
    }
}
