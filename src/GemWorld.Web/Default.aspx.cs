using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Web.UI;

/// <summary>
/// Trang chủ: giới thiệu, danh mục (kèm ảnh đại diện từ sản phẩm đang bán) và sản phẩm nổi bật.
/// Lỗi SQL không làm hỏng trang: phần catalog được thay bằng thông báo, phần giới thiệu vẫn hiển thị.
/// </summary>
public partial class TrangChu : Page
{
    private const int SoSanPhamNoiBat = 8;

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;
        try
        {
            DAO_SAN_PHAM dao = new DAO_SAN_PHAM();
            rpt_danhmuc.DataSource = dao.DanhSachDanhMuc();
            rpt_danhmuc.DataBind();
            ds_noibat.HienThi(dao.NoiBat(SoSanPhamNoiBat));
        }
        catch (SqlException ex)
        {
            LoiDuLieu(ex);
        }
        catch (ConfigurationErrorsException ex)
        {
            LoiDuLieu(ex);
        }
    }

    private void LoiDuLieu(Exception ex)
    {
        Trace.Warn("Catalog", "Không đọc được catalog trang chủ.", ex);
        ph_catalog.Visible = false;
        pnl_loi.Visible = true;
    }
}
