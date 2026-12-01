using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

/// <summary>
/// Bảng giá: tìm kiếm, lọc danh mục/loại đá/giá/còn hàng, sắp xếp và phân trang.
/// Bộ lọc nằm trên URL (GET) để chia sẻ và quay lại được; ô giá tùy chọn và ô sắp xếp postback rồi chuyển hướng.
/// </summary>
public partial class BangGia : Page
{
    private const int SoSanPhamMoiTrang = 12;

    protected BoLocSanPham Loc = new BoLocSanPham();
    protected string TenDanhMuc = "";
    protected string MoTaDanhMuc = "";
    protected string TenLoaiDa = "";

    protected int SoDieuKienLoc
    {
        get
        {
            int so = 0;
            if (Loc.DanhMuc != "") so++;
            if (Loc.LoaiDa != "") so++;
            if (Loc.GiaTu.HasValue || Loc.GiaDen.HasValue) so++;
            if (Loc.ConHang) so++;
            return so;
        }
    }

    protected string NhanKhoangGia
    {
        get
        {
            if (Loc.GiaTu.HasValue && Loc.GiaDen.HasValue)
                return HienThiSanPham.Gia(Loc.GiaTu) + " – " + HienThiSanPham.Gia(Loc.GiaDen);
            if (Loc.GiaTu.HasValue) return "Từ " + HienThiSanPham.Gia(Loc.GiaTu);
            if (Loc.GiaDen.HasValue) return "Đến " + HienThiSanPham.Gia(Loc.GiaDen);
            return "";
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        try
        {
            Loc = BoLocSanPham.TuQuery(Request.QueryString);
        }
        catch (FormatException ex)
        {
            BaoLoi(400, "Điều kiện lọc chưa hợp lệ", ex.Message);
            return;
        }

        if (!IsPostBack)
        {
            NapTrang(true);
        }
    }

    protected void btn_gia_Click(object sender, EventArgs e)
    {
        try
        {
            decimal? tu = BoLocSanPham.DocGia(txt_giatu.Text);
            decimal? den = BoLocSanPham.DocGia(txt_giaden.Text);
            if (tu.HasValue && den.HasValue && tu > den)
                throw new FormatException("Giá từ không được lớn hơn giá đến.");
            ChuyenTrang(Loc.Url("giatu", tu.HasValue ? tu.Value.ToString("0", CultureInfo.InvariantCulture) : null,
                "giaden", den.HasValue ? den.Value.ToString("0", CultureInfo.InvariantCulture) : null));
        }
        catch (FormatException ex)
        {
            lbl_loigia.Text = HttpUtility.HtmlEncode(ex.Message);
            lbl_loigia.Visible = true;
            txt_giatu.CssClass = txt_giaden.CssClass = "is-invalid";
            NapTrang(false);
        }
    }

    protected void ddl_sapxep_SelectedIndexChanged(object sender, EventArgs e)
    {
        string sapXep = ddl_sapxep.SelectedValue;
        if (Array.FindIndex(BoLocSanPham.KieuSapXep, k => k.Key == sapXep) < 0)
            sapXep = "noi_bat";
        ChuyenTrang(Loc.Url("sapxep", sapXep == "noi_bat" ? null : sapXep));
    }

    private void NapTrang(bool ganLaiOGia)
    {
        try
        {
            DAO_SAN_PHAM dao = new DAO_SAN_PHAM();

            DataTable danhMuc = dao.DanhSachDanhMuc();
            if (Loc.DanhMuc != "")
            {
                DataRow[] dong = danhMuc.Select("Ma = '" + Loc.DanhMuc + "'");
                if (dong.Length == 0)
                {
                    BaoLoi(404, "Không tìm thấy danh mục", "Danh mục này không còn trên cửa hàng. Mời bạn xem các sản phẩm khác.");
                    return;
                }
                TenDanhMuc = Convert.ToString(dong[0]["Ten"]);
                MoTaDanhMuc = Convert.ToString(dong[0]["MoTa"]);
                Title = TenDanhMuc + " | GemWorld";
            }
            rpt_danhmuc.DataSource = danhMuc;
            rpt_danhmuc.DataBind();

            DataTable loaiDa = dao.DanhSachLoaiDa(Loc.DanhMuc);
            if (Loc.LoaiDa != "")
            {
                DataRow[] dong = loaiDa.Select("Ma = '" + Loc.LoaiDa + "'");
                if (dong.Length == 0)
                {
                    BaoLoi(404, "Không tìm thấy loại đá", "Loại đá này không còn trên cửa hàng. Mời bạn xem các sản phẩm khác.");
                    return;
                }
                TenLoaiDa = Convert.ToString(dong[0]["Ten"]);
            }
            // Ẩn loại đá không có hàng trong danh mục đang xem, trừ loại đang chọn.
            loaiDa.DefaultView.RowFilter = "SoSanPham > 0" + (Loc.LoaiDa != "" ? " OR Ma = '" + Loc.LoaiDa + "'" : "");
            rpt_loaida.DataSource = loaiDa.DefaultView;
            rpt_loaida.DataBind();

            if (ddl_sapxep.Items.Count == 0)
            {
                foreach (var kieu in BoLocSanPham.KieuSapXep)
                    ddl_sapxep.Items.Add(new ListItem(kieu.Value, kieu.Key));
            }
            ddl_sapxep.SelectedValue = Loc.SapXep;

            if (ganLaiOGia)
            {
                txt_giatu.Text = Loc.GiaTu.HasValue ? Loc.GiaTu.Value.ToString("#,##0", CultureInfo.GetCultureInfo("vi-VN")) : "";
                txt_giaden.Text = Loc.GiaDen.HasValue ? Loc.GiaDen.Value.ToString("#,##0", CultureInfo.GetCultureInfo("vi-VN")) : "";
            }

            DataSet ketQua = dao.DanhSach(Loc, SoSanPhamMoiTrang);
            DataRow meta = ketQua.Tables[0].Rows[0];
            int tong = Convert.ToInt32(meta["Tong"]);
            int trang = Convert.ToInt32(meta["Trang"]);
            int soTrang = Convert.ToInt32(meta["SoTrang"]);
            Loc.Trang = trang;

            ds_sanpham.HienThi(ketQua.Tables[1]);
            pnl_trong.Visible = tong == 0;
            lit_tong.Text = tong == 0 ? "Không có sản phẩm phù hợp"
                : tong + " sản phẩm" + (soTrang > 1 ? ", trang " + trang + "/" + soTrang : "");
            ph_phantrang.Controls.Add(new LiteralControl(TaoPhanTrang(trang, soTrang)));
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

    private string TaoPhanTrang(int trang, int soTrang)
    {
        if (soTrang <= 1) return "";
        StringBuilder html = new StringBuilder("<nav class=\"pagination\" aria-label=\"Phân trang\"><ul>");
        if (trang > 1)
            html.Append("<li><a href=\"").Append(HttpUtility.HtmlAttributeEncode(Loc.Url("trang", (trang - 1).ToString(CultureInfo.InvariantCulture))))
                .Append("\" rel=\"prev\">").Append(BieuTuong.Svg("chevron-left")).Append("<span class=\"visually-hidden\">Trang trước</span></a></li>");
        for (int i = 1; i <= soTrang; i++)
        {
            if (i == trang)
                html.Append("<li><span aria-current=\"page\">").Append(i).Append("</span></li>");
            else
                html.Append("<li><a href=\"").Append(HttpUtility.HtmlAttributeEncode(Loc.Url("trang", i.ToString(CultureInfo.InvariantCulture))))
                    .Append("\">").Append(i).Append("</a></li>");
        }
        if (trang < soTrang)
            html.Append("<li><a href=\"").Append(HttpUtility.HtmlAttributeEncode(Loc.Url("trang", (trang + 1).ToString(CultureInfo.InvariantCulture))))
                .Append("\" rel=\"next\">").Append(BieuTuong.Svg("chevron-right")).Append("<span class=\"visually-hidden\">Trang sau</span></a></li>");
        return html.Append("</ul></nav>").ToString();
    }

    private void ChuyenTrang(string url)
    {
        Response.Redirect(url, false);
        Context.ApplicationInstance.CompleteRequest();
    }

    private void LoiDuLieu(Exception ex)
    {
        Trace.Warn("Catalog", "Không đọc được bảng giá.", ex);
        BaoLoi(503, "Bảng giá tạm thời chưa mở được", "Hệ thống đang bận, bạn vui lòng tải lại trang sau ít phút hoặc gọi " + ThongTinCuaHang.DienThoai + " để được báo giá.");
    }

    private void BaoLoi(int ma, string tieuDe, string thongBao)
    {
        Response.StatusCode = ma;
        Response.TrySkipIisCustomErrors = true;
        lit_tieudeloi.Text = HttpUtility.HtmlEncode(tieuDe);
        lit_loi.Text = HttpUtility.HtmlEncode(thongBao);
        pnl_loi.Visible = true;
        pnl_catalog.Visible = false;
    }
}
