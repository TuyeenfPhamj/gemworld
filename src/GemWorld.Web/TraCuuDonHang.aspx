<%@ Page Title="Tra cứu đơn hàng | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="TraCuuDonHang.aspx.cs" Inherits="TrangTraCuuDonHang" %>

<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server">
    <meta name="robots" content="noindex, nofollow" />
    <meta name="referrer" content="no-referrer" />
</asp:Content>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-lookup">
        <nav class="breadcrumb" aria-label="Vị trí trang">
            <ol>
                <li><a href="<%= ResolveUrl("~/Default.aspx") %>">Trang chủ</a></li>
                <li aria-current="page">Tra cứu đơn hàng</li>
            </ol>
        </nav>

        <asp:PlaceHolder ID="ph_nhap" runat="server">
            <header class="catalog-head">
                <h1>Tra cứu đơn hàng</h1>
                <p class="catalog-intro">Mở liên kết theo dõi bạn nhận được sau khi đặt hàng, hoặc dán liên kết đó vào ô dưới đây.</p>
            </header>

            <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="notice notice-error" role="alert">
                <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
            </asp:Panel>

            <section class="checkout-card lookup-form" aria-labelledby="dan-lien-ket">
                <h2 id="dan-lien-ket" class="visually-hidden">Dán liên kết theo dõi</h2>
                <div class="form-field">
                    <label for="txt_lienket">Liên kết theo dõi đơn</label>
                    <div class="copy-field">
                        <asp:TextBox ID="txt_lienket" runat="server" CssClass="text-input" MaxLength="400" autocomplete="off"
                            placeholder="Dán liên kết bắt đầu bằng http…" />
                        <asp:Button ID="btn_tracuu" runat="server" Text="Xem đơn" CssClass="btn btn-primary" OnClick="btn_tracuu_Click" />
                    </div>
                    <asp:Label ID="lbl_lienket" runat="server" CssClass="field-error" Visible="false" />
                </div>
                <p class="form-hint">Mất liên kết? <a href="<%= ResolveUrl("~/LienHe.aspx") %>">Liên hệ cửa hàng</a><%: ThongTinCuaHang.HoacGoi %>. Vì lý do bảo mật, cửa hàng xác minh trước khi gửi lại liên kết; website không tra đơn theo số điện thoại.</p>
            </section>
        </asp:PlaceHolder>

        <asp:PlaceHolder ID="ph_don" runat="server" Visible="false">
            <header class="order-head">
                <div>
                    <p class="order-code">Đơn hàng <strong><%: Don["Ma"] %></strong></p>
                    <h1><span class="<%= HienThiDonHang.LopTrangThai(Don["TrangThai"]) %>"><%: HienThiDonHang.TenTrangThai(Don["TrangThai"]) %></span></h1>
                    <p class="order-date">Đặt lúc <%: HienThiDonHang.Gio(Don["NgayTao"]) %></p>
                </div>
            </header>

            <% if (TrangThai == "cho_xac_nhan") { %>
            <div class="notice notice-wait" role="status"><%= BieuTuong.Svg("clock") %><p>Cửa hàng sẽ gọi xác nhận trước <strong><%: HienThiDonHang.Gio(Don["HetHanGiuLuc"]) %></strong>. Hàng được giữ cho bạn đến lúc đó; quá hạn chưa xác nhận, đơn tự hủy và hàng được trả lại kho.</p></div>
            <% } else if (TrangThai == "da_huy") { %>
            <div class="notice notice-error" role="status"><%= BieuTuong.Svg("circle-alert") %><p><%: (bool)Don["HuyDoHetHan"] ? "Đơn đã tự hủy vì quá 24 giờ chưa được cửa hàng xác nhận. Nếu vẫn muốn mua, bạn đặt lại đơn mới hoặc gọi cửa hàng." : "Đơn đã được hủy. Cần biết thêm chi tiết, bạn liên hệ cửa hàng và đọc mã đơn." %></p></div>
            <% } %>
            <% if (Don["TrangThaiHoan"] != DBNull.Value) { %>
            <div class="notice notice-wait" role="status"><%= BieuTuong.Svg("info") %><p><%: HienThiDonHang.TenTrangThaiHoan(Don["TrangThaiHoan"]) %>.</p></div>
            <% } %>

            <% if (TrangThai != "da_huy") { %>
            <ol class="order-steps" aria-label="Tiến trình đơn hàng">
                <% foreach (var buoc in CacBuoc) { %>
                <li class="<%= buoc.Lop %>"><span class="step-dot" aria-hidden="true"></span><strong><%: buoc.Ten %></strong><span><%: buoc.ThoiDiem %></span></li>
                <% } %>
            </ol>
            <% } %>

            <div class="cart-layout order-layout">
                <section class="checkout-card" aria-labelledby="san-pham-don">
                    <h2 id="san-pham-don">Sản phẩm</h2>
                    <asp:Repeater ID="rpt_dong" runat="server" EnableViewState="false">
                        <HeaderTemplate><ul class="checkout-lines order-lines"></HeaderTemplate>
                        <ItemTemplate>
                            <li>
                                <img src="<%#: HienThiSanPham.UrlAnh(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="64" height="64" loading="lazy" />
                                <div>
                                    <%# Eval("MaConBan") == DBNull.Value
                                        ? "<span class=\"checkout-name\">" + HttpUtility.HtmlEncode(Eval("Ten")) + "</span>"
                                        : "<a class=\"checkout-name\" href=\"" + HttpUtility.HtmlAttributeEncode(HienThiSanPham.UrlChiTiet(Eval("MaConBan"))) + "\">" + HttpUtility.HtmlEncode(Eval("Ten")) + "</a>" %>
                                    <span class="checkout-meta"><%#: Eval("ThongSo") %></span>
                                    <span class="checkout-meta"><%#: Eval("Ma") %> · SL <%# Eval("SoLuong") %> × <%# HienThiSanPham.Gia(Eval("DonGia")) %></span>
                                </div>
                                <span class="checkout-amount"><%# HienThiSanPham.Gia(Eval("ThanhTien")) %></span>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ul></FooterTemplate>
                    </asp:Repeater>
                </section>

                <aside class="cart-summary" aria-labelledby="tong-don">
                    <h2 id="tong-don">Thanh toán</h2>
                    <dl>
                        <div><dt>Tạm tính</dt><dd><%= HienThiSanPham.Gia(Don["TienHang"]) %></dd></div>
                        <div><dt>Phí giao hàng</dt><dd><%= HienThiSanPham.Gia(Don["PhiGiao"]) %></dd></div>
                        <div class="summary-total"><dt>Tổng</dt><dd><%= HienThiSanPham.Gia(Don["TongTien"]) %></dd></div>
                    </dl>
                    <p class="summary-note"><%: HienThiDonHang.TrangThaiThanhToan((decimal)Don["DaThanhToan"], (decimal)Don["TongTien"]) %></p>

                    <h2 class="summary-sub">Nhận hàng</h2>
                    <dl class="order-recipient">
                        <div><dt>Người nhận</dt><dd><%: Don["TenNguoiNhan"] %></dd></div>
                        <div><dt>Điện thoại</dt><dd><%: HienThiDonHang.CheDienThoai(Don["DienThoai"]) %></dd></div>
                        <div><dt>Địa chỉ</dt><dd><%: Don["DiaChi"] %></dd></div>
                        <% if (Convert.ToString(Don["GhiChu"]) != "") { %><div><dt>Ghi chú</dt><dd><%: Don["GhiChu"] %></dd></div><% } %>
                    </dl>
                    <p class="summary-note">Cần đổi thông tin hoặc hủy đơn? <a href="<%= ResolveUrl("~/LienHe.aspx") %>">Liên hệ cửa hàng</a><%: ThongTinCuaHang.HoacGoi %>.</p>
                </aside>
            </div>
        </asp:PlaceHolder>
    </div>
</asp:Content>
