<%@ Page Title="GemWorld — Trang sức và đá quý" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="TrangChu" %>
<%@ Register Src="~/Controls/TheSanPham.ascx" TagPrefix="gw" TagName="TheSanPham" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <section class="hero" aria-labelledby="hero-title">
        <div class="container">
            <div class="hero-copy">
                <h1 id="hero-title">Vẻ đẹp trong từng chi tiết</h1>
                <p class="hero-lead">Nhẫn, dây chuyền, bông tai và đá rời được chọn kỹ từng món. Chất liệu, loại đá và kích thước ghi rõ trên mỗi sản phẩm, giá niêm yết công khai.</p>
                <div class="hero-actions">
                    <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Khám phá sản phẩm</a>
                    <% if (DieuHuong.CoTraCuuDon) { %>
                    <a class="btn-link" href="<%= ResolveUrl("~/TraCuuDonHang.aspx") %>">Tra cứu đơn đã đặt</a>
                    <% } else { %>
                    <a class="btn-link" href="<%= ResolveUrl("~/LienHe.aspx") %>">Liên hệ cửa hàng</a>
                    <% } %>
                </div>
            </div>
            <figure class="hero-visual">
                <img src="<%= TaiNguyenTinh.Url("~/Images/brand/sapphire-cut.svg") %>" alt="Viên sapphire giác cắt tròn nhìn từ trên xuống" width="460" height="460" />
                <figcaption><strong>Sapphire xanh</strong>Giác cắt tròn 57 mặt</figcaption>
            </figure>
        </div>
    </section>

    <section class="assurance" aria-label="Cách GemWorld bán hàng">
        <div class="container">
            <ul>
                <li><%= BieuTuong.Svg("banknote") %><div><strong>Thanh toán khi nhận hàng</strong><p>Trả tiền cho người giao khi nhận được hàng.</p></div></li>
                <li><%= BieuTuong.Svg("truck") %><div><strong>Phí giao <%= ThongTinCuaHang.PhiGiaoHang.ToString("#,##0") %>đ</strong><p>Một mức cho mọi đơn, hiển thị trước khi bạn xác nhận.</p></div></li>
                <li><%= BieuTuong.Svg("package-search") %><div><strong>Theo dõi đơn bằng liên kết riêng</strong><p>Đặt xong là có liên kết xem trạng thái, không cần tạo tài khoản.</p></div></li>
            </ul>
        </div>
    </section>

    <asp:PlaceHolder ID="ph_catalog" runat="server">
        <section class="section" aria-labelledby="dm-title">
            <div class="container">
                <div class="section-row">
                    <h2 id="dm-title">Mua theo danh mục</h2>
                    <a href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem toàn bộ bảng giá</a>
                </div>
                <asp:Repeater ID="rpt_danhmuc" runat="server">
                    <HeaderTemplate><ul class="category-grid"></HeaderTemplate>
                    <ItemTemplate>
                        <li>
                            <a class="category-card" href="<%#: HienThiSanPham.UrlDanhMuc(Eval("Ma")) %>">
                                <span class="category-media"><img src="<%#: HienThiSanPham.UrlAnh(Eval("AnhDaiDienId"), Eval("AnhDaiDienMaBam")) %>" alt="" width="600" height="600" loading="lazy" decoding="async" /></span>
                                <span class="category-name"><%#: Eval("Ten") %></span>
                                <span class="category-count"><%# Eval("SoSanPham") %> mẫu</span>
                            </a>
                        </li>
                    </ItemTemplate>
                    <FooterTemplate></ul></FooterTemplate>
                </asp:Repeater>
            </div>
        </section>

        <section class="section section-tint" aria-labelledby="nb-title">
            <div class="container">
                <div class="section-row">
                    <h2 id="nb-title">Được chọn nhiều</h2>
                    <a href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem tất cả sản phẩm</a>
                </div>
                <gw:TheSanPham ID="ds_noibat" runat="server" />
            </div>
        </section>
    </asp:PlaceHolder>

    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="container">
        <p class="notice notice-wait" role="status">Danh sách sản phẩm tạm thời chưa tải được. Bạn vui lòng tải lại trang sau ít phút<%: ThongTinCuaHang.HoacGoi %>.</p>
    </asp:Panel>

    <section class="section" aria-labelledby="story-title">
        <div class="container story">
            <h2 id="story-title">Chọn trang sức như chọn một người bạn đồng hành</h2>
            <div>
                <p class="story-body">GemWorld bán trang sức gắn đá và đá quý rời cho những ai muốn biết rõ mình đang mua gì. Mỗi sản phẩm có mã riêng, ảnh rõ nét, thông số đầy đủ và số lượng còn lại được cập nhật theo kho.</p>
                <ul class="story-points">
                    <li><strong>Thông số minh bạch</strong><span>Chất liệu, hàm lượng, carat và kích cỡ ghi trên từng món.</span></li>
                    <li><strong>Giá chốt khi đặt</strong><span>Giá trên đơn giữ nguyên dù bảng giá thay đổi sau đó.</span></li>
                    <li><strong>Giữ hàng 24 giờ</strong><span>Đơn mới được giữ hàng trong lúc chờ cửa hàng xác nhận.</span></li>
                    <li><strong>Tư vấn trước khi mua</strong><span><a href="<%= ResolveUrl("~/LienHe.aspx") %>">Gọi hoặc ghé cửa hàng</a> để được tư vấn chọn size, chọn đá.</span></li>
                </ul>
            </div>
        </div>
    </section>
</asp:Content>
