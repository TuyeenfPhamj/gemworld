using System.Data;
using System.Data.SqlClient;

/// <summary>
/// Đọc catalog cho trang khách: danh mục, loại đá, bảng giá và chi tiết sản phẩm. Không thay đổi tồn kho.
/// </summary>
public class DAO_SAN_PHAM : DAO_CoSo
{
    /// <summary>Danh mục đang hoạt động: Id, Ma, Ten, MoTa, SoSanPham, AnhDaiDien.</summary>
    public DataTable DanhSachDanhMuc()
    {
        return DocDuLieu("dbo.sp_DanhMuc_DanhSachCongKhai").Tables[0];
    }

    /// <summary>Loại đá đang hoạt động kèm số sản phẩm (trong danh mục đang lọc nếu có).</summary>
    public DataTable DanhSachLoaiDa(string danhMucMa)
    {
        return DocDuLieu("dbo.sp_LoaiDa_DanhSachCongKhai",
            ThamSoChuoi("@DanhMucMa", SqlDbType.VarChar, 30, danhMucMa)).Tables[0];
    }

    /// <summary>
    /// Bảng giá theo bộ lọc. Tables[0]: Tong, Trang, SoTrang. Tables[1]: các dòng sản phẩm của trang.
    /// </summary>
    public DataSet DanhSach(BoLocSanPham loc, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_SanPham_DanhSach",
            new SqlParameter("@TuKhoa", SqlDbType.NVarChar, 100) { Value = loc.TuKhoa },
            ThamSoChuoi("@DanhMucMa", SqlDbType.VarChar, 30, loc.DanhMuc),
            ThamSoChuoi("@LoaiDaMa", SqlDbType.VarChar, 30, loc.LoaiDa),
            ThamSoTien("@GiaTu", loc.GiaTu),
            ThamSoTien("@GiaDen", loc.GiaDen),
            new SqlParameter("@ConHang", SqlDbType.Bit) { Value = loc.ConHang },
            new SqlParameter("@NoiBat", SqlDbType.Bit) { Value = System.DBNull.Value },
            new SqlParameter("@SapXep", SqlDbType.VarChar, 10) { Value = loc.SapXep },
            new SqlParameter("@Trang", SqlDbType.Int) { Value = loc.Trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    /// <summary>Sản phẩm nổi bật cho trang chủ, ưu tiên hàng còn bán.</summary>
    public DataTable NoiBat(int soLuong)
    {
        return DocDuLieu("dbo.sp_SanPham_DanhSach",
            new SqlParameter("@NoiBat", SqlDbType.Bit) { Value = true },
            new SqlParameter("@SapXep", SqlDbType.VarChar, 10) { Value = "noi_bat" },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = soLuong }).Tables[1];
    }

    /// <summary>Nội dung một ảnh của sản phẩm đang hiển thị; null nếu không có hoặc sản phẩm không công khai.</summary>
    public AnhNhiPhan DocAnhCongKhai(int id)
    {
        using (SqlConnection ketNoi = TaoKetNoi())
        using (SqlCommand lenh = TaoLenh(ketNoi, "dbo.sp_AnhSanPham_DocCongKhai"))
        {
            lenh.Parameters.Add(new SqlParameter("@Id", SqlDbType.Int) { Value = id });
            ketNoi.Open();
            using (SqlDataReader doc = lenh.ExecuteReader(CommandBehavior.SingleRow))
            {
                if (!doc.Read()) return null;
                return new AnhNhiPhan
                {
                    NoiDung = (byte[])doc["NoiDung"],
                    KieuNoiDung = (string)doc["KieuNoiDung"],
                    MaBam = ((string)doc["MaBam"]).Trim()
                };
            }
        }
    }

    /// <summary>
    /// Chi tiết theo mã. Tables[0]: sản phẩm (rỗng nếu không tồn tại hoặc không hiển thị),
    /// Tables[1]: ảnh, Tables[2]: sản phẩm liên quan.
    /// </summary>
    public DataSet ChiTiet(string ma)
    {
        return DocDuLieu("dbo.sp_SanPham_ChiTiet",
            new SqlParameter("@Ma", SqlDbType.VarChar, 30) { Value = ma });
    }
}

/// <summary>Nội dung ảnh đọc từ database.</summary>
public class AnhNhiPhan
{
    public byte[] NoiDung { get; set; }
    public string KieuNoiDung { get; set; }
    public string MaBam { get; set; }
}
