using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text;
using System.Web;
using System.Web.UI.WebControls;

/// <summary>
/// Danh sách đánh giá quản trị (quyền danhgia.xem). Duyệt/ẩn ngay trên danh sách (danhgia.duyet, nhân viên dùng được);
/// thêm/sửa/xóa ở DanhGiaSua.aspx (chỉ quản trị viên). Bộ lọc nằm trên URL; thao tác xong chuyển hướng lại (PRG).
/// </summary>
public partial class QuanTri_DanhGia : TrangQuanTri
{
    private const int KichThuocTrang = 20;
    private static readonly string[,] Nhom = { { "", "Tất cả" }, { "cho_duyet", "Chờ duyệt" }, { "da_duyet", "Đang hiển thị" }, { "an", "Đã ẩn" } };

    protected int Trang = 1, SoTrang = 1;
    protected bool DangLoc, DuyetDuoc;
    private string tuKhoa = "", nhom = "", nguon = "";
    private int soSao, sanPham;

    protected void Page_Load(object sender, EventArgs e)
    {
        DuyetDuoc = CoQuyen("danhgia.duyet");
        tuKhoa = (Request.QueryString["q"] ?? "").Trim();
        if (tuKhoa.Length > 60) tuKhoa = tuKhoa.Substring(0, 60);
        nhom = Request.QueryString["trangthai"] ?? "";
        if (Array.IndexOf(new[] { "cho_duyet", "da_duyet", "an" }, nhom) < 0) nhom = "";
        nguon = Request.QueryString["nguon"] == "quan_tri" || Request.QueryString["nguon"] == "du_lieu_mau" ? Request.QueryString["nguon"] : "";
        int.TryParse(Request.QueryString["sao"], NumberStyles.None, CultureInfo.InvariantCulture, out soSao);
        if (soSao < 1 || soSao > 5) soSao = 0;
        int.TryParse(Request.QueryString["sanpham"], NumberStyles.None, CultureInfo.InvariantCulture, out sanPham);
        int.TryParse(Request.QueryString["trang"], NumberStyles.None, CultureInfo.InvariantCulture, out Trang);
        DangLoc = tuKhoa != "" || nhom != "" || nguon != "" || soSao > 0 || sanPham > 0;
        if (IsPostBack) return;

        txt_tukhoa.Text = tuKhoa;
        ddl_sosao.SelectedValue = soSao > 0 ? soSao.ToString(CultureInfo.InvariantCulture) : "";
        ddl_nguon.SelectedValue = nguon;
        lit_tieude.Text = TenNhom(nhom);
        switch (Request.QueryString["ok"])
        {
            case "duyet": BaoXong("Đã duyệt: đánh giá hiện trên trang sản phẩm."); break;
            case "an": BaoXong("Đã ẩn đánh giá khỏi trang sản phẩm."); break;
            case "xoa": BaoXong("Đã xóa đánh giá."); break;
            case "datontai": BaoXong(KetQuaDanhGia.ThongBao("da_ton_tai")); break;
        }

        try
        {
            DataSet ds = new DAO_DANH_GIA().DanhSach(tuKhoa, nhom == "" ? null : nhom, soSao > 0 ? (int?)soSao : null,
                nguon == "" ? null : nguon, sanPham > 0 ? (int?)sanPham : null, Math.Max(Trang, 1), KichThuocTrang);
            DataRow meta = ds.Tables[0].Rows[0];
            Trang = (int)meta["Trang"];
            SoTrang = (int)meta["SoTrang"];
            lit_tong.Text = ((int)meta["Tong"]).ToString(CultureInfo.InvariantCulture) + " đánh giá";
            gv_danhgia.DataSource = ds.Tables[1];
            gv_danhgia.DataBind();
            lit_tabs.Text = VeThanhLoc(ds.Tables[2]);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_loc_Click(object sender, EventArgs e)
    {
        string q = (txt_tukhoa.Text ?? "").Trim();
        tuKhoa = q.Length > 60 ? q.Substring(0, 60) : q;
        int.TryParse(ddl_sosao.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out soSao);
        nguon = ddl_nguon.SelectedValue == "quan_tri" || ddl_nguon.SelectedValue == "du_lieu_mau" ? ddl_nguon.SelectedValue : "";
        ChuyenTrang(UrlLoc(nhom).TrimEnd('?', '&'));
    }

    protected void gv_danhgia_RowCommand(object sender, GridViewCommandEventArgs e)
    {
        if (e.CommandName != "da_duyet" && e.CommandName != "an") return;
        YeuCauQuyen("danhgia.duyet");
        string[] phan = Convert.ToString(e.CommandArgument).Split('|');
        int id;
        if (phan.Length != 2 || !int.TryParse(phan[0], NumberStyles.None, CultureInfo.InvariantCulture, out id)) return;
        try
        {
            string ketQua = new DAO_DANH_GIA().DoiTrangThai(id, phan[1], e.CommandName, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDanhGia.ThanhCong || ketQua == "da_ton_tai")
            {
                string ok = ketQua == "da_ton_tai" ? "datontai" : e.CommandName == "an" ? "an" : "duyet";
                ChuyenTrang(UrlLoc(nhom) + (Trang > 1 ? "trang=" + Trang.ToString(CultureInfo.InvariantCulture) + "&" : "") + "ok=" + ok);
                return;
            }
            lit_loi.Text = KetQuaDanhGia.ThongBao(ketQua);
            pnl_loi.Visible = true;
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected string UrlTrang(int trang)
    {
        return UrlLoc(nhom) + "trang=" + trang.ToString(CultureInfo.InvariantCulture);
    }

    /// <summary>Rút gọn nội dung dài cho bảng (giữ trọn từ).</summary>
    protected static string TomTat(object noiDung)
    {
        string s = Convert.ToString(noiDung);
        if (s.Length <= 180) return s;
        int cat = s.LastIndexOf(' ', 180);
        return s.Substring(0, cat > 120 ? cat : 180) + "…";
    }

    private string VeThanhLoc(DataTable dem)
    {
        var so = new Dictionary<string, int>();
        int tatCa = 0;
        foreach (DataRow r in dem.Rows)
        {
            so[(string)r["TrangThai"]] = (int)r["SoBai"];
            tatCa += (int)r["SoBai"];
        }
        so[""] = tatCa;
        var sb = new StringBuilder();
        for (int i = 0; i < Nhom.GetLength(0); i++)
        {
            string ma = Nhom[i, 0];
            int n;
            so.TryGetValue(ma, out n);
            sb.Append("<a href=\"").Append(HttpUtility.HtmlAttributeEncode(UrlLoc(ma).TrimEnd('?', '&'))).Append("\"")
              .Append(ma == nhom ? " aria-current=\"page\"" : "")
              .Append(ma == "cho_duyet" && n > 0 ? " class=\"is-attention\"" : "").Append(">")
              .Append(HttpUtility.HtmlEncode(Nhom[i, 1])).Append(" <span class=\"count\">")
              .Append(n.ToString(CultureInfo.InvariantCulture)).Append("</span></a>");
        }
        return sb.ToString();
    }

    private string UrlLoc(string maNhom)
    {
        return ResolveUrl("~/Admin/DanhGia.aspx") + "?" + Chuoi("q", tuKhoa) + Chuoi("trangthai", maNhom)
            + Chuoi("sao", soSao > 0 ? soSao.ToString(CultureInfo.InvariantCulture) : "") + Chuoi("nguon", nguon)
            + Chuoi("sanpham", sanPham > 0 ? sanPham.ToString(CultureInfo.InvariantCulture) : "");
    }

    private static string TenNhom(string ma)
    {
        for (int i = 0; i < Nhom.GetLength(0); i++)
            if (Nhom[i, 0] == ma) return ma == "" ? "Tất cả đánh giá" : Nhom[i, 1];
        return "";
    }

    private static string Chuoi(string ten, string giaTri)
    {
        return string.IsNullOrEmpty(giaTri) ? "" : ten + "=" + HttpUtility.UrlEncode(giaTri) + "&";
    }

    private void BaoXong(string thongBao)
    {
        lit_thanhcong.Text = thongBao;
        pnl_thanhcong.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("DanhGia", "Không đọc hoặc cập nhật được đánh giá.", ex);
        lit_loi.Text = "Hệ thống đang bận nên chưa thực hiện được. Vui lòng tải lại trang.";
        pnl_loi.Visible = true;
    }
}
