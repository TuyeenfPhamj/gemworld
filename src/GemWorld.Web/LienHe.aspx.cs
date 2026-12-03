using System;
using System.Collections.Generic;
using System.Web.UI;

/// <summary>
/// Trang Liên hệ: thông tin cửa hàng và các kênh đã cấu hình trong THONG_TIN_CUA_HANG.
/// Website chưa nhận lời nhắn trực tuyến (không gửi email, không lưu nội dung) nên trang không có biểu mẫu
/// và nói rõ kênh nào đang nhận liên hệ, thay vì hiển thị một form không gửi được.
/// </summary>
public partial class TrangLienHe : Page
{
    protected bool CoThongTin;
    protected string TinhTrangKenh = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        CoThongTin = ThongTinCuaHang.DienThoai.Length > 0 || ThongTinCuaHang.DiaChi.Length > 0;
        if (!CoThongTin)
        {
            Response.StatusCode = 503;
            Response.TrySkipIisCustomErrors = true;
            return;
        }

        var kenh = new List<string>();
        if (ThongTinCuaHang.DienThoai.Length > 0) kenh.Add("điện thoại");
        if (ThongTinCuaHang.Zalo.Length > 0) kenh.Add("Zalo");
        if (ThongTinCuaHang.Email.Length > 0) kenh.Add("email");
        if (ThongTinCuaHang.FacebookUrl.Length > 0) kenh.Add("Facebook");
        if (ThongTinCuaHang.DiaChi.Length > 0) kenh.Add("trực tiếp tại cửa hàng");

        TinhTrangKenh = "GemWorld nhận liên hệ qua " + NoiDanhSach(kenh)
            + ". Website chưa nhận lời nhắn trực tuyến, bạn vui lòng dùng các kênh trên để được trả lời.";

        MetaDescription = "Liên hệ GemWorld" + (ThongTinCuaHang.DiaChi.Length > 0 ? " tại " + ThongTinCuaHang.DiaChi : "")
            + (ThongTinCuaHang.DienThoai.Length > 0 ? ", điện thoại " + ThongTinCuaHang.DienThoai : "")
            + ". Tư vấn chọn size, chọn đá và đặt trang sức.";
    }

    private static string NoiDanhSach(IList<string> muc)
    {
        if (muc.Count == 1) return muc[0];
        var dau = new List<string>(muc).GetRange(0, muc.Count - 1);
        return string.Join(", ", dau) + " và " + muc[muc.Count - 1];
    }
}
