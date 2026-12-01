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
}
