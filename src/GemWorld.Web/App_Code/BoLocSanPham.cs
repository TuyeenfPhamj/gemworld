using System;
using System.Collections.Generic;
using System.Collections.Specialized;
using System.Globalization;
using System.Text.RegularExpressions;
using System.Web;

/// <summary>
/// Bộ lọc bảng giá đọc từ query string. Mọi giá trị đều được kiểm tra; giá trị sai ném FormatException
/// để trang trả 400 kèm hướng dẫn, không đưa thẳng vào SQL.
/// </summary>
public class BoLocSanPham
{
    public const decimal GiaToiDa = 100000000000m;

    private static readonly Regex MaHopLe = new Regex("^[a-z0-9-]{1,30}$", RegexOptions.Compiled);

    /// <summary>Các kiểu sắp xếp cho phép, theo thứ tự hiển thị.</summary>
    public static readonly KeyValuePair<string, string>[] KieuSapXep =
    {
        new KeyValuePair<string, string>("noi_bat", "Nổi bật"),
        new KeyValuePair<string, string>("moi", "Mới nhất"),
        new KeyValuePair<string, string>("gia_tang", "Giá thấp đến cao"),
        new KeyValuePair<string, string>("gia_giam", "Giá cao đến thấp")
    };

    /// <summary>Khoảng giá gợi ý (VND).</summary>
    public static readonly KhoangGia[] KhoangGiaGoiY =
    {
        new KhoangGia("Dưới 5 triệu", null, 5000000m),
        new KhoangGia("5 – 20 triệu", 5000000m, 20000000m),
        new KhoangGia("20 – 40 triệu", 20000000m, 40000000m),
        new KhoangGia("Trên 40 triệu", 40000000m, null)
    };

    public string TuKhoa { get; set; }
    public string DanhMuc { get; set; }
    public string LoaiDa { get; set; }
    public decimal? GiaTu { get; set; }
    public decimal? GiaDen { get; set; }
    public bool ConHang { get; set; }
    public string SapXep { get; set; }
    public int Trang { get; set; }

    public BoLocSanPham()
    {
        TuKhoa = "";
        DanhMuc = "";
        LoaiDa = "";
        SapXep = "noi_bat";
        Trang = 1;
    }

    public bool DangLoc
    {
        get { return TuKhoa != "" || DanhMuc != "" || LoaiDa != "" || GiaTu.HasValue || GiaDen.HasValue || ConHang; }
    }

    public static BoLocSanPham TuQuery(NameValueCollection query)
    {
        BoLocSanPham loc = new BoLocSanPham();
        loc.TuKhoa = (query["q"] ?? "").Trim();
        if (loc.TuKhoa.Length > 100)
            throw new FormatException("Từ khóa tìm kiếm tối đa 100 ký tự.");

        loc.DanhMuc = DocMa(query["danhmuc"], "Danh mục");
        loc.LoaiDa = DocMa(query["loaida"], "Loại đá");
        loc.GiaTu = DocGia(query["giatu"]);
        loc.GiaDen = DocGia(query["giaden"]);
        if (loc.GiaTu.HasValue && loc.GiaDen.HasValue && loc.GiaTu > loc.GiaDen)
            throw new FormatException("Giá từ không được lớn hơn giá đến.");

        string conHang = query["conhang"];
        if (!string.IsNullOrEmpty(conHang) && conHang != "1")
            throw new FormatException("Tùy chọn còn hàng không hợp lệ.");
        loc.ConHang = conHang == "1";

        string sapXep = query["sapxep"];
        if (!string.IsNullOrEmpty(sapXep))
        {
            if (Array.FindIndex(KieuSapXep, k => k.Key == sapXep) < 0)
                throw new FormatException("Kiểu sắp xếp không hợp lệ.");
            loc.SapXep = sapXep;
        }

        string trang = query["trang"];
        if (!string.IsNullOrEmpty(trang))
        {
            int so;
            if (!int.TryParse(trang, NumberStyles.None, CultureInfo.InvariantCulture, out so) || so < 1 || so > 100000)
                throw new FormatException("Số trang không hợp lệ.");
            loc.Trang = so;
        }
        return loc;
    }

    private static string DocMa(string giaTri, string ten)
    {
        if (string.IsNullOrEmpty(giaTri)) return "";
        if (!MaHopLe.IsMatch(giaTri))
            throw new FormatException(ten + " không hợp lệ.");
        return giaTri;
    }

    /// <summary>Nhận số nguyên VND, cho phép dấu chấm/dấu phẩy/khoảng trắng phân tách hàng nghìn.</summary>
    public static decimal? DocGia(string giaTri)
    {
        if (string.IsNullOrWhiteSpace(giaTri)) return null;
        string so = giaTri.Replace(".", "").Replace(",", "").Replace(" ", "").Trim();
        decimal gia;
        if (!decimal.TryParse(so, NumberStyles.None, CultureInfo.InvariantCulture, out gia) || gia > GiaToiDa)
            throw new FormatException("Giá phải là số nguyên từ 0 đến 100.000.000.000 đồng.");
        return gia;
    }

    /// <summary>Tạo query giữ nguyên bộ lọc hiện tại, đổi một số tham số (giá trị null là bỏ tham số).</summary>
    public string Url(params string[] thayDoi)
    {
        NameValueCollection q = HttpUtility.ParseQueryString("");
        if (TuKhoa != "") q["q"] = TuKhoa;
        if (DanhMuc != "") q["danhmuc"] = DanhMuc;
        if (LoaiDa != "") q["loaida"] = LoaiDa;
        if (GiaTu.HasValue) q["giatu"] = GiaTu.Value.ToString("0", CultureInfo.InvariantCulture);
        if (GiaDen.HasValue) q["giaden"] = GiaDen.Value.ToString("0", CultureInfo.InvariantCulture);
        if (ConHang) q["conhang"] = "1";
        if (SapXep != "noi_bat") q["sapxep"] = SapXep;
        if (Trang > 1) q["trang"] = Trang.ToString(CultureInfo.InvariantCulture);

        bool doiTrang = false;
        for (int i = 0; i + 1 < thayDoi.Length; i += 2)
        {
            if (thayDoi[i] == "trang") doiTrang = true;
            if (string.IsNullOrEmpty(thayDoi[i + 1])) q.Remove(thayDoi[i]);
            else q[thayDoi[i]] = thayDoi[i + 1];
        }
        // Đổi bộ lọc thì quay về trang 1.
        if (!doiTrang && thayDoi.Length > 0) q.Remove("trang");

        string chuoi = q.ToString();
        return VirtualPathUtility.ToAbsolute("~/SanPham.aspx") + (chuoi.Length > 0 ? "?" + chuoi : "");
    }
}

public class KhoangGia
{
    public KhoangGia(string nhan, decimal? tu, decimal? den)
    {
        Nhan = nhan;
        Tu = tu;
        Den = den;
    }

    public string Nhan { get; private set; }
    public decimal? Tu { get; private set; }
    public decimal? Den { get; private set; }
}
