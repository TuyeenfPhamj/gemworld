using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Web;
using System.Web.Caching;

/// <summary>
/// Danh mục cho menu đầu trang và footer, đọc từ bảng DANH_MUC (lưu đệm 5 phút).
/// Lỗi SQL không làm hỏng trang: menu chỉ còn mục Bảng giá và Liên hệ.
/// </summary>
public static class MenuDanhMuc
{
    private const string KhoaDem = "GemWorld.MenuDanhMuc";

    public static IList<KeyValuePair<string, string>> Lay()
    {
        var danhSach = HttpRuntime.Cache[KhoaDem] as List<KeyValuePair<string, string>>;
        if (danhSach != null) return danhSach;

        danhSach = new List<KeyValuePair<string, string>>();
        try
        {
            foreach (DataRow dong in new DAO_SAN_PHAM().DanhSachDanhMuc().Rows)
                danhSach.Add(new KeyValuePair<string, string>((string)dong["Ma"], (string)dong["Ten"]));
            HttpRuntime.Cache.Insert(KhoaDem, danhSach, null, DateTime.UtcNow.AddMinutes(5), Cache.NoSlidingExpiration);
        }
        catch (SqlException)
        {
        }
        catch (ConfigurationErrorsException)
        {
        }
        return danhSach;
    }

    /// <summary>Gọi sau khi quản trị thêm/sửa/xóa danh mục để menu cập nhật ngay.</summary>
    public static void LamMoi()
    {
        HttpRuntime.Cache.Remove(KhoaDem);
    }
}
