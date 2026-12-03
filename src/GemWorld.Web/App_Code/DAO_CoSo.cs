using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using DataAccess;

/// <summary>
/// Lớp nền của mọi DAO. Luồng truy cập dữ liệu của GemWorld:
/// trang ASPX → code-behind → DAO → <see cref="SqlDataAccess"/> (thư viện SqlDataAccess.dll, “SqlAccessLayer”)
/// → stored procedure → SQL Server.
/// Lớp này chỉ lấy chuỗi kết nối tên "GemWorld" từ ConnectionStrings.config và dựng tham số có kiểu;
/// mọi lệnh SQL đều chạy qua API của SqlDataAccess với CommandType.StoredProcedure.
/// Không tự tạo database, không ghép chuỗi SQL, không thay lỗi bằng dữ liệu giả.
/// Thời gian chờ lệnh là mặc định của thư viện (30 giây); thời gian chờ kết nối đặt trong chuỗi kết nối.
/// </summary>
public abstract class DAO_CoSo
{
    /// <summary>Tên chuỗi kết nối trong ConnectionStrings.config.</summary>
    public const string TenKetNoi = "GemWorld";

    /// <summary>Chuỗi kết nối của máy đang chạy; thiếu cấu hình thì báo lỗi, không tự đổi sang localhost/LocalDB.</summary>
    protected static string ChuoiKetNoi
    {
        get
        {
            ConnectionStringSettings cauHinh = ConfigurationManager.ConnectionStrings[TenKetNoi];
            if (cauHinh == null || string.IsNullOrWhiteSpace(cauHinh.ConnectionString))
                throw new ConfigurationErrorsException("Chưa cấu hình kết nối GemWorld trong ConnectionStrings.config.");
            return cauHinh.ConnectionString;
        }
    }

    /// <summary>Gọi procedure chỉ đọc, trả mọi bảng kết quả.</summary>
    protected DataSet DocDuLieu(string tenThuTuc, params SqlParameter[] thamSo)
    {
        return SqlDataAccess.ExecuteDataset(ChuoiKetNoi, CommandType.StoredProcedure, tenThuTuc, thamSo);
    }

    /// <summary>Gọi procedure ghi dữ liệu, trả số dòng bị ảnh hưởng theo SQL Server.</summary>
    protected int ThucThi(string tenThuTuc, params SqlParameter[] thamSo)
    {
        return SqlDataAccess.ExecuteNonQuery(ChuoiKetNoi, CommandType.StoredProcedure, tenThuTuc, thamSo);
    }

    /// <summary>Gọi procedure và lấy ô đầu tiên của kết quả (DBNull đổi thành null).</summary>
    protected object GiaTriDau(string tenThuTuc, params SqlParameter[] thamSo)
    {
        object giaTri = SqlDataAccess.ExecuteScalar(ChuoiKetNoi, CommandType.StoredProcedure, tenThuTuc, thamSo);
        return giaTri == DBNull.Value ? null : giaTri;
    }

    /// <summary>
    /// Chạy nhiều lệnh trong cùng một transaction: commit khi <paramref name="viec"/> hoàn tất,
    /// rollback khi có lỗi rồi ném lại. Bên trong dùng các overload có <see cref="SqlTransaction"/> bên dưới.
    /// Quy tắc tồn kho/tiền vẫn nằm trong procedure; transaction ở đây dành cho nhóm thao tác cần đi cùng nhau.
    /// </summary>
    protected T GiaoDich<T>(Func<SqlTransaction, T> viec)
    {
        using (SqlConnection ketNoi = new SqlConnection(ChuoiKetNoi))
        {
            ketNoi.Open();
            using (SqlTransaction giaoDich = ketNoi.BeginTransaction())
            {
                try
                {
                    T ketQua = viec(giaoDich);
                    giaoDich.Commit();
                    return ketQua;
                }
                catch
                {
                    giaoDich.Rollback();
                    throw;
                }
            }
        }
    }

    protected static DataSet DocDuLieu(SqlTransaction giaoDich, string tenThuTuc, params SqlParameter[] thamSo)
    {
        return SqlDataAccess.ExecuteDataset(giaoDich, CommandType.StoredProcedure, tenThuTuc, thamSo);
    }

    protected static int ThucThi(SqlTransaction giaoDich, string tenThuTuc, params SqlParameter[] thamSo)
    {
        return SqlDataAccess.ExecuteNonQuery(giaoDich, CommandType.StoredProcedure, tenThuTuc, thamSo);
    }

    protected static object GiaTriDau(SqlTransaction giaoDich, string tenThuTuc, params SqlParameter[] thamSo)
    {
        object giaTri = SqlDataAccess.ExecuteScalar(giaoDich, CommandType.StoredProcedure, tenThuTuc, thamSo);
        return giaTri == DBNull.Value ? null : giaTri;
    }

    protected static SqlParameter ThamSoChuoi(string ten, SqlDbType kieu, int doDai, string giaTri)
    {
        return new SqlParameter(ten, kieu, doDai) { Value = string.IsNullOrEmpty(giaTri) ? (object)DBNull.Value : giaTri };
    }

    protected static SqlParameter ThamSoTien(string ten, decimal? giaTri)
    {
        return new SqlParameter(ten, SqlDbType.Decimal) { Precision = 18, Scale = 0, Value = (object)giaTri ?? DBNull.Value };
    }
}
