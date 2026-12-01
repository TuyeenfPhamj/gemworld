using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Web.SessionState;

/// <summary>
/// Giỏ hàng đã ghép dữ liệu SQL hiện tại: giá, tồn bán, trạng thái. Tự điều chỉnh số lượng vượt tồn bán
/// và đánh dấu dòng đổi giá, hết hàng, ngừng bán để trang giỏ và trang đặt hàng (F04) báo cho khách.
/// Tiền chỉ tính từ giá SQL, không từ giá lưu trong Session hay gửi lên từ trình duyệt.
/// </summary>
public class GioHangHienTai
{
    public IList<DongGioHangHienTai> Dong { get; private set; }

    /// <summary>Tổng tiền các dòng còn đặt được.</summary>
    public decimal TamTinh
    {
        get { return Dong.Where(d => d.DatDuoc).Sum(d => d.ThanhTien); }
    }

    public int SoLuongDatDuoc
    {
        get { return Dong.Where(d => d.DatDuoc).Sum(d => d.SoLuong); }
    }

    public bool CoDongKhongDatDuoc
    {
        get { return Dong.Any(d => !d.DatDuoc); }
    }

    public bool CoDoiGia
    {
        get { return Dong.Any(d => d.DoiGia); }
    }

    /// <summary>Có thể chuyển sang đặt hàng: còn hàng, không dòng hỏng, khách đã thấy giá mới.</summary>
    public bool SanSangDat
    {
        get { return Dong.Count > 0 && !CoDongKhongDatDuoc && !CoDoiGia; }
    }

    public static GioHangHienTai Rong()
    {
        return new GioHangHienTai { Dong = new List<DongGioHangHienTai>() };
    }

    public static GioHangHienTai Nap(HttpSessionState session)
    {
        IList<DongGioHang> trongSession = GioHangPhien.Doc(session);
        var ketQua = new GioHangHienTai { Dong = new List<DongGioHangHienTai>() };
        if (trongSession.Count == 0) return ketQua;

        DataTable sql = new DAO_GIO_HANG().Doc(trongSession.Select(d => d.SanPhamId));
        Dictionary<int, DataRow> theoId = sql.Rows.Cast<DataRow>().ToDictionary(r => (int)r["Id"]);

        foreach (DongGioHang dong in trongSession)
        {
            DataRow r;
            if (!theoId.TryGetValue(dong.SanPhamId, out r))
            {
                // Sản phẩm không còn tồn tại: bỏ khỏi giỏ.
                GioHangPhien.Xoa(session, dong.SanPhamId);
                continue;
            }

            var hienTai = new DongGioHangHienTai
            {
                SanPhamId = dong.SanPhamId,
                Ma = (string)r["Ma"],
                Ten = (string)r["Ten"],
                LoaiHang = (string)r["LoaiHang"],
                ChatLieu = r["ChatLieu"],
                Carat = r["Carat"],
                HinhDang = r["HinhDang"],
                TenLoaiDa = r["TenLoaiDa"],
                TenDanhMuc = (string)r["TenDanhMuc"],
                AnhId = r["AnhId"],
                AnhMaBam = r["AnhMaBam"],
                MoTaAnh = r["MoTaAnh"] == DBNull.Value ? (string)r["Ten"] : (string)r["MoTaAnh"],
                Gia = (decimal)r["Gia"],
                GiaDaXem = dong.GiaDaXem,
                CoTheBan = Convert.ToInt32(r["CoTheBan"]),
                RiengLe = (bool)r["QuanLyRiengLe"],
                ConBan = (bool)r["ConBan"],
                SoLuong = dong.SoLuong
            };
            hienTai.GioiHan = hienTai.ConBan ? GioHangPhien.GioiHan(hienTai.RiengLe, hienTai.CoTheBan) : 0;

            // Còn bán nhưng tồn ít hơn số trong giỏ: giảm về mức còn bán được và báo khách.
            if (hienTai.GioiHan > 0 && hienTai.SoLuong > hienTai.GioiHan)
            {
                hienTai.SoLuongCu = hienTai.SoLuong;
                hienTai.SoLuong = hienTai.GioiHan;
                GioHangPhien.DatSoLuong(session, dong.SanPhamId, hienTai.SoLuong, hienTai.GioiHan);
            }
            ketQua.Dong.Add(hienTai);
        }
        return ketQua;
    }
}

public class DongGioHangHienTai
{
    public int SanPhamId { get; set; }
    public string Ma { get; set; }
    public string Ten { get; set; }
    public string LoaiHang { get; set; }
    public object ChatLieu { get; set; }
    public object Carat { get; set; }
    public object HinhDang { get; set; }
    public object TenLoaiDa { get; set; }
    public string TenDanhMuc { get; set; }
    public object AnhId { get; set; }
    public object AnhMaBam { get; set; }
    public string MoTaAnh { get; set; }
    public decimal Gia { get; set; }
    public decimal GiaDaXem { get; set; }
    public int CoTheBan { get; set; }
    public bool RiengLe { get; set; }
    public bool ConBan { get; set; }
    public int SoLuong { get; set; }
    /// <summary>Số lượng trước khi bị giảm vì tồn không đủ (0 nếu không giảm).</summary>
    public int SoLuongCu { get; set; }
    public int GioiHan { get; set; }

    public bool DatDuoc
    {
        get { return ConBan && CoTheBan > 0 && SoLuong > 0; }
    }

    public bool DoiGia
    {
        get { return DatDuoc && GiaDaXem > 0 && GiaDaXem != Gia; }
    }

    public decimal ThanhTien
    {
        get { return Gia * SoLuong; }
    }

    public string ThongSoNgan
    {
        get
        {
            string da = HienThiSanPham.Chuoi(TenLoaiDa);
            if (LoaiHang == "da_roi")
                return string.Join(", ", new[] { da, HienThiSanPham.Carat(Carat), HienThiSanPham.Chuoi(HinhDang) }.Where(s => s != ""));
            return string.Join(", ", new[] { HienThiSanPham.Chuoi(ChatLieu), da }.Where(s => s != ""));
        }
    }
}
