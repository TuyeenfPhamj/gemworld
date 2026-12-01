using System.Configuration;
using System.Data;
using System.Data.SqlClient;

/// <summary>
/// Lớp nền của mọi DAO: cấp kết nối chưa mở và command gọi stored procedure.
/// Không tự mở kết nối, không tạo database khi website khởi động.
/// </summary>
public abstract class DAO_CoSo
{
    /// <summary>Tên chuỗi kết nối trong ConnectionStrings.config.</summary>
    public const string TenKetNoi = "GemWorld";

    /// <summary>Thời gian chờ mặc định của một lệnh SQL (giây).</summary>
    protected const int ThoiGianChoLenh = 15;

    protected SqlConnection TaoKetNoi()
    {
        ConnectionStringSettings cauHinh = ConfigurationManager.ConnectionStrings[TenKetNoi];

        if (cauHinh == null || string.IsNullOrWhiteSpace(cauHinh.ConnectionString))
        {
            throw new ConfigurationErrorsException("Chưa cấu hình kết nối GemWorld.");
        }

        return new SqlConnection(cauHinh.ConnectionString);
    }

    /// <summary>
    /// Tạo command gọi stored procedure trên kết nối cho trước; người gọi chịu trách nhiệm using/Dispose.
    /// </summary>
    protected SqlCommand TaoLenh(SqlConnection ketNoi, string tenThuTuc)
    {
        SqlCommand lenh = new SqlCommand(tenThuTuc, ketNoi);
        lenh.CommandType = CommandType.StoredProcedure;
        lenh.CommandTimeout = ThoiGianChoLenh;
        return lenh;
    }

    /// <summary>
    /// Gọi stored procedure chỉ đọc và trả mọi bảng kết quả trong một DataSet.
    /// </summary>
    protected DataSet DocDuLieu(string tenThuTuc, params SqlParameter[] thamSo)
    {
        using (SqlConnection ketNoi = TaoKetNoi())
        using (SqlCommand lenh = TaoLenh(ketNoi, tenThuTuc))
        using (SqlDataAdapter adapter = new SqlDataAdapter(lenh))
        {
            lenh.Parameters.AddRange(thamSo);
            DataSet duLieu = new DataSet();
            ketNoi.Open();
            adapter.Fill(duLieu);
            return duLieu;
        }
    }

    protected static SqlParameter ThamSoChuoi(string ten, SqlDbType kieu, int doDai, string giaTri)
    {
        return new SqlParameter(ten, kieu, doDai) { Value = string.IsNullOrEmpty(giaTri) ? (object)System.DBNull.Value : giaTri };
    }

    protected static SqlParameter ThamSoTien(string ten, decimal? giaTri)
    {
        return new SqlParameter(ten, SqlDbType.Decimal) { Precision = 18, Scale = 0, Value = (object)giaTri ?? System.DBNull.Value };
    }
}
