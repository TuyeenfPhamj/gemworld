using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Linq;

/// <summary>
/// Tra cứu đơn cho khách ẩn danh bằng khóa trong liên kết (?khoa=…). Chỉ hiện đúng đơn gắn với khóa; khóa sai,
/// khóa đoán hay chỉ biết mã đơn đều nhận cùng một thông báo chung, không xác nhận đơn nào tồn tại.
/// Giới hạn 30 lượt/5 phút mỗi IP; trang không lưu đệm, không gửi Referer, không tải tài nguyên ngoài.
/// </summary>
public partial class TrangTraCuuDonHang : TrangCoCsrf
{
    private const string KhongTimThay = "Không tìm thấy đơn hàng với liên kết này. Hãy kiểm tra bạn đã chép đủ liên kết, hoặc liên hệ cửa hàng.";

    protected DataRow Don;
    protected string TrangThai = "";
    protected IList<BuocDon> CacBuoc = new List<BuocDon>();

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.AppendHeader("Referrer-Policy", "no-referrer");
        Response.AppendHeader("X-Robots-Tag", "noindex, nofollow");
        if (IsPostBack) return;

        string khoa = Request.QueryString["khoa"];
        if (khoa == null) return;

        if (!GioiHanTraCuu.ChoPhep(Request.UserHostAddress))
        {
            Response.StatusCode = 429;
            Response.TrySkipIisCustomErrors = true;
            BaoLoi("Bạn đã tra cứu quá nhiều lần trong ít phút. Vui lòng thử lại sau " + GioiHanTraCuu.SoPhut + " phút.");
            return;
        }
        if (!KhoaTraCuu.HopLe(khoa))
        {
            KhongCoDon();
            return;
        }

        try
        {
            DataSet ds = new DAO_DON_HANG().TraCuu(KhoaTraCuu.Bam(khoa));
            if (ds.Tables[0].Rows.Count == 0)
            {
                KhongCoDon();
                return;
            }
            HienDon(ds);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_tracuu_Click(object sender, EventArgs e)
    {
        string khoa = KhoaTraCuu.TuChuoiDan(txt_lienket.Text);
        if (khoa == null)
        {
            lbl_lienket.Text = "Liên kết chưa đúng. Hãy dán nguyên liên kết theo dõi bạn nhận được sau khi đặt hàng.";
            lbl_lienket.Visible = true;
            txt_lienket.CssClass = "text-input is-invalid";
            return;
        }
        ChuyenTrang("~/TraCuuDonHang.aspx?khoa=" + khoa);
    }

    private void HienDon(DataSet ds)
    {
        Don = ds.Tables[0].Rows[0];
        TrangThai = (string)Don["TrangThai"];
        Title = "Đơn " + Don["Ma"] + " | GemWorld";
        rpt_dong.DataSource = ds.Tables[1];
        rpt_dong.DataBind();
        CacBuoc = LapBuoc(ds.Tables[2], TrangThai);
        ph_nhap.Visible = false;
        ph_don.Visible = true;
    }

    /// <summary>Bốn bước của đơn bình thường, kèm thời điểm của bước đã qua.</summary>
    private static IList<BuocDon> LapBuoc(DataTable lichSu, string hienTai)
    {
        string[] thuTu = { "cho_xac_nhan", "da_xac_nhan", "dang_giao", "hoan_thanh" };
        string[] ten = { "Đã đặt hàng", "Cửa hàng xác nhận", "Đang giao", "Đã nhận hàng" };
        int viTri = Array.IndexOf(thuTu, hienTai);
        var ketQua = new List<BuocDon>();
        for (int i = 0; i < thuTu.Length; i++)
        {
            DataRow moc = lichSu.Rows.Cast<DataRow>().LastOrDefault(r => (string)r["TrangThai"] == thuTu[i]);
            ketQua.Add(new BuocDon
            {
                Ten = ten[i],
                ThoiDiem = moc == null ? "" : HienThiDonHang.Gio(moc["ThoiDiem"]),
                Lop = i < viTri ? "is-done" : i == viTri ? "is-current" : ""
            });
        }
        return ketQua;
    }

    private void KhongCoDon()
    {
        Response.StatusCode = 404;
        Response.TrySkipIisCustomErrors = true;
        BaoLoi(KhongTimThay);
    }

    private void BaoLoi(string noiDung)
    {
        lit_loi.Text = noiDung;
        pnl_loi.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("TraCuu", "Không tra cứu được đơn.", ex);
        Response.StatusCode = 503;
        Response.TrySkipIisCustomErrors = true;
        BaoLoi("Hệ thống đang bận, chưa tra cứu được. Bạn vui lòng tải lại trang sau ít phút" + ThongTinCuaHang.HoacGoi + ".");
    }

    protected class BuocDon
    {
        public string Ten { get; set; }
        public string ThoiDiem { get; set; }
        public string Lop { get; set; }
    }
}
