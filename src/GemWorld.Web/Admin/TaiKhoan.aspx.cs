using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web;

/// <summary>
/// Danh sách tài khoản quản trị (quyền taikhoan.quanly): tìm, lọc vai trò/trạng thái, phân trang 20 dòng.
/// Bộ lọc nằm trên URL (GET) để tải lại hay gửi liên kết vẫn giữ kết quả. Không hiển thị mã băm mật khẩu.
/// </summary>
public partial class QuanTri_TaiKhoan : TrangQuanTri
{
    private const int KichThuocTrang = 20;
    private static readonly HashSet<string> VaiTroHopLe = new HashSet<string> { "admin", "staff" };
    private static readonly HashSet<string> TrangThaiHopLe = new HashSet<string> { "hoat_dong", "khoa", "luu_tru" };

    protected int Trang = 1;
    protected int SoTrang = 1;
    protected bool DangLoc;
    private string tuKhoa, vaiTro, trangThai;

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;

        tuKhoa = (Request.QueryString["q"] ?? "").Trim();
        if (tuKhoa.Length > 100) tuKhoa = tuKhoa.Substring(0, 100);
        vaiTro = VaiTroHopLe.Contains(Request.QueryString["vaitro"] ?? "") ? Request.QueryString["vaitro"] : "";
        trangThai = TrangThaiHopLe.Contains(Request.QueryString["trangthai"] ?? "") ? Request.QueryString["trangthai"] : "";
        int.TryParse(Request.QueryString["trang"], NumberStyles.None, CultureInfo.InvariantCulture, out Trang);
        DangLoc = tuKhoa != "" || vaiTro != "" || trangThai != "";

        txt_tukhoa.Text = tuKhoa;
        ddl_vaitro.SelectedValue = vaiTro;
        ddl_trangthai.SelectedValue = trangThai;
        HienThongBao();

        try
        {
            DataSet ds = new DAO_QUAN_TRI_TAI_KHOAN().DanhSach(tuKhoa, vaiTro, trangThai, Math.Max(Trang, 1), KichThuocTrang);
            DataRow meta = ds.Tables[0].Rows[0];
            Trang = (int)meta["Trang"];
            SoTrang = (int)meta["SoTrang"];
            lit_tong.Text = ((int)meta["Tong"]).ToString(CultureInfo.InvariantCulture) + " tài khoản";
            gv_taikhoan.DataSource = ds.Tables[1];
            gv_taikhoan.DataBind();
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_loc_Click(object sender, EventArgs e)
    {
        string q = (txt_tukhoa.Text ?? "").Trim();
        string url = "~/Admin/TaiKhoan.aspx?" + Chuoi("q", q.Length > 100 ? q.Substring(0, 100) : q)
            + Chuoi("vaitro", VaiTroHopLe.Contains(ddl_vaitro.SelectedValue) ? ddl_vaitro.SelectedValue : "")
            + Chuoi("trangthai", TrangThaiHopLe.Contains(ddl_trangthai.SelectedValue) ? ddl_trangthai.SelectedValue : "");
        ChuyenTrang(url.TrimEnd('?', '&'));
    }

    protected string UrlTrang(int trang)
    {
        return ResolveUrl("~/Admin/TaiKhoan.aspx") + "?" + Chuoi("q", tuKhoa) + Chuoi("vaitro", vaiTro) + Chuoi("trangthai", trangThai)
            + "trang=" + trang.ToString(CultureInfo.InvariantCulture);
    }

    protected static string NhanTrangThai(bool hoatDong, bool daLuuTru)
    {
        if (daLuuTru) return "<span class=\"badge badge-muted\">Đã lưu trữ</span>";
        return hoatDong ? "<span class=\"badge badge-success\">Hoạt động</span>" : "<span class=\"badge badge-warning\">Đang khóa</span>";
    }

    private void HienThongBao()
    {
        if (Request.QueryString["daxoa"] == "1")
        {
            lit_thanhcong.Text = "Đã xóa tài khoản thử.";
            pnl_thanhcong.Visible = true;
        }
    }

    private static string Chuoi(string ten, string giaTri)
    {
        return string.IsNullOrEmpty(giaTri) ? "" : ten + "=" + HttpUtility.UrlEncode(giaTri) + "&";
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("TaiKhoan", "Không đọc được danh sách tài khoản.", ex);
        lit_loi.Text = "Chưa tải được danh sách do hệ thống đang bận. Vui lòng tải lại trang.";
        pnl_loi.Visible = true;
    }
}
