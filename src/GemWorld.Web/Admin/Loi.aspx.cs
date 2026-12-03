using System;
using System.Web.UI;

/// <summary>
/// Trang báo lỗi trong khu quản trị (403 thiếu quyền, 400/404). Kế thừa Page, không phải TrangCoCsrf,
/// để hiển thị được cả khi lỗi phát sinh từ một POST bị từ chối.
/// </summary>
public partial class QuanTri_Loi : Page
{
    protected int MaLoi;
    protected string TieuDe = "";
    protected string ThongBao = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        MaLoi = Response.StatusCode >= 400 ? Response.StatusCode : 404;
        Response.StatusCode = MaLoi;
        Response.TrySkipIisCustomErrors = true;
        Response.Cache.SetNoStore();
        string thongBao = Context.Items["GemWorld.ThongBaoLoi"] as string;

        switch (MaLoi)
        {
            case 403:
                TieuDe = "Bạn không có quyền thực hiện";
                ThongBao = string.IsNullOrEmpty(thongBao) ? "Tài khoản của bạn không có quyền mở trang này." : thongBao;
                break;
            case 400:
                TieuDe = "Yêu cầu chưa hợp lệ";
                ThongBao = string.IsNullOrEmpty(thongBao) ? "Dữ liệu gửi lên chưa đúng. Vui lòng thử lại." : thongBao;
                break;
            default:
                TieuDe = "Không tìm thấy trang";
                ThongBao = "Trang này không tồn tại hoặc đã được chuyển đi.";
                break;
        }
        Title = TieuDe + " | Quản trị GemWorld";
    }
}
