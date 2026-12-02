/// <summary>
/// Mã kết quả của các procedure đơn hàng (F04) và lời nhắn tiếng Việt tương ứng. Không hiển thị lỗi SQL thô.
/// </summary>
public static class KetQuaDonHang
{
    public const string ThanhCong = "thanh_cong";
    public const string DaTonTai = "da_ton_tai";
    public const string GiaDoi = "gia_doi";
    public const string KhongDuTon = "khong_du_ton";
    public const string GioTrong = "gio_trong";
    public const string KhongHopLe = "khong_hop_le";
    public const string KhongCoQuyen = "khong_co_quyen";
    public const string XungDot = "xung_dot";
    public const string KhongTimThay = "khong_tim_thay";
    public const string HetHan = "het_han";
    public const string VuotSoTien = "vuot_so_tien";
    public const string CoLichSu = "co_lich_su";

    public static string ThongBao(string ketQua)
    {
        switch (ketQua)
        {
            case ThanhCong: return "Đã thực hiện xong.";
            case DaTonTai: return "Thao tác này đã được ghi nhận trước đó, không thực hiện lại.";
            case GiaDoi: return "Giá đã thay đổi. Vui lòng xem lại giá mới trước khi tiếp tục.";
            case KhongDuTon: return "Không còn đủ hàng cho một số sản phẩm.";
            case GioTrong: return "Chưa có sản phẩm nào để đặt.";
            case KhongCoQuyen: return "Tài khoản của bạn không có quyền thực hiện thao tác này.";
            case XungDot: return "Đơn vừa được người khác cập nhật. Tải lại để xem trạng thái mới nhất.";
            case KhongTimThay: return "Không tìm thấy đơn hàng.";
            case HetHan: return "Đơn đã quá 24 giờ chưa được xác nhận nên đã tự hủy và trả lại hàng.";
            case VuotSoTien: return "Số tiền vượt quá mức được phép cho đơn này.";
            case CoLichSu: return "Đơn đã gửi xử lý hoặc đã có giao dịch nên không xóa được. Hãy hủy hoặc lưu trữ đơn.";
            case "chua_ket_thuc": return "Chỉ lưu trữ được đơn đã hoàn thành hoặc đã hủy.";
            case "con_tien": return "Đơn đã hủy nhưng còn tiền khách đã trả chưa hoàn. Ghi nhận hoàn tiền trước khi lưu trữ.";
            case "dang_hoan": return "Đơn đang có yêu cầu hoàn hàng chưa xử lý xong nên chưa lưu trữ được.";
            default: return "Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.";
        }
    }
}
