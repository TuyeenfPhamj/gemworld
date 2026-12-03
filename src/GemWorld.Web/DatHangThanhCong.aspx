<%@ Page Title="Đặt hàng thành công | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="DatHangThanhCong.aspx.cs" Inherits="TrangDatHangThanhCong" %>

<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server">
    <meta name="robots" content="noindex" />
</asp:Content>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-order-done">
        <section class="order-done" aria-labelledby="dat-xong">
            <span class="order-done-icon"><%= BieuTuong.Svg("circle-check") %></span>
            <h1 id="dat-xong">Cảm ơn bạn đã đặt hàng</h1>
            <p class="order-done-lead">Mã đơn <strong><%: Don.Ma %></strong> · Tổng thanh toán <strong><%: HienThiSanPham.Gia(Don.TongTien) %></strong></p>

            <ol class="order-next">
                <li>
                    <strong>Cửa hàng gọi xác nhận</strong>
                    <span>GemWorld sẽ gọi số <%: HienThiDonHang.CheDienThoai(Don.DienThoai) %> để xác nhận đơn trước <%: HienThiDonHang.Gio(Don.HetHanGiuUtc) %>.
                    Hàng được giữ cho bạn đến lúc đó; quá hạn chưa xác nhận, đơn tự hủy.</span>
                </li>
                <li>
                    <strong>Giao hàng và thanh toán</strong>
                    <span>Bạn trả tiền cho người giao khi nhận hàng (COD).</span>
                </li>
            </ol>

            <div class="order-link-box">
                <label for="lien-ket-don">Liên kết theo dõi đơn của bạn</label>
                <div class="copy-field">
                    <input id="lien-ket-don" type="text" readonly value="<%: LienKet %>" />
                    <button type="button" class="btn btn-outline" data-copy-target="lien-ket-don" data-copied-text="Đã sao chép">Sao chép</button>
                </div>
                <p class="order-link-note"><%= BieuTuong.Svg("lock") %>Hãy lưu liên kết này. Đây là cách xem đơn trên website; ai có liên kết đều xem được thông tin đơn, nên đừng chia sẻ công khai.</p>
            </div>

            <div class="empty-actions">
                <a class="btn btn-primary" href="<%: LienKet %>">Xem đơn hàng</a>
                <a class="btn btn-outline" href="<%= ResolveUrl("~/SanPham.aspx") %>">Tiếp tục mua sắm</a>
            </div>
            <p class="empty-help">Cần đổi thông tin hoặc hủy đơn? <a href="<%= ResolveUrl("~/LienHe.aspx") %>">Liên hệ cửa hàng</a><%: ThongTinCuaHang.HoacGoi %> và đọc mã đơn <%: Don.Ma %>.</p>
        </section>
    </div>
    <script src="<%= TaiNguyenTinh.Url("~/Scripts/sao-chep.js") %>" defer></script>
</asp:Content>
