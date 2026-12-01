using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Web;
using System.Web.Caching;

/// <summary>
/// Kiểm tra quyền phía máy chủ. Ma trận vai trò → quyền đọc từ bảng VAI_TRO_QUYEN (lưu đệm 60 giây);
/// bảng dưới đây chỉ gắn trang quản trị với quyền cần có để mở trang.
/// Các module gọi PhanQuyen.Co(nguoiDung, "sanpham.xoa") trước mỗi thao tác ghi, không chỉ ẩn nút.
/// </summary>
public static class PhanQuyen
{
    private const string KhoaDem = "GemWorld.PhanQuyen";

    /// <summary>Trang quản trị → quyền cần có. Trang không có trong bảng chỉ yêu cầu đã đăng nhập.</summary>
    private static readonly Dictionary<string, string> QuyenTrang = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
    {
        { "Default", "tongquan.xem" },
        { "DanhMuc", "danhmuc.xem" },
        { "DanhMucSua", "danhmuc.sua" },
        { "SanPham", "sanpham.xem" },
        { "SanPhamSua", "sanpham.sua" },
        { "MoTaSanPham", "sanpham.sua" },
        { "TaiKhoan", "taikhoan.quanly" },
        { "TaiKhoanSua", "taikhoan.quanly" },
        { "DonHang", "donhang.xem" },
        { "ChiTietDonHang", "donhang.xem" },
        { "TaoDonHang", "donhang.tao" },
        { "DanhGia", "danhgia.xem" },
        { "DanhGiaSua", "danhgia.sua" },
        { "NhatKy", "nhatky.xem" }
    };

    public static bool Co(DanhTinhTaiKhoan nguoiDung, string quyen)
    {
        if (nguoiDung == null || string.IsNullOrEmpty(quyen)) return false;
        HashSet<string> danhSach;
        return MaTran().TryGetValue(nguoiDung.VaiTro, out danhSach) && danhSach.Contains(quyen);
    }

    /// <summary>Quyền cần để mở một trang trong ~/Admin (theo tên tệp, không phần mở rộng); null nếu chỉ cần đăng nhập.</summary>
    public static string QuyenCuaTrang(string duongDanAo)
    {
        string ten = Path.GetFileNameWithoutExtension(duongDanAo ?? "");
        string quyen;
        return QuyenTrang.TryGetValue(ten, out quyen) ? quyen : null;
    }

    public static bool DuocMoTrang(DanhTinhTaiKhoan nguoiDung, string duongDanAo)
    {
        string quyen = QuyenCuaTrang(duongDanAo);
        return nguoiDung != null && (quyen == null || Co(nguoiDung, quyen));
    }

    /// <summary>Xóa bộ đệm sau khi module Tài khoản sửa ma trận quyền.</summary>
    public static void LamMoi()
    {
        HttpRuntime.Cache.Remove(KhoaDem);
    }

    private static Dictionary<string, HashSet<string>> MaTran()
    {
        var maTran = HttpRuntime.Cache[KhoaDem] as Dictionary<string, HashSet<string>>;
        if (maTran != null) return maTran;

        maTran = new Dictionary<string, HashSet<string>>(StringComparer.Ordinal);
        foreach (DataRow dong in new DAO_TAI_KHOAN().PhanQuyen().Rows)
        {
            string vaiTro = (string)dong["VaiTro"];
            HashSet<string> danhSach;
            if (!maTran.TryGetValue(vaiTro, out danhSach))
            {
                danhSach = new HashSet<string>(StringComparer.Ordinal);
                maTran[vaiTro] = danhSach;
            }
            danhSach.Add((string)dong["QuyenMa"]);
        }
        HttpRuntime.Cache.Insert(KhoaDem, maTran, null, DateTime.UtcNow.AddSeconds(60), Cache.NoSlidingExpiration);
        return maTran;
    }
}
