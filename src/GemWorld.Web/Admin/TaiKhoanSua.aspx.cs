using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text.RegularExpressions;
using System.Web.UI.WebControls;

/// <summary>
/// Thêm/sửa tài khoản quản trị (quyền taikhoan.quanly): thông tin, vai trò, đặt lại mật khẩu, khóa/mở,
/// lưu trữ/khôi phục, xóa tài khoản thử. Mọi thao tác ghi gọi YeuCauQuyen rồi procedure kiểm tra lại quyền,
/// admin cuối và RowVersion; xong thì chuyển hướng (PRG) kèm mã thông báo.
/// </summary>
public partial class QuanTri_TaiKhoanSua : TrangQuanTri
{
    private const string Quyen = "taikhoan.quanly";
    private static readonly Regex EmailHopLe = new Regex(@"^[^@\s]{1,64}@[^@\s]+\.[^@\s]{2,}$", RegexOptions.Compiled);
    private static readonly Regex DienThoaiHopLe = new Regex(@"^\+?[0-9]{9,14}$", RegexOptions.Compiled);

    protected bool LaTaoMoi = true;
    protected bool LaBanThan;
    protected string TenHienThi = "";

    private int TaiKhoanId
    {
        get { return ViewState["Id"] is int ? (int)ViewState["Id"] : 0; }
        set { ViewState["Id"] = value; }
    }

    private byte[] PhienBanDong
    {
        get { return ViewState["RowVersion"] as byte[]; }
        set { ViewState["RowVersion"] = value; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack)
        {
            LaTaoMoi = TaiKhoanId == 0;
            LaBanThan = TaiKhoanId == NguoiDung.Id;
            TenHienThi = ViewState["Ten"] as string ?? "";
            CaiGiaoDien();
            return;
        }

        int id;
        if (int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0)
        {
            try
            {
                if (!NapTaiKhoan(id))
                {
                    BaoLoi(KetQuaTaiKhoan.ThongBao("khong_tim_thay"));
                    ph_form.Visible = false;
                    return;
                }
            }
            catch (SqlException ex) { LoiHeThong(ex); return; }
            catch (ConfigurationErrorsException ex) { LoiHeThong(ex); return; }
            HienThongBaoXong(Request.QueryString["ok"]);
        }
        CaiGiaoDien();
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(Quyen);
        string tenDangNhap = XacThucTaiKhoan.ChuanHoaTenDangNhap(txt_tendangnhap.Text);
        string hoTen = Regex.Replace((txt_hoten.Text ?? "").Trim(), @"\s+", " ");
        string email = (txt_email.Text ?? "").Trim();
        string dienThoai = (txt_dienthoai.Text ?? "").Trim().Replace(" ", "").Replace(".", "");
        string vaiTro = ddl_vaitro.SelectedValue == "admin" ? "admin" : "staff";

        bool hopLe = IsValid;
        if (LaTaoMoi) hopLe &= KiemTra(lbl_tendangnhap, txt_tendangnhap, tenDangNhap != null || !rfv_tendangnhap.IsValid || !rev_tendangnhap.IsValid,
            "3–50 ký tự: chữ không dấu, số, dấu chấm, gạch dưới, gạch ngang.") && tenDangNhap != null;
        hopLe &= KiemTra(lbl_hoten, txt_hoten, (hoTen.Length >= 2 && hoTen.Length <= 100) || !rfv_hoten.IsValid, "Nhập họ tên từ 2 đến 100 ký tự.");
        hopLe &= KiemTra(lbl_email, txt_email, email == "" || (email.Length <= 254 && EmailHopLe.IsMatch(email)), "Email chưa đúng định dạng.");
        hopLe &= KiemTra(lbl_dienthoai, txt_dienthoai, dienThoai == "" || DienThoaiHopLe.IsMatch(dienThoai), "Số điện thoại gồm 9 đến 14 chữ số.");

        string loiMatKhau = null;
        if (LaTaoMoi)
        {
            loiMatKhau = XacThucTaiKhoan.LoiMatKhauMoi(txt_matkhau.Text, txt_nhaplai.Text, tenDangNhap);
            lbl_matkhau.Text = loiMatKhau ?? "";
            lbl_matkhau.Visible = loiMatKhau != null;
        }
        if (!hopLe || loiMatKhau != null) return;

        try
        {
            var dao = new DAO_QUAN_TRI_TAI_KHOAN();
            string ketQua;
            if (LaTaoMoi)
            {
                int? idMoi;
                ketQua = dao.Tao(tenDangNhap, hoTen, NullNeuRong(email), NullNeuRong(dienThoai), XacThucTaiKhoan.Bam(txt_matkhau.Text),
                    vaiTro, NguoiDung.Id, Request.UserHostAddress, out idMoi);
                if (ketQua == KetQuaTaiKhoan.ThanhCong && idMoi.HasValue)
                {
                    ChuyenTrang("~/Admin/TaiKhoanSua.aspx?id=" + idMoi.Value.ToString(CultureInfo.InvariantCulture) + "&ok=tao");
                    return;
                }
            }
            else
            {
                // Không tự đổi vai trò của mình: giữ vai trò hiện tại dù dữ liệu gửi lên có khác.
                if (LaBanThan) vaiTro = NguoiDung.VaiTro;
                ketQua = dao.CapNhat(TaiKhoanId, PhienBanDong, hoTen, NullNeuRong(email), NullNeuRong(dienThoai), vaiTro, NguoiDung.Id, Request.UserHostAddress);
                if (ketQua == KetQuaTaiKhoan.ThanhCong)
                {
                    VeLai("luu");
                    return;
                }
            }
            BaoLoi(KetQuaTaiKhoan.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_datmatkhau_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(Quyen);
        if (LaTaoMoi) return;
        string loi = XacThucTaiKhoan.LoiMatKhauMoi(txt_matkhaudat.Text, txt_nhaplaidat.Text, ViewState["TenDangNhap"] as string);
        lbl_matkhaudat.Text = loi ?? "";
        lbl_matkhaudat.Visible = loi != null;
        if (loi != null) return;

        ThucHien(() => new DAO_QUAN_TRI_TAI_KHOAN().DatMatKhau(TaiKhoanId, XacThucTaiKhoan.Bam(txt_matkhaudat.Text), NguoiDung.Id, Request.UserHostAddress),
            "matkhau");
    }

    protected void DoiTrangThai(object sender, CommandEventArgs e)
    {
        YeuCauQuyen(Quyen);
        string hanhDong = Convert.ToString(e.CommandArgument);
        if (LaTaoMoi || (hanhDong != "khoa" && hanhDong != "mo" && hanhDong != "luu_tru" && hanhDong != "khoi_phuc")) return;
        ThucHien(() => new DAO_QUAN_TRI_TAI_KHOAN().DatTrangThai(TaiKhoanId, PhienBanDong, hanhDong, NguoiDung.Id, Request.UserHostAddress), hanhDong);
    }

    protected void btn_xoa_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(Quyen);
        if (LaTaoMoi) return;
        try
        {
            string ketQua = new DAO_QUAN_TRI_TAI_KHOAN().Xoa(TaiKhoanId, PhienBanDong, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaTaiKhoan.ThanhCong)
            {
                ChuyenTrang("~/Admin/TaiKhoan.aspx?daxoa=1");
                return;
            }
            BaoLoi(KetQuaTaiKhoan.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    private void ThucHien(Func<string> thaoTac, string maXong)
    {
        try
        {
            string ketQua = thaoTac();
            if (ketQua == KetQuaTaiKhoan.ThanhCong)
            {
                VeLai(maXong);
                return;
            }
            BaoLoi(KetQuaTaiKhoan.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    private bool NapTaiKhoan(int id)
    {
        DataRow r = new DAO_QUAN_TRI_TAI_KHOAN().ChiTiet(id);
        if (r == null) return false;

        TaiKhoanId = id;
        PhienBanDong = (byte[])r["RowVersion"];
        LaTaoMoi = false;
        LaBanThan = id == NguoiDung.Id;
        TenHienThi = (string)r["HoTen"];
        ViewState["Ten"] = TenHienThi;
        ViewState["TenDangNhap"] = (string)r["TenDangNhap"];

        txt_tendangnhap.Text = (string)r["TenDangNhap"];
        txt_hoten.Text = (string)r["HoTen"];
        txt_email.Text = r["Email"] == DBNull.Value ? "" : (string)r["Email"];
        txt_dienthoai.Text = r["DienThoai"] == DBNull.Value ? "" : (string)r["DienThoai"];
        ddl_vaitro.SelectedValue = (string)r["VaiTro"];

        bool hoatDong = (bool)r["HoatDong"], daLuuTru = (bool)r["DaLuuTru"], coLichSu = (bool)r["CoLichSu"];
        lit_trangthai.Text = QuanTri_TaiKhoan_NhanTrangThai(hoatDong, daLuuTru);
        lit_ngaytao.Text = HienThiDonHang.Gio(r["NgayTao"]);
        lit_dangnhap.Text = r["LanDangNhapCuoi"] == DBNull.Value ? "Chưa đăng nhập" : HienThiDonHang.Gio(r["LanDangNhapCuoi"]);
        lit_lichsu.Text = coLichSu ? "Đã có thao tác trong hệ thống" : "Chưa có (tài khoản thử, xóa được)";

        btn_khoa.Visible = hoatDong && !daLuuTru;
        btn_mo.Visible = !hoatDong && !daLuuTru;
        btn_luutru.Visible = !daLuuTru;
        btn_khoiphuc.Visible = daLuuTru;
        btn_xoa.Visible = !coLichSu;
        lit_goiyxoa.Text = coLichSu
            ? "Tài khoản đã có lịch sử nên không xóa được; khóa hoặc lưu trữ để chặn đăng nhập mà vẫn giữ dấu vết."
            : "Xóa chỉ dành cho tài khoản tạo nhầm hoặc tạo thử, chưa từng đăng nhập hay thao tác.";
        Title = TenHienThi + " | Quản trị GemWorld";
        return true;
    }

    private static string QuanTri_TaiKhoan_NhanTrangThai(bool hoatDong, bool daLuuTru)
    {
        if (daLuuTru) return "<span class=\"badge badge-muted\">Đã lưu trữ</span>";
        return hoatDong ? "<span class=\"badge badge-success\">Hoạt động</span>" : "<span class=\"badge badge-warning\">Đang khóa</span>";
    }

    private void CaiGiaoDien()
    {
        btn_luu.Text = LaTaoMoi ? "Tạo tài khoản" : "Lưu thay đổi";
        txt_tendangnhap.ReadOnly = !LaTaoMoi;
        rfv_tendangnhap.Enabled = rev_tendangnhap.Enabled = LaTaoMoi;
        ph_matkhaumoi.Visible = LaTaoMoi;
        ph_datmatkhau.Visible = !LaTaoMoi && !LaBanThan;
        ph_trangthai.Visible = !LaTaoMoi;
        ddl_vaitro.Enabled = !LaBanThan;
    }

    private void HienThongBaoXong(string ma)
    {
        string noiDung;
        switch (ma)
        {
            case "tao": noiDung = "Đã tạo tài khoản. Báo tên đăng nhập và mật khẩu trực tiếp cho người dùng."; break;
            case "luu": noiDung = "Đã lưu thay đổi."; break;
            case "matkhau": noiDung = "Đã đặt lại mật khẩu; tài khoản đã bị đăng xuất khỏi mọi thiết bị."; break;
            case "khoa": noiDung = "Đã khóa tài khoản và đăng xuất khỏi mọi thiết bị."; break;
            case "mo": noiDung = "Đã mở khóa tài khoản."; break;
            case "luu_tru": noiDung = "Đã lưu trữ tài khoản."; break;
            case "khoi_phuc": noiDung = "Đã khôi phục tài khoản. Tài khoản vẫn đang khóa; mở khóa khi cần dùng lại."; break;
            default: return;
        }
        lit_thanhcong.Text = noiDung;
        pnl_thanhcong.Visible = true;
    }

    private void VeLai(string maXong)
    {
        ChuyenTrang("~/Admin/TaiKhoanSua.aspx?id=" + TaiKhoanId.ToString(CultureInfo.InvariantCulture) + "&ok=" + maXong);
    }

    private static bool KiemTra(Label nhan, TextBox o, bool dung, string thongBao)
    {
        nhan.Visible = !dung;
        nhan.Text = dung ? "" : thongBao;
        o.CssClass = dung ? "form-control" : "form-control is-invalid";
        return dung;
    }

    private static string NullNeuRong(string s)
    {
        return string.IsNullOrEmpty(s) ? null : s;
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("TaiKhoan", "Không xử lý được tài khoản.", ex);
        BaoLoi("Hệ thống đang bận, chưa thực hiện được. Vui lòng thử lại sau ít phút.");
    }
}
