using System;
using System.Collections.Generic;
using System.Linq;
using System.Web.SessionState;

/// <summary>
/// Giỏ hàng trong Session của khách (không cần đăng nhập). Chỉ lưu Id sản phẩm, số lượng và giá khách đã thấy
/// lúc thêm; giá, tồn và trạng thái luôn đọc lại từ SQL khi hiển thị hoặc đặt hàng. Thêm vào giỏ không giữ tồn.
/// Giỏ còn trong suốt phiên làm việc (timeout Session trong Web.config), mất khi phiên hết hạn hoặc website khởi động lại.
/// </summary>
public static class GioHangPhien
{
    private const string KhoaSession = "GemWorld.GioHang";

    /// <summary>Số lượng tối đa của một dòng với hàng bán theo số lượng.</summary>
    public const int SoLuongToiDaMoiDong = 10;

    /// <summary>Số dòng tối đa trong giỏ, tránh Session phình to.</summary>
    public const int SoDongToiDa = 30;

    public static IList<DongGioHang> Doc(HttpSessionState session)
    {
        return LayDanhSach(session).Values.OrderBy(d => d.ThuTu).ToList();
    }

    public static int TongSoLuong(HttpSessionState session)
    {
        if (session == null) return 0;
        Dictionary<int, DongGioHang> gio = session[KhoaSession] as Dictionary<int, DongGioHang>;
        return gio == null ? 0 : gio.Values.Sum(d => d.SoLuong);
    }

    public static bool Trong(HttpSessionState session)
    {
        return TongSoLuong(session) == 0;
    }

    /// <summary>Giới hạn số lượng của một dòng: món độc bản tối đa 1; còn lại tối đa theo tồn bán và 10.</summary>
    public static int GioiHan(bool riengLe, int coTheBan)
    {
        if (coTheBan <= 0) return 0;
        return riengLe ? 1 : Math.Min(coTheBan, SoLuongToiDaMoiDong);
    }

    /// <summary>
    /// Thêm hoặc cộng dồn. Trả số lượng thực có trong giỏ sau khi thêm (đã giới hạn), 0 nếu không thêm được.
    /// </summary>
    public static int Them(HttpSessionState session, int sanPhamId, int soLuong, decimal gia, int gioiHan)
    {
        if (soLuong < 1 || gioiHan < 1) return 0;
        Dictionary<int, DongGioHang> gio = LayDanhSach(session);
        DongGioHang dong;
        if (!gio.TryGetValue(sanPhamId, out dong))
        {
            if (gio.Count >= SoDongToiDa) return 0;
            dong = new DongGioHang { SanPhamId = sanPhamId, ThuTu = gio.Count == 0 ? 1 : gio.Values.Max(d => d.ThuTu) + 1 };
            gio[sanPhamId] = dong;
        }
        dong.SoLuong = Math.Min(dong.SoLuong + soLuong, gioiHan);
        dong.GiaDaXem = gia;
        return dong.SoLuong;
    }

    /// <summary>Đặt số lượng mới cho một dòng (0 là xóa). Giới hạn do người gọi tính từ dữ liệu SQL hiện tại.</summary>
    public static void DatSoLuong(HttpSessionState session, int sanPhamId, int soLuong, int gioiHan)
    {
        Dictionary<int, DongGioHang> gio = LayDanhSach(session);
        DongGioHang dong;
        if (!gio.TryGetValue(sanPhamId, out dong)) return;
        int moi = Math.Min(soLuong, gioiHan);
        if (moi <= 0) gio.Remove(sanPhamId);
        else dong.SoLuong = moi;
    }

    /// <summary>Khách đã xem giá mới: ghi nhận để không báo đổi giá lần nữa.</summary>
    public static void XacNhanGia(HttpSessionState session, int sanPhamId, decimal gia)
    {
        DongGioHang dong;
        if (LayDanhSach(session).TryGetValue(sanPhamId, out dong)) dong.GiaDaXem = gia;
    }

    public static void Xoa(HttpSessionState session, int sanPhamId)
    {
        LayDanhSach(session).Remove(sanPhamId);
    }

    public static void XoaHet(HttpSessionState session)
    {
        session.Remove(KhoaSession);
    }

    private static Dictionary<int, DongGioHang> LayDanhSach(HttpSessionState session)
    {
        Dictionary<int, DongGioHang> gio = session[KhoaSession] as Dictionary<int, DongGioHang>;
        if (gio == null)
        {
            gio = new Dictionary<int, DongGioHang>();
            session[KhoaSession] = gio;
        }
        return gio;
    }
}

/// <summary>Một dòng giỏ hàng trong Session.</summary>
[Serializable]
public class DongGioHang
{
    public int SanPhamId { get; set; }
    public int SoLuong { get; set; }
    /// <summary>Giá khách thấy khi thêm hoặc lần xác nhận gần nhất; dùng để báo khi giá thay đổi, không dùng để tính tiền.</summary>
    public decimal GiaDaXem { get; set; }
    public int ThuTu { get; set; }
}
