using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Globalization;
using System.Text.RegularExpressions;
using System.Web.UI.WebControls;

/// <summary>Hồ sơ bản thân: chỉ sửa họ tên, email, điện thoại của chính tài khoản đang đăng nhập.</summary>
public partial class QuanTri_HoSo : TrangQuanTri
{
    private static readonly Regex EmailHopLe = new Regex(@"^[^@\s]{1,64}@[^@\s]+\.[^@\s]{2,}$", RegexOptions.Compiled);
    private static readonly Regex DienThoaiHopLe = new Regex(@"^\+?[0-9]{9,14}$", RegexOptions.Compiled);

    protected string LanDangNhap
    {
        get
        {
            if (!NguoiDung.LanDangNhapCuoi.HasValue) return "Chưa có";
            DateTime gioVn = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(NguoiDung.LanDangNhapCuoi.Value, DateTimeKind.Utc),
                TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time"));
            return gioVn.ToString("HH:mm, dd/MM/yyyy", CultureInfo.InvariantCulture);
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;
        txt_hoten.Text = NguoiDung.HoTen;
        txt_email.Text = NguoiDung.Email;
        txt_dienthoai.Text = NguoiDung.DienThoai;
        pnl_thanhcong.Visible = Request.QueryString["daluu"] == "1";
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        string hoTen = (txt_hoten.Text ?? "").Trim();
        string email = (txt_email.Text ?? "").Trim();
        string dienThoai = (txt_dienthoai.Text ?? "").Trim().Replace(" ", "").Replace(".", "");

        bool hopLe = true;
        hopLe &= KiemTra(lbl_hoten, txt_hoten, hoTen.Length >= 2 && hoTen.Length <= 100, "Nhập họ tên từ 2 đến 100 ký tự.");
        hopLe &= KiemTra(lbl_email, txt_email, email == "" || (email.Length <= 254 && EmailHopLe.IsMatch(email)), "Email chưa đúng định dạng.");
        hopLe &= KiemTra(lbl_dienthoai, txt_dienthoai, dienThoai == "" || DienThoaiHopLe.IsMatch(dienThoai), "Số điện thoại gồm 9 đến 14 chữ số.");
        if (!hopLe) return;

        try
        {
            bool daLuu = new DAO_TAI_KHOAN().CapNhatHoSo(NguoiDung.Id, NguoiDung.PhienBan, hoTen,
                email == "" ? null : email, dienThoai == "" ? null : dienThoai, Request.UserHostAddress);
            if (!daLuu)
            {
                BaoLoi("Phiên đăng nhập đã thay đổi. Vui lòng tải lại trang rồi thử lại.");
                return;
            }
            ChuyenTrang("~/Admin/HoSo.aspx?daluu=1");
        }
        catch (SqlException ex)
        {
            Trace.Warn("TaiKhoan", "Không lưu được hồ sơ.", ex);
            BaoLoi("Chưa lưu được hồ sơ do hệ thống đang bận. Vui lòng thử lại.");
        }
        catch (ConfigurationErrorsException ex)
        {
            Trace.Warn("TaiKhoan", "Không lưu được hồ sơ.", ex);
            BaoLoi("Chưa lưu được hồ sơ do hệ thống đang bận. Vui lòng thử lại.");
        }
    }

    private static bool KiemTra(Label nhan, TextBox o, bool dung, string thongBao)
    {
        nhan.Visible = !dung;
        nhan.Text = dung ? "" : thongBao;
        o.CssClass = dung ? "form-control" : "form-control is-invalid";
        if (!dung) o.Attributes["aria-describedby"] = nhan.ClientID; else o.Attributes.Remove("aria-describedby");
        return dung;
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }
}
