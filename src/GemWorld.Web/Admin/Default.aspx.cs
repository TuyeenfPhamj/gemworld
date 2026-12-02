using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Web;

/// <summary>
/// Bảng điều khiển quản trị: số liệu đơn, sản phẩm, tiền đọc trực tiếp từ SQL (procedure 024), hiện theo quyền người xem.
/// SQL lỗi thì báo lỗi, không hiện số 0 hay số bịa.
/// </summary>
public partial class QuanTri_TongQuan : TrangQuanTri
{
    private DataRow chiSo;
    protected string GioCapNhat = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        GioCapNhat = HienThiDonHang.Gio(DateTime.UtcNow);
        try
        {
            DataSet ds = new DAO_TONG_QUAN().Doc();
            chiSo = ds.Tables[0].Rows[0];
            gv_don.DataSource = ds.Tables[1];
            gv_don.DataBind();
            gv_saphet.DataSource = ds.Tables[2];
            gv_saphet.DataBind();
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected int SoLieu(string cot)
    {
        return chiSo == null ? 0 : Convert.ToInt32(chiSo[cot]);
    }

    protected decimal Tien(string cot)
    {
        return chiSo == null ? 0 : Convert.ToDecimal(chiSo[cot]);
    }

    protected string LienKetSanPham(object id, object ten)
    {
        string t = HttpUtility.HtmlEncode(ten);
        return CoQuyen("sanpham.sua")
            ? "<a class=\"cell-title\" href=\"" + ResolveUrl("~/Admin/SanPhamSua.aspx?id=" + id) + "\">" + t + "</a>"
            : "<span class=\"cell-title\">" + t + "</span>";
    }

    protected static string LopTrangThaiDon(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "hoan_thanh": return "badge-success";
            case "da_huy": return "badge-muted";
            case "cho_xac_nhan": return "badge-warning";
            default: return "badge-info";
        }
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("TongQuan", "Không đọc được số liệu bảng điều khiển.", ex);
        pnl_loi.Visible = true;
        ph_soLieu.Visible = false;
    }
}
