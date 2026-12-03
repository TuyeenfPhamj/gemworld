using System;
using System.Configuration;
using System.Data.SqlClient;

/// <summary>
/// Đổi mật khẩu bản thân: kiểm tra mật khẩu hiện tại, băm BCrypt mật khẩu mới, tăng phiên bản xác thực
/// (phiên khác mất hiệu lực) rồi cấp lại vé cho phiên đang dùng.
/// </summary>
public partial class QuanTri_DoiMatKhau : TrangQuanTri
{
    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
            pnl_thanhcong.Visible = Request.QueryString["dadoi"] == "1";
    }

    protected void btn_doi_Click(object sender, EventArgs e)
    {
        string cu = txt_matkhaucu.Text ?? "";
        string moi = txt_matkhaumoi.Text ?? "";
        string nhapLai = txt_nhaplai.Text ?? "";

        try
        {
            DAO_TAI_KHOAN dao = new DAO_TAI_KHOAN();
            if (!XacThucTaiKhoan.KiemTraMatKhau(cu, dao.MatKhauBam(NguoiDung.Id, NguoiDung.PhienBan)))
            {
                BaoLoi("Mật khẩu hiện tại không đúng.");
                return;
            }

            string loi = XacThucTaiKhoan.LoiMatKhauMoi(moi, nhapLai, NguoiDung.TenDangNhap);
            if (loi == null && moi == cu) loi = "Mật khẩu mới phải khác mật khẩu hiện tại.";
            if (loi != null)
            {
                BaoLoi(loi);
                return;
            }

            int phienBanMoi = dao.DoiMatKhau(NguoiDung.Id, NguoiDung.PhienBan, XacThucTaiKhoan.Bam(moi), Request.UserHostAddress);
            if (phienBanMoi == 0)
            {
                BaoLoi("Phiên đăng nhập đã thay đổi. Vui lòng đăng nhập lại rồi thử lại.");
                return;
            }
            XacThucTaiKhoan.PhatVe(Context, NguoiDung.Id, phienBanMoi);
            ChuyenTrang("~/Admin/DoiMatKhau.aspx?dadoi=1");
        }
        catch (SqlException ex)
        {
            Trace.Warn("TaiKhoan", "Không đổi được mật khẩu.", ex);
            BaoLoi("Chưa đổi được mật khẩu do hệ thống đang bận. Vui lòng thử lại.");
        }
        catch (ConfigurationErrorsException ex)
        {
            Trace.Warn("TaiKhoan", "Không đổi được mật khẩu.", ex);
            BaoLoi("Chưa đổi được mật khẩu do hệ thống đang bận. Vui lòng thử lại.");
        }
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }
}
