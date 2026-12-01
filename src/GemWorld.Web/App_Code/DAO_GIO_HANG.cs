using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Linq;
using System.Xml.Linq;

/// <summary>Đọc giá, tồn bán và trạng thái hiện tại của các sản phẩm trong giỏ. Không thay đổi kho.</summary>
public class DAO_GIO_HANG : DAO_CoSo
{
    public DataTable Doc(IEnumerable<int> danhSachId)
    {
        XElement xml = new XElement("gio", danhSachId.Distinct().Select(id =>
            new XElement("sp", new XAttribute("id", id.ToString(CultureInfo.InvariantCulture)))));
        return DocDuLieu("dbo.sp_GioHang_Doc",
            new SqlParameter("@DanhSach", SqlDbType.Xml) { Value = xml.ToString(SaveOptions.DisableFormatting) }).Tables[0];
    }

    /// <summary>Sản phẩm đang bán theo mã: Id, Ma, Gia, CoTheBan, QuanLyRiengLe; null nếu không bán.</summary>
    public DataRow SanPhamTheoMa(string ma)
    {
        DataTable bang = DocDuLieu("dbo.sp_GioHang_SanPhamTheoMa",
            new SqlParameter("@Ma", SqlDbType.VarChar, 30) { Value = ma }).Tables[0];
        return bang.Rows.Count == 0 ? null : bang.Rows[0];
    }
}
