using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Web.UI.WebControls;

/// <summary>
/// Tạo đơn tại cửa hàng (quyền donhang.tao) hoặc sửa đơn nháp/Chờ xác nhận (?id=, cần thêm donhang.sua).
/// Đơn mới lưu ở trạng thái nháp qua sp_DonHang_TaoNhap (mã chống gửi lặp cấp khi mở trang);
/// sửa đơn gọi hợp đồng F04 sp_DonHang_CapNhatChuaXacNhan (RowVersion + mã thao tác), procedure tự điều chỉnh lượng giữ.
/// Dòng hàng giữ trong ViewState chỉ để soạn; giá và tồn luôn đọc lại từ SQL.
/// </summary>
public partial class QuanTri_TaoDonHang : TrangQuanTri
{
    private const int SoDongToiDa = 30;
    private const int SoLuongToiDa = 10;

    protected bool LaTaoMoi = true, DangGiuHang;
    protected string MaDon = "", UrlQuayLai = "";
    protected int SoMon, SoDong;
    protected decimal TienHang, PhiGiao;
    private bool daChuyen;
    private string loiSoLuong;

    private int DonId
    {
        get { return ViewState["Id"] is int ? (int)ViewState["Id"] : 0; }
        set { ViewState["Id"] = value; }
    }

    private List<DongDonDangSoan> Dong
    {
        get
        {
            var ds = ViewState["Dong"] as List<DongDonDangSoan>;
            if (ds == null) ViewState["Dong"] = ds = new List<DongDonDangSoan>();
            return ds;
        }
    }

    private Guid MaViewState(string ten)
    {
        if (!(ViewState[ten] is Guid)) ViewState[ten] = Guid.NewGuid();
        return (Guid)ViewState[ten];
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack)
        {
            KhoiPhuc();
            return;
        }

        int id;
        DonId = int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0 ? id : 0;
        // Mã chống gửi lặp/mã thao tác cấp ngay khi mở trang: bấm Lưu hai lần hoặc gửi lại biểu mẫu không tạo đơn thứ hai.
        ViewState["MaGuiLap"] = Guid.NewGuid();
        ViewState["MaThaoTac"] = Guid.NewGuid();

        try
        {
            if (DonId > 0 && !NapDon()) { KhoiPhuc(); return; }
            if (DonId == 0) ViewState["PhiGiao"] = ThongTinCuaHang.PhiGiaoHang;
            HienKetQuaTim(new DAO_QUAN_TRI_DON_HANG().TimSanPham(null), "");
        }
        catch (SqlException ex) { LoiHeThong(ex); ph_form.Visible = false; }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); ph_form.Visible = false; }
        KhoiPhuc();
    }

    protected void Page_PreRender(object sender, EventArgs e)
    {
        if (daChuyen || !ph_form.Visible) return;
        try { LamMoiSanPham(); }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }

        rpt_dong.DataSource = Dong;
        rpt_dong.DataBind();
        rpt_dong.Visible = Dong.Count > 0;
        SoDong = Dong.Count;
        SoMon = Dong.Sum(d => d.SoLuong);
        TienHang = Dong.Sum(d => d.DonGia * d.SoLuong);
        btn_luu.Text = LaTaoMoi ? "Lưu đơn nháp" : "Lưu thay đổi";
        if (loiSoLuong != null) BaoLoi(loiSoLuong);
    }

    protected void btn_capnhat_Click(object sender, EventArgs e)
    {
        DocSoLuong();
    }

    protected void rpt_dong_ItemCommand(object source, RepeaterCommandEventArgs e)
    {
        DocSoLuong();
        int id;
        if (e.CommandName == "bo" && int.TryParse(Convert.ToString(e.CommandArgument), NumberStyles.None, CultureInfo.InvariantCulture, out id))
            Dong.RemoveAll(d => d.SanPhamId == id);
    }

    protected void btn_tim_Click(object sender, EventArgs e)
    {
        DocSoLuong();
        string tuKhoa = (txt_timsp.Text ?? "").Trim();
        if (tuKhoa.Length > 60) tuKhoa = tuKhoa.Substring(0, 60);
        try { HienKetQuaTim(new DAO_QUAN_TRI_DON_HANG().TimSanPham(tuKhoa), tuKhoa); }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void rpt_ketqua_ItemCommand(object source, RepeaterCommandEventArgs e)
    {
        DocSoLuong();
        int id;
        if (e.CommandName != "them" || !int.TryParse(Convert.ToString(e.CommandArgument), NumberStyles.None, CultureInfo.InvariantCulture, out id))
            return;

        DongDonDangSoan coSan = Dong.FirstOrDefault(d => d.SanPhamId == id);
        if (coSan != null)
        {
            if (coSan.SoLuong < ToiDa(coSan)) coSan.SoLuong++;
            else BaoLoi("“" + coSan.Ten + "” đã đạt số lượng tối đa có thể đặt.");
            return;
        }
        if (Dong.Count >= SoDongToiDa)
        {
            BaoLoi("Mỗi đơn tối đa " + SoDongToiDa + " sản phẩm khác nhau.");
            return;
        }
        try
        {
            DataTable t = new DAO_QUAN_TRI_DON_HANG().DocSanPham(new[] { id });
            if (t.Rows.Count == 0 || !(bool)t.Rows[0]["ConBan"] || Convert.ToInt32(t.Rows[0]["CoTheBan"]) <= 0)
            {
                BaoLoi("Sản phẩm này vừa hết hàng hoặc ngừng bán.");
                return;
            }
            var moi = new DongDonDangSoan { SanPhamId = id, SoLuong = 1 };
            CapNhatTu(moi, t.Rows[0]);
            Dong.Add(moi);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(LaTaoMoi ? "donhang.tao" : "donhang.sua");
        DocSoLuong();
        if (!IsValid || loiSoLuong != null) return;

        IDictionary<string, string> loi;
        ThongTinNhanHang nhan = ThongTinNhanHang.TuForm(txt_ten.Text, txt_dienthoai.Text, txt_diachi.Text, txt_ghichu.Text, out loi);
        GanLoi(lbl_ten, loi, "ten");
        GanLoi(lbl_dienthoai, loi, "dienthoai");
        GanLoi(lbl_diachi, loi, "diachi");
        GanLoi(lbl_ghichu, loi, "ghichu");
        if (loi.Count > 0) return;
        if (!LaTaoMoi && DangGiuHang && Dong.Count == 0)
        {
            BaoLoi("Đơn đang chờ xác nhận cần ít nhất một sản phẩm. Muốn bỏ hết, hãy hủy đơn ở trang chi tiết.");
            return;
        }

        List<DongDatHang> gui = Dong.Select(d => new DongDatHang { SanPhamId = d.SanPhamId, SoLuong = d.SoLuong }).ToList();
        try
        {
            if (LaTaoMoi)
            {
                int? donMoi;
                string ketQua = new DAO_QUAN_TRI_DON_HANG().TaoNhap(MaViewState("MaGuiLap"), nhan, gui, NguoiDung.Id, Request.UserHostAddress, out donMoi);
                if ((ketQua == KetQuaDonHang.ThanhCong || ketQua == KetQuaDonHang.DaTonTai) && donMoi.HasValue)
                {
                    VeChiTiet(donMoi.Value, ketQua == KetQuaDonHang.ThanhCong ? "tao" : "datontai");
                    return;
                }
                BaoLoi(ThongBaoLuu(ketQua));
            }
            else
            {
                string ketQua = new DAO_DON_HANG().CapNhatChuaXacNhan(DonId, ViewState["RowVersion"] as byte[], nhan, gui, NguoiDung.Id,
                    MaViewState("MaThaoTac"), Request.UserHostAddress);
                if (ketQua == KetQuaDonHang.ThanhCong || ketQua == KetQuaDonHang.DaTonTai)
                {
                    VeChiTiet(DonId, ketQua == KetQuaDonHang.ThanhCong ? "sua" : "datontai");
                    return;
                }
                BaoLoi(ThongBaoLuu(ketQua), ketQua == KetQuaDonHang.XungDot || ketQua == KetQuaDonHang.HetHan);
            }
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    private string ThongBaoLuu(string ketQua)
    {
        switch (ketQua)
        {
            case KetQuaDonHang.KhongDuTon:
                return "Có sản phẩm vượt số còn bán hoặc vừa ngừng bán. Xem các dòng được đánh dấu đỏ và sửa số lượng.";
            case KetQuaDonHang.XungDot:
                return "Đơn vừa được người khác cập nhật (hoặc đã chuyển trạng thái). Mở lại đơn để sửa trên thông tin mới nhất.";
            case KetQuaDonHang.KhongHopLe:
                return LaTaoMoi ? "Thông tin đơn chưa hợp lệ hoặc phí giao hàng chưa được cấu hình."
                    : "Đơn không còn ở trạng thái sửa được (chỉ sửa đơn nháp hoặc chờ xác nhận).";
            default: return KetQuaDonHang.ThongBao(ketQua);
        }
    }

    /// <summary>Mở đơn để sửa: chỉ đơn nháp hoặc Chờ xác nhận, chưa lưu trữ. Trả false nếu không sửa được.</summary>
    private bool NapDon()
    {
        if (!CoQuyen("donhang.sua"))
        {
            BaoLoi(KetQuaDonHang.ThongBao(KetQuaDonHang.KhongCoQuyen));
            ph_form.Visible = false;
            return false;
        }
        DataSet ds = new DAO_QUAN_TRI_DON_HANG().ChiTiet(DonId);
        if (ds.Tables[0].Rows.Count == 0)
        {
            BaoLoi(KetQuaDonHang.ThongBao(KetQuaDonHang.KhongTimThay));
            ph_form.Visible = false;
            return false;
        }
        DataRow r = ds.Tables[0].Rows[0];
        string trangThai = (string)r["TrangThai"];
        ViewState["Ma"] = (string)r["Ma"];
        if ((bool)r["DaLuuTru"] || (trangThai != "nhap" && trangThai != "cho_xac_nhan"))
        {
            BaoLoi("Đơn " + r["Ma"] + " đang ở trạng thái “" + HienThiDonHang.TenTrangThai(trangThai)
                + "” nên không sửa được. Chỉ sửa đơn nháp hoặc đơn chờ xác nhận.", true);
            ph_form.Visible = false;
            return false;
        }

        ViewState["TrangThai"] = trangThai;
        ViewState["RowVersion"] = (byte[])r["RowVersion"];
        // Đơn đang giữ hàng hiện phí đã chốt; nháp sẽ chốt phí hiện hành khi gửi xử lý.
        ViewState["PhiGiao"] = trangThai == "cho_xac_nhan" ? Convert.ToDecimal(r["PhiGiao"]) : ThongTinCuaHang.PhiGiaoHang;
        txt_ten.Text = (string)r["TenNguoiNhan"];
        txt_dienthoai.Text = (string)r["DienThoai"];
        txt_diachi.Text = (string)r["DiaChi"];
        txt_ghichu.Text = (string)r["GhiChu"];

        Dong.Clear();
        foreach (DataRow d in ds.Tables[1].Rows)
        {
            Dong.Add(new DongDonDangSoan
            {
                SanPhamId = (int)d["SanPhamId"],
                Ma = (string)d["MaSanPhamChot"],
                Ten = (string)d["TenSanPhamChot"],
                ThongSo = (string)d["ThongSoChot"],
                DonGia = Convert.ToDecimal(d["DonGiaChot"]),
                SoLuong = (int)d["SoLuong"],
                SoLuongCu = (int)d["SoLuong"],
                CoTheBan = Convert.ToInt32(d["CoTheBan"]),
                RiengLe = (bool)d["QuanLyRiengLe"],
                ConBan = (bool)d["ConBan"],
                AnhId = d["AnhId"] == DBNull.Value ? (int?)null : (int)d["AnhId"],
                AnhMaBam = d["AnhMaBam"] == DBNull.Value ? null : (string)d["AnhMaBam"]
            });
        }
        return true;
    }

    /// <summary>Biến hiển thị lấy từ ViewState (mỗi request, kể cả postback).</summary>
    private void KhoiPhuc()
    {
        LaTaoMoi = DonId == 0;
        MaDon = ViewState["Ma"] as string ?? "";
        DangGiuHang = (ViewState["TrangThai"] as string) == "cho_xac_nhan";
        PhiGiao = ViewState["PhiGiao"] is decimal ? (decimal)ViewState["PhiGiao"] : 0;
        UrlQuayLai = LaTaoMoi ? ResolveUrl("~/Admin/DonHang.aspx")
            : ResolveUrl("~/Admin/ChiTietDonHang.aspx?id=" + DonId.ToString(CultureInfo.InvariantCulture));
        if (!LaTaoMoi) Title = "Sửa đơn " + MaDon + " | Quản trị GemWorld";
    }

    /// <summary>Đọc lại giá, tồn, trạng thái bán của các dòng; dòng mới thêm theo giá hiện hành.</summary>
    private void LamMoiSanPham()
    {
        if (Dong.Count == 0) return;
        DataTable t = new DAO_QUAN_TRI_DON_HANG().DocSanPham(Dong.Select(d => d.SanPhamId));
        foreach (DongDonDangSoan d in Dong)
        {
            DataRow r = t.AsEnumerable().FirstOrDefault(x => x.Field<int>("Id") == d.SanPhamId);
            if (r == null) { d.ConBan = false; continue; }
            if (d.SoLuongCu == 0) CapNhatTu(d, r);
            else
            {
                d.CoTheBan = Convert.ToInt32(r["CoTheBan"]);
                d.ConBan = (bool)r["ConBan"];
                d.RiengLe = (bool)r["QuanLyRiengLe"];
            }
        }
    }

    private static void CapNhatTu(DongDonDangSoan d, DataRow r)
    {
        d.Ma = (string)r["Ma"];
        d.Ten = (string)r["Ten"];
        d.ThongSo = (string)r["ThongSo"];
        d.DonGia = Convert.ToDecimal(r["Gia"]);
        d.CoTheBan = Convert.ToInt32(r["CoTheBan"]);
        d.RiengLe = (bool)r["QuanLyRiengLe"];
        d.ConBan = (bool)r["ConBan"];
        d.AnhId = r["AnhId"] == DBNull.Value ? (int?)null : (int)r["AnhId"];
        d.AnhMaBam = r["AnhMaBam"] == DBNull.Value ? null : (string)r["AnhMaBam"];
    }

    /// <summary>Lấy số lượng khách sửa trong bảng; số không hợp lệ thì giữ số cũ và báo.</summary>
    private void DocSoLuong()
    {
        for (int i = 0; i < rpt_dong.Items.Count && i < Dong.Count; i++)
        {
            var o = rpt_dong.Items[i].FindControl("txt_soluong") as TextBox;
            if (o == null) continue;
            int sl;
            if (int.TryParse((o.Text ?? "").Trim(), NumberStyles.None, CultureInfo.InvariantCulture, out sl) && sl >= 1 && sl <= SoLuongToiDa)
                Dong[i].SoLuong = Dong[i].RiengLe ? 1 : sl;
            else
                loiSoLuong = "Số lượng mỗi dòng từ 1 đến " + SoLuongToiDa + ". Muốn bỏ sản phẩm, bấm nút xóa ở cuối dòng.";
        }
    }

    /// <summary>Số lượng tối đa đặt được cho dòng: không vượt tồn bán (đơn đang giữ được tính cả phần đã giữ), món độc bản 1.</summary>
    private int ToiDa(DongDonDangSoan d)
    {
        int theoTon = d.CoTheBan + (DangGiuHang ? d.SoLuongCu : 0);
        int toiDa = Math.Min(SoLuongToiDa, Math.Max(d.SoLuongCu, theoTon));
        return d.RiengLe ? Math.Min(1, toiDa) : toiDa;
    }

    protected string ToiDa(object dataItem)
    {
        return Math.Max(1, ToiDa((DongDonDangSoan)dataItem)).ToString(CultureInfo.InvariantCulture);
    }

    protected string CanhBao(object dataItem)
    {
        var d = (DongDonDangSoan)dataItem;
        if (!d.ConBan) return "<span class=\"cell-sub text-danger\">Sản phẩm đã ngừng bán, bỏ khỏi đơn để lưu được</span>";
        int toiDa = ToiDa(d);
        if (d.SoLuong > toiDa)
            return "<span class=\"cell-sub text-danger\">" + (toiDa <= 0 ? "Đã hết hàng" : "Chỉ đặt được tối đa " + toiDa) + "</span>";
        if (d.RiengLe) return "<span class=\"cell-sub\">Món độc bản, mỗi đơn 1 chiếc</span>";
        return "";
    }

    private void HienKetQuaTim(DataTable t, string tuKhoa)
    {
        rpt_ketqua.DataSource = t;
        rpt_ketqua.DataBind();
        rpt_ketqua.Visible = t.Rows.Count > 0;
        lit_ketqua.Text = t.Rows.Count > 0 ? "" : "Không tìm thấy sản phẩm đang bán khớp “" + tuKhoa + "”.";
    }

    private void VeChiTiet(int id, string ma)
    {
        daChuyen = true;
        ChuyenTrang("~/Admin/ChiTietDonHang.aspx?id=" + id.ToString(CultureInfo.InvariantCulture) + "&ok=" + ma);
    }

    private static void GanLoi(Label nhan, IDictionary<string, string> loi, string truong)
    {
        string tb;
        nhan.Visible = loi.TryGetValue(truong, out tb);
        nhan.Text = tb ?? "";
    }

    private void BaoLoi(string thongBao, bool lienKetDon = false)
    {
        lit_loi.Text = thongBao;
        lit_tailai.Text = lienKetDon && DonId > 0
            ? " <a href=\"" + ResolveUrl("~/Admin/ChiTietDonHang.aspx?id=" + DonId.ToString(CultureInfo.InvariantCulture)) + "\">Mở chi tiết đơn</a>"
            : "";
        pnl_loi.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("TaoDonHang", "Lỗi khi đọc hoặc lưu đơn.", ex);
        BaoLoi("Hệ thống đang bận nên chưa thực hiện được. Vui lòng thử lại sau ít phút.");
    }
}
