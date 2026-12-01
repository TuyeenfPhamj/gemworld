using System.Data;

/// <summary>Thông tin cửa hàng và kênh liên hệ (bảng THONG_TIN_CUA_HANG, một dòng).</summary>
public class DAO_CUA_HANG : DAO_CoSo
{
    /// <summary>Dòng thông tin cửa hàng; null nếu database chưa chạy script 028.</summary>
    public DataRow ThongTin()
    {
        DataTable bang = DocDuLieu("dbo.sp_CuaHang_ThongTin").Tables[0];
        return bang.Rows.Count == 0 ? null : bang.Rows[0];
    }
}
