using System;
using System.Web.UI;

/// <summary>Trang báo lỗi phía khách (biểu mẫu hết hạn, yêu cầu sai, không tìm thấy).</summary>
public partial class TrangLoi : Page
{
    protected string TieuDe = "";
    protected string ThongBao = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        int ma = Response.StatusCode >= 400 ? Response.StatusCode : 404;
        Response.StatusCode = ma;
        Response.TrySkipIisCustomErrors = true;
        string thongBao = Context.Items["GemWorld.ThongBaoLoi"] as string;

        if (ma == 403)
        {
            TieuDe = "Biểu mẫu đã hết hạn";
            ThongBao = "Trang đã mở quá lâu hoặc được gửi lại. Vui lòng tải lại trang rồi thao tác lần nữa.";
        }
        else if (ma == 400)
        {
            TieuDe = "Yêu cầu chưa hợp lệ";
            ThongBao = string.IsNullOrEmpty(thongBao) ? "Dữ liệu gửi lên chưa đúng. Vui lòng thử lại." : thongBao;
        }
        else
        {
            TieuDe = "Không tìm thấy trang";
            ThongBao = "Trang này không tồn tại hoặc đã được chuyển đi.";
        }
        Title = TieuDe + " | GemWorld";
    }
}
