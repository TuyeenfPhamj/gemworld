using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Web;
using System.Web.UI.WebControls;

/// <summary>
/// Giỏ hàng của khách (Session). Mỗi lần mở đọc lại giá, tồn bán và trạng thái từ SQL; mọi thao tác ghi
/// (tăng, giảm, xóa, đồng ý giá mới, xóa hết) là POST có token CSRF rồi chuyển hướng lại trang (PRG).
/// </summary>
public partial class TrangGioHang : TrangCoCsrf
{
    private const string KhoaThongBao = "GemWorld.GioHang.ThongBao";

    protected GioHangHienTai Gio;

    protected int SoSanPham
    {
        get { return Gio == null ? 0 : Gio.Dong.Sum(d => d.SoLuong); }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
            NapGio();
    }

    /// <summary>Postback không chuyển hướng (yêu cầu hỏng): vẫn hiển thị giỏ hiện tại.</summary>
    protected override void OnPreRender(EventArgs e)
    {
        if (Gio == null) NapGio();
        base.OnPreRender(e);
    }

    protected void rpt_gio_ItemCommand(object source, RepeaterCommandEventArgs e)
    {
        int id;
        if (!int.TryParse(Convert.ToString(e.CommandArgument), NumberStyles.None, CultureInfo.InvariantCulture, out id))
            throw new HttpException(400, "Yêu cầu không hợp lệ.");

        ThucHien(() =>
        {
            GioHangHienTai gio = GioHangHienTai.Nap(Session);
            DongGioHangHienTai dong = gio.Dong.FirstOrDefault(d => d.SanPhamId == id);
            if (dong == null) return null;

            switch (e.CommandName)
            {
                case "tang":
                    if (dong.SoLuong >= dong.GioiHan)
                        return "Đã đạt số lượng tối đa đặt được cho " + dong.Ten + ".";
                    GioHangPhien.DatSoLuong(Session, id, dong.SoLuong + 1, dong.GioiHan);
                    return null;
                case "giam":
                    GioHangPhien.DatSoLuong(Session, id, dong.SoLuong - 1, dong.GioiHan);
                    return dong.SoLuong - 1 <= 0 ? "Đã xóa " + dong.Ten + " khỏi giỏ." : null;
                case "xoa":
                    GioHangPhien.Xoa(Session, id);
                    return "Đã xóa " + dong.Ten + " khỏi giỏ.";
                default:
                    throw new HttpException(400, "Yêu cầu không hợp lệ.");
            }
        });
    }

    protected void btn_dongygia_Click(object sender, EventArgs e)
    {
        ThucHien(() =>
        {
            foreach (DongGioHangHienTai dong in GioHangHienTai.Nap(Session).Dong.Where(d => d.DoiGia))
                GioHangPhien.XacNhanGia(Session, dong.SanPhamId, dong.Gia);
            return "Đã cập nhật giá mới cho giỏ hàng.";
        });
    }

    protected void btn_xoahet_Click(object sender, EventArgs e)
    {
        GioHangPhien.XoaHet(Session);
        ChuyenTrang("~/GioHang.aspx");
    }

    /// <summary>Hiển thị tình trạng riêng của một dòng (hết hàng, ngừng bán, bị giảm số lượng, gần hết).</summary>
    protected string TinhTrangDong(DongGioHangHienTai dong)
    {
        string noiDung, lop;
        if (!dong.ConBan) { noiDung = "Ngừng bán"; lop = "stock-out"; }
        else if (dong.CoTheBan <= 0) { noiDung = "Đã hết hàng"; lop = "stock-out"; }
        else if (dong.SoLuongCu > 0) { noiDung = "Chỉ còn " + dong.CoTheBan + ", đã giảm từ " + dong.SoLuongCu; lop = "stock-low"; }
        else if (dong.RiengLe) { noiDung = "Món độc bản"; lop = "stock-in"; }
        else if (dong.CoTheBan <= 3) { noiDung = "Chỉ còn " + dong.CoTheBan; lop = "stock-low"; }
        else return "";
        return "<span class=\"cart-status " + lop + "\">" + HttpUtility.HtmlEncode(noiDung) + "</span>";
    }

    private void ThucHien(Func<string> thaoTac)
    {
        try
        {
            string thongBao = thaoTac();
            if (thongBao != null) Session[KhoaThongBao] = thongBao;
            ChuyenTrang("~/GioHang.aspx");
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

    private void NapGio()
    {
        try
        {
            Gio = GioHangHienTai.Nap(Session);
            if (Gio.Dong.Count == 0)
            {
                pnl_gio.Visible = false;
                pnl_trong.Visible = true;
                return;
            }
            rpt_gio.DataSource = Gio.Dong;
            rpt_gio.DataBind();

            string thongBao = Session[KhoaThongBao] as string;
            if (thongBao != null)
            {
                Session.Remove(KhoaThongBao);
                lit_thongbao.Text = thongBao;
                pnl_thongbao.Visible = true;
            }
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

    private void LoiDuLieu(Exception ex)
    {
        Trace.Warn("GioHang", "Không đọc được giỏ hàng.", ex);
        Response.StatusCode = 503;
        Response.TrySkipIisCustomErrors = true;
        Gio = GioHangHienTai.Rong();
        pnl_gio.Visible = false;
        pnl_trong.Visible = false;
        pnl_loi.Visible = true;
    }
}
