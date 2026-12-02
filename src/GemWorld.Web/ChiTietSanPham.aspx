<%@ Page Title="Chi tiết sản phẩm | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="ChiTietSanPham.aspx.cs" Inherits="ChiTietSanPham" %>
<%@ Register Src="~/Controls/TheSanPham.ascx" TagPrefix="gw" TagName="TheSanPham" %>
<%@ Register Src="~/Controls/DanhGiaSanPham.ascx" TagPrefix="gw" TagName="DanhGiaSanPham" %>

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
                    <% if (SoDanhGia > 0) { %>
                    <a class="rating-line" href="#danh-gia"><%= HienThiDanhGia.Sao(DiemDanhGia) %><span><%: HienThiDanhGia.DiemTrungBinh(DiemDanhGia) %>/5 · <%= SoDanhGia %> đánh giá</span></a>
                    <% } %>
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

                    <asp:Panel ID="pnl_thongbao" runat="server" Visible="false" role="status">
                        <asp:Literal ID="lit_thongbao" runat="server" />
                    </asp:Panel>

                    <asp:Panel ID="pnl_mua" runat="server" CssClass="buy-actions">
                        <% if (GioiHanMua > 1) { %>
                        <div class="qty-field">
                            <label for="txt_soluong">Số lượng</label>
                            <div class="stepper" data-stepper>
                                <button type="button" class="stepper-btn" data-step="-1" aria-label="Giảm số lượng"><%= BieuTuong.Svg("minus") %></button>
                                <asp:TextBox ID="txt_soluong" runat="server" Text="1" CssClass="stepper-input" inputmode="numeric" MaxLength="2" />
                                <button type="button" class="stepper-btn" data-step="1" aria-label="Tăng số lượng"><%= BieuTuong.Svg("plus") %></button>
                            </div>
                            <span class="qty-hint">Tối đa <%= GioiHanMua %> mỗi đơn</span>
                        </div>
                        <% } else { %>
                        <p class="qty-hint qty-single">Món độc bản, mỗi đơn đặt được 1 chiếc.</p>
                        <% } %>
                        <asp:Button ID="btn_themgio" runat="server" Text="Thêm vào giỏ hàng" CssClass="btn btn-primary btn-block" OnClick="btn_themgio_Click" />
                        <% if (DaTrongGio > 0) { %>
                        <p class="buy-note">Giỏ hàng đang có <%= DaTrongGio %> sản phẩm này. <a href="<%= ResolveUrl("~/GioHang.aspx") %>">Xem giỏ hàng</a></p>
                        <% } %>
                    </asp:Panel>

                    <div class="buy-contact">
                        <% if (ConHang) { %>
                        <p class="buy-note">Cần tư vấn chọn size hoặc chọn đá? Gọi <a href="tel:<%: ThongTinCuaHang.DienThoaiLienKet %>"><%: ThongTinCuaHang.DienThoai %></a>.</p>
                        <% } else { %>
                        <button type="button" class="btn btn-block" disabled><%= BieuTuong.Svg("lock") %>Tạm hết hàng</button>
                        <p class="buy-note">Mẫu này hiện không còn hàng để bán. Gọi <a href="tel:<%: ThongTinCuaHang.DienThoaiLienKet %>"><%: ThongTinCuaHang.DienThoai %></a> để hỏi mẫu tương tự hoặc xem các sản phẩm cùng danh mục bên dưới.</p>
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
                    <div class="prose"><%= MoTaHtml %></div>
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

            <%-- Đánh giá đã duyệt và điểm trung bình (F08). --%>
            <asp:PlaceHolder ID="ph_danhgia" runat="server">
                <gw:DanhGiaSanPham ID="ds_danhgia" runat="server" />
            </asp:PlaceHolder>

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
