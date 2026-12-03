using System;
using System.Data;
using System.Web.UI;

/// <summary>
/// Khối đánh giá trên trang chi tiết sản phẩm (F08): điểm trung bình, phân bố sao, danh sách bài đã duyệt có phân trang.
/// Trang chứa gọi <see cref="HienThi"/> với kết quả <see cref="DAO_DANH_GIA.CongKhai"/>.
/// </summary>
public partial class Controls_DanhGiaSanPham : UserControl
{
    private DataRow tongHop;
    private Func<int, string> taoUrl;

    protected int SoDanhGia, Trang = 1, SoTrang = 1;
    protected decimal DiemTrungBinh;

    /// <param name="duLieu">Tables[0] tổng hợp, Tables[1] bài của trang.</param>
    /// <param name="urlTrang">Liên kết tới trang đánh giá thứ n (giữ nguyên địa chỉ sản phẩm).</param>
    public void HienThi(DataSet duLieu, Func<int, string> urlTrang)
    {
        tongHop = duLieu.Tables[0].Rows[0];
        taoUrl = urlTrang;
        SoDanhGia = Convert.ToInt32(tongHop["SoDanhGia"]);
        DiemTrungBinh = Convert.ToDecimal(tongHop["DiemTrungBinh"]);
        Trang = Convert.ToInt32(tongHop["Trang"]);
        SoTrang = Convert.ToInt32(tongHop["SoTrang"]);
        rpt_danhgia.DataSource = duLieu.Tables[1];
        rpt_danhgia.DataBind();
    }

    protected int SoBai(int sao)
    {
        return tongHop == null ? 0 : Convert.ToInt32(tongHop["Sao" + sao]);
    }

    protected int PhanTram(int sao)
    {
        return SoDanhGia == 0 ? 0 : (int)Math.Round(SoBai(sao) * 100m / SoDanhGia);
    }

    protected string UrlTrang(int trang)
    {
        return taoUrl == null ? "#danh-gia" : taoUrl(trang);
    }
}
