/// <summary>Các trường của sản phẩm gửi từ form quản trị sang <see cref="DAO_QUAN_TRI_SAN_PHAM.Luu"/>.</summary>
public class ThongTinSanPham
{
    public int? Id { get; set; }
    public string Ma { get; set; }
    public int DanhMucId { get; set; }
    public string Ten { get; set; }
    public string LoaiHang { get; set; }
    public string KieuDang { get; set; }
    public string ChatLieu { get; set; }
    public string HamLuong { get; set; }
    public string KichCo { get; set; }
    public int? LoaiDaId { get; set; }
    public decimal? Carat { get; set; }
    public string KichThuoc { get; set; }
    public string HinhDang { get; set; }
    public string NguonGoc { get; set; }
    public string XuLy { get; set; }
    public string ChungThu { get; set; }
    public decimal Gia { get; set; }
    public bool QuanLyRiengLe { get; set; }
    public string TrangThai { get; set; }
    public bool NoiBat { get; set; }
}
