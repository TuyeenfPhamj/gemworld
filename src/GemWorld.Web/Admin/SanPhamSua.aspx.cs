using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Web;
using System.Web.UI.WebControls;

/// <summary>
/// Thêm/sửa sản phẩm (trang cần sanpham.sua; thêm cần sanpham.them; lưu trữ/xóa cần sanpham.xoa).
/// Thông tin và thông số lưu qua sp_QuanTriSanPham_Luu; tồn chỉ đổi qua hợp đồng kho F04 (DieuChinhTon);
/// ảnh tải lên được kiểm tra/chuẩn hóa ở TaiAnhSanPham rồi lưu nội dung vào ANH_SAN_PHAM; mô tả soạn ở MoTaSanPham.aspx (FreeTextBox).
/// Mọi thao tác ghi xong chuyển hướng lại trang (PRG).
/// </summary>
public partial class QuanTri_SanPhamSua : TrangQuanTri
{
    private const int SoTepToiDaMoiLan = 8;

    protected bool LaTaoMoi = true;
    protected bool DangBan;
    protected string TenHienThi = "", MaHienThi = "", UrlCuaHang = "", UrlMoTa = "", MoTaHtml = "";
    protected int SoAnh;

    private int SanPhamId
    {
        get { return ViewState["Id"] is int ? (int)ViewState["Id"] : 0; }
        set { ViewState["Id"] = value; }
    }

    private byte[] PhienBanDong
    {
        get { return ViewState["RowVersion"] as byte[]; }
        set { ViewState["RowVersion"] = value; }
    }

    /// <summary>Mã thao tác cho lần điều chỉnh kho đang mở: gửi lại cùng biểu mẫu không ghi sổ hai lần.</summary>
    private Guid MaDieuChinh
    {
        get
        {
            if (!(ViewState["MaDieuChinh"] is Guid)) ViewState["MaDieuChinh"] = Guid.NewGuid();
            return (Guid)ViewState["MaDieuChinh"];
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (IsPostBack)
        {
            LaTaoMoi = SanPhamId == 0;
            KhoiPhucHienThi();
            CaiGiaoDien();
            return;
        }

        int id;
        bool coId = int.TryParse(Request.QueryString["id"], NumberStyles.None, CultureInfo.InvariantCulture, out id) && id > 0;
        if (!coId && !CoQuyen("sanpham.them"))
        {
            BaoLoi(KetQuaCatalog.ThongBao("khong_co_quyen"));
            ph_form.Visible = false;
            return;
        }

        try
        {
            NapDanhMuc();
            if (coId && !Nap(id))
            {
                BaoLoi(KetQuaCatalog.ThongBao("khong_tim_thay"));
                ph_form.Visible = false;
                return;
            }
        }
        catch (SqlException ex) { LoiHeThong(ex); ph_form.Visible = false; return; }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); ph_form.Visible = false; return; }

        HienThongBaoXong(Request.QueryString["ok"]);
        CaiGiaoDien();
    }

    protected void btn_luu_Click(object sender, EventArgs e)
    {
        YeuCauQuyen(LaTaoMoi ? "sanpham.them" : "sanpham.sua");
        if (!IsValid) return;

        decimal gia;
        string giaChu = new string((txt_gia.Text ?? "").Where(char.IsDigit).ToArray());
        bool giaDung = giaChu.Length > 0 && giaChu.Length <= 11 && decimal.TryParse(giaChu, NumberStyles.None, CultureInfo.InvariantCulture, out gia) && gia > 0;
        lbl_gia.Visible = !giaDung;
        lbl_gia.Text = giaDung ? "" : "Giá là số tiền lớn hơn 0 (vd. 28900000).";

        decimal carat = 0;
        string caratChu = (txt_carat.Text ?? "").Trim().Replace(',', '.');
        bool caratDung = caratChu == "" || (decimal.TryParse(caratChu, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out carat) && carat > 0 && carat < 10000);
        lbl_carat.Visible = !caratDung;
        lbl_carat.Text = caratDung ? "" : "Carat là số dương, vd. 1.02.";
        if (!giaDung || !caratDung) return;
        decimal.TryParse(giaChu, NumberStyles.None, CultureInfo.InvariantCulture, out gia);

        int danhMuc, loaiDa, tonBanDau;
        int.TryParse(ddl_danhmuc.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out danhMuc);
        bool coLoaiDa = int.TryParse(ddl_loaida.SelectedValue, NumberStyles.None, CultureInfo.InvariantCulture, out loaiDa) && loaiDa > 0;
        int.TryParse(txt_tonbandau.Text, NumberStyles.None, CultureInfo.InvariantCulture, out tonBanDau);

        var sp = new ThongTinSanPham
        {
            Id = LaTaoMoi ? (int?)null : SanPhamId,
            Ma = (txt_ma.Text ?? "").Trim().ToUpperInvariant(),
            DanhMucId = danhMuc,
            Ten = (txt_ten.Text ?? "").Trim(),
            LoaiHang = ddl_loaihang.SelectedValue == "da_roi" ? "da_roi" : "trang_suc",
            KieuDang = txt_kieudang.Text, ChatLieu = txt_chatlieu.Text, HamLuong = txt_hamluong.Text, KichCo = txt_kichco.Text,
            LoaiDaId = coLoaiDa ? (int?)loaiDa : null,
            Carat = caratChu == "" ? (decimal?)null : carat,
            KichThuoc = txt_kichthuoc.Text, HinhDang = txt_hinhdang.Text, NguonGoc = txt_nguongoc.Text, XuLy = txt_xuly.Text,
            ChungThu = txt_chungthu.Text,
            Gia = gia,
            QuanLyRiengLe = chk_riengle.Checked,
            TrangThai = ddl_trangthai.SelectedValue,
            NoiBat = chk_noibat.Checked
        };
        if (sp.LoaiHang == "da_roi" && (!sp.LoaiDaId.HasValue || !sp.Carat.HasValue))
        {
            BaoLoi("Đá rời cần chọn loại đá và nhập trọng lượng (carat).");
            return;
        }

        try
        {
            int? idSau;
            string ketQua = new DAO_QUAN_TRI_SAN_PHAM().Luu(sp, PhienBanDong, tonBanDau, NguoiDung.Id, Request.UserHostAddress, out idSau);
            if (ketQua == KetQuaCatalog.ThanhCong && idSau.HasValue)
            {
                ChuyenTrang("~/Admin/SanPhamSua.aspx?id=" + idSau.Value.ToString(CultureInfo.InvariantCulture) + "&ok=" + (LaTaoMoi ? "tao" : "luu"));
                return;
            }
            BaoLoi(KetQuaCatalog.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_dieuchinhton_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("sanpham.sua");
        if (LaTaoMoi) return;
        int soLuong;
        string lyDo = (txt_lydoton.Text ?? "").Trim();
        bool dung = int.TryParse(txt_soluongton.Text, NumberStyles.None, CultureInfo.InvariantCulture, out soLuong) && soLuong > 0 && soLuong <= 100000;
        string loi = !dung ? "Nhập số lượng từ 1 đến 100.000." : lyDo.Length < 3 ? "Ghi lý do điều chỉnh (ít nhất 3 ký tự)." : null;
        lbl_ton.Visible = loi != null;
        lbl_ton.Text = loi ?? "";
        if (loi != null) return;

        int chenhLech = ddl_huongton.SelectedValue == "-1" ? -soLuong : soLuong;
        try
        {
            int? tonSau;
            string ketQua = new DAO_QUAN_TRI_SAN_PHAM().DieuChinhTon(SanPhamId, chenhLech, lyDo, NguoiDung.Id, MaDieuChinh, Request.UserHostAddress, out tonSau);
            if (ketQua == KetQuaDonHang.ThanhCong || ketQua == KetQuaDonHang.DaTonTai)
            {
                VeLai("ton");
                return;
            }
            BaoLoi(ketQua == KetQuaDonHang.KhongHopLe
                ? "Không điều chỉnh được: tồn sau điều chỉnh không được thấp hơn số đang giữ cho đơn (món độc bản tối đa 1)."
                : KetQuaDonHang.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_taianh_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("sanpham.sua");
        if (LaTaoMoi) return;
        IList<HttpPostedFile> tep = fu_anh.HasFiles ? fu_anh.PostedFiles : new List<HttpPostedFile>();
        if (tep.Count == 0)
        {
            BaoLoi("Chọn ít nhất một ảnh để tải lên.");
            return;
        }
        if (tep.Count > SoTepToiDaMoiLan)
        {
            BaoLoi("Mỗi lần tải tối đa 8 ảnh.");
            return;
        }

        var loiTung = new List<string>();
        int daThem = 0;
        try
        {
            var dao = new DAO_QUAN_TRI_SAN_PHAM();
            foreach (HttpPostedFile f in tep)
            {
                string ten = System.IO.Path.GetFileName(f.FileName ?? "");
                if (f.ContentLength > TaiAnhSanPham.DungLuongToiDa)
                {
                    loiTung.Add(ten + ": ảnh lớn hơn 2 MB.");
                    continue;
                }
                byte[] duLieu = new byte[f.ContentLength];
                f.InputStream.Read(duLieu, 0, duLieu.Length);
                string loi;
                AnhDaChuanHoa anh = TaiAnhSanPham.XuLy(ten, duLieu, out loi);
                if (anh == null)
                {
                    loiTung.Add(ten + ": " + loi);
                    continue;
                }
                string ketQua = dao.ThemAnh(SanPhamId, anh, NguoiDung.Id, Request.UserHostAddress);
                if (ketQua == KetQuaCatalog.ThanhCong) daThem++;
                else loiTung.Add(ten + ": " + (ketQua == "da_ton_tai" ? "ảnh này đã có trong sản phẩm." : KetQuaCatalog.ThongBao(ketQua)));
                if (ketQua == "du_anh") break;
            }
        }
        catch (SqlException ex) { LoiHeThong(ex); return; }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); return; }

        if (loiTung.Count == 0)
        {
            VeLai("anh");
            return;
        }
        // Có tệp lỗi: hiện lý do từng tệp ngay tại đây (ảnh đạt đã được lưu).
        Nap(SanPhamId);
        BaoLoi(daThem > 0 ? "Đã thêm " + daThem + " ảnh. Một số tệp không được nhận:" : "Không tệp nào được nhận:");
        rpt_loianh.DataSource = loiTung;
        rpt_loianh.DataBind();
        CaiGiaoDien();
    }

    protected void rpt_anh_ItemCommand(object source, RepeaterCommandEventArgs e)
    {
        YeuCauQuyen("sanpham.sua");
        int anhId;
        string hanhDong = e.CommandName;
        if (!int.TryParse(Convert.ToString(e.CommandArgument), NumberStyles.None, CultureInfo.InvariantCulture, out anhId)
            || (hanhDong != "xoa" && hanhDong != "chinh" && hanhDong != "len" && hanhDong != "xuong"))
            throw new HttpException(400, "Yêu cầu không hợp lệ.");
        try
        {
            string ketQua = new DAO_QUAN_TRI_SAN_PHAM().ThaoTacAnh(anhId, hanhDong, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaCatalog.ThanhCong)
            {
                VeLai("anh");
                return;
            }
            BaoLoi(ketQua == "thieu_anh" ? "Sản phẩm đang bán phải còn ít nhất 3 ảnh. Thêm ảnh mới trước khi xóa, hoặc ẩn sản phẩm." : KetQuaCatalog.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    protected void btn_xoa_Click(object sender, EventArgs e)
    {
        YeuCauQuyen("sanpham.xoa");
        if (LaTaoMoi) return;
        try
        {
            string ketQua = new DAO_QUAN_TRI_SAN_PHAM().Xoa(SanPhamId, PhienBanDong, NguoiDung.Id, Request.UserHostAddress);
            if (ketQua == KetQuaCatalog.ThanhCong)
            {
                ChuyenTrang("~/Admin/SanPham.aspx?daxoa=1");
                return;
            }
            BaoLoi(KetQuaCatalog.ThongBao(ketQua));
        }
        catch (SqlException ex) { LoiHeThong(ex); }
        catch (ConfigurationErrorsException ex) { LoiHeThong(ex); }
    }

    private void NapDanhMuc()
    {
        DataSet ds = new DAO_QUAN_TRI_SAN_PHAM().DanhMucVaLoaiDa();
        ddl_danhmuc.Items.Clear();
        ddl_danhmuc.Items.Add(new ListItem("-- Chọn danh mục --", ""));
        foreach (DataRow r in ds.Tables[0].Rows)
            ddl_danhmuc.Items.Add(new ListItem((string)r["Ten"] + ((bool)r["HoatDong"] ? "" : " (đã tắt)"), Convert.ToString(r["Id"], CultureInfo.InvariantCulture)));
        ddl_loaida.DataSource = ds.Tables[1];
        ddl_loaida.DataTextField = "Ten";
        ddl_loaida.DataValueField = "Id";
        ddl_loaida.DataBind();
        ddl_loaida.Items.Insert(0, new ListItem("Không có / không áp dụng", ""));
    }

    private bool Nap(int id)
    {
        DataSet ds = new DAO_QUAN_TRI_SAN_PHAM().ChiTiet(id);
        if (ds.Tables[0].Rows.Count == 0) return false;
        DataRow r = ds.Tables[0].Rows[0];
        SanPhamId = id;
        LaTaoMoi = false;
        PhienBanDong = (byte[])r["RowVersion"];

        txt_ten.Text = (string)r["Ten"];
        txt_ma.Text = (string)r["Ma"];
        Chon(ddl_danhmuc, Convert.ToString(r["DanhMucId"], CultureInfo.InvariantCulture));
        Chon(ddl_loaihang, (string)r["LoaiHang"]);
        txt_gia.Text = Convert.ToDecimal(r["Gia"]).ToString("0", CultureInfo.InvariantCulture);
        Chon(ddl_trangthai, (string)r["TrangThai"]);
        chk_noibat.Checked = (bool)r["NoiBat"];
        chk_riengle.Checked = (bool)r["QuanLyRiengLe"];
        txt_kieudang.Text = HienThiSanPham.Chuoi(r["KieuDang"]);
        txt_chatlieu.Text = HienThiSanPham.Chuoi(r["ChatLieu"]);
        txt_hamluong.Text = HienThiSanPham.Chuoi(r["HamLuong"]);
        txt_kichco.Text = HienThiSanPham.Chuoi(r["KichCo"]);
        Chon(ddl_loaida, r["LoaiDaId"] == DBNull.Value ? "" : Convert.ToString(r["LoaiDaId"], CultureInfo.InvariantCulture));
        txt_carat.Text = r["Carat"] == DBNull.Value ? "" : Convert.ToDecimal(r["Carat"]).ToString("0.##", CultureInfo.InvariantCulture);
        txt_kichthuoc.Text = HienThiSanPham.Chuoi(r["KichThuoc"]);
        txt_hinhdang.Text = HienThiSanPham.Chuoi(r["HinhDang"]);
        txt_nguongoc.Text = HienThiSanPham.Chuoi(r["NguonGoc"]);
        txt_xuly.Text = HienThiSanPham.Chuoi(r["XuLy"]);
        txt_chungthu.Text = HienThiSanPham.Chuoi(r["ChungThu"]);

        // Cấp mã thao tác cho lần điều chỉnh kho ngay khi tải trang để nó nằm trong ViewState: gửi lại cùng biểu mẫu dùng lại mã này.
        if (!IsPostBack) ViewState["MaDieuChinh"] = Guid.NewGuid();
        lit_conban.Text = Convert.ToString(r["CoTheBan"], CultureInfo.InvariantCulture);
        lit_ton.Text = Convert.ToString(r["TonVatLy"], CultureInfo.InvariantCulture);
        lit_giu.Text = Convert.ToString(r["SoLuongGiu"], CultureInfo.InvariantCulture);

        DataTable anh = ds.Tables[1];
        SoAnh = anh.Rows.Count;
        rpt_anh.DataSource = anh;
        rpt_anh.DataBind();
        lit_soanh.Text = SoAnh + "/8";

        bool coLichSu = (bool)r["CoLichSu"];
        string trangThai = (string)r["TrangThai"];
        bool xoaDuoc = trangThai == "nhap" && (int)r["TonVatLy"] == 0 && (int)r["SoLuongGiu"] == 0 && !coLichSu;
        btn_xoa.Visible = xoaDuoc;
        lit_goiyxoa.Text = xoaDuoc
            ? "Sản phẩm nháp, tồn 0, chưa có đơn hay biến động kho: xóa được (dành cho bản ghi tạo nhầm hoặc tạo thử)."
            : "Chỉ xóa được sản phẩm nháp, tồn 0, chưa từng có đơn hay biến động kho. Sản phẩm này hãy ẩn hoặc chọn trạng thái Lưu trữ.";

        ViewState["Ten"] = (string)r["Ten"];
        ViewState["Ma"] = (string)r["Ma"];
        ViewState["TrangThai"] = trangThai;
        ViewState["SoAnh"] = SoAnh;
        ViewState["MoTa"] = HienThiSanPham.Chuoi(r["MoTa"]);
        KhoiPhucHienThi();
        return true;
    }

    private void KhoiPhucHienThi()
    {
        TenHienThi = ViewState["Ten"] as string ?? "";
        MaHienThi = ViewState["Ma"] as string ?? "";
        DangBan = (ViewState["TrangThai"] as string) == "hien_thi";
        SoAnh = ViewState["SoAnh"] is int ? (int)ViewState["SoAnh"] : 0;
        UrlCuaHang = HienThiSanPham.UrlChiTiet(MaHienThi);
        UrlMoTa = ResolveUrl("~/Admin/MoTaSanPham.aspx?id=" + SanPhamId.ToString(CultureInfo.InvariantCulture));
        MoTaHtml = HtmlAnToan.TuMoTa(ViewState["MoTa"] as string);
        if (TenHienThi != "") Title = TenHienThi + " | Quản trị GemWorld";
    }

    private void CaiGiaoDien()
    {
        btn_luu.Text = LaTaoMoi ? "Tạo sản phẩm" : "Lưu thay đổi";
        ph_tonbandau.Visible = LaTaoMoi;
        ph_ben.Visible = !LaTaoMoi;
        ph_mota.Visible = !LaTaoMoi;
        // Khi tạo mới chưa có ảnh nên chưa thể bán; lưu trữ cần quyền xóa.
        ListItem banNgay = ddl_trangthai.Items.FindByValue("hien_thi");
        if (banNgay != null) banNgay.Enabled = !LaTaoMoi;
        ListItem luuTru = ddl_trangthai.Items.FindByValue("luu_tru");
        if (luuTru != null) luuTru.Enabled = !LaTaoMoi && (CoQuyen("sanpham.xoa") || (ViewState["TrangThai"] as string) == "luu_tru");
        txt_tonbandau.ReadOnly = !LaTaoMoi;
    }

    private void HienThongBaoXong(string ma)
    {
        string noiDung;
        switch (ma)
        {
            case "tao": noiDung = "Đã tạo sản phẩm ở trạng thái nháp. Thêm ít nhất 3 ảnh rồi chuyển sang Đang bán."; break;
            case "luu": noiDung = "Đã lưu thay đổi."; break;
            case "ton": noiDung = "Đã ghi điều chỉnh tồn kho."; break;
            case "anh": noiDung = "Đã cập nhật ảnh."; break;
            default: return;
        }
        lit_thanhcong.Text = noiDung;
        pnl_thanhcong.Visible = true;
    }

    private void VeLai(string ma)
    {
        ChuyenTrang("~/Admin/SanPhamSua.aspx?id=" + SanPhamId.ToString(CultureInfo.InvariantCulture) + "&ok=" + ma);
    }

    private static void Chon(DropDownList ddl, string giaTri)
    {
        if (ddl.Items.FindByValue(giaTri) != null) ddl.SelectedValue = giaTri;
    }

    private void BaoLoi(string thongBao)
    {
        lit_loi.Text = thongBao;
        pnl_loi.Visible = true;
    }

    private void LoiHeThong(Exception ex)
    {
        Trace.Warn("SanPham", "Không xử lý được sản phẩm.", ex);
        BaoLoi("Hệ thống đang bận, chưa thực hiện được. Vui lòng thử lại sau ít phút.");
    }
}
