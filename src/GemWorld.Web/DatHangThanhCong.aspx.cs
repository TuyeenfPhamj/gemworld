using System;
using System.Web;
using System.Web.UI;

/// <summary>
/// Trang sau khi đặt thành công (đích của PRG): mã đơn, hạn giữ, liên kết tra cứu kèm nút sao chép.
/// Dữ liệu lấy từ Session của chính khách vừa đặt; không có Session thì chuyển sang trang tra cứu.
/// </summary>
public partial class TrangDatHangThanhCong : Page
{
    protected DonVuaDat Don;
    protected string LienKet = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        // Liên kết là bí mật cấp quyền xem: không lưu đệm, không gửi kèm Referer sang trang khác.
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        Response.Cache.SetNoStore();
        Response.AppendHeader("Referrer-Policy", "no-referrer");

        Don = PhienDatHang.DonVuaDat(Session);
        if (Don == null)
        {
            Response.Redirect(ResolveUrl("~/TraCuuDonHang.aspx"), false);
            Context.ApplicationInstance.CompleteRequest();
            Don = new DonVuaDat { Ma = "", HetHanGiuUtc = DateTime.UtcNow };
            return;
        }
        LienKet = KhoaTraCuu.LienKet(Request, Don.Khoa);
        Title = "Đã đặt đơn " + Don.Ma + " | GemWorld";
    }
}
