using System;
using System.Data;
using System.Data.SqlClient;

/// <summary>
/// Truy cập tài khoản quản trị: đăng nhập, danh tính theo request, hồ sơ, đổi mật khẩu, ma trận quyền.
/// Mật khẩu chỉ đi qua đây dưới dạng mã băm BCrypt.
/// </summary>
public class DAO_TAI_KHOAN : DAO_CoSo
{
    /// <summary>Dòng tài khoản theo tên đăng nhập đã chuẩn hóa: Id, MatKhauBam, PhienBanXacThuc, HoatDong; null nếu không có.</summary>
    public DataRow TimDangNhap(string tenDangNhap)
    {
        DataTable bang = DocDuLieu("dbo.sp_TaiKhoan_TimDangNhap",
            new SqlParameter("@TenDangNhap", SqlDbType.VarChar, 50) { Value = tenDangNhap }).Tables[0];
        return bang.Rows.Count == 0 ? null : bang.Rows[0];
    }

    /// <summary>Danh tính tài khoản đang hoạt động; null nếu đã khóa, lưu trữ hoặc không tồn tại.</summary>
    public DanhTinhTaiKhoan DanhTinh(int id)
    {
        DataTable bang = DocDuLieu("dbo.sp_TaiKhoan_DanhTinh",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id }).Tables[0];
        if (bang.Rows.Count == 0) return null;

        DataRow d = bang.Rows[0];
        return new DanhTinhTaiKhoan
        {
            Id = (int)d["Id"],
            TenDangNhap = (string)d["TenDangNhap"],
            HoTen = (string)d["HoTen"],
            Email = d["Email"] == DBNull.Value ? "" : (string)d["Email"],
            DienThoai = d["DienThoai"] == DBNull.Value ? "" : (string)d["DienThoai"],
            VaiTro = (string)d["VaiTro"],
            PhienBan = (int)d["PhienBanXacThuc"],
            LanDangNhapCuoi = d["LanDangNhapCuoi"] == DBNull.Value ? (DateTime?)null : (DateTime)d["LanDangNhapCuoi"]
        };
    }

    public void GhiDangNhap(int id, string diaChiIp)
    {
        ThucThi("dbo.sp_TaiKhoan_GhiDangNhap",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    public void GhiDangXuat(int id, string diaChiIp)
    {
        ThucThi("dbo.sp_TaiKhoan_GhiDangXuat",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Sửa hồ sơ bản thân; false nếu phiên không còn hợp lệ.</summary>
    public bool CapNhatHoSo(int id, int phienBan, string hoTen, string email, string dienThoai, string diaChiIp)
    {
        object ketQua = GiaTriDau("dbo.sp_TaiKhoan_CapNhatHoSo",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@PhienBan", SqlDbType.Int) { Value = phienBan },
            new SqlParameter("@HoTen", SqlDbType.NVarChar, 100) { Value = hoTen },
            ThamSoChuoi("@Email", SqlDbType.NVarChar, 254, email),
            ThamSoChuoi("@DienThoai", SqlDbType.VarChar, 15, dienThoai),
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
        return Convert.ToInt32(ketQua) == 1;
    }

    public string MatKhauBam(int id, int phienBan)
    {
        object ketQua = GiaTriDau("dbo.sp_TaiKhoan_MatKhau",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@PhienBan", SqlDbType.Int) { Value = phienBan });
        return ketQua as string;
    }

    /// <summary>Đổi mật khẩu; trả phiên bản xác thực mới, 0 nếu phiên không còn hợp lệ.</summary>
    public int DoiMatKhau(int id, int phienBan, string matKhauBam, string diaChiIp)
    {
        object ketQua = GiaTriDau("dbo.sp_TaiKhoan_DoiMatKhau",
            new SqlParameter("@Id", SqlDbType.Int) { Value = id },
            new SqlParameter("@PhienBan", SqlDbType.Int) { Value = phienBan },
            new SqlParameter("@MatKhauBam", SqlDbType.VarChar, 100) { Value = matKhauBam },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
        return Convert.ToInt32(ketQua);
    }

    /// <summary>Ma trận quyền: các dòng VaiTro, QuyenMa.</summary>
    public DataTable PhanQuyen()
    {
        return DocDuLieu("dbo.sp_PhanQuyen_DanhSach").Tables[0];
    }

    private void ThucThi(string thuTuc, params SqlParameter[] thamSo)
    {
        using (SqlConnection ketNoi = TaoKetNoi())
        using (SqlCommand lenh = TaoLenh(ketNoi, thuTuc))
        {
            lenh.Parameters.AddRange(thamSo);
            ketNoi.Open();
            lenh.ExecuteNonQuery();
        }
    }

    private object GiaTriDau(string thuTuc, params SqlParameter[] thamSo)
    {
        using (SqlConnection ketNoi = TaoKetNoi())
        using (SqlCommand lenh = TaoLenh(ketNoi, thuTuc))
        {
            lenh.Parameters.AddRange(thamSo);
            ketNoi.Open();
            object giaTri = lenh.ExecuteScalar();
            return giaTri == DBNull.Value ? null : giaTri;
        }
    }
}

/// <summary>Danh tính tài khoản quản trị của request hiện tại.</summary>
public class DanhTinhTaiKhoan
{
    public int Id { get; set; }
    public string TenDangNhap { get; set; }
    public string HoTen { get; set; }
    public string Email { get; set; }
    public string DienThoai { get; set; }
    public string VaiTro { get; set; }
    public int PhienBan { get; set; }
    public DateTime? LanDangNhapCuoi { get; set; }

    public bool LaAdmin
    {
        get { return VaiTro == "admin"; }
    }

    public string TenVaiTro
    {
        get { return LaAdmin ? "Quản trị viên" : "Nhân viên"; }
    }
}
