using System;
using System.Web;

/// <summary>
/// Lớp nền cho mọi trang trong ~/Admin. Global.asax đã chặn người chưa đăng nhập và người thiếu quyền mở trang;
/// lớp này cung cấp người dùng hiện tại và kiểm tra quyền cho từng thao tác ghi.
/// </summary>
public abstract class TrangQuanTri : TrangCoCsrf
{
    protected DanhTinhTaiKhoan NguoiDung
    {
        get { return XacThucTaiKhoan.HienTai(Context); }
    }

    protected bool CoQuyen(string quyen)
    {
        return PhanQuyen.Co(NguoiDung, quyen);
    }

    /// <summary>Gọi đầu mỗi handler ghi dữ liệu: thiếu quyền thì dừng request với 403, kể cả khi POST được tạo tay.</summary>
    protected void YeuCauQuyen(string quyen)
    {
        if (!CoQuyen(quyen))
            throw new HttpException(403, "Bạn không có quyền thực hiện thao tác này.");
    }

    protected override void OnInit(EventArgs e)
    {
        if (NguoiDung == null && !(this is ITrangCongKhaiQuanTri))
            throw new HttpException(401, "Cần đăng nhập.");
        base.OnInit(e);
    }
}

/// <summary>Đánh dấu trang quản trị mở được khi chưa đăng nhập (chỉ trang Đăng nhập).</summary>
public interface ITrangCongKhaiQuanTri
{
}
