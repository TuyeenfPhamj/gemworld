using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Web;

/// <summary>
/// Đăng nhập khu quản trị (~/Admin/DangNhap.aspx). Trang khách không có liên kết tới đây.
/// Báo lỗi chung cho sai tên hoặc mật khẩu; giới hạn 10 lượt/tài khoản và 40 lượt/IP trong 5 phút.
/// </summary>
public partial class QuanTri_DangNhap : TrangCoCsrf, ITrangCongKhaiQuanTri
{
    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;

        if (XacThucTaiKhoan.HienTai(Context) != null)
        {
            ChuyenTrang(DiaChiTiepTheo());
            return;
        }
        pnl_dadangxuat.Visible = Request.QueryString["dangxuat"] == "1";
    }

    protected void btn_dangnhap_Click(object sender, EventArgs e)
    {
        pnl_dadangxuat.Visible = false;
        string ten = txt_tendangnhap.Text;
        string matKhau = txt_matkhau.Text;
        if (string.IsNullOrWhiteSpace(ten) || string.IsNullOrEmpty(matKhau))
        {
            BaoLoi("Nhập tên đăng nhập và mật khẩu.");
            return;
        }

        try
        {
            switch (XacThucTaiKhoan.ThuDangNhap(Context, ten, matKhau))
            {
                case KetQuaDangNhap.ThanhCong:
                    ChuyenTrang(DiaChiTiepTheo());
                    break;
                case KetQuaDangNhap.TaiKhoanBiKhoa:
                    BaoLoi("Tài khoản này đang bị khóa. Liên hệ quản trị viên để được mở lại.");
                    break;
                case KetQuaDangNhap.QuaGioiHan:
                    BaoLoi("Bạn đã thử quá nhiều lần. Vui lòng đợi " + GioiHanDangNhap.SoPhut + " phút rồi thử lại.");
                    break;
                default:
                    BaoLoi("Tên đăng nhập hoặc mật khẩu không đúng.");
                    break;
            }
        }
        catch (SqlException ex)
        {
            LoiHeThong(ex);
        }
        catch (ConfigurationErrorsException ex)
        {
            LoiHeThong(ex);
        }
    }

    /// <summary>Chỉ quay lại địa chỉ nội bộ trong ~/Admin; mọi giá trị khác về Bảng điều khiển.</summary>
    private string DiaChiTiepTheo()
    {
        string macDinh = "~/Admin/Default.aspx";
        string tiep = Request.QueryString["ReturnUrl"];
        string goc = VirtualPathUtility.ToAbsolute("~/Admin/");
        if (string.IsNullOrEmpty(tiep) || !tiep.StartsWith(goc, StringComparison.Ordinal)
            || tiep.Contains("//") || tiep.Contains("\\") || tiep.IndexOf("DangNhap.aspx", StringComparison.OrdinalIgnoreCase) >= 0
            || tiep.IndexOf("DangXuat.aspx", StringComparison.OrdinalIgnoreCase) >= 0)
            return macDinh;
        return tiep;
    }

    private void BaoLoi(string thongBao)
    {
        lit_thongbao.Text = thongBao;
        pnl_thongbao.Visible = true;
        txt_matkhau.Text = "";
        txt_matkhau.Focus();
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("TaiKhoan", "Không đăng nhập được.", ex);
        Response.StatusCode = 503;
        Response.TrySkipIisCustomErrors = true;
        BaoLoi("Hệ thống đang bận, chưa đăng nhập được. Vui lòng thử lại sau ít phút.");
    }
}
