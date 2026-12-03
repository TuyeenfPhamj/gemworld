<%@ Page Title="Giỏ hàng | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="GioHang.aspx.cs" Inherits="TrangGioHang" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-cart">
        <nav class="breadcrumb" aria-label="Vị trí trang">
            <ol>
                <li><a href="<%= ResolveUrl("~/Default.aspx") %>">Trang chủ</a></li>
                <li aria-current="page">Giỏ hàng</li>
            </ol>
        </nav>

        <header class="cart-head">
            <h1>Giỏ hàng</h1>
            <% if (Gio != null && Gio.Dong.Count > 0) { %>
            <p class="catalog-intro"><%= SoSanPham %> sản phẩm. Giá và số lượng còn bán được cập nhật mỗi lần bạn mở giỏ.</p>
            <% } %>
        </header>

        <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="empty-state">
            <h2>Giỏ hàng tạm thời chưa mở được</h2>
            <p>Hệ thống đang bận. Bạn vui lòng tải lại trang sau ít phút<%: ThongTinCuaHang.HoacGoi %>.</p>
        </asp:Panel>

        <asp:Panel ID="pnl_trong" runat="server" Visible="false" CssClass="empty-state cart-empty">
            <%= BieuTuong.Svg("shopping-bag", "empty-icon") %>
            <h2>Giỏ hàng đang trống</h2>
            <p>Chọn một món bạn thích trong bảng giá rồi bấm “Thêm vào giỏ hàng”.</p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem bảng giá</a>
        </asp:Panel>

        <asp:Panel ID="pnl_gio" runat="server" CssClass="cart-layout">
            <div class="cart-main">
                <asp:Panel ID="pnl_thongbao" runat="server" Visible="false" CssClass="notice notice-ok" role="status">
                    <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thongbao" runat="server" Mode="Encode" /></span>
                </asp:Panel>

                <% if (Gio.CoDoiGia) { %>
                <div class="notice notice-wait" role="alert">
                    <%= BieuTuong.Svg("info") %>
                    <div>
                        <p>Giá của một số sản phẩm đã thay đổi kể từ lúc bạn thêm vào giỏ. Giá mới được ghi bên dưới.</p>
                        <asp:Button ID="btn_dongygia" runat="server" Text="Đồng ý giá mới" CssClass="btn btn-outline btn-small" OnClick="btn_dongygia_Click" />
                    </div>
                </div>
                <% } %>
                <% if (Gio.CoDongKhongDatDuoc) { %>
                <div class="notice notice-error" role="alert">
                    <%= BieuTuong.Svg("circle-alert") %>
                    <p>Có sản phẩm đã hết hàng hoặc ngừng bán. Hãy xóa sản phẩm đó khỏi giỏ để tiếp tục đặt hàng.</p>
                </div>
                <% } %>

                <asp:Repeater ID="rpt_gio" runat="server" OnItemCommand="rpt_gio_ItemCommand">
                    <HeaderTemplate><ul class="cart-lines" aria-label="Sản phẩm trong giỏ"></HeaderTemplate>
                    <ItemTemplate>
                        <li class="cart-line<%# (bool)Eval("DatDuoc") ? "" : " is-unavailable" %>">
                            <a class="cart-thumb" href="<%#: HienThiSanPham.UrlChiTiet(Eval("Ma")) %>" tabindex="-1" aria-hidden="true">
                                <img src="<%#: HienThiSanPham.UrlAnh(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="120" height="120" loading="lazy" />
                            </a>
                            <div class="cart-info">
                                <a class="cart-name" href="<%#: HienThiSanPham.UrlChiTiet(Eval("Ma")) %>"><%#: Eval("Ten") %></a>
                                <span class="cart-spec"><%#: Eval("ThongSoNgan") %></span>
                                <span class="cart-code">Mã <%#: Eval("Ma") %></span>
                                <%# TinhTrangDong((DongGioHangHienTai)Container.DataItem) %>
                            </div>
                            <div class="cart-price">
                                <span class="cart-unit"><%# HienThiSanPham.Gia(Eval("Gia")) %></span>
                                <%# (bool)Eval("DoiGia") ? "<span class=\"price-old\">Trước đây " + HienThiSanPham.Gia(Eval("GiaDaXem")) + "</span>" : "" %>
                            </div>
                            <div class="cart-qty">
                                <div class="stepper" role="group" aria-label="Số lượng <%#: Eval("Ten") %>">
                                    <asp:LinkButton ID="btn_giam" runat="server" CssClass="stepper-btn" CommandName="giam" CommandArgument='<%# Eval("SanPhamId") %>'
                                        Enabled='<%# (bool)Eval("DatDuoc") %>' ToolTip="Giảm số lượng"><%# BieuTuong.Svg("minus") %><span class="visually-hidden">Giảm số lượng</span></asp:LinkButton>
                                    <span class="stepper-value" aria-live="polite"><%# Eval("SoLuong") %></span>
                                    <asp:LinkButton ID="btn_tang" runat="server" CssClass="stepper-btn" CommandName="tang" CommandArgument='<%# Eval("SanPhamId") %>'
                                        Enabled='<%# (bool)Eval("DatDuoc") && (int)Eval("SoLuong") < (int)Eval("GioiHan") %>' ToolTip="Tăng số lượng"><%# BieuTuong.Svg("plus") %><span class="visually-hidden">Tăng số lượng</span></asp:LinkButton>
                                </div>
                                <asp:LinkButton ID="btn_xoa" runat="server" CssClass="cart-remove" CommandName="xoa" CommandArgument='<%# Eval("SanPhamId") %>'><%# BieuTuong.Svg("trash-2") %>Xóa</asp:LinkButton>
                            </div>
                            <div class="cart-total"><%# (bool)Eval("DatDuoc") ? HienThiSanPham.Gia(Eval("ThanhTien")) : "—" %></div>
                        </li>
                    </ItemTemplate>
                    <FooterTemplate></ul></FooterTemplate>
                </asp:Repeater>

                <div class="cart-actions">
                    <a class="btn-link" href="<%= ResolveUrl("~/SanPham.aspx") %>"><%= BieuTuong.Svg("arrow-left") %>Tiếp tục mua</a>
                    <asp:LinkButton ID="btn_xoahet" runat="server" CssClass="btn-link btn-link-muted" OnClick="btn_xoahet_Click"
                        OnClientClick="return confirm('Xóa toàn bộ sản phẩm trong giỏ hàng?');">Xóa toàn bộ giỏ</asp:LinkButton>
                </div>
            </div>

            <aside class="cart-summary" aria-labelledby="tom-tat">
                <h2 id="tom-tat">Tóm tắt</h2>
                <dl>
                    <div><dt>Tạm tính (<%= Gio.SoLuongDatDuoc %> sản phẩm)</dt><dd><%= HienThiSanPham.Gia(Gio.TamTinh) %></dd></div>
                    <div><dt>Phí giao hàng</dt><dd><%= HienThiSanPham.Gia(ThongTinCuaHang.PhiGiaoHang) %></dd></div>
                    <div class="summary-total"><dt>Tổng thanh toán</dt><dd><%= HienThiSanPham.Gia(Gio.TamTinh + (Gio.SoLuongDatDuoc > 0 ? ThongTinCuaHang.PhiGiaoHang : 0)) %></dd></div>
                </dl>
                <% if (Gio.SanSangDat && DieuHuong.CoDatHang) { %>
                <a class="btn btn-primary btn-block" href="<%= ResolveUrl("~/DatHang.aspx") %>">Tiến hành đặt hàng</a>
                <% } else if (Gio.SanSangDat && ThongTinCuaHang.DienThoai.Length > 0) { %>
                <a class="btn btn-primary btn-block" href="tel:<%: ThongTinCuaHang.DienThoaiLienKet %>"><%= BieuTuong.Svg("phone") %>Gọi đặt hàng <%: ThongTinCuaHang.DienThoai %></a>
                <p class="summary-note">Đọc mã các sản phẩm trong giỏ để cửa hàng lên đơn cho bạn.</p>
                <% } else { %>
                <button type="button" class="btn btn-block" disabled>Tiến hành đặt hàng</button>
                <p class="summary-note"><%: Gio.CoDoiGia ? "Bấm “Đồng ý giá mới” để tiếp tục." : "Xóa sản phẩm không còn bán để tiếp tục." %></p>
                <% } %>
                <ul class="summary-facts">
                    <li><%= BieuTuong.Svg("banknote") %>Thanh toán khi nhận hàng</li>
                    <li><%= BieuTuong.Svg("clock") %>Giỏ hàng được giữ trong lúc bạn mua sắm; để lâu không thao tác, giỏ sẽ được làm mới</li>
                    <li><%= BieuTuong.Svg("info") %>Hàng chỉ được giữ cho bạn sau khi đặt hàng thành công</li>
                </ul>
            </aside>
        </asp:Panel>
    </div>
</asp:Content>
