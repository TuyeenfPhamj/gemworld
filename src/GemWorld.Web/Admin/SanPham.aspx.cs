using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web;
using System.Web.UI.WebControls;

/// <summary>Danh sách sản phẩm quản trị (quyền sanpham.xem): tìm, lọc danh mục/trạng thái/tồn, phân trang; bộ lọc trên URL.</summary>
public partial class QuanTri_SanPham : TrangQuanTri
{
    private const int KichThuocTrang = 20;
    private static readonly HashSet<string> TrangThaiHopLe = new HashSet<string> { "hien_thi", "nhap", "an", "luu_tru" };
    private static readonly HashSet<string> TonKhoHopLe = new HashSet<string> { "het", "sap_het" };

    protected int Trang = 1;
    protected int SoTrang = 1;
    protected bool DangLoc;
    private string tuKhoa = "", trangThai = "", tonKho = "";
    private int danhMuc;

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;

        tuKhoa = (Request.QueryString["q"] ?? "").Trim();
        if (tuKhoa.Length > 100) tuKhoa = tuKhoa.Substring(0, 100);
        trangThai = TrangThaiHopLe.Contains(Request.QueryString["trangthai"] ?? "") ? Request.QueryString["trangthai"] : "";
        tonKho = TonKhoHopLe.Contains(Request.QueryString["tonkho"] ?? "") ? Request.QueryString["tonkho"] : "";
        int.TryParse(Request.QueryString["danhmuc"], NumberStyles.None, CultureInfo.InvariantCulture, out danhMuc);
        int.TryParse(Request.QueryString["trang"], NumberStyles.None, CultureInfo.InvariantCulture, out Trang);
        DangLoc = tuKhoa != "" || trangThai != "" || tonKho != "" || danhMuc > 0;

        if (Request.QueryString["daxoa"] == "1")
        {
            lit_thanhcong.Text = "Đã xóa sản phẩm thử.";
            pnl_thanhcong.Visible = true;
        }

        try
        {
            var dao = new DAO_QUAN_TRI_SAN_PHAM();
            ddl_danhmuc.DataSource = dao.DanhMucVaLoaiDa().Tables[0];
            ddl_danhmuc.DataTextField = "Ten";
            ddl_danhmuc.DataValueField = "Id";
            ddl_danhmuc.DataBind();
            ddl_danhmuc.Items.Insert(0, new ListItem("Tất cả", ""));
            if (danhMuc > 0 && ddl_danhmuc.Items.FindByValue(danhMuc.ToString(CultureInfo.InvariantCulture)) != null)
                ddl_danhmuc.SelectedValue = danhMuc.ToString(CultureInfo.InvariantCulture);
            txt_tukhoa.Text = tuKhoa;
            ddl_trangthai.SelectedValue = trangThai;
            ddl_tonkho.SelectedValue = tonKho;

            DataSet ds = dao.DanhSach(tuKhoa, danhMuc > 0 ? (int?)danhMuc : null, trangThai, tonKho, Math.Max(Trang, 1), KichThuocTrang);
            DataRow meta = ds.Tables[0].Rows[0];
            Trang = (int)meta["Trang"];
            SoTrang = (int)meta["SoTrang"];
            lit_tong.Text = ((int)meta["Tong"]).ToString(CultureInfo.InvariantCulture) + " sản phẩm";
            gv_sanpham.DataSource = ds.Tables[1];
            gv_sanpham.DataBind();
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_loc_Click(object sender, EventArgs e)
    {
        string q = (txt_tukhoa.Text ?? "").Trim();
        int dm;
        int.TryParse(ddl_danhmuc.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out dm);
        string url = "~/Admin/SanPham.aspx?" + Chuoi("q", q.Length > 100 ? q.Substring(0, 100) : q)
            + Chuoi("danhmuc", dm > 0 ? dm.ToString(CultureInfo.InvariantCulture) : "")
            + Chuoi("trangthai", TrangThaiHopLe.Contains(ddl_trangthai.SelectedValue) ? ddl_trangthai.SelectedValue : "")
            + Chuoi("tonkho", TonKhoHopLe.Contains(ddl_tonkho.SelectedValue) ? ddl_tonkho.SelectedValue : "");
        ChuyenTrang(url.TrimEnd('?', '&'));
    }

    protected string UrlTrang(int trang)
    {
        return ResolveUrl("~/Admin/SanPham.aspx") + "?" + Chuoi("q", tuKhoa)
            + Chuoi("danhmuc", danhMuc > 0 ? danhMuc.ToString(CultureInfo.InvariantCulture) : "")
            + Chuoi("trangthai", trangThai) + Chuoi("tonkho", tonKho) + "trang=" + trang.ToString(CultureInfo.InvariantCulture);
    }

    protected string LienKetSua(object id, object ten)
    {
        string tenMaHoa = HttpUtility.HtmlEncode(ten);
        return CoQuyen("sanpham.sua")
            ? "<a class=\"cell-title\" href=\"" + ResolveUrl("~/Admin/SanPhamSua.aspx?id=" + id) + "\">" + tenMaHoa + "</a>"
            : "<span class=\"cell-title\">" + tenMaHoa + "</span>";
    }

    public static string NhanTrangThai(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "hien_thi": return "<span class=\"badge badge-success\">Đang bán</span>";
            case "nhap": return "<span class=\"badge badge-info\">Nháp</span>";
            case "an": return "<span class=\"badge badge-warning\">Đang ẩn</span>";
            default: return "<span class=\"badge badge-muted\">Lưu trữ</span>";
        }
    }

    private static string Chuoi(string ten, string giaTri)
    {
        return string.IsNullOrEmpty(giaTri) ? "" : ten + "=" + HttpUtility.UrlEncode(giaTri) + "&";
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("SanPham", "Không đọc được sản phẩm.", ex);
        lit_loi.Text = "Chưa tải được danh sách do hệ thống đang bận. Vui lòng tải lại trang.";
        pnl_loi.Visible = true;
    }
}
