using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Linq;
using System.Web.UI.WebControls;

/// <summary>
/// Đặt hàng COD cho khách ẩn danh.
/// <para>
/// Lần mở trang: đọc giỏ từ SQL, chụp danh sách dòng và đơn giá khách đang thấy vào ViewState (có MAC), cấp mã chống
/// gửi lặp. Khi bấm Đặt hàng, server gửi đúng bản chụp đó; procedure đọc lại giá/tồn dưới khóa và tạo đơn nguyên khối.
/// Bấm hai lần hay gửi lại cùng biểu mẫu nhận về cùng một đơn.
/// </para>
/// </summary>
public partial class TrangDatHang : TrangCoCsrf
{
    protected decimal TamTinh;
    protected decimal PhiGiao;
    protected bool CanVeGio;

    private List<DongXacNhan> BanChup
    {
        get { return ViewState["Dong"] as List<DongXacNhan>; }
        set { ViewState["Dong"] = value; }
    }

    private Guid MaGuiLap
    {
        get { return ViewState["MaGuiLap"] is Guid ? (Guid)ViewState["MaGuiLap"] : Guid.Empty; }
        set { ViewState["MaGuiLap"] = value; }
    }

    private decimal PhiGiaoDaXem
    {
        get { return ViewState["PhiGiao"] is decimal ? (decimal)ViewState["PhiGiao"] : -1m; }
        set { ViewState["PhiGiao"] = value; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.AppendHeader("Referrer-Policy", "no-referrer");
        if (IsPostBack) return;

        try
        {
            GioHangHienTai gio = GioHangHienTai.Nap(Session);
            if (gio.Dong.Count == 0 || !gio.SanSangDat)
            {
                // Giỏ trống, có món đổi giá chưa đồng ý hoặc hết hàng: giỏ hàng giải thích và cho sửa.
                ChuyenTrang("~/GioHang.aspx");
                return;
            }
            if (!ThongTinCuaHang.DaCoPhiGiao)
            {
                BaoLoi("Chưa nhận đơn được lúc này", "Hệ thống đang bận. Bạn vui lòng thử lại sau ít phút" + ThongTinCuaHang.HoacGoi + ".");
                return;
            }
            BanChup = ChupGio(gio);
            PhiGiaoDaXem = ThongTinCuaHang.PhiGiaoHang;
            MaGuiLap = PhienDatHang.TaoLuot(Session);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected override void OnPreRender(EventArgs e)
    {
        List<DongXacNhan> dong = BanChup ?? new List<DongXacNhan>();
        rpt_dong.DataSource = dong;
        rpt_dong.DataBind();
        TamTinh = dong.Sum(d => d.ThanhTien);
        PhiGiao = Math.Max(PhiGiaoDaXem, 0m);
        btn_dathang.Visible = dong.Count > 0 && !CanVeGio;
        base.OnPreRender(e);
    }

    protected void btn_dathang_Click(object sender, EventArgs e)
    {
        List<DongXacNhan> dong = BanChup;
        if (dong == null || dong.Count == 0 || MaGuiLap == Guid.Empty)
        {
            ChuyenTrang("~/GioHang.aspx");
            return;
        }

        IDictionary<string, string> loi;
        ThongTinNhanHang nhan = ThongTinNhanHang.TuForm(txt_ten.Text, txt_dienthoai.Text, txt_diachi.Text, txt_ghichu.Text, out loi);
        // Validator của ASP.NET đã báo lỗi ô nào thì không báo thêm lần hai cho ô đó.
        if (!rfv_ten.IsValid) loi.Remove("ten");
        if (!rfv_dienthoai.IsValid || !rev_dienthoai.IsValid) loi.Remove("dienthoai");
        if (!rfv_diachi.IsValid) loi.Remove("diachi");
        HienLoi(lbl_ten, txt_ten, loi, "ten");
        HienLoi(lbl_dienthoai, txt_dienthoai, loi, "dienthoai");
        HienLoi(lbl_diachi, txt_diachi, loi, "diachi");
        HienLoi(lbl_ghichu, txt_ghichu, loi, "ghichu");
        if (!IsValid || loi.Count > 0) return;

        string khoa = PhienDatHang.KhoaCuaLuot(Session, MaGuiLap);
        if (khoa == null)
        {
            ThongBao("Phiên đặt hàng đã hết hạn. Vui lòng tải lại trang rồi đặt lại.", null, true);
            return;
        }

        List<DongDatHang> gui = dong.Select(d => new DongDatHang { SanPhamId = d.SanPhamId, SoLuong = d.SoLuong, DonGia = d.DonGia }).ToList();
        try
        {
            var dao = new DAO_DON_HANG();
            KetQuaDatDon kq = dao.Dat(MaGuiLap, KhoaTraCuu.BamNoiDung(gui, nhan, PhiGiaoDaXem), KhoaTraCuu.Bam(khoa),
                nhan, gui, PhiGiaoDaXem, Request.UserHostAddress);

            if (kq.DaTaoDon)
            {
                DaDatXong(dao, dong, khoa, nhan);
                return;
            }

            switch (kq.KetQua)
            {
                case KetQuaDonHang.GiaDoi:
                    XuLyGiaDoi(kq.DongCoVanDe);
                    break;
                case KetQuaDonHang.KhongDuTon:
                    XuLyThieuTon(kq.DongCoVanDe);
                    break;
                case KetQuaDonHang.GioTrong:
                    ChuyenTrang("~/GioHang.aspx");
                    break;
                default:
                    // Cùng mã chống lặp nhưng nội dung khác (vd. đã đặt ở tab khác rồi sửa thông tin): cấp lượt mới.
                    MaGuiLap = PhienDatHang.TaoLuot(Session);
                    ThongBao("Chưa đặt được đơn với thông tin này. Vui lòng kiểm tra lại rồi bấm Đặt hàng.", null, false);
                    break;
            }
        }
        catch (SqlException ex) { LoiGuiDon(ex); }
        catch (ConfigurationErrorsException ex) { LoiGuiDon(ex); }
    }

    private void DaDatXong(DAO_DON_HANG dao, List<DongXacNhan> dong, string khoa, ThongTinNhanHang nhan)
    {
        foreach (DongXacNhan d in dong)
            GioHangPhien.Xoa(Session, d.SanPhamId);

        DataTable don = dao.TraCuu(KhoaTraCuu.Bam(khoa)).Tables[0];
        if (don.Rows.Count == 0)
        {
            // Đơn đã có nhưng khóa trong Session không khớp (Session cũ đã mất): không đưa liên kết sai.
            ThongBao("Đơn của bạn đã được ghi nhận trước đó. Vui lòng gọi cửa hàng" + ThongTinCuaHang.HoacGoi.Replace(" hoặc gọi", "")
                + " để nhận lại liên kết theo dõi đơn.", null, true);
            return;
        }
        DataRow r = don.Rows[0];
        PhienDatHang.GhiDonVuaDat(Session, new DonVuaDat
        {
            Ma = (string)r["Ma"],
            Khoa = khoa,
            TongTien = (decimal)r["TongTien"],
            DienThoai = nhan.DienThoai,
            HetHanGiuUtc = r["HetHanGiuLuc"] == DBNull.Value ? DateTime.UtcNow.AddHours(24) : (DateTime)r["HetHanGiuLuc"]
        });
        ChuyenTrang("~/DatHangThanhCong.aspx");
    }

    private void XuLyGiaDoi(DataTable doiGia)
    {
        var vanDe = new List<string>();
        List<DongXacNhan> dong = BanChup;
        if (doiGia != null)
        {
            foreach (DataRow r in doiGia.Rows)
            {
                int id = (int)r["SanPhamId"];
                decimal giaMoi = (decimal)r["Gia"];
                DongXacNhan d = dong.FirstOrDefault(x => x.SanPhamId == id);
                if (d == null) continue;
                vanDe.Add(d.Ten + ": " + HienThiSanPham.Gia(d.DonGia) + " → " + HienThiSanPham.Gia(giaMoi));
                d.DonGia = giaMoi;
                // Khách đang xem giá mới tại đây: giỏ cũng ghi nhận để không báo lại lần nữa.
                GioHangPhien.XacNhanGia(Session, id, giaMoi);
            }
        }

        ThongTinCuaHang.LamMoi();
        decimal phiMoi = ThongTinCuaHang.PhiGiaoHang;
        if (ThongTinCuaHang.DaCoPhiGiao && phiMoi != PhiGiaoDaXem)
        {
            vanDe.Add("Phí giao hàng: " + HienThiSanPham.Gia(PhiGiaoDaXem) + " → " + HienThiSanPham.Gia(phiMoi));
            PhiGiaoDaXem = phiMoi;
        }
        BanChup = dong;
        ThongBao("Giá vừa được cửa hàng cập nhật. Tổng tiền bên cạnh đã theo giá mới; bấm Đặt hàng lần nữa nếu bạn đồng ý.", vanDe, false);
    }

    private void XuLyThieuTon(DataTable thieu)
    {
        var vanDe = new List<string>();
        if (thieu != null)
        {
            foreach (DataRow r in thieu.Rows)
            {
                string ten = r["Ten"] == DBNull.Value ? "Một sản phẩm" : (string)r["Ten"];
                int conLai = Convert.ToInt32(r["CoTheBan"]);
                bool conBan = r["ConBan"] != DBNull.Value && (bool)r["ConBan"];
                vanDe.Add(!conBan ? ten + ": đã ngừng bán" : conLai <= 0 ? ten + ": vừa hết hàng" : ten + ": chỉ còn " + conLai);
            }
        }

        // Nạp lại giỏ (tự giảm số lượng về mức còn bán); còn đặt được thì cập nhật bản chụp để khách đặt lại ngay.
        GioHangHienTai gio = GioHangHienTai.Nap(Session);
        if (gio.SanSangDat)
        {
            BanChup = ChupGio(gio);
            ThongBao("Một số sản phẩm không còn đủ số lượng bạn chọn. Đơn đã được cập nhật theo hàng còn lại; vui lòng kiểm tra rồi bấm Đặt hàng.", vanDe, false);
        }
        else
            ThongBao("Một số sản phẩm không còn đủ hàng nên chưa đặt được đơn.", vanDe, true);
    }

    private static List<DongXacNhan> ChupGio(GioHangHienTai gio)
    {
        return gio.Dong.Where(d => d.DatDuoc).Select(d => new DongXacNhan
        {
            SanPhamId = d.SanPhamId,
            SoLuong = d.SoLuong,
            DonGia = d.Gia,
            Ten = d.Ten,
            Ma = d.Ma,
            AnhId = d.AnhId == null || d.AnhId == DBNull.Value ? (int?)null : Convert.ToInt32(d.AnhId),
            AnhMaBam = d.AnhMaBam == null || d.AnhMaBam == DBNull.Value ? null : Convert.ToString(d.AnhMaBam)
        }).ToList();
    }

    private static void HienLoi(Label nhan, TextBox o, IDictionary<string, string> loi, string truong)
    {
        string thongBao;
        bool co = loi.TryGetValue(truong, out thongBao);
        nhan.Visible = co;
        nhan.Text = co ? thongBao : "";
        o.CssClass = co ? "text-input is-invalid" : "text-input";
        if (co) o.Attributes["aria-describedby"] = nhan.ClientID; else o.Attributes.Remove("aria-describedby");
    }

    private void ThongBao(string noiDung, IList<string> vanDe, bool veGio)
    {
        lit_thongbao.Text = noiDung;
        pnl_thongbao.CssClass = veGio ? "notice notice-error" : "notice notice-wait";
        pnl_thongbao.Visible = true;
        rpt_vande.DataSource = vanDe ?? new List<string>();
        rpt_vande.DataBind();
        rpt_vande.Visible = vanDe != null && vanDe.Count > 0;
        CanVeGio = veGio;
    }

    private void BaoLoi(string tieuDe, string noiDung)
    {
        Response.StatusCode = 503;
        Response.TrySkipIisCustomErrors = true;
        lit_tieudeloi.Text = tieuDe;
        lit_loi.Text = noiDung;
        pnl_loi.Visible = true;
        pnl_dathang.Visible = false;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("DatHang", "Không mở được trang đặt hàng.", ex);
        BaoLoi("Chưa mở được trang đặt hàng", "Hệ thống đang bận. Bạn vui lòng thử lại sau ít phút" + ThongTinCuaHang.HoacGoi + ".");
    }

    private void LoiGuiDon(Exception ex)
    {
        Trace.Warn("DatHang", "Không gửi được đơn.", ex);
        Response.StatusCode = 503;
        Response.TrySkipIisCustomErrors = true;
        ThongBao("Chưa gửi được đơn do hệ thống đang bận. Thông tin bạn nhập vẫn còn; vui lòng bấm Đặt hàng lại sau ít phút. "
            + "Nếu đơn đã được ghi nhận, lần bấm lại sẽ không tạo thêm đơn mới.", null, false);
    }
}
