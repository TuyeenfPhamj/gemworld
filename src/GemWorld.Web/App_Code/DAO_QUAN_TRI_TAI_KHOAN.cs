using System;
using System.Data;
using System.Data.SqlClient;

/// <summary>
/// Quản trị tài khoản (F06). Trang kiểm tra quyền taikhoan.quanly; procedure kiểm tra lại quyền, admin cuối,
/// thao tác lên chính mình và phiên bản dòng. Mật khẩu chỉ đi vào đây dưới dạng mã băm BCrypt.
/// Mã kết quả xem <see cref="KetQuaTaiKhoan"/>.
/// </summary>
public class DAO_QUAN_TRI_TAI_KHOAN : DAO_CoSo
{
    /// <summary>Tables[0]: Tong, Trang, SoTrang. Tables[1]: dòng của trang (không có mã băm).</summary>
    public DataSet DanhSach(string tuKhoa, string vaiTro, string trangThai, int trang, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_QuanTriTaiKhoan_DanhSach",
            ThamSoChuoi("@TuKhoa", SqlDbType.NVarChar, 100, tuKhoa),
            ThamSoChuoi("@VaiTro", SqlDbType.VarChar, 10, vaiTro),
            ThamSoChuoi("@TrangThai", SqlDbType.VarChar, 10, trangThai),
            new SqlParameter("@Trang", SqlDbType.Int) { Value = trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    /// <summary>Một tài khoản kèm RowVersion, CoLichSu, SoAdminHoatDong; null nếu không có.</summary>
    public DataRow ChiTiet(int id)
    {
        DataTable bang = DocDuLieu("dbo.sp_QuanTriTaiKhoan_ChiTiet",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id }).Tables[0];
        return bang.Rows.Count == 0 ? null : bang.Rows[0];
    }

    public string Tao(string tenDangNhap, string hoTen, string email, string dienThoai, string matKhauBam, string vaiTro,
        int nguoiId, string diaChiIp, out int? id)
    {
        DataRow r = DocDuLieu("dbo.sp_QuanTriTaiKhoan_Tao",
            new SqlParameter("@TenDangNhap", SqlDbType.VarChar, 50) { Value = tenDangNhap },
            new SqlParameter("@HoTen", SqlDbType.NVarChar, 100) { Value = hoTen },
            ThamSoChuoi("@Email", SqlDbType.NVarChar, 254, email),
            ThamSoChuoi("@DienThoai", SqlDbType.VarChar, 15, dienThoai),
            new SqlParameter("@MatKhauBam", SqlDbType.VarChar, 100) { Value = matKhauBam },
            new SqlParameter("@VaiTro", SqlDbType.VarChar, 10) { Value = vaiTro },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        id = r["Id"] == DBNull.Value ? (int?)null : (int)r["Id"];
        return (string)r["KetQua"];
    }

    public string CapNhat(int id, byte[] rowVersion, string hoTen, string email, string dienThoai, string vaiTro, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriTaiKhoan_CapNhat",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = rowVersion },
            new SqlParameter("@HoTen", SqlDbType.NVarChar, 100) { Value = hoTen },
            ThamSoChuoi("@Email", SqlDbType.NVarChar, 254, email),
            ThamSoChuoi("@DienThoai", SqlDbType.VarChar, 15, dienThoai),
            new SqlParameter("@VaiTro", SqlDbType.VarChar, 10) { Value = vaiTro },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    public string DatMatKhau(int id, string matKhauBam, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriTaiKhoan_DatMatKhau",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@MatKhauBam", SqlDbType.VarChar, 100) { Value = matKhauBam },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary><paramref name="hanhDong"/>: khoa | mo | luu_tru | khoi_phuc.</summary>
    public string DatTrangThai(int id, byte[] rowVersion, string hanhDong, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriTaiKhoan_DatTrangThai",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = rowVersion },
            new SqlParameter("@HanhDong", SqlDbType.VarChar, 10) { Value = hanhDong },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    public string Xoa(int id, byte[] rowVersion, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_QuanTriTaiKhoan_Xoa",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = rowVersion },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }
}

/// <summary>Mã kết quả quản trị tài khoản và lời nhắn tiếng Việt.</summary>
public static class KetQuaTaiKhoan
{
    public const string ThanhCong = "thanh_cong";

    public static string ThongBao(string ketQua)
    {
        switch (ketQua)
        {
            case "da_ton_tai": return "Tên đăng nhập này đã có người dùng. Hãy chọn tên khác.";
            case "khong_co_quyen": return "Tài khoản của bạn không có quyền quản lý tài khoản.";
            case "khong_tim_thay": return "Không tìm thấy tài khoản, có thể đã bị xóa.";
            case "xung_dot": return "Tài khoản vừa được người khác cập nhật. Tải lại trang để xem thông tin mới nhất rồi thao tác lại.";
            case "admin_cuoi": return "Không thực hiện được: đây là quản trị viên đang hoạt động cuối cùng. Hãy cấp quyền quản trị cho một tài khoản khác trước.";
            case "co_lich_su": return "Tài khoản đã có lịch sử thao tác nên không xóa được. Bạn có thể khóa hoặc lưu trữ tài khoản.";
            case "tu_thao_tac": return "Bạn không thể tự đổi vai trò, khóa, lưu trữ, xóa hay đặt lại mật khẩu của chính mình tại đây.";
            default: return "Dữ liệu chưa hợp lệ hoặc thao tác không phù hợp với trạng thái hiện tại của tài khoản.";
        }
    }
}
