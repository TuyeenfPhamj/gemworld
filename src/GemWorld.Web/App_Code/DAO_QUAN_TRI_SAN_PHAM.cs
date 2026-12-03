using System;
using System.Data;
using System.Data.SqlClient;

/// <summary>
/// Thao tác quản trị trên sản phẩm. Trang gọi PhanQuyen trước; DAO chỉ chuyển tham số có kiểu cho procedure.
/// </summary>
public class DAO_QUAN_TRI_SAN_PHAM : DAO_CoSo
{
    /// <summary>Độ dài tối đa của SAN_PHAM.MoTa (nvarchar(4000)).</summary>
    public const int DoDaiMoTaToiDa = 4000;

    /// <summary>Tables[0]: Tong, Trang, SoTrang. Tables[1]: sản phẩm của trang (giá, tồn, giữ, số ảnh, ảnh chính).</summary>
    public DataSet DanhSach(string tuKhoa, int? danhMucId, string trangThai, string tonKho, int trang, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_QuanTriSanPham_DanhSach",
            ThamSoChuoi("@TuKhoa", SqlDbType.NVarChar, 100, tuKhoa),
            new SqlParameter("@DanhMucId", SqlDbType.Int) { Value = danhMucId.HasValue ? (object)danhMucId.Value : DBNull.Value },
            ThamSoChuoi("@TrangThai", SqlDbType.VarChar, 10, trangThai),
            ThamSoChuoi("@TonKho", SqlDbType.VarChar, 10, tonKho),
            new SqlParameter("@Trang", SqlDbType.Int) { Value = trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    /// <summary>Tables[0]: sản phẩm (kèm RowVersion, CoTheBan, CoLichSu); Tables[1]: ảnh theo thứ tự (không có nội dung).</summary>
    public DataSet ChiTiet(int id)
    {
        return DocDuLieu("dbo.sp_QuanTriSanPham_ChiTiet", new SqlParameter("@Id", SqlDbType.Int) { Value = id });
    }

    /// <summary>Tables[0]: danh mục (Id, Ma, Ten, HoatDong); Tables[1]: loại đá đang dùng (Id, Ma, Ten).</summary>
    public DataSet DanhMucVaLoaiDa()
    {
        return DocDuLieu("dbo.sp_QuanTriDanhMuc_DanhSachChon");
    }

    /// <summary>Thêm (sp.Id null) hoặc sửa sản phẩm. Trả mã kết quả; <paramref name="idSau"/> là Id sản phẩm.</summary>
    public string Luu(ThongTinSanPham sp, byte[] rowVersion, int tonBanDau, int nguoiId, string diaChiIp, out int? idSau)
    {
        DataRow r = DocDuLieu("dbo.sp_QuanTriSanPham_Luu",
            new SqlParameter("@Id", SqlDbType.Int) { Value = sp.Id.HasValue ? (object)sp.Id.Value : DBNull.Value },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@Ma", SqlDbType.VarChar, 30) { Value = sp.Ma },
            new SqlParameter("@DanhMucId", SqlDbType.Int) { Value = sp.DanhMucId },
            new SqlParameter("@Ten", SqlDbType.NVarChar, 120) { Value = sp.Ten },
            new SqlParameter("@LoaiHang", SqlDbType.VarChar, 10) { Value = sp.LoaiHang },
            ThamSoChuoi("@KieuDang", SqlDbType.NVarChar, 60, sp.KieuDang),
            ThamSoChuoi("@ChatLieu", SqlDbType.NVarChar, 60, sp.ChatLieu),
            ThamSoChuoi("@HamLuong", SqlDbType.NVarChar, 30, sp.HamLuong),
            ThamSoChuoi("@KichCo", SqlDbType.NVarChar, 60, sp.KichCo),
            new SqlParameter("@LoaiDaId", SqlDbType.Int) { Value = sp.LoaiDaId.HasValue ? (object)sp.LoaiDaId.Value : DBNull.Value },
            new SqlParameter("@Carat", SqlDbType.Decimal) { Precision = 6, Scale = 2, Value = sp.Carat.HasValue ? (object)sp.Carat.Value : DBNull.Value },
            ThamSoChuoi("@KichThuoc", SqlDbType.NVarChar, 60, sp.KichThuoc),
            ThamSoChuoi("@HinhDang", SqlDbType.NVarChar, 40, sp.HinhDang),
            ThamSoChuoi("@NguonGoc", SqlDbType.NVarChar, 60, sp.NguonGoc),
            ThamSoChuoi("@XuLy", SqlDbType.NVarChar, 60, sp.XuLy),
            ThamSoChuoi("@ChungThu", SqlDbType.NVarChar, 120, sp.ChungThu),
            ThamSoTien("@Gia", sp.Gia),
            new SqlParameter("@QuanLyRiengLe", SqlDbType.Bit) { Value = sp.QuanLyRiengLe },
            new SqlParameter("@TrangThai", SqlDbType.VarChar, 10) { Value = sp.TrangThai },
            new SqlParameter("@NoiBat", SqlDbType.Bit) { Value = sp.NoiBat },
            new SqlParameter("@TonBanDau", SqlDbType.Int) { Value = tonBanDau },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        idSau = r["Id"] == DBNull.Value ? (int?)null : (int)r["Id"];
        return (string)r["KetQua"];
    }

    public string Xoa(int id, byte[] rowVersion, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriSanPham_Xoa",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Lưu ảnh đã chuẩn hóa (<see cref="TaiAnhSanPham"/>) vào ANH_SAN_PHAM.</summary>
    public string ThemAnh(int sanPhamId, AnhDaChuanHoa anh, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriAnh_Them",
            new SqlParameter("@SanPhamId", SqlDbType.Int) { Value = sanPhamId },
            new SqlParameter("@NoiDung", SqlDbType.VarBinary, -1) { Value = anh.NoiDung },
            new SqlParameter("@KieuNoiDung", SqlDbType.VarChar, 20) { Value = anh.KieuNoiDung },
            new SqlParameter("@Rong", SqlDbType.Int) { Value = anh.Rong },
            new SqlParameter("@Cao", SqlDbType.Int) { Value = anh.Cao },
            new SqlParameter("@MaBam", SqlDbType.Char, 64) { Value = anh.MaBam },
            new SqlParameter("@MoTaAnh", SqlDbType.NVarChar, 150) { Value = DBNull.Value },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Nội dung ảnh cho khu quản trị (mọi trạng thái sản phẩm); null nếu không có.</summary>
    public AnhNhiPhan DocAnh(int id)
    {
        DataTable bang = DocDuLieu("dbo.sp_QuanTriAnh_Doc", new SqlParameter("@Id", SqlDbType.Int) { Value = id }).Tables[0];
        if (bang.Rows.Count == 0) return null;
        DataRow r = bang.Rows[0];
        return new AnhNhiPhan { NoiDung = (byte[])r["NoiDung"], KieuNoiDung = (string)r["KieuNoiDung"], MaBam = ((string)r["MaBam"]).Trim() };
    }

    /// <summary><paramref name="hanhDong"/>: xoa | chinh | len | xuong.</summary>
    public string ThaoTacAnh(int anhId, string hanhDong, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriAnh_ThaoTac",
            new SqlParameter("@AnhId", SqlDbType.Int) { Value = anhId },
            new SqlParameter("@HanhDong", SqlDbType.VarChar, 6) { Value = hanhDong },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Danh sách chọn sản phẩm: Id, Ma, Ten, TenDanhMuc, TrangThai (trừ hàng lưu trữ).</summary>
    public DataTable DanhSachChon()
    {
        return DocDuLieu("dbo.sp_QuanTri_SanPham_DanhSachChon").Tables[0];
    }

    /// <summary>Mô tả hiện tại kèm RowVersion; null nếu sản phẩm không tồn tại hoặc đã lưu trữ.</summary>
    public DataRow DocMoTa(int id)
    {
        DataTable bang = DocDuLieu("dbo.sp_QuanTri_SanPham_DocMoTa",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id }).Tables[0];
        return bang.Rows.Count == 0 ? null : bang.Rows[0];
    }

    /// <summary>
    /// Lưu mô tả đã lọc qua HtmlAnToan. Trả false khi sản phẩm vừa được người khác sửa (RowVersion đổi) hoặc đã lưu trữ.
    /// </summary>
    public bool CapNhatMoTa(int id, byte[] rowVersion, string moTaDaLoc, int nguoiId, string diaChiIp)
    {
        if (rowVersion == null || rowVersion.Length != 8)
            throw new ArgumentException("RowVersion không hợp lệ.", "rowVersion");
        if (moTaDaLoc != null && moTaDaLoc.Length > DoDaiMoTaToiDa)
            throw new ArgumentException("Mô tả vượt quá độ dài cho phép.", "moTaDaLoc");

        object ketQua = GiaTriDau("dbo.sp_QuanTri_SanPham_CapNhatMoTa",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = rowVersion },
            new SqlParameter("@MoTa", SqlDbType.NVarChar, DoDaiMoTaToiDa) { Value = moTaDaLoc ?? "" },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
        return Convert.ToInt32(ketQua) == 1;
    }

    /// <summary>
    /// Điều chỉnh tồn vật lý (nhập hàng, kiểm kê) qua hợp đồng kho F04: ghi sổ biến động, không cho thấp hơn lượng giữ.
    /// Trả mã kết quả <see cref="KetQuaDonHang"/>; <paramref name="tonSau"/> là tồn vật lý sau khi điều chỉnh.
    /// </summary>
    public string DieuChinhTon(int sanPhamId, int chenhLech, string lyDo, int nguoiId, Guid maThaoTac, string diaChiIp, out int? tonSau)
    {
        DataRow r = DocDuLieu("dbo.sp_SanPham_DieuChinhTon",
            new SqlParameter("@SanPhamId", SqlDbType.Int) { Value = sanPhamId },
            new SqlParameter("@ChenhLech", SqlDbType.Int) { Value = chenhLech },
            ThamSoChuoi("@LyDo", SqlDbType.NVarChar, 300, lyDo),
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            new SqlParameter("@MaThaoTac", SqlDbType.UniqueIdentifier) { Value = maThaoTac },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        tonSau = r["TonVatLy"] == DBNull.Value ? (int?)null : (int)r["TonVatLy"];
        return (string)r["KetQua"];
    }
}
