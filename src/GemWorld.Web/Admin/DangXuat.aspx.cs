using System;

/// <summary>
/// Đăng xuất chỉ nhận POST có token CSRF (nút trên thanh đầu trang hoặc nút xác nhận ở đây).
/// Mở bằng GET chỉ hiện trang xác nhận, không đăng xuất.
/// </summary>
public partial class QuanTri_DangXuat : TrangQuanTri
{
    protected void Page_Load(object sender, EventArgs e)
    {
        // POST từ biểu mẫu nhỏ trên header (không phải postback của trang này); token đã được TrangCoCsrf kiểm tra.
        if (Request.HttpMethod == "POST" && !IsPostBack)
            ThucHien();
    }

    protected void btn_dangxuat_Click(object sender, EventArgs e)
    {
        ThucHien();
    }

    private void ThucHien()
    {
        XacThucTaiKhoan.DangXuat(Context);
        ChuyenTrang("~/Admin/DangNhap.aspx?dangxuat=1");
    }
}
