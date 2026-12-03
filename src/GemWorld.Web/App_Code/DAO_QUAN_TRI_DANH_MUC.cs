using System;
using System.Data;
using System.Data.SqlClient;

/// <summary>Quản trị danh mục (F05). Procedure kiểm tra quyền danhmuc.them/sua/xoa, mã duy nhất và RowVersion.</summary>
public class DAO_QUAN_TRI_DANH_MUC : DAO_CoSo
{
    /// <summary>Tables[0]: Tong, Trang, SoTrang. Tables[1]: danh mục của trang kèm SoSanPham, SoDangBan.</summary>
    public DataSet DanhSach(string tuKhoa, bool? hoatDong, int trang, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_QuanTriDanhMuc_DanhSach",
            ThamSoChuoi("@TuKhoa", SqlDbType.NVarChar, 100, tuKhoa),
            new SqlParameter("@HoatDong", SqlDbType.Bit) { Value = hoatDong.HasValue ? (object)hoatDong.Value : DBNull.Value },
            new SqlParameter("@Trang", SqlDbType.Int) { Value = trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    public DataRow ChiTiet(int id)
    {
        DataTable bang = DocDuLieu("dbo.sp_QuanTriDanhMuc_ChiTiet",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id }).Tables[0];
        return bang.Rows.Count == 0 ? null : bang.Rows[0];
    }

    /// <summary>Thêm (<paramref name="id"/> null) hoặc sửa. Trả mã kết quả; <paramref name="idSau"/> là Id danh mục.</summary>
    public string Luu(int? id, byte[] rowVersion, string ma, string ten, string moTa, int thuTu, bool hoatDong,
        int nguoiId, string diaChiIp, out int? idSau)
    {
        DataRow r = DocDuLieu("dbo.sp_QuanTriDanhMuc_Luu",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id.HasValue ? (object)id.Value : DBNull.Value },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@Ma", SqlDbType.VarChar, 30) { Value = ma },
            new SqlParameter("@Ten", SqlDbType.NVarChar, 60) { Value = ten },
            new SqlParameter("@MoTa", SqlDbType.NVarChar, 300) { Value = moTa ?? "" },
            new SqlParameter("@ThuTu", SqlDbType.Int) { Value = thuTu },
            new SqlParameter("@HoatDong", SqlDbType.Bit) { Value = hoatDong },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        idSau = r["Id"] == DBNull.Value ? (int?)null : (int)r["Id"];
        return (string)r["KetQua"];
    }

    public string Xoa(int id, byte[] rowVersion, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriDanhMuc_Xoa",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }
}

/// <summary>Số liệu bảng điều khiển (procedure 024).</summary>
public class DAO_TONG_QUAN : DAO_CoSo
{
    /// <summary>Tables[0]: chỉ số; Tables[1]: đơn mới nhất; Tables[2]: sản phẩm sắp hết/hết hàng.</summary>
    public DataSet Doc()
    {
        return DocDuLieu("dbo.sp_QuanTri_TongQuan");
    }
}

/// <summary>Mã kết quả quản trị catalog (danh mục, sản phẩm, ảnh) và lời nhắn tiếng Việt.</summary>
public static class KetQuaCatalog
{
    public const string ThanhCong = "thanh_cong";

    public static string ThongBao(string ketQua)
    {
        switch (ketQua)
        {
            case "da_ton_tai": return "Mã này đã được dùng. Hãy chọn mã khác.";
            case "khong_co_quyen": return "Tài khoản của bạn không có quyền thực hiện thao tác này.";
            case "khong_tim_thay": return "Không tìm thấy bản ghi, có thể đã bị xóa.";
            case "xung_dot": return "Bản ghi vừa được người khác cập nhật. Tải lại trang để xem thông tin mới nhất rồi thao tác lại.";
            case "co_san_pham": return "Danh mục đang có sản phẩm nên không xóa được. Chuyển sản phẩm sang danh mục khác hoặc tắt danh mục.";
            case "co_lich_su": return "Sản phẩm đã có đơn hàng, tồn kho hoặc đang hiển thị nên không xóa được. Bạn có thể ẩn hoặc lưu trữ sản phẩm.";
            case "thieu_anh": return "Sản phẩm cần ít nhất 3 ảnh để hiển thị trên cửa hàng.";
            case "du_anh": return "Mỗi sản phẩm tối đa 8 ảnh. Xóa bớt ảnh cũ trước khi thêm.";
            default: return "Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.";
        }
    }
}
