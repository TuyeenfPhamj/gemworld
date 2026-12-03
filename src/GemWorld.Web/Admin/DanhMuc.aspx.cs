using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web;

/// <summary>Danh sách danh mục (quyền danhmuc.xem): tìm theo mã/tên, lọc đang dùng/đã tắt, phân trang; bộ lọc trên URL.</summary>
public partial class QuanTri_DanhMuc : TrangQuanTri
{
    private const int KichThuocTrang = 20;

    protected int Trang = 1;
    protected int SoTrang = 1;
    protected bool DangLoc;
    private string tuKhoa = "", hoatDong = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;

        tuKhoa = (Request.QueryString["q"] ?? "").Trim();
        if (tuKhoa.Length > 100) tuKhoa = tuKhoa.Substring(0, 100);
        hoatDong = Request.QueryString["hoatdong"] == "1" || Request.QueryString["hoatdong"] == "0" ? Request.QueryString["hoatdong"] : "";
        int.TryParse(Request.QueryString["trang"], NumberStyles.None, CultureInfo.InvariantCulture, out Trang);
        DangLoc = tuKhoa != "" || hoatDong != "";
        txt_tukhoa.Text = tuKhoa;
        ddl_hoatdong.SelectedValue = hoatDong;

        if (Request.QueryString["daxoa"] == "1")
        {
            lit_thanhcong.Text = "Đã xóa danh mục.";
            pnl_thanhcong.Visible = true;
        }

        try
        {
            DataSet ds = new DAO_QUAN_TRI_DANH_MUC().DanhSach(tuKhoa, hoatDong == "" ? (bool?)null : hoatDong == "1",
                Math.Max(Trang, 1), KichThuocTrang);
            DataRow meta = ds.Tables[0].Rows[0];
            Trang = (int)meta["Trang"];
            SoTrang = (int)meta["SoTrang"];
            lit_tong.Text = ((int)meta["Tong"]).ToString(CultureInfo.InvariantCulture) + " danh mục";
            gv_danhmuc.DataSource = ds.Tables[1];
            gv_danhmuc.DataBind();
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_loc_Click(object sender, EventArgs e)
    {
        string q = (txt_tukhoa.Text ?? "").Trim();
        string hd = ddl_hoatdong.SelectedValue == "1" || ddl_hoatdong.SelectedValue == "0" ? ddl_hoatdong.SelectedValue : "";
        ChuyenTrang(("~/Admin/DanhMuc.aspx?" + Chuoi("q", q.Length > 100 ? q.Substring(0, 100) : q) + Chuoi("hoatdong", hd)).TrimEnd('?', '&'));
    }

    protected string UrlTrang(int trang)
    {
        return ResolveUrl("~/Admin/DanhMuc.aspx") + "?" + Chuoi("q", tuKhoa) + Chuoi("hoatdong", hoatDong) + "trang=" + trang.ToString(CultureInfo.InvariantCulture);
    }

    private static string Chuoi(string ten, string giaTri)
    {
        return string.IsNullOrEmpty(giaTri) ? "" : ten + "=" + HttpUtility.UrlEncode(giaTri) + "&";
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("DanhMuc", "Không đọc được danh mục.", ex);
        lit_loi.Text = "Chưa tải được danh sách do hệ thống đang bận. Vui lòng tải lại trang.";
        pnl_loi.Visible = true;
    }
}
