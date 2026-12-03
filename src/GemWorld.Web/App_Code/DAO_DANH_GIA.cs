using System;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text;
using System.Web;

/// <summary>
/// Đánh giá sản phẩm (F08, procedure 020). Đọc công khai chỉ trả bài đã duyệt; quyền ghi kiểm tra lại trong SQL
/// (danhgia.duyet cho nhân viên duyệt/ẩn; thêm/sửa/xóa chỉ quản trị viên).
/// </summary>
public class DAO_DANH_GIA : DAO_CoSo
{
    /// <summary>Tables[0]: SoDanhGia, DiemTrungBinh, Sao1..Sao5, Trang, SoTrang. Tables[1]: bài đã duyệt của trang.</summary>
    public DataSet CongKhai(int sanPhamId, int trang, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_DanhGia_CongKhai",
            new SqlParameter("@SanPhamId", SqlDbType.Int) { Value = sanPhamId },
            new SqlParameter("@Trang", SqlDbType.Int) { Value = trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    /// <summary>Tables[0]: Tong, Trang, SoTrang. Tables[1]: bài của trang. Tables[2]: TrangThai, SoBai.</summary>
    public DataSet DanhSach(string tuKhoa, string trangThai, int? soSao, string nguon, int? sanPhamId, int trang, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_QuanTriDanhGia_DanhSach",
            ThamSoChuoi("@TuKhoa", SqlDbType.NVarChar, 60, tuKhoa),
            ThamSoChuoi("@TrangThai", SqlDbType.VarChar, 10, trangThai),
            new SqlParameter("@SoSao", SqlDbType.TinyInt) { Value = soSao.HasValue ? (object)soSao.Value : DBNull.Value },
            ThamSoChuoi("@Nguon", SqlDbType.VarChar, 12, nguon),
            new SqlParameter("@SanPhamId", SqlDbType.Int) { Value = sanPhamId.HasValue ? (object)sanPhamId.Value : DBNull.Value },
            new SqlParameter("@Trang", SqlDbType.Int) { Value = trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    public DataRow ChiTiet(int id)
    {
        DataTable t = DocDuLieu("dbo.sp_QuanTriDanhGia_ChiTiet", new SqlParameter("@Id", SqlDbType.Int) { Value = id }).Tables[0];
        return t.Rows.Count == 0 ? null : t.Rows[0];
    }

    /// <summary>Id, Ten ("Mã · Tên") của sản phẩm chưa lưu trữ, để chọn khi nhập đánh giá.</summary>
    public DataTable SanPham()
    {
        return DocDuLieu("dbo.sp_QuanTriDanhGia_SanPham").Tables[0];
    }

    /// <summary>Thêm (<see cref="ThongTinDanhGia.Id"/> null) hoặc sửa. Trả mã kết quả; <paramref name="idSau"/> là Id bài.</summary>
    public string Luu(ThongTinDanhGia dg, byte[] rowVersion, int nguoiId, string diaChiIp, out int? idSau)
    {
        DataRow r = DocDuLieu("dbo.sp_QuanTriDanhGia_Luu",
            new SqlParameter("@Id", SqlDbType.Int) { Value = dg.Id.HasValue ? (object)dg.Id.Value : DBNull.Value },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@SanPhamId", SqlDbType.Int) { Value = dg.SanPhamId },
            ThamSoChuoi("@MaDonHang", SqlDbType.VarChar, 12, dg.MaDonHang),
            new SqlParameter("@TenNguoiGui", SqlDbType.NVarChar, 60) { Value = dg.TenNguoiGui ?? "" },
            new SqlParameter("@SoSao", SqlDbType.TinyInt) { Value = dg.SoSao },
            new SqlParameter("@NoiDung", SqlDbType.NVarChar, 1000) { Value = dg.NoiDung ?? "" },
            ThamSoChuoi("@PhanHoiCuaHang", SqlDbType.NVarChar, 500, dg.PhanHoiCuaHang),
            new SqlParameter("@NgayDanhGia", SqlDbType.Date) { Value = dg.NgayDanhGia.Date },
            new SqlParameter("@TrangThai", SqlDbType.VarChar, 10) { Value = dg.TrangThai },
            ThamSoChuoi("@LyDoSua", SqlDbType.NVarChar, 300, dg.LyDoSua),
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        idSau = r["Id"] == DBNull.Value ? (int?)null : (int)r["Id"];
        return (string)r["KetQua"];
    }

    /// <summary>Duyệt (da_duyet) hoặc ẩn (an). <paramref name="trangThaiCu"/>: trạng thái người dùng đang thấy.</summary>
    public string DoiTrangThai(int id, string trangThaiCu, string trangThaiMoi, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriDanhGia_DoiTrangThai",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@TrangThaiCu", SqlDbType.VarChar, 10) { Value = trangThaiCu ?? "" },
            new SqlParameter("@TrangThaiMoi", SqlDbType.VarChar, 10) { Value = trangThaiMoi ?? "" },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    public string Xoa(int id, byte[] rowVersion, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriDanhGia_Xoa",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }
}

/// <summary>Các trường của biểu mẫu đánh giá quản trị.</summary>
public class ThongTinDanhGia
{
    public int? Id { get; set; }
    public int SanPhamId { get; set; }
    public string MaDonHang { get; set; }
    public string TenNguoiGui { get; set; }
    public byte SoSao { get; set; }
    public string NoiDung { get; set; }
    public string PhanHoiCuaHang { get; set; }
    public DateTime NgayDanhGia { get; set; }
    public string TrangThai { get; set; }
    public string LyDoSua { get; set; }
}

/// <summary>Mã kết quả đánh giá và lời nhắn tiếng Việt.</summary>
public static class KetQuaDanhGia
{
    public const string ThanhCong = "thanh_cong";

    public static string ThongBao(string ketQua)
    {
        switch (ketQua)
        {
            case "da_ton_tai": return "Đánh giá đã ở trạng thái này, không cần thao tác lại.";
            case "khong_co_quyen": return "Tài khoản của bạn không có quyền thực hiện thao tác này.";
            case "khong_tim_thay": return "Không tìm thấy đánh giá, có thể đã bị xóa.";
            case "xung_dot": return "Đánh giá vừa được người khác cập nhật. Tải lại trang để xem thông tin mới nhất.";
            case "co_lich_su": return "Đánh giá gắn với đơn khách đã mua nên không xóa được. Bạn có thể ẩn đánh giá.";
            case "thieu_ly_do": return "Bạn đã sửa tên, số sao, nội dung hoặc sản phẩm của đánh giá. Ghi lý do chỉnh sửa để lưu vào nhật ký.";
            case "don_khong_hop_le": return "Không tìm thấy đơn đã giao hoặc hoàn thành có sản phẩm này với mã đơn đã nhập.";
            case "don_da_danh_gia": return "Sản phẩm trong đơn này đã có đánh giá khác.";
            default: return "Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.";
        }
    }
}

/// <summary>Hiển thị đánh giá: sao, điểm, tên trạng thái/nguồn, nội dung nhiều dòng.</summary>
public static class HienThiDanhGia
{
    /// <summary>5 ngôi sao (đặc theo số sao làm tròn), kèm chữ cho trình đọc màn hình.</summary>
    public static string Sao(object soSao)
    {
        decimal diem = soSao == null || soSao == DBNull.Value ? 0 : Convert.ToDecimal(soSao);
        int dac = (int)Math.Round(diem, MidpointRounding.AwayFromZero);
        var sb = new StringBuilder("<span class=\"stars\" role=\"img\" aria-label=\"");
        sb.Append(Diem(diem)).Append(" trên 5 sao\">");
        for (int i = 1; i <= 5; i++)
            sb.Append(BieuTuong.Svg("star", i <= dac ? "star-on" : "star-off"));
        return sb.Append("</span>").ToString();
    }

    /// <summary>4.6 → "4,6"; số nguyên → "5".</summary>
    public static string Diem(object diem)
    {
        decimal d = diem == null || diem == DBNull.Value ? 0 : Convert.ToDecimal(diem);
        return d.ToString(d == Math.Floor(d) ? "0" : "0.0", CultureInfo.GetCultureInfo("vi-VN"));
    }

    /// <summary>Điểm trung bình luôn một chữ số thập phân: 4 → "4,0", 4.55 → "4,6".</summary>
    public static string DiemTrungBinh(object diem)
    {
        decimal d = diem == null || diem == DBNull.Value ? 0 : Convert.ToDecimal(diem);
        return d.ToString("0.0", CultureInfo.GetCultureInfo("vi-VN"));
    }

    public static string Ngay(object utc)
    {
        if (utc == null || utc == DBNull.Value) return "";
        DateTime gio = TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(Convert.ToDateTime(utc), DateTimeKind.Utc),
            TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time"));
        return gio.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);
    }

    /// <summary>Văn bản thuần của khách: mã hóa HTML rồi giữ xuống dòng.</summary>
    public static string VanBan(object s)
    {
        return HttpUtility.HtmlEncode(Convert.ToString(s)).Replace("\r\n", "\n").Replace("\n", "<br />");
    }

    public static string TenTrangThai(object tt)
    {
        switch (Convert.ToString(tt))
        {
            case "cho_duyet": return "Chờ duyệt";
            case "da_duyet": return "Đang hiển thị";
            case "an": return "Đã ẩn";
            default: return Convert.ToString(tt);
        }
    }

    public static string NhanTrangThai(object tt)
    {
        string lop = Convert.ToString(tt) == "da_duyet" ? "badge-success" : Convert.ToString(tt) == "cho_duyet" ? "badge-warning" : "badge-muted";
        return "<span class=\"badge " + lop + "\">" + TenTrangThai(tt) + "</span>";
    }

    public static string TenNguon(object nguon)
    {
        return Convert.ToString(nguon) == "du_lieu_mau" ? "Dữ liệu mẫu" : "Cửa hàng nhập";
    }
}
