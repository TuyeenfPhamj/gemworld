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
