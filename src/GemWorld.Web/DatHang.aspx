<%@ Page Title="Đặt hàng | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="DatHang.aspx.cs" Inherits="TrangDatHang" %>

<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server">
    <meta name="robots" content="noindex" />
</asp:Content>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-checkout">
        <nav class="breadcrumb" aria-label="Vị trí trang">
            <ol>
                <li><a href="<%= ResolveUrl("~/Default.aspx") %>">Trang chủ</a></li>
                <li><a href="<%= ResolveUrl("~/GioHang.aspx") %>">Giỏ hàng</a></li>
                <li aria-current="page">Đặt hàng</li>
            </ol>
        </nav>

        <header class="cart-head">
            <h1>Đặt hàng</h1>
            <p class="catalog-intro">Kiểm tra sản phẩm, điền thông tin nhận hàng rồi bấm “Đặt hàng”. Không cần tạo tài khoản.</p>
        </header>

        <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="empty-state">
            <h2><asp:Literal ID="lit_tieudeloi" runat="server" Mode="Encode" /></h2>
            <p><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/GioHang.aspx") %>">Về giỏ hàng</a>
        </asp:Panel>

        <asp:Panel ID="pnl_dathang" runat="server" CssClass="cart-layout">
            <div class="cart-main">
                <asp:Panel ID="pnl_thongbao" runat="server" Visible="false" role="alert">
                    <%= BieuTuong.Svg("circle-alert") %>
                    <div>
                        <p><asp:Literal ID="lit_thongbao" runat="server" Mode="Encode" /></p>
                        <asp:Repeater ID="rpt_vande" runat="server" EnableViewState="false">
                            <HeaderTemplate><ul class="notice-list"></HeaderTemplate>
                            <ItemTemplate><li><%#: Container.DataItem %></li></ItemTemplate>
                            <FooterTemplate></ul></FooterTemplate>
                        </asp:Repeater>
                        <% if (CanVeGio) { %><p><a href="<%= ResolveUrl("~/GioHang.aspx") %>">Về giỏ hàng để điều chỉnh</a></p><% } %>
                    </div>
                </asp:Panel>

                <section class="checkout-card" aria-labelledby="tt-nhan">
                    <h2 id="tt-nhan">Thông tin nhận hàng</h2>
                    <div class="form-grid">
                        <div class="form-field">
                            <label for="txt_ten">Họ tên người nhận</label>
                            <asp:TextBox ID="txt_ten" runat="server" CssClass="text-input" MaxLength="100" autocomplete="name" />
                            <asp:RequiredFieldValidator ID="rfv_ten" runat="server" ControlToValidate="txt_ten" Display="Dynamic"
                                CssClass="field-error" ErrorMessage="Nhập họ tên người nhận." ValidationGroup="dathang" />
                            <asp:Label ID="lbl_ten" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                        <div class="form-field">
                            <label for="txt_dienthoai">Số điện thoại</label>
                            <asp:TextBox ID="txt_dienthoai" runat="server" CssClass="text-input" MaxLength="16" TextMode="Phone" autocomplete="tel" inputmode="tel" />
                            <asp:RequiredFieldValidator ID="rfv_dienthoai" runat="server" ControlToValidate="txt_dienthoai" Display="Dynamic"
                                CssClass="field-error" ErrorMessage="Nhập số điện thoại để cửa hàng gọi xác nhận." ValidationGroup="dathang" />
                            <asp:RegularExpressionValidator ID="rev_dienthoai" runat="server" ControlToValidate="txt_dienthoai" Display="Dynamic"
                                ValidationExpression="^\s*(\+?84|0)[\s.\-]*[1-9]([\s.\-]*\d){8}\s*$" CssClass="field-error"
                                ErrorMessage="Số điện thoại gồm 10 chữ số, bắt đầu bằng 0 (hoặc +84)." ValidationGroup="dathang" />
                            <asp:Label ID="lbl_dienthoai" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                        <div class="form-field form-field-wide">
                            <label for="txt_diachi">Địa chỉ nhận hàng</label>
                            <asp:TextBox ID="txt_diachi" runat="server" CssClass="text-input" MaxLength="300" autocomplete="street-address"
                                placeholder="Số nhà, đường, phường/xã, quận/huyện, tỉnh/thành" />
                            <asp:RequiredFieldValidator ID="rfv_diachi" runat="server" ControlToValidate="txt_diachi" Display="Dynamic"
                                CssClass="field-error" ErrorMessage="Nhập địa chỉ nhận hàng." ValidationGroup="dathang" />
                            <asp:Label ID="lbl_diachi" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                        <div class="form-field form-field-wide">
                            <label for="txt_ghichu">Ghi chú cho cửa hàng <span class="label-optional">(không bắt buộc)</span></label>
                            <asp:TextBox ID="txt_ghichu" runat="server" CssClass="text-input" TextMode="MultiLine" Rows="3" MaxLength="500"
                                placeholder="Ví dụ: gọi trước khi giao, size nhẫn cần đổi, gói quà" />
                            <asp:Label ID="lbl_ghichu" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                    </div>
                </section>

                <section class="checkout-card" aria-labelledby="tt-thanhtoan">
                    <h2 id="tt-thanhtoan">Thanh toán</h2>
                    <div class="pay-option">
                        <%= BieuTuong.Svg("banknote") %>
                        <div>
                            <strong>Thanh toán khi nhận hàng (COD)</strong>
                            <p>Trả tiền mặt cho người giao khi nhận hàng. Cửa hàng gọi xác nhận trước khi giao.</p>
                        </div>
                    </div>
                </section>
            </div>

            <aside class="cart-summary" aria-labelledby="tom-tat">
                <h2 id="tom-tat">Đơn hàng của bạn</h2>
                <asp:Repeater ID="rpt_dong" runat="server" EnableViewState="false">
                    <HeaderTemplate><ul class="checkout-lines"></HeaderTemplate>
                    <ItemTemplate>
                        <li>
                            <img src="<%#: HienThiSanPham.UrlAnh(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="56" height="56" loading="lazy" />
                            <div>
                                <span class="checkout-name"><%#: Eval("Ten") %></span>
                                <span class="checkout-meta"><%#: Eval("Ma") %> · SL <%# Eval("SoLuong") %> × <%# HienThiSanPham.Gia(Eval("DonGia")) %></span>
                            </div>
                            <span class="checkout-amount"><%# HienThiSanPham.Gia(Eval("ThanhTien")) %></span>
                        </li>
                    </ItemTemplate>
                    <FooterTemplate></ul></FooterTemplate>
                </asp:Repeater>
                <dl>
                    <div><dt>Tạm tính</dt><dd><%= HienThiSanPham.Gia(TamTinh) %></dd></div>
                    <div><dt>Phí giao hàng</dt><dd><%= HienThiSanPham.Gia(PhiGiao) %></dd></div>
                    <div class="summary-total"><dt>Tổng thanh toán</dt><dd><%= HienThiSanPham.Gia(TamTinh + PhiGiao) %></dd></div>
                </dl>
                <asp:Button ID="btn_dathang" runat="server" Text="Đặt hàng" CssClass="btn btn-primary btn-block" ValidationGroup="dathang"
                    OnClick="btn_dathang_Click" UseSubmitBehavior="true" data-dat-hang="" />
                <ul class="summary-facts">
                    <li><%= BieuTuong.Svg("clock") %>Hàng được giữ cho bạn 24 giờ trong lúc chờ cửa hàng gọi xác nhận</li>
                    <li><%= BieuTuong.Svg("package-search") %>Đặt xong bạn nhận liên kết riêng để theo dõi đơn</li>
                </ul>
            </aside>
        </asp:Panel>
    </div>
    <script src="<%= TaiNguyenTinh.Url("~/Scripts/dat-hang.js") %>" defer></script>
</asp:Content>
