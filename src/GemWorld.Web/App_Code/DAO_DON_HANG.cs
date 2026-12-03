using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Xml.Linq;

/// <summary>
/// Hợp đồng đơn hàng F04: đặt đơn, tra cứu, chuyển trạng thái, sửa đơn chưa xác nhận, thu/hoàn tiền, hoàn hàng,
/// dọn đơn quá hạn giữ. Mọi quy tắc tồn kho và tiền nằm trong procedure; F05/F07 gọi các hàm này,
/// không tự cập nhật SoLuongGiu hay viết lại thuật toán giữ/xuất/hủy.
/// Mã kết quả trả về xem <see cref="KetQuaDonHang"/>.
/// </summary>
public class DAO_DON_HANG : DAO_CoSo
{
    /// <summary>Khách đặt đơn COD. <paramref name="dong"/> là các dòng và đơn giá khách đã xem khi xác nhận.</summary>
    public KetQuaDatDon Dat(Guid maGuiLap, byte[] maBamNoiDung, byte[] khoaTraCuuBam, ThongTinNhanHang nhan,
        IList<DongDatHang> dong, decimal phiGiaoDaXem, string diaChiIp)
    {
        DataSet ds = DocDuLieu("dbo.sp_DonHang_Dat",
            new SqlParameter("@MaGuiLap", SqlDbType.UniqueIdentifier) { Value = maGuiLap },
            new SqlParameter("@MaBamNoiDung", SqlDbType.Binary, 32) { Value = maBamNoiDung },
            new SqlParameter("@KhoaTraCuuBam", SqlDbType.Binary, 32) { Value = khoaTraCuuBam },
            new SqlParameter("@TenNguoiNhan", SqlDbType.NVarChar, 100) { Value = nhan.TenNguoiNhan },
            new SqlParameter("@DienThoai", SqlDbType.VarChar, 10) { Value = nhan.DienThoai },
            new SqlParameter("@DiaChi", SqlDbType.NVarChar, 300) { Value = nhan.DiaChi },
            new SqlParameter("@GhiChu", SqlDbType.NVarChar, 500) { Value = nhan.GhiChu ?? "" },
            new SqlParameter("@DanhSach", SqlDbType.Xml) { Value = XmlDong(dong, true) },
            ThamSoTien("@PhiGiaoDaXem", phiGiaoDaXem),
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));

        DataRow r = ds.Tables[0].Rows[0];
        return new KetQuaDatDon
        {
            KetQua = (string)r["KetQua"],
            DonHangId = r["DonHangId"] == DBNull.Value ? (int?)null : (int)r["DonHangId"],
            Ma = r["Ma"] == DBNull.Value ? null : (string)r["Ma"],
            DongCoVanDe = ds.Tables.Count > 1 ? ds.Tables[1] : null
        };
    }

    /// <summary>Tra cứu theo SHA-256 của khóa. Tables[0] rỗng nếu khóa không đúng; Tables[1] dòng hàng; Tables[2] mốc trạng thái.</summary>
    public DataSet TraCuu(byte[] khoaTraCuuBam)
    {
        return DocDuLieu("dbo.sp_DonHang_TraCuu",
            new SqlParameter("@KhoaTraCuuBam", SqlDbType.Binary, 32) { Value = khoaTraCuuBam });
    }

    /// <summary>Chuyển trạng thái theo đúng chuỗi (xem procedure). <paramref name="trangThaiSau"/>: trạng thái đơn sau thao tác.</summary>
    public string ChuyenTrangThai(int donHangId, string trangThaiCu, string trangThaiMoi, int nguoiId, Guid maThaoTac,
        string lyDo, string diaChiIp, out string trangThaiSau)
    {
        DataRow r = DocDuLieu("dbo.sp_DonHang_ChuyenTrangThai",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = donHangId },
            new SqlParameter("@TrangThaiCu", SqlDbType.VarChar, 20) { Value = trangThaiCu },
            new SqlParameter("@TrangThaiMoi", SqlDbType.VarChar, 20) { Value = trangThaiMoi },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            new SqlParameter("@MaThaoTac", SqlDbType.UniqueIdentifier) { Value = maThaoTac },
            ThamSoChuoi("@LyDo", SqlDbType.NVarChar, 300, lyDo),
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        trangThaiSau = r["TrangThai"] == DBNull.Value ? null : (string)r["TrangThai"];
        return (string)r["KetQua"];
    }

    /// <summary>Sửa người nhận và toàn bộ dòng của đơn nháp/Chờ xác nhận (dòng mới lấy giá hiện hành).</summary>
    public string CapNhatChuaXacNhan(int donHangId, byte[] rowVersion, ThongTinNhanHang nhan, IList<DongDatHang> dong,
        int nguoiId, Guid maThaoTac, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_DonHang_CapNhatChuaXacNhan",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = donHangId },
            new SqlParameter("@RowVersion", SqlDbType.Binary, 8) { Value = rowVersion },
            new SqlParameter("@TenNguoiNhan", SqlDbType.NVarChar, 100) { Value = nhan.TenNguoiNhan },
            new SqlParameter("@DienThoai", SqlDbType.VarChar, 10) { Value = nhan.DienThoai },
            new SqlParameter("@DiaChi", SqlDbType.NVarChar, 300) { Value = nhan.DiaChi },
            new SqlParameter("@GhiChu", SqlDbType.NVarChar, 500) { Value = nhan.GhiChu ?? "" },
            new SqlParameter("@DanhSach", SqlDbType.Xml) { Value = XmlDong(dong, false) },
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            new SqlParameter("@MaThaoTac", SqlDbType.UniqueIdentifier) { Value = maThaoTac },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Ghi nhận thu (<c>thu</c>) hoặc hoàn (<c>hoan</c>) tiền cho đơn; chỉ admin (quyền donhang.thutien).</summary>
    public string GhiThanhToan(int donHangId, string loai, decimal soTien, string lyDo, int nguoiId, Guid maThaoTac, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_DonHang_GhiThanhToan",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = donHangId },
            new SqlParameter("@Loai", SqlDbType.VarChar, 4) { Value = loai },
            ThamSoTien("@SoTien", soTien),
            ThamSoChuoi("@LyDo", SqlDbType.NVarChar, 300, lyDo),
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            new SqlParameter("@MaThaoTac", SqlDbType.UniqueIdentifier) { Value = maThaoTac },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Ghi nhận yêu cầu hoàn toàn bộ đơn đã xuất kho. <paramref name="yeuCauId"/>: yêu cầu mới hoặc yêu cầu đang mở.</summary>
    public string YeuCauHoan(int donHangId, string lyDo, int nguoiId, string diaChiIp, out int? yeuCauId)
    {
        DataRow r = DocDuLieu("dbo.sp_HoanHang_YeuCau",
            new SqlParameter("@DonHangId", SqlDbType.Int) { Value = donHangId },
            ThamSoChuoi("@LyDo", SqlDbType.NVarChar, 300, lyDo),
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp)).Tables[0].Rows[0];
        yeuCauId = r["YeuCauId"] == DBNull.Value ? (int?)null : (int)r["YeuCauId"];
        return (string)r["KetQua"];
    }

    public string DuyetHoan(int yeuCauId, bool dongY, string ghiChu, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_HoanHang_Duyet",
            new SqlParameter("@YeuCauId", SqlDbType.Int) { Value = yeuCauId },
            new SqlParameter("@DongY", SqlDbType.Bit) { Value = dongY },
            ThamSoChuoi("@GhiChu", SqlDbType.NVarChar, 300, ghiChu),
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Nhận hàng hoàn đã duyệt. <paramref name="banLai"/> = true: hàng đạt kiểm tra, cộng lại tồn một lần.</summary>
    public string NhanHoan(int yeuCauId, bool banLai, string ghiChu, int nguoiId, string diaChiIp)
    {
        return (string)GiaTriDau("dbo.sp_HoanHang_Nhan",
            new SqlParameter("@YeuCauId", SqlDbType.Int) { Value = yeuCauId },
            new SqlParameter("@BanLai", SqlDbType.Bit) { Value = banLai },
            ThamSoChuoi("@GhiChu", SqlDbType.NVarChar, 300, ghiChu),
            new SqlParameter("@NguoiId", SqlDbType.Int) { Value = nguoiId },
            ThamSoChuoi("@DiaChiIp", SqlDbType.VarChar, 45, diaChiIp));
    }

    /// <summary>Hủy các đơn Chờ xác nhận đã quá hạn giữ 24 giờ; trả số đơn đã hủy.</summary>
    public int HetHanGiu(int soDonToiDa)
    {
        var traVe = new SqlParameter("@RETURN_VALUE", SqlDbType.Int) { Direction = ParameterDirection.ReturnValue };
        ThucThi("dbo.sp_DonHang_HetHanGiu",
            new SqlParameter("@SoDonToiDa", SqlDbType.Int) { Value = soDonToiDa }, traVe);
        return traVe.Value == null || traVe.Value == DBNull.Value ? 0 : (int)traVe.Value;
    }

    /// <summary>&lt;gio&gt;&lt;sp id sl [gia]/&gt;…&lt;/gio&gt; gửi cho procedure; F07 dùng lại cho đơn tại cửa hàng.</summary>
    internal static string XmlDong(IEnumerable<DongDatHang> dong, bool coGia)
    {
        XElement xml = new XElement("gio", dong.Select(d => new XElement("sp",
            new XAttribute("id", d.SanPhamId.ToString(CultureInfo.InvariantCulture)),
            new XAttribute("sl", d.SoLuong.ToString(CultureInfo.InvariantCulture)),
            coGia ? new XAttribute("gia", d.DonGia.ToString("0", CultureInfo.InvariantCulture)) : null)));
        return xml.ToString(SaveOptions.DisableFormatting);
    }
}

/// <summary>Một dòng gửi đi khi đặt/sửa đơn: sản phẩm, số lượng, đơn giá khách đã xem.</summary>
[Serializable]
public class DongDatHang
{
    public int SanPhamId { get; set; }
    public int SoLuong { get; set; }
    public decimal DonGia { get; set; }
}

public class KetQuaDatDon
{
    public string KetQua { get; set; }
    public int? DonHangId { get; set; }
    public string Ma { get; set; }
    /// <summary>Khi khong_du_ton hoặc gia_doi: SanPhamId, Ma, Ten, Gia, CoTheBan, ConBan của dòng có vấn đề.</summary>
    public DataTable DongCoVanDe { get; set; }

    public bool DaTaoDon
    {
        get { return KetQua == KetQuaDonHang.ThanhCong || KetQua == KetQuaDonHang.DaTonTai; }
    }
}
