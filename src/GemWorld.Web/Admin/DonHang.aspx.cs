using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text;
using System.Web;

/// <summary>
/// Danh sách đơn quản trị (quyền donhang.xem): thanh lọc nhanh theo trạng thái kèm số đơn, tìm theo mã/tên/điện thoại,
/// lọc theo ngày đặt (giờ Việt Nam), xem đơn đã lưu trữ, phân trang. Bộ lọc nằm trên URL để chia sẻ và quay lại được.
/// </summary>
public partial class QuanTri_DonHang : TrangQuanTri
{
    private const int KichThuocTrang = 20;

    /// <summary>Thanh lọc nhanh: mã nhóm (rỗng = tất cả) và nhãn, theo thứ tự xử lý đơn.</summary>
    private static readonly string[,] Nhom =
    {
        { "", "Tất cả" }, { "cho_xac_nhan", "Chờ xác nhận" }, { "da_xac_nhan", "Đã xác nhận" }, { "dang_giao", "Đang giao" },
        { "hoan_thanh", "Hoàn thành" }, { "hoan_hang", "Hoàn hàng" }, { "nhap", "Đơn nháp" }, { "da_huy", "Đã hủy" },
        { "luu_tru", "Lưu trữ" }
    };

    protected int Trang = 1;
    protected int SoTrang = 1;
    protected bool DangLoc;
    private string tuKhoa = "", nhom = "";
    private DateTime? tuNgay, denNgay;

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;

        tuKhoa = (Request.QueryString["q"] ?? "").Trim();
        if (tuKhoa.Length > 60) tuKhoa = tuKhoa.Substring(0, 60);
        nhom = Request.QueryString["trangthai"] ?? "";
        if (Array.IndexOf(MaNhom(), nhom) < 0) nhom = "";
        tuNgay = Ngay(Request.QueryString["tungay"]);
        denNgay = Ngay(Request.QueryString["denngay"]);
        if (tuNgay.HasValue && denNgay.HasValue && tuNgay > denNgay)
        {
            lbl_ngay.Text = "“Từ ngày” đang sau “Đến ngày” nên không có đơn nào khớp. Kiểm tra lại khoảng ngày.";
            lbl_ngay.Visible = true;
        }
        int.TryParse(Request.QueryString["trang"], NumberStyles.None, CultureInfo.InvariantCulture, out Trang);
        DangLoc = tuKhoa != "" || nhom != "" || tuNgay.HasValue || denNgay.HasValue;

        txt_tukhoa.Text = tuKhoa;
        txt_tungay.Text = tuNgay.HasValue ? tuNgay.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : "";
        txt_denngay.Text = denNgay.HasValue ? denNgay.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : "";
        lit_tieude.Text = nhom == "" ? "Tất cả đơn" : TenNhom(nhom);

        if (System.Text.RegularExpressions.Regex.IsMatch(Request.QueryString["daxoa"] ?? "", "^DH[0-9]{6,10}$"))
        {
            lit_thanhcong.Text = "Đã xóa đơn nháp " + Request.QueryString["daxoa"] + ".";
            pnl_thanhcong.Visible = true;
        }

        try
        {
            bool luuTru = nhom == "luu_tru";
            string trangThai = nhom == "" || luuTru ? null : nhom;
            DataSet ds = new DAO_QUAN_TRI_DON_HANG().DanhSach(tuKhoa, trangThai, tuNgay, denNgay, luuTru, Math.Max(Trang, 1), KichThuocTrang);
            DataRow meta = ds.Tables[0].Rows[0];
            Trang = (int)meta["Trang"];
            SoTrang = (int)meta["SoTrang"];
            lit_tong.Text = ((int)meta["Tong"]).ToString(CultureInfo.InvariantCulture) + " đơn";
            gv_donhang.DataSource = ds.Tables[1];
            gv_donhang.DataBind();
            lit_tabs.Text = VeThanhLoc(ds.Tables[2]);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_loc_Click(object sender, EventArgs e)
    {
        string q = (txt_tukhoa.Text ?? "").Trim();
        DateTime? tu = Ngay(txt_tungay.Text), den = Ngay(txt_denngay.Text);
        string tt = Request.QueryString["trangthai"] ?? "";
        if (Array.IndexOf(MaNhom(), tt) < 0) tt = "";
        string url = "~/Admin/DonHang.aspx?" + Chuoi("q", q.Length > 60 ? q.Substring(0, 60) : q) + Chuoi("trangthai", tt)
            + Chuoi("tungay", tu.HasValue ? tu.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : "")
            + Chuoi("denngay", den.HasValue ? den.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : "");
        ChuyenTrang(url.TrimEnd('?', '&'));
    }

    protected string UrlChiTiet(object id)
    {
        return ResolveUrl("~/Admin/ChiTietDonHang.aspx?id=" + Convert.ToInt32(id).ToString(CultureInfo.InvariantCulture));
    }

    protected string UrlTrang(int trang)
    {
        return UrlLoc(nhom) + "trang=" + trang.ToString(CultureInfo.InvariantCulture);
    }

    /// <summary>"Đã thu 1.200.000đ", "Chưa thu", "Cần hoàn 500.000đ" (đơn hủy còn tiền khách đã trả).</summary>
    protected static string ThanhToan(object daThu, object daHoan, object tong, object trangThai)
    {
        decimal rong = Convert.ToDecimal(daThu) - Convert.ToDecimal(daHoan);
        string tt = Convert.ToString(trangThai);
        if (tt == "da_huy") return rong > 0 ? "Cần hoàn " + HienThiSanPham.Gia(rong) : "";
        if (tt == "nhap") return "";
        if (rong <= 0) return Convert.ToDecimal(daHoan) > 0 ? "Đã hoàn tiền" : "Chưa thu";
        return rong >= Convert.ToDecimal(tong) ? "Đã thu đủ" : "Đã thu " + HienThiSanPham.Gia(rong);
    }

    protected static string GhiChuTrangThai(object trangThai, object hetHan, object trangThaiHoan)
    {
        var sb = new StringBuilder();
        if (Convert.ToString(trangThai) == "cho_xac_nhan" && hetHan != DBNull.Value)
            sb.Append("<span class=\"cell-sub").Append(HienThiDonHang.SapHetHan(hetHan) ? " text-warning" : "").Append("\">Giữ hàng ")
              .Append(HttpUtility.HtmlEncode(HienThiDonHang.ConLai(hetHan))).Append("</span>");
        if (trangThaiHoan != DBNull.Value)
            sb.Append("<span class=\"cell-sub\">").Append(HttpUtility.HtmlEncode(HienThiDonHang.TenHoanQuanTri(trangThaiHoan))).Append("</span>");
        return sb.ToString();
    }

    private string VeThanhLoc(DataTable dem)
    {
        var so = new Dictionary<string, int>();
        int tatCa = 0;
        foreach (DataRow r in dem.Rows)
        {
            string k = (string)r["Nhom"];
            so[k] = (int)r["SoDon"];
            if (k != "hoan_hang" && k != "luu_tru") tatCa += (int)r["SoDon"];
        }
        so[""] = tatCa;

        var sb = new StringBuilder();
        for (int i = 0; i < Nhom.GetLength(0); i++)
        {
            string ma = Nhom[i, 0];
            int n;
            so.TryGetValue(ma, out n);
            string url = UrlLoc(ma).TrimEnd('?', '&');
            sb.Append("<a href=\"").Append(HttpUtility.HtmlAttributeEncode(url)).Append("\"")
              .Append(ma == nhom ? " aria-current=\"page\"" : "")
              .Append(ma == "cho_xac_nhan" && n > 0 ? " class=\"is-attention\"" : "").Append(">")
              .Append(HttpUtility.HtmlEncode(Nhom[i, 1])).Append(" <span class=\"count\">")
              .Append(n.ToString(CultureInfo.InvariantCulture)).Append("</span></a>");
        }
        return sb.ToString();
    }

    /// <summary>URL danh sách giữ từ khóa và khoảng ngày hiện tại, đổi nhóm trạng thái; kết thúc bằng '?' hoặc '&amp;'.</summary>
    private string UrlLoc(string maNhom)
    {
        return ResolveUrl("~/Admin/DonHang.aspx") + "?" + Chuoi("q", tuKhoa) + Chuoi("trangthai", maNhom)
            + Chuoi("tungay", tuNgay.HasValue ? tuNgay.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : "")
            + Chuoi("denngay", denNgay.HasValue ? denNgay.Value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : "");
    }

    private static string[] MaNhom()
    {
        var ds = new string[Nhom.GetLength(0)];
        for (int i = 0; i < ds.Length; i++) ds[i] = Nhom[i, 0];
        return ds;
    }

    private static string TenNhom(string ma)
    {
        for (int i = 0; i < Nhom.GetLength(0); i++)
            if (Nhom[i, 0] == ma) return Nhom[i, 1];
        return "";
    }

    /// <summary>Ngày dạng yyyy-MM-dd (ô chọn ngày của trình duyệt); ngoài khoảng hợp lý thì bỏ qua.</summary>
    private static DateTime? Ngay(string s)
    {
        DateTime d;
        if (DateTime.TryParseExact((s ?? "").Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out d)
            && d.Year >= 2020 && d.Year <= 2100)
            return d;
        return null;
    }

    private static string Chuoi(string ten, string giaTri)
    {
        return string.IsNullOrEmpty(giaTri) ? "" : ten + "=" + HttpUtility.UrlEncode(giaTri) + "&";
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("DonHang", "Không đọc được danh sách đơn.", ex);
        lit_loi.Text = "Chưa tải được danh sách đơn do hệ thống đang bận. Vui lòng tải lại trang.";
        pnl_loi.Visible = true;
    }
}
