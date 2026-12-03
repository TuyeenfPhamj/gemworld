using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;

/// <summary>
/// Thêm/sửa/xóa danh mục. Trang mở được với danhmuc.sua (guard); thêm cần danhmuc.them, xóa cần danhmuc.xoa;
/// procedure kiểm tra lại quyền, mã duy nhất, RowVersion và chặn xóa danh mục còn sản phẩm. Menu cửa hàng làm mới ngay.
/// </summary>
public partial class QuanTri_DanhMucSua : TrangQuanTri
{
    protected bool LaTaoMoi = true;
    protected string TenHienThi = "";
    protected string UrlSanPham = "";

    private int DanhMucId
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
            LaTaoMoi = DanhMucId == 0;
            TenHienThi = ViewState["Ten"] as string ?? "";
            CaiGiaoDien();
            return;
        }

        int id;
        if (int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0)
        {
            try
            {
                if (!Nap(id))
                {
                    BaoLoi(KetQuaCatalog.ThongBao("khong_tim_thay"));
                    ph_form.Visible = false;
                    return;
                }
            }
            catch (SqlException ex) { LoiHeThong(ex); return; }
            catch (ConfigurationErrorsException ex) { LoiHeThong(ex); return; }
            if (Request.QueryString["ok"] == "tao") ThongBao("Đã thêm danh mục.");
            if (Request.QueryString["ok"] == "luu") ThongBao("Đã lưu thay đổi. Menu cửa hàng đã cập nhật.");
        }
        else if (!CoQuyen("danhmuc.them"))
        {
            BaoLoi(KetQuaCatalog.ThongBao("khong_co_quyen"));
            ph_form.Visible = false;
            return;
        }
        CaiGiaoDien();
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(LaTaoMoi ? "danhmuc.them" : "danhmuc.sua");
        if (!IsValid) return;
        string moTa = (txt_mota.Text ?? "").Trim();
        if (moTa.Length > 300)
        {
            lbl_mota.Text = "Mô tả tối đa 300 ký tự.";
            lbl_mota.Visible = true;
            return;
        }
        int thuTu;
        int.TryParse(txt_thutu.Text, NumberStyles.None, CultureInfo.InvariantCulture, out thuTu);

        try
        {
            int? idSau;
            string ketQua = new DAO_QUAN_TRI_DANH_MUC().Luu(LaTaoMoi ? (int?)null : DanhMucId, PhienBanDong,
                (txt_ma.Text ?? "").Trim().ToLowerInvariant(), (txt_ten.Text ?? "").Trim(), moTa, thuTu, chk_hoatdong.Checked,
                NguoiDung.Id, Request.UserHostAddress, out idSau);
            if (ketQua == KetQuaCatalog.ThanhCong && idSau.HasValue)
            {
                MenuDanhMuc.LamMoi();
                ChuyenTrang("~/Admin/DanhMucSua.aspx?id=" + idSau.Value.ToString(CultureInfo.InvariantCulture) + "&ok=" + (LaTaoMoi ? "tao" : "luu"));
                return;
            }
            BaoLoi(KetQuaCatalog.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_xoa_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("danhmuc.xoa");
        if (LaTaoMoi) return;
        try
        {
            string ketQua = new DAO_QUAN_TRI_DANH_MUC().Xoa(DanhMucId, PhienBanDong, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaCatalog.ThanhCong)
            {
                MenuDanhMuc.LamMoi();
                ChuyenTrang("~/Admin/DanhMuc.aspx?daxoa=1");
                return;
            }
            BaoLoi(KetQuaCatalog.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    private bool Nap(int id)
    {
        DataRow r = new DAO_QUAN_TRI_DANH_MUC().ChiTiet(id);
        if (r == null) return false;
        DanhMucId = id;
        PhienBanDong = (byte[])r["RowVersion"];
        LaTaoMoi = false;
        TenHienThi = (string)r["Ten"];
        ViewState["Ten"] = TenHienThi;
        txt_ten.Text = (string)r["Ten"];
        txt_ma.Text = (string)r["Ma"];
        txt_mota.Text = (string)r["MoTa"];
        txt_thutu.Text = Convert.ToString(r["ThuTu"], CultureInfo.InvariantCulture);
        chk_hoatdong.Checked = (bool)r["HoatDong"];
        int soSanPham = (int)r["SoSanPham"];
        lit_sosanpham.Text = soSanPham.ToString(CultureInfo.InvariantCulture);
        lit_dangban.Text = Convert.ToString(r["SoDangBan"], CultureInfo.InvariantCulture);
        lit_capnhat.Text = HienThiDonHang.Gio(r["NgayCapNhat"]);
        ViewState["SoSanPham"] = soSanPham;
        Title = TenHienThi + " | Quản trị GemWorld";
        return true;
    }

    private void CaiGiaoDien()
    {
        btn_luu.Text = LaTaoMoi ? "Thêm danh mục" : "Lưu thay đổi";
        bool duocSua = LaTaoMoi ? CoQuyen("danhmuc.them") : CoQuyen("danhmuc.sua");
        btn_luu.Visible = duocSua;
        ph_thongtin.Visible = !LaTaoMoi;
        UrlSanPham = ResolveUrl("~/Admin/SanPham.aspx?danhmuc=" + DanhMucId.ToString(CultureInfo.InvariantCulture));
        int soSanPham = ViewState["SoSanPham"] is int ? (int)ViewState["SoSanPham"] : 0;
        if (btn_xoa != null)
        {
            btn_xoa.Visible = soSanPham == 0;
            lit_goiyxoa.Text = soSanPham == 0
                ? "Danh mục chưa có sản phẩm nên xóa được (dành cho danh mục tạo nhầm hoặc tạo thử)."
                : "Danh mục đang có sản phẩm nên không xóa được. Bỏ chọn “Đang dùng” để ẩn khỏi cửa hàng.";
        }
    }

    private void ThongBao(string noiDung)
    {
        lit_thanhcong.Text = noiDung;
        pnl_thanhcong.Visible = true;
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("DanhMuc", "Không xử lý được danh mục.", ex);
        BaoLoi("Hệ thống đang bận, chưa thực hiện được. Vui lòng thử lại sau ít phút.");
    }
}
