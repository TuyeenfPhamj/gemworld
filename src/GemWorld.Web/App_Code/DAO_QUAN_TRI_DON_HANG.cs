using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;

/// <summary>
/// Vận hành đơn hàng trong khu quản trị (F07): danh sách, chi tiết, đơn tại cửa hàng (nháp), xóa nháp thử,
/// lưu trữ, cấp lại liên kết tra cứu (procedure 016–017). Gửi xử lý, xác nhận, giao, hủy, sửa đơn, thu/hoàn tiền
/// và hoàn hàng gọi hợp đồng F04 trong <see cref="DAO_DON_HANG"/>, không có SQL tồn kho riêng ở đây.
/// </summary>
public class DAO_QUAN_TRI_DON_HANG : DAO_CoSo
{
    /// <summary>Tables[0]: Tong, Trang, SoTrang. Tables[1]: đơn của trang. Tables[2]: Nhom, SoDon (đếm cho thanh lọc nhanh).</summary>
    public DataSet DanhSach(string tuKhoa, string trangThai, DateTime? tuNgay, DateTime? denNgay, bool luuTru, int trang, int kichThuocTrang)
    {
        return DocDuLieu("dbo.sp_QuanTriDonHang_DanhSach",
            ThamSoChuoi("@TuKhoa", SqlDbType.NVarChar, 60, tuKhoa),
            ThamSoChuoi("@TrangThai", SqlDbType.VarChar, 20, trangThai),
            new SqlParameter("@TuNgay", SqlDbType.Date) { Value = tuNgay.HasValue ? (object)tuNgay.Value.Date : DBNull.Value },
            new SqlParameter("@DenNgay", SqlDbType.Date) { Value = denNgay.HasValue ? (object)denNgay.Value.Date : DBNull.Value },
            new SqlParameter("@LuuTru", SqlDbType.Bit) { Value = luuTru },
            new SqlParameter("@Trang", SqlDbType.Int) { Value = trang },
            new SqlParameter("@KichThuocTrang", SqlDbType.Int) { Value = kichThuocTrang });
    }

    /// <summary>Tables[0]: đơn (rỗng nếu không có); [1] dòng; [2] lịch sử; [3] thu/hoàn; [4] yêu cầu hoàn hàng.</summary>
    public DataSet ChiTiet(int id)
    {
        return DocDuLieu("dbo.sp_QuanTriDonHang_ChiTiet", new SqlParameter("@Id", SqlDbType.Int) { Value = id });
    }

    /// <summary>Sản phẩm đang bán khớp mã/tên (tối đa 12): Id, Ma, Ten, Gia, CoTheBan, QuanLyRiengLe, ThongSo, AnhId, AnhMaBam.</summary>
    public DataTable TimSanPham(string tuKhoa)
    {
        return DocDuLieu("dbo.sp_QuanTriDonHang_TimSanPham", ThamSoChuoi("@TuKhoa", SqlDbType.NVarChar, 60, tuKhoa)).Tables[0];
    }

    /// <summary>Thông tin hiện hành của các sản phẩm có Id trong <paramref name="sanPhamId"/>:
    /// Id, Ma, Ten, Gia, CoTheBan, QuanLyRiengLe, ConBan, ThongSo, AnhId, AnhMaBam.</summary>
    public DataTable DocSanPham(IEnumerable<int> sanPhamId)
    {
        var dong = new List<DongDatHang>();
        foreach (int id in sanPhamId) dong.Add(new DongDatHang { SanPhamId = id, SoLuong = 1 });
        return DocDuLieu("dbo.sp_QuanTriDonHang_DocSanPham",
            new SqlParameter("@DanhSach", SqlDbType.Xml) { Value = DAO_DON_HANG.XmlDong(dong, false) }).Tables[0];
    }

    /// <summary>Tạo đơn nháp tại cửa hàng; gửi lại cùng <paramref name="maGuiLap"/> trả da_ton_tai và đúng đơn cũ.</summary>
    public string TaoNhap(Guid maGuiLap, ThongTinNhanHang nhan, IList<DongDatHang> dong, int nguoiId, string diaChiIp, out int? donHangId)
    {
        DataRow r = DocDuLieu("dbo.sp_DonHang_TaoNhap",
            new SqlParameter("@MaGuiLap", SqlDbType.UniqueIdentifier) { Value = maGuiLap },
            new SqlParameter("@TenNguoiNhan", SqlDbType.NVarChar, 100) { Value = nhan.TenNguoiNhan },
            new SqlParameter("@DienThoai", SqlDbType.VarChar, 10) { Value = nhan.DienThoai },
            new SqlParameter("@DiaChi", SqlDbType.NVarChar, 300) { Value = nhan.DiaChi },
            new SqlParameter("@GhiChu", SqlDbType.NVarChar, 500) { Value = nhan.GhiChu ?? "" },
            new SqlParameter("@DanhSach", SqlDbType.Xml) { Value = DAO_DON_HANG.XmlDong(dong, false) },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        donHangId = r["DonHangId"] == DBNull.Value ? (int?)null : (int)r["DonHangId"];
        return (string)r["KetQua"];
    }

    /// <summary>Xóa đơn nháp thử chưa phát sinh giao dịch (quyền donhang.xoa).</summary>
    public string XoaNhap(int id, byte[] rowVersion, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_DonHang_XoaNhap",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Lưu trữ hoặc bỏ lưu trữ đơn đã kết thúc (quyền donhang.xoa).</summary>
    public string LuuTru(int id, byte[] rowVersion, bool luuTru, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_DonHang_LuuTru",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = id },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = (object)rowVersion ?? DBNull.Value },
            new SqlParameter("@LuuTru", SqlDbType.Bit) { Value = luuTru },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Gắn khóa tra cứu mới (chỉ gửi SHA-256) cho đơn đã gửi xử lý; liên kết cũ hết hiệu lực.</summary>
    public string CapKhoaTraCuu(int id, byte[] khoaBam, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_DonHang_CapKhoaTraCuu",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = id },
            new SqlParameter("@KhoaTraCuuBam", SqlDbType.Binary, 32) { Value = khoaBam },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }
}
