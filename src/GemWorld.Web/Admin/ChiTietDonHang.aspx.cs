using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Web;
using System.Web.UI.WebControls;

/// <summary>
/// Chi tiết và xử lý một đơn (trang cần donhang.xem; mỗi thao tác kiểm tra quyền riêng ở đây và trong SQL).
/// Gửi xử lý/xác nhận/giao/hoàn thành/hủy, thu/hoàn tiền, yêu cầu – duyệt – nhận hàng hoàn đều gọi hợp đồng F04
/// (<see cref="DAO_DON_HANG"/>); xóa nháp, lưu trữ, cấp liên kết tra cứu gọi <see cref="DAO_QUAN_TRI_DON_HANG"/>.
/// Trạng thái và RowVersion người dùng đang thấy nằm trong ViewState; mỗi lần bấm có mã thao tác riêng nên gửi lại
/// cùng biểu mẫu không xử lý hai lần. Thao tác xong thì chuyển hướng lại trang (PRG).
/// </summary>
public partial class QuanTri_ChiTietDonHang : TrangQuanTri
{
    private const string KhoaPhienLienKet = "GW.LienKetMoi.";

    protected bool CoDon, DaLuuTru, SuaDuoc, CoKhoaTraCuu, HuyCanDuyet;
    protected string MaDon = "", NguonDon = "", TrangThai = "", GoiYBuoc = "", LienKetMoi = "", GhiChuHoan = "";
    protected int DonId, SoMon;
    protected decimal ConPhaiThu, CanHoan;
    private DataRow don;
    private bool daChuyen;

    private int Id
    {
        get { return ViewState["Id"] is int ? (int)ViewState["Id"] : 0; }
        set { ViewState["Id"] = value; }
    }

    /// <summary>Trạng thái đơn lúc người dùng mở trang: khác trạng thái hiện tại thì SQL trả xung_dot.</summary>
    private string TrangThaiDaThay
    {
        get { return ViewState["TrangThai"] as string ?? ""; }
    }

    private byte[] PhienBan
    {
        get { return ViewState["RowVersion"] as byte[]; }
    }

    private Guid MaThaoTac(string ten)
    {
        if (!(ViewState[ten] is Guid)) ViewState[ten] = Guid.NewGuid();
        return (Guid)ViewState[ten];
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack) return;

        int id;
        Id = int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0 ? id : 0;
        // Cấp mã thao tác ngay khi mở trang để nằm trong ViewState: gửi lại cùng biểu mẫu dùng lại đúng mã này.
        ViewState["MaChuyen"] = Guid.NewGuid();
        ViewState["MaTien"] = Guid.NewGuid();
        HienThongBaoXong(Request.QueryString["ok"]);
    }

    protected void Page_PreRender(object sender, EventArgs e)
    {
        if (!daChuyen) HienThi();
    }

    // ---- Chuyển trạng thái (hợp đồng F04) ----

    protected void btn_chuyen_Command(object sender, CommandEventArgs e)
    {
        string moi = Convert.ToString(e.CommandArgument);
        YeuCauQuyen(moi == "cho_xac_nhan" ? "donhang.sua" : "donhang.chuyentrangthai");
        ChuyenTrangThai(moi, null);
    }

    protected void btn_huy_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("donhang.duyethuy");
        string lyDo = (txt_lydohuy.Text ?? "").Trim();
        if (lyDo.Length < 3 || lyDo.Length > 300)
        {
            lbl_huy.Text = "Ghi lý do hủy (3–300 ký tự) để lưu vào lịch sử đơn.";
            lbl_huy.Visible = true;
            return;
        }
        ChuyenTrangThai("da_huy", lyDo);
    }

    private void ChuyenTrangThai(string moi, string lyDo)
    {
        try
        {
            string sau;
            string ketQua = new DAO_DON_HANG().ChuyenTrangThai(Id, TrangThaiDaThay, moi, NguoiDung.Id, MaThaoTac("MaChuyen"),
                lyDo, Request.UserHostAddress, out sau);
            if (ketQua == KetQuaDonHang.ThanhCong) { Xong(moi); return; }
            if (ketQua == KetQuaDonHang.DaTonTai) { Xong("datontai"); return; }
            if (ketQua == KetQuaDonHang.KhongDuTon && moi == "cho_xac_nhan")
                BaoLoi("Chưa gửi xử lý được: có sản phẩm đã hết hàng, ngừng bán hoặc vượt số còn bán. Sửa đơn rồi thử lại.");
            else if (ketQua == KetQuaDonHang.KhongHopLe && moi == "cho_xac_nhan")
                BaoLoi("Đơn cần ít nhất một sản phẩm và phí giao hàng đã được cấu hình trước khi gửi xử lý.");
            else
                BaoLoi(KetQuaDonHang.ThongBao(ketQua), ketQua == KetQuaDonHang.XungDot);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    // ---- Thu/hoàn tiền (chỉ admin) ----

    protected void btn_ghitien_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("donhang.thutien");
        string loai = ddl_loaitien.SelectedValue == "hoan" ? "hoan" : "thu";
        string chuSo = new string((txt_sotien.Text ?? "").Where(char.IsDigit).ToArray());
        decimal soTien;
        bool dungSo = chuSo.Length > 0 && chuSo.Length <= 11
            && decimal.TryParse(chuSo, NumberStyles.None, CultureInfo.InvariantCulture, out soTien) && soTien > 0;
        string lyDo = (txt_lydotien.Text ?? "").Trim();
        string loi = !dungSo ? "Nhập số tiền lớn hơn 0 (vd. 1250000)." : lyDo.Length < 3 ? "Ghi chú nguồn tiền (ít nhất 3 ký tự)." : null;
        if (loi != null) { BaoLoiTruong(lbl_tien, loi); return; }
        decimal.TryParse(chuSo, NumberStyles.None, CultureInfo.InvariantCulture, out soTien);

        try
        {
            string ketQua = new DAO_DON_HANG().GhiThanhToan(Id, loai, soTien, lyDo, NguoiDung.Id, MaThaoTac("MaTien"), Request.UserHostAddress);
            if (ketQua == KetQuaDonHang.ThanhCong) { Xong(loai); return; }
            if (ketQua == KetQuaDonHang.DaTonTai) { Xong("datontai"); return; }
            if (ketQua == KetQuaDonHang.VuotSoTien)
                BaoLoiTruong(lbl_tien, loai == "thu"
                    ? "Số tiền thu vượt số còn phải thu của đơn."
                    : "Số tiền hoàn vượt số khách đã trả (đã thu trừ đã hoàn).");
            else if (ketQua == KetQuaDonHang.KhongHopLe)
                BaoLoiTruong(lbl_tien, "Đơn nháp hoặc đơn đã hủy không nhận thu tiền.");
            else
                BaoLoi(KetQuaDonHang.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    // ---- Hoàn hàng ----

    protected void btn_yeucauhoan_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("donhang.chuyentrangthai");
        string lyDo = (txt_lydohoan.Text ?? "").Trim();
        if (lyDo.Length < 3) { BaoLoiTruong(lbl_yeucauhoan, "Ghi lý do khách muốn hoàn hàng (ít nhất 3 ký tự)."); return; }
        try
        {
            int? yeuCauId;
            string ketQua = new DAO_DON_HANG().YeuCauHoan(Id, lyDo, NguoiDung.Id, Request.UserHostAddress, out yeuCauId);
            if (ketQua == KetQuaDonHang.ThanhCong) { Xong("yeucauhoan"); return; }
            if (ketQua == KetQuaDonHang.DaTonTai) { Xong("datontai"); return; }
            BaoLoi(ketQua == KetQuaDonHang.KhongHopLe
                ? "Chỉ ghi nhận hoàn hàng cho đơn đã xuất kho (Đang giao hoặc Hoàn thành)."
                : KetQuaDonHang.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_duyethoan_Click(object sender, EventArgs e)
    {
        DuyetHoan(true);
    }

    protected void btn_tuchoihoan_Click(object sender, EventArgs e)
    {
        DuyetHoan(false);
    }

    private void DuyetHoan(bool dongY)
    {
        YeuCauQuyen("donhang.duyethoan");
        string ghiChu = (txt_ghichuduyet.Text ?? "").Trim();
        if (!dongY && ghiChu.Length < 3) { BaoLoiTruong(lbl_duyethoan, "Ghi lý do từ chối (ít nhất 3 ký tự) để báo lại cho khách."); return; }
        if (!(ViewState["YeuCauId"] is int)) { BaoLoi(KetQuaDonHang.ThongBao(KetQuaDonHang.XungDot), true); return; }
        try
        {
            string ketQua = new DAO_DON_HANG().DuyetHoan((int)ViewState["YeuCauId"], dongY, ghiChu, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDonHang.ThanhCong) { Xong(dongY ? "duyethoan" : "tuchoihoan"); return; }
            if (ketQua == KetQuaDonHang.DaTonTai) { Xong("datontai"); return; }
            BaoLoi(ketQua == KetQuaDonHang.XungDot ? "Yêu cầu hoàn hàng đã được người khác xử lý. Tải lại để xem kết quả." : KetQuaDonHang.ThongBao(ketQua),
                ketQua == KetQuaDonHang.XungDot);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_nhanhoan_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("donhang.nhanhoan");
        bool banLai = rbl_ketqua.SelectedValue != "khong_ban_lai";
        string ghiChu = (txt_ghichunhan.Text ?? "").Trim();
        if (!banLai && ghiChu.Length < 3) { BaoLoiTruong(lbl_nhanhoan, "Ghi tình trạng hàng (ít nhất 3 ký tự) khi không bán lại."); return; }
        if (!(ViewState["YeuCauId"] is int)) { BaoLoi(KetQuaDonHang.ThongBao(KetQuaDonHang.XungDot), true); return; }
        try
        {
            string ketQua = new DAO_DON_HANG().NhanHoan((int)ViewState["YeuCauId"], banLai, ghiChu, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDonHang.ThanhCong) { Xong("nhanhoan"); return; }
            if (ketQua == KetQuaDonHang.DaTonTai) { Xong("datontai"); return; }
            BaoLoi(ketQua == KetQuaDonHang.KhongHopLe
                ? "Chưa ghi nhận được: yêu cầu chưa được duyệt, hoặc món độc bản đã được nhập lại kho bằng điều chỉnh tồn."
                : KetQuaDonHang.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    // ---- Xóa nháp, lưu trữ, liên kết tra cứu ----

    protected void btn_xoa_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("donhang.xoa");
        try
        {
            string ketQua = new DAO_QUAN_TRI_DON_HANG().XoaNhap(Id, PhienBan, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDonHang.ThanhCong)
            {
                daChuyen = true;
                ChuyenTrang("~/Admin/DonHang.aspx?daxoa=" + HttpUtility.UrlEncode(ViewState["Ma"] as string ?? ""));
                return;
            }
            BaoLoi(KetQuaDonHang.ThongBao(ketQua), ketQua == KetQuaDonHang.XungDot);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_luutru_Click(object sender, EventArgs e)
    {
        LuuTru(true);
    }

    protected void btn_boluutru_Click(object sender, EventArgs e)
    {
        LuuTru(false);
    }

    private void LuuTru(bool luuTru)
    {
        YeuCauQuyen("donhang.xoa");
        try
        {
            string ketQua = new DAO_QUAN_TRI_DON_HANG().LuuTru(Id, PhienBan, luuTru, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDonHang.ThanhCong || ketQua == KetQuaDonHang.DaTonTai) { Xong(luuTru ? "luutru" : "boluutru"); return; }
            BaoLoi(KetQuaDonHang.ThongBao(ketQua), ketQua == KetQuaDonHang.XungDot);
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_capkhoa_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("donhang.sua");
        string khoa = KhoaTraCuu.Tao();
        try
        {
            string ketQua = new DAO_QUAN_TRI_DON_HANG().CapKhoaTraCuu(Id, KhoaTraCuu.Bam(khoa), NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaDonHang.ThanhCong)
            {
                // Khóa gốc chỉ giữ trong phiên tới lần hiển thị ngay sau đây, rồi xóa: không lưu vào SQL hay URL.
                Session[KhoaPhienLienKet + Id.ToString(CultureInfo.InvariantCulture)] = khoa;
                Xong("capkhoa");
                return;
            }
            BaoLoi(KetQuaDonHang.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    // ---- Hiển thị ----

    private void HienThi()
    {
        DonId = Id;
        if (DonId <= 0) { KhongTimThay(); return; }

        DataSet ds;
        try { ds = new DAO_QUAN_TRI_DON_HANG().ChiTiet(DonId); }
        catch (SqlException ex) { LoiHeThong(ex); ph_don.Visible = false; return; }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); ph_don.Visible = false; return; }
        if (ds.Tables[0].Rows.Count == 0) { KhongTimThay(); return; }

        don = ds.Tables[0].Rows[0];
        CoDon = true;
        MaDon = (string)don["Ma"];
        TrangThai = (string)don["TrangThai"];
        DaLuuTru = (bool)don["DaLuuTru"];
        CoKhoaTraCuu = (bool)don["CoKhoaTraCuu"];
        NguonDon = don["NguoiTao"] == DBNull.Value ? "Khách đặt trên website" : "Tạo tại cửa hàng bởi " + don["NguoiTao"];
        Title = "Đơn " + MaDon + " | Quản trị GemWorld";
        // Trang đang hiển thị trạng thái mới nhất: lần bấm tiếp theo so với đúng trạng thái này.
        ViewState["TrangThai"] = TrangThai;
        ViewState["RowVersion"] = (byte[])don["RowVersion"];
        ViewState["Ma"] = MaDon;

        DataTable dong = ds.Tables[1], lichSu = ds.Tables[2], tien = ds.Tables[3], hoan = ds.Tables[4];
        rpt_dong.DataSource = dong;
        rpt_dong.DataBind();
        rpt_dong.Visible = dong.Rows.Count > 0;
        SoMon = dong.AsEnumerable().Sum(r => r.Field<int>("SoLuong"));
        rpt_lichsu.DataSource = lichSu;
        rpt_lichsu.DataBind();
        rpt_tien.DataSource = tien;
        rpt_tien.DataBind();
        rpt_tien.Visible = tien.Rows.Count > 0;
        rpt_hoan.DataSource = hoan;
        rpt_hoan.DataBind();
        rpt_hoan.Visible = hoan.Rows.Count > 0;

        decimal rong = Tien("DaThu") - Tien("DaHoan");
        CanHoan = TrangThai == "da_huy" && rong > 0 ? rong : 0;
        ConPhaiThu = TrangThai == "nhap" || TrangThai == "da_huy" ? 0 : Math.Max(Tien("TongTien") - rong, 0);

        bool moTac = !DaLuuTru;
        SuaDuoc = moTac && (TrangThai == "nhap" || TrangThai == "cho_xac_nhan") && CoQuyen("donhang.sua");

        // Bước tiếp theo theo đúng chuỗi trạng thái.
        btn_guixuly.Visible = moTac && TrangThai == "nhap" && CoQuyen("donhang.sua");
        btn_guixuly.Enabled = SoMon > 0;
        bool chuyen = moTac && CoQuyen("donhang.chuyentrangthai");
        btn_xacnhan.Visible = chuyen && TrangThai == "cho_xac_nhan";
        btn_giao.Visible = chuyen && TrangThai == "da_xac_nhan";
        btn_hoanthanh.Visible = chuyen && TrangThai == "dang_giao";
        ph_buoc.Visible = btn_guixuly.Visible || btn_xacnhan.Visible || btn_giao.Visible || btn_hoanthanh.Visible;
        GoiYBuoc = GoiY(TrangThai, SoMon);

        bool huyDuoc = moTac && (TrangThai == "nhap" || TrangThai == "cho_xac_nhan" || TrangThai == "da_xac_nhan");
        ph_huy.Visible = huyDuoc && CoQuyen("donhang.duyethuy");
        HuyCanDuyet = huyDuoc && !CoQuyen("donhang.duyethuy");
        ph_xoa.Visible = (bool)don["XoaDuoc"] && CoQuyen("donhang.xoa");
        ph_luutru.Visible = CoQuyen("donhang.xoa") && (DaLuuTru || TrangThai == "hoan_thanh" || TrangThai == "da_huy");
        btn_luutru.Visible = !DaLuuTru;
        btn_boluutru.Visible = DaLuuTru;

        CaiFormTien(moTac, rong);
        CaiHoanHang(moTac, hoan, rong);

        ph_capkhoa.Visible = moTac && TrangThai != "nhap" && CoQuyen("donhang.sua");
        btn_capkhoa.Text = CoKhoaTraCuu ? "Cấp lại liên kết tra cứu" : "Tạo liên kết tra cứu";

        if (!IsPostBack && Request.QueryString["ok"] == "capkhoa")
        {
            string khoaPhien = KhoaPhienLienKet + DonId.ToString(CultureInfo.InvariantCulture);
            string khoa = Session[khoaPhien] as string;
            Session.Remove(khoaPhien);
            if (KhoaTraCuu.HopLe(khoa))
            {
                LienKetMoi = KhoaTraCuu.LienKet(Request, khoa);
                ph_khoamoi.Visible = true;
            }
        }
    }

    private void CaiFormTien(bool moTac, decimal rong)
    {
        bool thuDuoc = TrangThai != "nhap" && TrangThai != "da_huy" && ConPhaiThu > 0;
        bool hoanDuoc = rong > 0;
        ph_formtien.Visible = moTac && CoQuyen("donhang.thutien") && (thuDuoc || hoanDuoc);
        if (!ph_formtien.Visible) return;

        ListItem thu = ddl_loaitien.Items.FindByValue("thu"), hoanTien = ddl_loaitien.Items.FindByValue("hoan");
        if (!thuDuoc && thu != null) ddl_loaitien.Items.Remove(thu);
        if (!hoanDuoc && hoanTien != null) ddl_loaitien.Items.Remove(hoanTien);
        if (!IsPostBack)
        {
            bool macDinhHoan = !thuDuoc;
            ddl_loaitien.SelectedValue = macDinhHoan ? "hoan" : "thu";
            txt_sotien.Text = (macDinhHoan ? rong : ConPhaiThu).ToString("0", CultureInfo.InvariantCulture);
        }
    }

    private void CaiHoanHang(bool moTac, DataTable hoan, decimal rong)
    {
        DataRow dangMo = hoan.AsEnumerable().FirstOrDefault(r => r.Field<string>("TrangThai") == "cho_duyet" || r.Field<string>("TrangThai") == "da_duyet");
        bool daNhan = hoan.AsEnumerable().Any(r => r.Field<string>("TrangThai") == "da_nhan");
        bool daXuat = TrangThai == "dang_giao" || TrangThai == "hoan_thanh";
        if (dangMo != null) ViewState["YeuCauId"] = dangMo.Field<int>("Id");
        else ViewState.Remove("YeuCauId");

        ph_hoan.Visible = hoan.Rows.Count > 0 || daXuat;
        ph_yeucauhoan.Visible = moTac && daXuat && dangMo == null && !daNhan && CoQuyen("donhang.chuyentrangthai");
        ph_duyethoan.Visible = moTac && dangMo != null && dangMo.Field<string>("TrangThai") == "cho_duyet" && CoQuyen("donhang.duyethoan");
        ph_nhanhoan.Visible = moTac && dangMo != null && dangMo.Field<string>("TrangThai") == "da_duyet" && CoQuyen("donhang.nhanhoan");

        string ghiChu = null;
        if (dangMo != null && dangMo.Field<string>("TrangThai") == "cho_duyet" && !CoQuyen("donhang.duyethoan"))
            ghiChu = "Yêu cầu đang chờ quản trị viên duyệt.";
        else if (daNhan && rong > 0)
            ghiChu = "Hàng đã nhận lại. Nếu khách đã trả tiền, ghi nhận hoàn tiền ở mục Thanh toán.";
        else if (hoan.Rows.Count == 0 && daXuat && !ph_yeucauhoan.Visible)
            ghiChu = "Chưa có yêu cầu hoàn hàng.";
        GhiChuHoan = ghiChu == null ? "" : "<p class=\"form-text\">" + HttpUtility.HtmlEncode(ghiChu) + "</p>";
    }

    private static string GoiY(string trangThai, int soMon)
    {
        switch (trangThai)
        {
            case "nhap": return soMon == 0
                ? "Thêm sản phẩm vào đơn (Sửa đơn) trước khi gửi xử lý."
                : "Kiểm tra sản phẩm và người nhận rồi gửi xử lý: hàng được giữ và hạn xác nhận 24 giờ bắt đầu tính.";
            case "cho_xac_nhan": return "Gọi xác nhận với khách rồi bấm Xác nhận đơn trước khi hết hạn giữ hàng.";
            case "da_xac_nhan": return "Đóng gói, bàn giao cho đơn vị vận chuyển rồi bấm Xuất kho. Tồn kho được trừ lúc này.";
            case "dang_giao": return "Khi khách đã nhận hàng, bấm Khách đã nhận hàng rồi ghi nhận tiền thu.";
            default: return "";
        }
    }

    protected object Gia(string cot)
    {
        return don == null ? DBNull.Value : don[cot];
    }

    protected decimal Tien(string cot)
    {
        return don == null || don[cot] == DBNull.Value ? 0 : Convert.ToDecimal(don[cot]);
    }

    protected string LienKetSanPham(object id, object ten)
    {
        string t = HttpUtility.HtmlEncode(ten);
        return CoQuyen("sanpham.sua")
            ? "<a class=\"cell-title\" href=\"" + ResolveUrl("~/Admin/SanPhamSua.aspx?id=" + Convert.ToInt32(id).ToString(CultureInfo.InvariantCulture)) + "\">" + t + "</a>"
            : "<span class=\"cell-title cell-plain\">" + t + "</span>";
    }

    /// <summary>Đơn nháp chưa chốt giá/giữ hàng: báo trước dòng sẽ làm gửi xử lý thất bại hoặc đổi giá.</summary>
    protected string CanhBaoDong(object dataItem)
    {
        if (TrangThai != "nhap") return "";
        DataRowView r = (DataRowView)dataItem;
        if (!(bool)r["ConBan"]) return "<span class=\"cell-sub text-danger\">Sản phẩm đã ngừng bán</span>";
        int coTheBan = Convert.ToInt32(r["CoTheBan"]);
        if (coTheBan < Convert.ToInt32(r["SoLuong"]))
            return "<span class=\"cell-sub text-danger\">Chỉ còn " + Math.Max(coTheBan, 0) + " có thể bán</span>";
        if (Convert.ToDecimal(r["GiaHienTai"]) != Convert.ToDecimal(r["DonGiaChot"]))
            return "<span class=\"cell-sub text-warning\">Giá hiện hành " + HienThiSanPham.Gia(r["GiaHienTai"]) + "</span>";
        return "";
    }

    protected static string MoTaLichSu(object cu, object moi)
    {
        if (cu == DBNull.Value)
            return Convert.ToString(moi) == "nhap" ? "Tạo đơn nháp" : "Khách đặt đơn: " + HienThiDonHang.TenTrangThai(moi);
        if (Convert.ToString(cu) == Convert.ToString(moi)) return "Cập nhật đơn";
        return HienThiDonHang.TenTrangThai(cu) + " → " + HienThiDonHang.TenTrangThai(moi);
    }

    protected static string LopHoan(object trangThai)
    {
        switch (Convert.ToString(trangThai))
        {
            case "cho_duyet": return "badge-warning";
            case "da_duyet": return "badge-info";
            case "da_nhan": return "badge-success";
            default: return "badge-muted";
        }
    }

    protected static string TenHoan(object trangThai, object ketQua)
    {
        switch (Convert.ToString(trangThai))
        {
            case "cho_duyet": return "Chờ duyệt";
            case "da_duyet": return "Đã duyệt, chờ nhận hàng";
            case "tu_choi": return "Đã từ chối";
            case "da_nhan": return Convert.ToString(ketQua) == "ban_lai" ? "Đã nhận, đưa lại vào tồn bán" : "Đã nhận, không bán lại";
            default: return "";
        }
    }

    private void HienThongBaoXong(string ma)
    {
        string tb;
        switch (ma)
        {
            case "tao": tb = "Đã tạo đơn nháp. Kiểm tra lại rồi bấm Gửi xử lý để giữ hàng cho khách."; break;
            case "sua": tb = "Đã lưu thay đổi của đơn."; break;
            case "cho_xac_nhan": tb = "Đã gửi xử lý: hàng đã được giữ, cần xác nhận trong 24 giờ."; break;
            case "da_xac_nhan": tb = "Đã xác nhận đơn."; break;
            case "dang_giao": tb = "Đã xuất kho, đơn đang giao."; break;
            case "hoan_thanh": tb = "Đơn đã hoàn thành."; break;
            case "da_huy": tb = "Đã hủy đơn. Hàng đang giữ (nếu có) đã trả lại tồn bán."; break;
            case "thu": tb = "Đã ghi nhận tiền thu."; break;
            case "hoan": tb = "Đã ghi nhận hoàn tiền."; break;
            case "yeucauhoan": tb = "Đã ghi nhận yêu cầu hoàn hàng, chờ quản trị viên duyệt."; break;
            case "duyethoan": tb = "Đã đồng ý cho hoàn hàng. Khi nhận lại hàng, ghi nhận kết quả kiểm tra."; break;
            case "tuchoihoan": tb = "Đã từ chối yêu cầu hoàn hàng."; break;
            case "nhanhoan": tb = "Đã ghi nhận nhận lại hàng hoàn."; break;
            case "luutru": tb = "Đã lưu trữ đơn."; break;
            case "boluutru": tb = "Đã đưa đơn trở lại danh sách thường."; break;
            case "capkhoa": tb = "Đã tạo liên kết tra cứu mới."; break;
            case "datontai": tb = KetQuaDonHang.ThongBao(KetQuaDonHang.DaTonTai); break;
            default: return;
        }
        lit_thanhcong.Text = tb;
        pnl_thanhcong.Visible = true;
    }

    private void Xong(string ma)
    {
        daChuyen = true;
        ChuyenTrang("~/Admin/ChiTietDonHang.aspx?id=" + Id.ToString(CultureInfo.InvariantCulture) + "&ok=" + ma);
    }

    private void KhongTimThay()
    {
        ph_don.Visible = false;
        lit_loi.Text = "Không tìm thấy đơn hàng. Đơn có thể là đơn nháp đã bị xóa.";
        lit_tailai.Text = " <a href=\"" + ResolveUrl("~/Admin/DonHang.aspx") + "\">Về danh sách đơn</a>";
        pnl_loi.Visible = true;
    }

    private void BaoLoi(string thongBao, bool coTaiLai = false)
    {
        lit_loi.Text = thongBao;
        lit_tailai.Text = coTaiLai
            ? " <a href=\"" + ResolveUrl("~/Admin/ChiTietDonHang.aspx?id=" + Id.ToString(CultureInfo.InvariantCulture)) + "\">Tải lại đơn</a>"
            : "";
        pnl_loi.Visible = true;
    }

    private static void BaoLoiTruong(Label nhan, string thongBao)
    {
        nhan.Text = thongBao;
        nhan.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("ChiTietDonHang", "Lỗi khi đọc hoặc xử lý đơn.", ex);
        BaoLoi("Hệ thống đang bận nên chưa thực hiện được. Vui lòng thử lại sau ít phút.");
    }
}
