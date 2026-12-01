<%@ Page Title="Chi tiết sản phẩm | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="ChiTietSanPham.aspx.cs" Inherits="ChiTietSanPham" %>
<%@ Register Src="~/Controls/TheSanPham.ascx" TagPrefix="gw" TagName="TheSanPham" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-product">
        <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="empty-state">
            <h1><asp:Literal ID="lit_tieudeloi" runat="server" /></h1>
            <p><asp:Literal ID="lit_loi" runat="server" /></p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem bảng giá</a>
        </asp:Panel>

        <asp:PlaceHolder ID="ph_sanpham" runat="server">
            <nav class="breadcrumb" aria-label="Vị trí trang">
                <ol>
                    <li><a href="<%= ResolveUrl("~/Default.aspx") %>">Trang chủ</a></li>
                    <li><a href="<%= ResolveUrl("~/SanPham.aspx") %>">Bảng giá</a></li>
                    <li><a href="<%: HienThiSanPham.UrlDanhMuc(SP["DanhMucMa"]) %>"><%: SP["TenDanhMuc"] %></a></li>
                    <li aria-current="page"><%: SP["Ten"] %></li>
                </ol>
            </nav>

            <div class="product-detail">
                <section class="gallery" aria-label="Ảnh sản phẩm">
                    <figure class="gallery-main">
                        <img id="anh-chinh" src="<%: AnhDauTien %>" alt="<%: MoTaAnhDauTien %>" width="1200" height="1200" fetchpriority="high" />
                    </figure>
                    <asp:Repeater ID="rpt_anh" runat="server">
                        <HeaderTemplate><ul class="gallery-thumbs"></HeaderTemplate>
                        <ItemTemplate>
                            <li>
                                <a href="<%#: HienThiSanPham.UrlAnh(Eval("Id"), Eval("MaBam")) %>" data-gallery-thumb
                                   aria-label="Xem ảnh <%# Container.ItemIndex + 1 %>"<%# Container.ItemIndex == 0 ? " aria-current=\"true\"" : "" %>
                                   data-alt="<%#: Eval("MoTaAnh") %>">
                                    <img src="<%#: HienThiSanPham.UrlAnh(Eval("Id"), Eval("MaBam")) %>" alt="" width="120" height="120" loading="lazy" />
                                </a>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ul></FooterTemplate>
                    </asp:Repeater>
                </section>

                <section class="buy-box" aria-labelledby="ten-sp">
                    <a class="product-category" href="<%: HienThiSanPham.UrlDanhMuc(SP["DanhMucMa"]) %>"><%: SP["TenDanhMuc"] %></a>
                    <h1 id="ten-sp"><%: SP["Ten"] %></h1>
                    <p class="product-code">Mã sản phẩm <strong><%: SP["Ma"] %></strong></p>
                    <p class="buy-price"><%: HienThiSanPham.Gia(SP["Gia"]) %></p>

                    <p class="<%= ConHang ? (CoTheBan <= 3 ? "stock-line stock-low" : "stock-line stock-in") : "stock-line stock-out" %>">
                        <%= BieuTuong.Svg(ConHang ? "circle-check" : "circle-alert") %>
                        <span><%: DongTinhTrang %></span>
                    </p>

                    <dl class="key-specs">
                        <asp:Repeater ID="rpt_thongsochinh" runat="server">
                            <ItemTemplate><div><dt><%#: Eval("Key") %></dt><dd><%#: Eval("Value") %></dd></div></ItemTemplate>
                        </asp:Repeater>
                    </dl>

                    <%-- Chọn số lượng và Thêm vào giỏ: bật ở gói giỏ hàng (F03). --%>
                    <asp:Panel ID="pnl_mua" runat="server" Visible="false" CssClass="buy-actions" />

                    <div class="buy-contact">
                        <% if (ConHang) { %>
                        <a class="btn btn-primary btn-block" href="tel:<%= ThongTinCuaHang.DienThoaiLienKet %>"><%= BieuTuong.Svg("phone") %>Gọi đặt hàng <%= ThongTinCuaHang.DienThoai %></a>
                        <% } else { %>
                        <button type="button" class="btn btn-block" disabled><%= BieuTuong.Svg("lock") %>Tạm hết hàng</button>
                        <p class="buy-note">Mẫu này hiện không còn hàng để bán. Gọi <a href="tel:<%= ThongTinCuaHang.DienThoaiLienKet %>"><%= ThongTinCuaHang.DienThoai %></a> để hỏi mẫu tương tự hoặc xem các sản phẩm cùng danh mục bên dưới.</p>
                        <% } %>
                    </div>

                    <ul class="buy-assurance">
                        <li><%= BieuTuong.Svg("banknote") %>Thanh toán khi nhận hàng</li>
                        <li><%= BieuTuong.Svg("truck") %>Phí giao <%= HienThiSanPham.Gia(ThongTinCuaHang.PhiGiaoHang) %> cho mỗi đơn</li>
                        <li><%= BieuTuong.Svg("package-search") %>Theo dõi đơn bằng liên kết riêng</li>
                    </ul>
                </section>
            </div>

            <div class="product-info">
                <section class="product-description" aria-labelledby="mo-ta">
                    <h2 id="mo-ta">Mô tả</h2>
                    <p><%: SP["MoTa"] %></p>
                </section>
                <section class="product-specs" aria-labelledby="thong-so">
                    <h2 id="thong-so">Thông số chi tiết</h2>
                    <table class="spec-table">
                        <tbody>
                            <asp:Repeater ID="rpt_thongso" runat="server">
                                <ItemTemplate><tr><th scope="row"><%#: Eval("Key") %></th><td><%#: Eval("Value") %></td></tr></ItemTemplate>
                            </asp:Repeater>
                        </tbody>
                    </table>
                </section>
            </div>

            <%-- Đánh giá đã duyệt và điểm trung bình: gắn ở gói đánh giá (F08). --%>
            <asp:PlaceHolder ID="ph_danhgia" runat="server" Visible="false" />

            <asp:PlaceHolder ID="ph_lienquan" runat="server">
                <section class="related" aria-labelledby="lien-quan">
                    <div class="section-row">
                        <h2 id="lien-quan">Cùng danh mục <%: SP["TenDanhMuc"] %></h2>
                        <a href="<%: HienThiSanPham.UrlDanhMuc(SP["DanhMucMa"]) %>">Xem tất cả</a>
                    </div>
                    <gw:TheSanPham ID="ds_lienquan" runat="server" />
                </section>
            </asp:PlaceHolder>
        </asp:PlaceHolder>
    </div>
    <script src="<%= TaiNguyenTinh.Url("~/Scripts/gallery.js") %>" defer></script>
</asp:Content>
