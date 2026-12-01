using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Web.UI.WebControls;

/// <summary>
/// Soạn mô tả sản phẩm bằng FreeTextBox. Nội dung gửi lên đi qua HtmlAnToan trước khi lưu;
/// RowVersion giữ trong ViewState (có MAC) để không ghi đè thay đổi của người khác.
/// </summary>
public partial class QuanTri_MoTaSanPham : TrangQuanTri
{
    private const string QuyenSua = "sanpham.sua";
    private static readonly CultureInfo VietNam = CultureInfo.GetCultureInfo("vi-VN");

    protected string XemTruocHtml = "";
    protected string UrlCuaHang = "";

    private int SanPhamId
    {
        get { return ViewState["SanPhamId"] is int ? (int)ViewState["SanPhamId"] : 0; }
        set { ViewState["SanPhamId"] = value; }
    }

    private byte[] PhienBanDong
    {
        get { return ViewState["RowVersion"] as byte[]; }
        set { ViewState["RowVersion"] = value; }
    }

    protected void Page_Init(object sender, EventArgs e)
    {
        TrinhSoanThao.BatCheDoSoanThao(ftb_mota);
        ftb_mota.DesignModeCss = TaiNguyenTinh.Url("~/Content/ftb-noidung.css");
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack)
        {
            // Xem trước và liên kết là trường không lưu trong ViewState: tính lại khi trang hiện lại sau lỗi.
            if (SanPhamId > 0) NapXemTruoc();
            return;
        }

        try
        {
            NapDanhSach();
            int id;
            if (int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0)
            {
                if (!MoSanPham(id))
                {
                    BaoLoi("Không tìm thấy sản phẩm này, hoặc sản phẩm đã được lưu trữ.");
                    return;
                }
                pnl_thanhcong.Visible = Request.QueryString["daluu"] == "1";
            }
        }
        catch (SqlException ex)
        {
            Trace.Warn("MoTaSanPham", "Không đọc được sản phẩm.", ex);
            BaoLoi("Chưa tải được danh sách sản phẩm do hệ thống đang bận. Vui lòng tải lại trang.");
        }
        catch (ConfigurationErrorsException ex)
        {
            Trace.Warn("MoTaSanPham", "Thiếu cấu hình kết nối.", ex);
            BaoLoi("Chưa tải được danh sách sản phẩm do hệ thống đang bận. Vui lòng tải lại trang.");
        }
    }

    protected void ddl_sanpham_SelectedIndexChanged(object sender, EventArgs e)
    {
        MoTheoLuaChon();
    }

    protected void btn_mo_Click(object sender, EventArgs e)
    {
        MoTheoLuaChon();
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(QuyenSua);
        int id = SanPhamId;
        byte[] phienBan = PhienBanDong;
        if (id <= 0 || phienBan == null)
        {
            BaoLoi("Phiên soạn thảo đã hết. Vui lòng chọn lại sản phẩm.");
            return;
        }

        string guiLen = ftb_mota.Text ?? "";
        if (guiLen.Length > HtmlAnToan.GioiHanDauVao)
        {
            BaoLoi("Nội dung quá dài. Hãy rút gọn mô tả rồi lưu lại.");
            return;
        }

        string daLoc = HtmlAnToan.Loc(guiLen);
        if (daLoc.Length > DAO_QUAN_TRI_SAN_PHAM.DoDaiMoTaToiDa)
        {
            BaoLoi(string.Format(VietNam, "Mô tả dài {0:#,##0} ký tự sau khi định dạng, tối đa {1:#,##0}. Hãy rút gọn bớt.",
                daLoc.Length, DAO_QUAN_TRI_SAN_PHAM.DoDaiMoTaToiDa));
            return;
        }

        try
        {
            bool daLuu = new DAO_QUAN_TRI_SAN_PHAM().CapNhatMoTa(id, phienBan, daLoc, NguoiDung.Id, Request.UserHostAddress);
            if (!daLuu)
            {
                BaoLoi("Sản phẩm vừa được người khác cập nhật. Nội dung bạn soạn vẫn còn trong khung; hãy sao chép lại, "
                    + "mở lại sản phẩm để xem bản mới nhất rồi lưu.");
                return;
            }
            ChuyenTrang("~/Admin/MoTaSanPham.aspx?id=" + id.ToString(CultureInfo.InvariantCulture) + "&daluu=1");
        }
        catch (SqlException ex)
        {
            Trace.Warn("MoTaSanPham", "Không lưu được mô tả.", ex);
            BaoLoi("Chưa lưu được mô tả do hệ thống đang bận. Vui lòng thử lại.");
        }
        catch (ConfigurationErrorsException ex)
        {
            Trace.Warn("MoTaSanPham", "Thiếu cấu hình kết nối.", ex);
            BaoLoi("Chưa lưu được mô tả do hệ thống đang bận. Vui lòng thử lại.");
        }
    }

    private void MoTheoLuaChon()
    {
        Validate("chon");
        if (!IsValid) return;
        int id;
        if (!int.TryParse(ddl_sanpham.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out id) || id <= 0) return;
        ChuyenTrang("~/Admin/MoTaSanPham.aspx?id=" + id.ToString(CultureInfo.InvariantCulture));
    }

    private void NapDanhSach()
    {
        DataTable bang = new DAO_QUAN_TRI_SAN_PHAM().DanhSachChon();
        bang.Columns.Add("Nhan", typeof(string), "Ma + ' · ' + Ten + ' (' + TenDanhMuc + ')'");
        ddl_sanpham.DataSource = bang;
        ddl_sanpham.DataTextField = "Nhan";
        ddl_sanpham.DataValueField = "Id";
        ddl_sanpham.DataBind();
        ddl_sanpham.Items.Insert(0, new ListItem("-- Chọn sản phẩm --", "0"));
    }

    private bool MoSanPham(int id)
    {
        DataRow dong = new DAO_QUAN_TRI_SAN_PHAM().DocMoTa(id);
        if (dong == null) return false;

        ListItem muc = ddl_sanpham.Items.FindByValue(id.ToString(CultureInfo.InvariantCulture));
        if (muc != null) ddl_sanpham.SelectedValue = muc.Value;

        SanPhamId = id;
        PhienBanDong = (byte[])dong["RowVersion"];
        string moTa = Convert.ToString(dong["MoTa"]);
        ftb_mota.Text = HtmlAnToan.TuMoTa(moTa);

        lit_ten.Text = Convert.ToString(dong["Ten"]);
        lit_ma.Text = Convert.ToString(dong["Ma"]);
        lit_trangthai.Text = TenTrangThai(Convert.ToString(dong["TrangThai"]));
        lit_capnhat.Text = GioVietNam((DateTime)dong["NgayCapNhat"]);
        ViewState["Ma"] = lit_ma.Text;
        ViewState["MoTa"] = moTa;
        ph_soan.Visible = true;
        NapXemTruoc();
        return true;
    }

    private void NapXemTruoc()
    {
        XemTruocHtml = HtmlAnToan.TuMoTa(ViewState["MoTa"] as string);
        UrlCuaHang = HienThiSanPham.UrlChiTiet(ViewState["Ma"]);
    }

    private static string TenTrangThai(string trangThai)
    {
        switch (trangThai)
        {
            case "hien_thi": return "Đang bán trên cửa hàng";
            case "an": return "Đang ẩn khỏi cửa hàng";
            case "nhap": return "Bản nháp, khách chưa thấy";
            default: return trangThai;
        }
    }

    private static string GioVietNam(DateTime utc)
    {
        DateTime gio = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(utc, DateTimeKind.Utc),
            TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time"));
        return gio.ToString("HH:mm, dd/MM/yyyy", CultureInfo.InvariantCulture);
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }
}
