using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Text.RegularExpressions;
using System.Web;
using System.Web.UI;

/// <summary>
/// Chi tiết sản phẩm theo mã (ChiTietSanPham.aspx?ma=GW-N001): ảnh, giá, tình trạng, thông số và hàng cùng danh mục.
/// Hàng nháp, ẩn hoặc lưu trữ trả 404 như không tồn tại; hàng hết vẫn xem được nhưng không đặt được.
/// </summary>
public partial class ChiTietSanPham : Page
{
    private const string KhongApDung = "Không áp dụng";
    private static readonly Regex MaHopLe = new Regex("^[A-Za-z0-9-]{1,30}$", RegexOptions.Compiled);

    protected DataRow SP;
    protected int CoTheBan;
    protected bool ConHang;
    protected string DongTinhTrang = "";
    protected string AnhDauTien = "";
    protected string MoTaAnhDauTien = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        string ma = (Request.QueryString["ma"] ?? "").Trim();
        if (!MaHopLe.IsMatch(ma))
        {
            KhongTimThay();
            return;
        }

        try
        {
            DataSet duLieu = new DAO_SAN_PHAM().ChiTiet(ma.ToUpperInvariant());
            if (duLieu.Tables[0].Rows.Count == 0)
            {
                KhongTimThay();
                return;
            }

            SP = duLieu.Tables[0].Rows[0];
            CoTheBan = Convert.ToInt32(SP["CoTheBan"]);
            ConHang = CoTheBan > 0;
            bool riengLe = Convert.ToBoolean(SP["QuanLyRiengLe"]);
            DongTinhTrang = !ConHang ? "Tạm hết hàng"
                : riengLe ? "Món độc bản, còn 1 chiếc"
                : CoTheBan <= 3 ? "Chỉ còn " + CoTheBan + " sản phẩm"
                : "Còn hàng";
            Title = HienThiSanPham.Chuoi(SP["Ten"]) + " | GemWorld";

            DataTable anh = duLieu.Tables[1];
            AnhDauTien = anh.Rows.Count > 0 ? HienThiSanPham.UrlAnh(anh.Rows[0]["Id"], anh.Rows[0]["MaBam"]) : HienThiSanPham.UrlAnh(null, null);
            MoTaAnhDauTien = anh.Rows.Count > 0 ? HienThiSanPham.Chuoi(anh.Rows[0]["MoTaAnh"]) : HienThiSanPham.Chuoi(SP["Ten"]);
            rpt_anh.DataSource = anh;
            rpt_anh.DataBind();
            rpt_anh.Visible = anh.Rows.Count > 1;

            rpt_thongsochinh.DataSource = ThongSoChinh();
            rpt_thongsochinh.DataBind();
            rpt_thongso.DataSource = ThongSoDayDu();
            rpt_thongso.DataBind();

            ds_lienquan.HienThi(duLieu.Tables[2]);
            ph_lienquan.Visible = duLieu.Tables[2].Rows.Count > 0;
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

    private bool LaDaRoi
    {
        get { return HienThiSanPham.Chuoi(SP["LoaiHang"]) == "da_roi"; }
    }

    /// <summary>Ba đến bốn thông số quan trọng nhất đặt cạnh giá.</summary>
    private List<KeyValuePair<string, string>> ThongSoChinh()
    {
        var ds = new List<KeyValuePair<string, string>>();
        if (LaDaRoi)
        {
            Them(ds, "Loại đá", SP["TenLoaiDa"]);
            Them(ds, "Trọng lượng", HienThiSanPham.Carat(SP["Carat"]));
            Them(ds, "Giác cắt", SP["HinhDang"]);
            Them(ds, "Kích thước", SP["KichThuoc"]);
        }
        else
        {
            Them(ds, "Chất liệu", SP["ChatLieu"]);
            Them(ds, "Đá chính", NoiDa());
            Them(ds, "Kích cỡ", SP["KichCo"]);
        }
        return ds;
    }

    private List<KeyValuePair<string, string>> ThongSoDayDu()
    {
        var ds = new List<KeyValuePair<string, string>>();
        ThemBatBuoc(ds, "Mã sản phẩm", SP["Ma"], KhongApDung);
        ThemBatBuoc(ds, "Danh mục", SP["TenDanhMuc"], KhongApDung);
        if (!LaDaRoi)
        {
            ThemBatBuoc(ds, "Kiểu dáng", SP["KieuDang"], KhongApDung);
            ThemBatBuoc(ds, "Chất liệu", SP["ChatLieu"], KhongApDung);
            ThemBatBuoc(ds, "Hàm lượng kim loại", SP["HamLuong"], KhongApDung);
            ThemBatBuoc(ds, "Kích cỡ", SP["KichCo"], KhongApDung);
        }
        ThemBatBuoc(ds, "Loại đá", SP["TenLoaiDa"], KhongApDung);
        ThemBatBuoc(ds, "Trọng lượng đá", HienThiSanPham.Carat(SP["Carat"]), KhongApDung);
        ThemBatBuoc(ds, "Kích thước đá", SP["KichThuoc"], KhongApDung);
        ThemBatBuoc(ds, "Hình dạng, giác cắt", SP["HinhDang"], KhongApDung);
        ThemBatBuoc(ds, "Nguồn gốc", SP["NguonGoc"], HienThiSanPham.ChuaXacDinh);
        ThemBatBuoc(ds, "Xử lý", SP["XuLy"], HienThiSanPham.ChuaXacDinh);
        ThemBatBuoc(ds, "Chứng thư", SP["ChungThu"], HienThiSanPham.ChuaXacDinh);
        return ds;
    }

    private string NoiDa()
    {
        string da = HienThiSanPham.Chuoi(SP["TenLoaiDa"]);
        string carat = HienThiSanPham.Carat(SP["Carat"]);
        return da == "" ? "" : carat == "" ? da : da + " " + carat;
    }

    private static void Them(List<KeyValuePair<string, string>> ds, string nhan, object giaTri)
    {
        string s = HienThiSanPham.Chuoi(giaTri);
        if (s != "") ds.Add(new KeyValuePair<string, string>(nhan, s));
    }

    private static void ThemBatBuoc(List<KeyValuePair<string, string>> ds, string nhan, object giaTri, string macDinh)
    {
        string s = HienThiSanPham.Chuoi(giaTri);
        ds.Add(new KeyValuePair<string, string>(nhan, s == "" ? macDinh : s));
    }

    private void KhongTimThay()
    {
        BaoLoi(404, "Không tìm thấy sản phẩm", "Sản phẩm này không có hoặc đã ngừng bán. Mời bạn xem các mẫu đang có trong bảng giá.");
    }

    private void LoiDuLieu(Exception ex)
    {
        Trace.Warn("Catalog", "Không đọc được chi tiết sản phẩm.", ex);
        BaoLoi(503, "Trang sản phẩm tạm thời chưa mở được", "Hệ thống đang bận, bạn vui lòng tải lại trang sau ít phút hoặc gọi " + ThongTinCuaHang.DienThoai + ".");
    }

    private void BaoLoi(int ma, string tieuDe, string thongBao)
    {
        Response.StatusCode = ma;
        Response.TrySkipIisCustomErrors = true;
        Title = tieuDe + " | GemWorld";
        lit_tieudeloi.Text = HttpUtility.HtmlEncode(tieuDe);
        lit_loi.Text = HttpUtility.HtmlEncode(thongBao);
        pnl_loi.Visible = true;
        ph_sanpham.Visible = false;
    }
}
