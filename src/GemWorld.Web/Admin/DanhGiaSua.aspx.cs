using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web.UI.WebControls;

/// <summary>
/// Thêm/sửa/xóa đánh giá (trang cần danhgia.sua; thêm cần danhgia.them; xóa cần danhgia.xoa; đổi trạng thái cần danhgia.duyet).
/// Quyền và điều kiện kiểm tra lại trong sp_QuanTriDanhGia_*. RowVersion trong ViewState; thao tác xong chuyển hướng (PRG).
/// </summary>
public partial class QuanTri_DanhGiaSua : TrangQuanTri
{
    private static readonly TimeZoneInfo GioVietNam = TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time");

    protected bool LaTaoMoi = true;
    protected string UrlCuaHang = "", NguonHienThi = "", NguoiNhap = "", NguoiDuyet = "", CapNhat = "";

    private int DanhGiaId
    {
        get { return ViewState["Id"] is int ? (int)ViewState["Id"] : 0; }
        set { ViewState["Id"] = value; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack)
        {
            LaTaoMoi = DanhGiaId == 0;
            KhoiPhucHienThi();
            CaiGiaoDien();
            return;
        }

        int id;
        bool coId = int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0;
        if (!coId && !CoQuyen("danhgia.them"))
        {
            BaoLoi(KetQuaDanhGia.ThongBao("khong_co_quyen"));
            ph_form.Visible = false;
            return;
        }
        try
        {
            ddl_sanpham.DataSource = new DAO_DANH_GIA().SanPham();
            ddl_sanpham.DataTextField = "Ten";
            ddl_sanpham.DataValueField = "Id";
            ddl_sanpham.DataBind();
            ddl_sanpham.Items.Insert(0, new ListItem("Chọn sản phẩm", ""));
            if (coId)
            {
                if (!Nap(id))
                {
                    BaoLoi(KetQuaDanhGia.ThongBao("khong_tim_thay"));
                    ph_form.Visible = false;
                    return;
                }
            }
            else
            {
                txt_ngay.Text = HomNay().ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                int sp;
                if (int.TryParse(Request.QueryString["sanpham"], NumberStyles.None, CultureInfo.InvariantCulture, out sp)
                    && ddl_sanpham.Items.FindByValue(sp.ToString(CultureInfo.InvariantCulture)) != null)
                    ddl_sanpham.SelectedValue = sp.ToString(CultureInfo.InvariantCulture);
            }
        }
        catch (SqlException ex) { LoiHeThong(ex); ph_form.Visible = false; return; }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); ph_form.Visible = false; return; }

        if (Request.QueryString["ok"] == "tao") BaoXong("Đã thêm đánh giá.");
        else if (Request.QueryString["ok"] == "luu") BaoXong("Đã lưu thay đổi.");
        CaiGiaoDien();
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(LaTaoMoi ? "danhgia.them" : "danhgia.sua");
        if (!IsValid) return;

        DateTime ngay;
        bool ngayDung = DateTime.TryParseExact((txt_ngay.Text ?? "").Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out ngay)
            && ngay.Year >= 2020 && ngay <= HomNay();
        lbl_ngay.Visible = !ngayDung;
        lbl_ngay.Text = ngayDung ? "" : "Chọn ngày đánh giá, không sau hôm nay.";
        string noiDung = (txt_noidung.Text ?? "").Trim(), phanHoi = (txt_phanhoi.Text ?? "").Trim();
        lbl_noidung.Visible = noiDung.Length < 10 || noiDung.Length > 1000;
        lbl_noidung.Text = lbl_noidung.Visible ? "Nội dung từ 10 đến 1.000 ký tự." : "";
        lbl_phanhoi.Visible = phanHoi.Length > 500;
        lbl_phanhoi.Text = lbl_phanhoi.Visible ? "Phản hồi tối đa 500 ký tự." : "";
        int sanPham, soSao;
        int.TryParse(ddl_sanpham.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out sanPham);
        int.TryParse(rbl_sosao.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out soSao);
        if (!ngayDung || lbl_noidung.Visible || lbl_phanhoi.Visible || sanPham <= 0 || soSao < 1 || soSao > 5) return;

        string trangThai = ddl_trangthai.SelectedValue;
        // Nhân viên không có quyền duyệt thì không đổi được trạng thái qua biểu mẫu (SQL cũng chặn).
        if (!CoQuyen("danhgia.duyet")) trangThai = ViewState["TrangThai"] as string ?? "cho_duyet";

        var dg = new ThongTinDanhGia
        {
            Id = LaTaoMoi ? (int?)null : DanhGiaId,
            SanPhamId = sanPham,
            MaDonHang = (txt_madon.Text ?? "").Trim(),
            TenNguoiGui = (txt_ten.Text ?? "").Trim(),
            SoSao = (byte)soSao,
            NoiDung = noiDung,
            PhanHoiCuaHang = phanHoi,
            NgayDanhGia = ngay,
            TrangThai = trangThai,
            LyDoSua = LaTaoMoi ? null : (txt_lydo.Text ?? "").Trim()
        };
        try
        {
            int? idSau;
            string ketQua = new DAO_DANH_GIA().Luu(dg, ViewState["RowVersion"] as byte[], NguoiDung.Id, Request.UserHostAddress, out idSau);
            if (ketQua == KetQuaDanhGia.ThanhCong && idSau.HasValue)
            {
                ChuyenTrang("~/Admin/DanhGiaSua.aspx?id=" + idSau.Value.ToString(CultureInfo.InvariantCulture) + "&ok=" + (LaTaoMoi ? "tao" : "luu"));
                return;
            }
            BaoLoi(KetQuaDanhGia.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_xoa_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("danhgia.xoa");
        if (LaTaoMoi) return;
        try
        {
            string ketQua = new DAO_DANH_GIA().Xoa(DanhGiaId, ViewState["RowVersion"] as byte[], NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDanhGia.ThanhCong)
            {
                ChuyenTrang("~/Admin/DanhGia.aspx?ok=xoa");
                return;
            }
            BaoLoi(KetQuaDanhGia.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    private bool Nap(int id)
    {
        DataRow r = new DAO_DANH_GIA().ChiTiet(id);
        if (r == null) return false;
        DanhGiaId = id;
        LaTaoMoi = false;
        ViewState["RowVersion"] = (byte[])r["RowVersion"];
        ViewState["TrangThai"] = (string)r["TrangThai"];
        string spId = Convert.ToString(r["SanPhamId"], CultureInfo.InvariantCulture);
        if (ddl_sanpham.Items.FindByValue(spId) == null)
            ddl_sanpham.Items.Add(new ListItem(r["MaSanPham"] + " · " + r["TenSanPham"] + " (đã lưu trữ)", spId));
        ddl_sanpham.SelectedValue = spId;
        txt_madon.Text = Convert.ToString(r["MaDonHang"]);
        txt_ten.Text = (string)r["TenNguoiGui"];
        rbl_sosao.SelectedValue = Convert.ToString(r["SoSao"], CultureInfo.InvariantCulture);
        txt_noidung.Text = (string)r["NoiDung"];
        txt_phanhoi.Text = Convert.ToString(r["PhanHoiCuaHang"]);
        txt_ngay.Text = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind((DateTime)r["NgayDanhGia"], DateTimeKind.Utc), GioVietNam)
            .ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        ddl_trangthai.SelectedValue = (string)r["TrangThai"];

        ViewState["Nguon"] = HienThiDanhGia.TenNguon(r["Nguon"]);
        ViewState["NguoiNhap"] = r["NguoiNhap"] == DBNull.Value ? "Nhập từ dữ liệu mẫu" : (string)r["NguoiNhap"];
        ViewState["NguoiDuyet"] = r["NguoiDuyet"] == DBNull.Value ? "Chưa có" : r["NguoiDuyet"] + ", " + HienThiDanhGia.Ngay(r["NgayDuyet"]);
        ViewState["CapNhat"] = HienThiDonHang.Gio(r["NgayCapNhat"]);
        ViewState["UrlCuaHang"] = (string)r["TrangThai"] == "da_duyet" && (string)r["TrangThaiSanPham"] == "hien_thi"
            ? HienThiSanPham.UrlChiTiet(r["MaSanPham"]) + "#danh-gia" : "";
        ViewState["XoaDuoc"] = r["MaDonHang"] == DBNull.Value;
        KhoiPhucHienThi();
        return true;
    }

    private void KhoiPhucHienThi()
    {
        NguonHienThi = ViewState["Nguon"] as string ?? "";
        NguoiNhap = ViewState["NguoiNhap"] as string ?? "";
        NguoiDuyet = ViewState["NguoiDuyet"] as string ?? "";
        CapNhat = ViewState["CapNhat"] as string ?? "";
        UrlCuaHang = ViewState["UrlCuaHang"] as string ?? "";
    }

    private void CaiGiaoDien()
    {
        btn_luu.Text = LaTaoMoi ? "Thêm đánh giá" : "Lưu thay đổi";
        ph_xoa.Visible = !LaTaoMoi && CoQuyen("danhgia.xoa") && ViewState["XoaDuoc"] is bool && (bool)ViewState["XoaDuoc"];
        ddl_trangthai.Enabled = CoQuyen("danhgia.duyet");
        if (!LaTaoMoi) Title = "Sửa đánh giá | Quản trị GemWorld";
    }

    private static DateTime HomNay()
    {
        return TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, GioVietNam).Date;
    }

    private void BaoXong(string thongBao)
    {
        lit_thanhcong.Text = thongBao;
        pnl_thanhcong.Visible = true;
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("DanhGiaSua", "Không đọc hoặc lưu được đánh giá.", ex);
        BaoLoi("Hệ thống đang bận nên chưa thực hiện được. Vui lòng thử lại sau ít phút.");
    }
}
