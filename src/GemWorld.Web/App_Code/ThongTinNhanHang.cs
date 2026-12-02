using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

/// <summary>
/// Thông tin người nhận của đơn, chuẩn hóa và kiểm tra phía máy chủ (dùng cho đặt hàng của khách và đơn tại quầy F07).
/// SQL kiểm tra lại cùng điều kiện; ô nhập trên trình duyệt chỉ để khách sửa nhanh.
/// </summary>
public class ThongTinNhanHang
{
    public const int DoDaiTen = 100;
    public const int DoDaiDiaChi = 300;
    public const int DoDaiGhiChu = 500;

    private static readonly Regex KyTuDieuKhien = new Regex(@"[\p{Cc}\p{Cf}-[\n\r\t]]", RegexOptions.Compiled);

    public string TenNguoiNhan { get; set; }
    public string DienThoai { get; set; }
    public string DiaChi { get; set; }
    public string GhiChu { get; set; }

    /// <summary>"0912 345 678", "+84 912.345.678", "84912345678" → "0912345678"; null nếu không phải số di động/cố định 10 số.</summary>
    public static string ChuanHoaDienThoai(string giaTri)
    {
        if (string.IsNullOrWhiteSpace(giaTri)) return null;
        var chuSo = new StringBuilder();
        foreach (char c in giaTri.Trim())
        {
            if (char.IsDigit(c)) chuSo.Append(c);
            else if (c != ' ' && c != '.' && c != '-' && c != '+' && c != '(' && c != ')') return null;
        }
        string so = chuSo.ToString();
        if (so.StartsWith("84", StringComparison.Ordinal) && so.Length == 11) so = "0" + so.Substring(2);
        return so.Length == 10 && so[0] == '0' && so[1] != '0' ? so : null;
    }

    /// <summary>Chuẩn hóa và kiểm tra; trả danh sách lỗi theo tên trường (rỗng nếu hợp lệ).</summary>
    public static ThongTinNhanHang TuForm(string ten, string dienThoai, string diaChi, string ghiChu, out IDictionary<string, string> loi)
    {
        loi = new Dictionary<string, string>();
        var tt = new ThongTinNhanHang
        {
            TenNguoiNhan = GonKhoangTrang(ten),
            DienThoai = ChuanHoaDienThoai(dienThoai),
            DiaChi = GonKhoangTrang(diaChi),
            GhiChu = (ghiChu ?? "").Trim().Replace("\r\n", "\n")
        };

        if (tt.TenNguoiNhan.Length < 2 || tt.TenNguoiNhan.Length > DoDaiTen || KyTuDieuKhien.IsMatch(tt.TenNguoiNhan))
            loi["ten"] = "Nhập họ tên người nhận từ 2 đến 100 ký tự.";
        if (tt.DienThoai == null)
            loi["dienthoai"] = "Số điện thoại gồm 10 chữ số, bắt đầu bằng 0 (hoặc +84).";
        if (tt.DiaChi.Length < 10 || tt.DiaChi.Length > DoDaiDiaChi || KyTuDieuKhien.IsMatch(tt.DiaChi))
            loi["diachi"] = "Nhập địa chỉ nhận hàng đầy đủ (số nhà, đường, phường/xã, tỉnh/thành), 10 đến 300 ký tự.";
        if (tt.GhiChu.Length > DoDaiGhiChu || KyTuDieuKhien.IsMatch(tt.GhiChu))
            loi["ghichu"] = "Ghi chú tối đa 500 ký tự.";
        return tt;
    }

    private static string GonKhoangTrang(string s)
    {
        return Regex.Replace((s ?? "").Trim(), @"\s+", " ");
    }
}
