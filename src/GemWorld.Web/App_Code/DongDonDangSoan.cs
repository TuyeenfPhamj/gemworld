using System;

/// <summary>
/// Một dòng của đơn đang soạn ở trang Tạo/Sửa đơn (F07), giữ trong ViewState giữa các lần bấm.
/// Chỉ để hiển thị và gửi Id + số lượng; giá và tồn được procedure đọc lại khi lưu, không tin giá trị này.
/// </summary>
[Serializable]
public class DongDonDangSoan
{
    public int SanPhamId { get; set; }
    public string Ma { get; set; }
    public string Ten { get; set; }
    public string ThongSo { get; set; }
    /// <summary>Dòng đã có trong đơn: đơn giá đã lưu; dòng mới thêm: giá hiện hành.</summary>
    public decimal DonGia { get; set; }
    public int SoLuong { get; set; }
    /// <summary>Số lượng đang lưu trong đơn (0 với dòng mới thêm).</summary>
    public int SoLuongCu { get; set; }
    /// <summary>Tồn vật lý trừ lượng giữ của mọi đơn, đọc lại mỗi lần hiển thị.</summary>
    public int CoTheBan { get; set; }
    public bool RiengLe { get; set; }
    public bool ConBan { get; set; }
    public int? AnhId { get; set; }
    public string AnhMaBam { get; set; }
}
