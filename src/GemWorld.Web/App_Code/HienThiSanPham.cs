using System;
using System.Data;
using System.Globalization;
using System.Web;

/// <summary>
/// Định dạng dữ liệu sản phẩm để hiển thị: giá VND, đường dẫn, ảnh, tình trạng còn hàng và dòng thông số ngắn.
/// Mọi chuỗi trả ra đã được HTML encode khi cần chèn trực tiếp.
/// </summary>
public static class HienThiSanPham
{
    private static readonly CultureInfo VietNam = CultureInfo.GetCultureInfo("vi-VN");

    public const string ChuaXacDinh = "Chưa xác định";

    /// <summary>18500000 → "18.500.000đ".</summary>
    public static string Gia(object giaTri)
    {
        if (giaTri == null || giaTri == DBNull.Value) return "";
        return Convert.ToDecimal(giaTri).ToString("#,##0", VietNam) + "đ";
    }

    public static string UrlChiTiet(object ma)
    {
        return VirtualPathUtility.ToAbsolute("~/ChiTietSanPham.aspx") + "?ma=" + HttpUtility.UrlEncode(Convert.ToString(ma));
    }

    public static string UrlDanhMuc(object maDanhMuc)
    {
        return VirtualPathUtility.ToAbsolute("~/SanPham.aspx") + "?danhmuc=" + HttpUtility.UrlEncode(Convert.ToString(maDanhMuc));
    }

    /// <summary>
    /// URL ảnh lưu trong database (AnhSanPham.ashx?id=..&amp;v=..). Tham số v là đầu mã băm nội dung,
    /// đổi khi ảnh đổi nên trình duyệt được phép lưu đệm lâu dài. Không có ảnh thì dùng dấu hiệu cửa hàng.
    /// </summary>
    public static string UrlAnh(object anhId, object maBam)
    {
        if (anhId == null || anhId == DBNull.Value)
            return VirtualPathUtility.ToAbsolute("~/Images/brand/mark.svg");
        string bam = maBam == null || maBam == DBNull.Value ? "" : Convert.ToString(maBam);
        return VirtualPathUtility.ToAbsolute("~/AnhSanPham.ashx") + "?id=" + Convert.ToInt32(anhId).ToString(CultureInfo.InvariantCulture)
            + (bam.Length >= 12 ? "&v=" + bam.Substring(0, 12) : "");
    }

    /// <summary>URL ảnh trong khu quản trị (Admin/Anh.ashx): xem được cả ảnh của sản phẩm nháp/ẩn, cần đăng nhập.</summary>
    public static string UrlAnhQuanTri(object anhId, object maBam)
    {
        if (anhId == null || anhId == DBNull.Value)
            return VirtualPathUtility.ToAbsolute("~/Images/brand/mark.svg");
        string bam = maBam == null || maBam == DBNull.Value ? "" : Convert.ToString(maBam);
        return VirtualPathUtility.ToAbsolute("~/Admin/Anh.ashx") + "?id=" + Convert.ToInt32(anhId).ToString(CultureInfo.InvariantCulture)
            + (bam.Length >= 12 ? "&v=" + bam.Substring(0, 12) : "");
    }

    public static int CoTheBan(DataRowView dong)
    {
        return Convert.ToInt32(dong["CoTheBan"]);
    }

    /// <summary>Nhãn tình trạng ngắn cho thẻ sản phẩm.</summary>
    public static string TinhTrang(DataRowView dong)
    {
        int soLuong = CoTheBan(dong);
        bool riengLe = Convert.ToBoolean(dong["QuanLyRiengLe"]);
        if (soLuong <= 0) return "Tạm hết hàng";
        if (riengLe) return "Món độc bản";
        if (soLuong <= 3) return "Chỉ còn " + soLuong;
        return "Còn hàng";
    }

    /// <summary>Lớp CSS cho nhãn tình trạng.</summary>
    public static string LopTinhTrang(DataRowView dong)
    {
        int soLuong = CoTheBan(dong);
        if (soLuong <= 0) return "stock stock-out";
        if (soLuong <= 3) return "stock stock-low";
        return "stock stock-in";
    }

    /// <summary>Một dòng thông số: chất liệu và đá (trang sức) hoặc carat và giác cắt (đá rời).</summary>
    public static string ThongSoNgan(DataRowView dong)
    {
        string loaiDa = Chuoi(dong["TenLoaiDa"]);
        if (Convert.ToString(dong["LoaiHang"]) == "da_roi")
        {
            string carat = dong["Carat"] == DBNull.Value ? "" : Carat(dong["Carat"]);
            return Noi(loaiDa, carat, Chuoi(dong["HinhDang"]));
        }
        return Noi(Chuoi(dong["ChatLieu"]), loaiDa);
    }

    /// <summary>1.52 → "1,52 ct".</summary>
    public static string Carat(object giaTri)
    {
        if (giaTri == null || giaTri == DBNull.Value) return "";
        return Convert.ToDecimal(giaTri).ToString("0.00", VietNam) + " ct";
    }

    /// <summary>Giá trị thông số; rỗng hiển thị "Chưa xác định" (không tự suy ra nguồn gốc/xử lý).</summary>
    public static string HoacChuaXacDinh(object giaTri)
    {
        string s = Chuoi(giaTri);
        return s == "" ? ChuaXacDinh : s;
    }

    public static string Chuoi(object giaTri)
    {
        return giaTri == null || giaTri == DBNull.Value ? "" : Convert.ToString(giaTri).Trim();
    }

    private static string Noi(params string[] phan)
    {
        return string.Join(", ", Array.FindAll(phan, p => !string.IsNullOrEmpty(p)));
    }
}
