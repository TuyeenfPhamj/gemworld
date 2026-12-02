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
public partial class ChiTietSanPham : TrangCoCsrf
{
    private const string KhongApDung = "Không áp dụng";
    private static readonly Regex MaHopLe = new Regex("^[A-Za-z0-9-]{1,30}$", RegexOptions.Compiled);

    protected DataRow SP;
    protected int CoTheBan;
    protected bool ConHang;
    protected string DongTinhTrang = "";
    protected string AnhDauTien = "";
    protected string MoTaAnhDauTien = "";
    /// <summary>Mô tả đã lọc qua HtmlAnToan, chèn thẳng vào trang.</summary>
    protected string MoTaHtml = "";
    /// <summary>Số lượng tối đa khách đặt được cho sản phẩm này (0 nếu hết hàng).</summary>
    protected int GioiHanMua;
    /// <summary>Số lượng sản phẩm này đang có trong giỏ.</summary>
    protected int DaTrongGio;

    /// <summary>Số bài đã duyệt và điểm trung bình (F08); 0 khi chưa có hoặc chưa đọc được.</summary>
    protected int SoDanhGia;
    protected decimal DiemDanhGia;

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
            string moTa = HienThiSanPham.Chuoi(SP["MoTa"]);
            MoTaHtml = HtmlAnToan.TuMoTa(moTa);
            string tomTat = HtmlAnToan.VanBanThuan(moTa);
            MetaDescription = tomTat.Length > 160 ? tomTat.Substring(0, 157).TrimEnd() + "…" : tomTat;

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

            GioiHanMua = GioHangPhien.GioiHan(riengLe, CoTheBan);
            txt_soluong.Attributes["min"] = "1";
            txt_soluong.Attributes["max"] = GioiHanMua.ToString(System.Globalization.CultureInfo.InvariantCulture);
            int sanPhamId = Convert.ToInt32(SP["Id"]);
            NapDanhGia(sanPhamId, ma.ToUpperInvariant());
            foreach (DongGioHang dong in GioHangPhien.Doc(Session))
                if (dong.SanPhamId == sanPhamId) DaTrongGio = dong.SoLuong;
            pnl_mua.Visible = ConHang;
            if (ConHang && DaTrongGio >= GioiHanMua)
            {
                // Đã đủ số lượng đặt được: khóa nút thay vì để khách bấm rồi mới báo.
                btn_themgio.Enabled = false;
                btn_themgio.Text = "Đã có trong giỏ hàng";
            }
            if (!IsPostBack) HienThongBaoSauKhiThem();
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

    /// <summary>
    /// Thêm vào giỏ: đọc lại giá và tồn bán từ SQL theo mã trên URL (không tin dữ liệu ẩn trên trang),
    /// cộng dồn trong giới hạn rồi chuyển hướng (PRG) để tải lại trang không gửi lại biểu mẫu.
    /// </summary>
    protected void btn_themgio_Click(object sender, EventArgs e)
    {
        if (SP == null) return;
        int soLuong = 1;
        if (GioiHanMua > 1)
        {
            if (!int.TryParse((txt_soluong.Text ?? "").Trim(), System.Globalization.NumberStyles.None,
                    System.Globalization.CultureInfo.InvariantCulture, out soLuong) || soLuong < 1 || soLuong > GioiHanMua)
            {
                BaoMua("alert-loi", "Số lượng phải từ 1 đến " + GioiHanMua + ".");
                return;
            }
        }

        try
        {
            DataRow sp = new DAO_GIO_HANG().SanPhamTheoMa((string)SP["Ma"]);
            int gioiHan = sp == null ? 0 : GioHangPhien.GioiHan((bool)sp["QuanLyRiengLe"], Convert.ToInt32(sp["CoTheBan"]));
            if (gioiHan == 0)
            {
                BaoMua("alert-loi", "Sản phẩm vừa hết hàng, chưa thêm được vào giỏ.");
                return;
            }
            if (DaTrongGio >= gioiHan)
            {
                BaoMua("alert-cho", "Giỏ hàng đã có " + DaTrongGio + " sản phẩm này, là số lượng tối đa đặt được.");
                return;
            }
            int sauKhiThem = GioHangPhien.Them(Session, (int)sp["Id"], soLuong, (decimal)sp["Gia"], gioiHan);
            if (sauKhiThem == 0)
            {
                BaoMua("alert-loi", "Giỏ hàng đã đủ " + GioHangPhien.SoDongToiDa + " mẫu. Hãy đặt hoặc bớt sản phẩm trong giỏ trước.");
                return;
            }
            int daThem = sauKhiThem - DaTrongGio;
            ChuyenTrang("~/ChiTietSanPham.aspx?ma=" + HttpUtility.UrlEncode((string)SP["Ma"]) + "&dathem=" + daThem
                + (daThem < soLuong ? "&gioihan=1" : ""));
        }
        catch (SqlException ex)
        {
            Trace.Warn("GioHang", "Không thêm được vào giỏ.", ex);
            BaoMua("alert-loi", "Chưa thêm được vào giỏ do hệ thống đang bận. Vui lòng thử lại.");
        }
    }

    private void HienThongBaoSauKhiThem()
    {
        int daThem;
        if (!int.TryParse(Request.QueryString["dathem"], out daThem) || daThem < 1) return;
        string thongBao = "Đã thêm " + daThem + " sản phẩm vào giỏ.";
        if (Request.QueryString["gioihan"] == "1")
            thongBao += " Số lượng được giới hạn theo hàng còn bán.";
        BaoMua("alert-ok", thongBao, true);
    }

    private void BaoMua(string lop, string thongBao, bool kemLienKetGio = false)
    {
        pnl_thongbao.CssClass = "buy-alert " + lop;
        pnl_thongbao.Visible = true;
        lit_thongbao.Text = "<span>" + HttpUtility.HtmlEncode(thongBao) + "</span>"
            + (kemLienKetGio ? " <a href=\"" + ResolveUrl("~/GioHang.aspx") + "\">Xem giỏ hàng</a>" : "");
    }

    /// <summary>
    /// Đánh giá đã duyệt (6 bài mỗi trang, ?dg=n). Lỗi đọc đánh giá không làm hỏng trang sản phẩm: chỉ ẩn khối đánh giá.
    /// </summary>
    private void NapDanhGia(int sanPhamId, string ma)
    {
        int trang;
        int.TryParse(Request.QueryString["dg"], System.Globalization.NumberStyles.None, System.Globalization.CultureInfo.InvariantCulture, out trang);
        try
        {
            DataSet dg = new DAO_DANH_GIA().CongKhai(sanPhamId, Math.Max(trang, 1), 6);
            SoDanhGia = Convert.ToInt32(dg.Tables[0].Rows[0]["SoDanhGia"]);
            DiemDanhGia = Convert.ToDecimal(dg.Tables[0].Rows[0]["DiemTrungBinh"]);
            string goc = HienThiSanPham.UrlChiTiet(ma);
            ds_danhgia.HienThi(dg, n => goc + (goc.Contains("?") ? "&" : "?") + "dg=" + n.ToString(System.Globalization.CultureInfo.InvariantCulture) + "#danh-gia");
        }
        catch (SqlException ex)
        {
            Trace.Warn("ChiTietSanPham", "Không đọc được đánh giá.", ex);
            ph_danhgia.Visible = false;
        }
    }

    private void KhongTimThay()
    {
        BaoLoi(404, "Không tìm thấy sản phẩm", "Sản phẩm này không có hoặc đã ngừng bán. Mời bạn xem các mẫu đang có trong bảng giá.");
    }

    private void LoiDuLieu(Exception ex)
    {
        Trace.Warn("Catalog", "Không đọc được chi tiết sản phẩm.", ex);
        BaoLoi(503, "Trang sản phẩm tạm thời chưa mở được", "Hệ thống đang bận, bạn vui lòng tải lại trang sau ít phút" + ThongTinCuaHang.HoacGoi + ".");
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
