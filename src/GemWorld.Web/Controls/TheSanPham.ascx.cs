using System.Data;
using System.Web.UI;

/// <summary>
/// Lưới thẻ sản phẩm dùng chung cho trang chủ, bảng giá và sản phẩm liên quan.
/// Nhận DataTable có các cột: Ma, Ten, TenDanhMuc, LoaiHang, ChatLieu, TenLoaiDa, Carat, HinhDang,
/// Gia, CoTheBan, QuanLyRiengLe, AnhId, AnhMaBam, MoTaAnh.
/// </summary>
public partial class Controls_TheSanPham : UserControl
{
    public void HienThi(DataTable duLieu)
    {
        rpt_sanpham.DataSource = duLieu;
        rpt_sanpham.DataBind();
        Visible = duLieu != null && duLieu.Rows.Count > 0;
    }
}
