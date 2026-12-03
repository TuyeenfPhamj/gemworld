<%@ Page Title="Bảng giá sản phẩm | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="SanPham.aspx.cs" Inherits="BangGia" %>
<%@ Register Src="~/Controls/TheSanPham.ascx" TagPrefix="gw" TagName="TheSanPham" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-catalog">
        <nav class="breadcrumb" aria-label="Vị trí trang">
            <ol>
                <li><a href="<%= ResolveUrl("~/Default.aspx") %>">Trang chủ</a></li>
                <% if (TenDanhMuc == "") { %>
                <li aria-current="page">Bảng giá</li>
                <% } else { %>
                <li><a href="<%= ResolveUrl("~/SanPham.aspx") %>">Bảng giá</a></li>
                <li aria-current="page"><%: TenDanhMuc %></li>
                <% } %>
            </ol>
        </nav>

        <header class="catalog-head">
            <h1><%: TenDanhMuc == "" ? "Bảng giá sản phẩm" : TenDanhMuc %></h1>
            <p class="catalog-intro"><%: MoTaDanhMuc == "" ? "Giá niêm yết cho từng món, cập nhật theo kho. Lọc theo danh mục, loại đá hoặc khoảng giá để thu hẹp lựa chọn." : MoTaDanhMuc %></p>
        </header>

        <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="empty-state">
            <h2><asp:Literal ID="lit_tieudeloi" runat="server" /></h2>
            <p><asp:Literal ID="lit_loi" runat="server" /></p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem tất cả sản phẩm</a>
        </asp:Panel>

        <asp:Panel ID="pnl_catalog" runat="server" CssClass="catalog-layout">
            <details class="filter-panel" open data-filter-panel>
                <summary class="filter-toggle">
                    <%= BieuTuong.Svg("sliders-horizontal") %>Bộ lọc<% if (SoDieuKienLoc > 0) { %> <span class="filter-count"><%= SoDieuKienLoc %></span><% } %>
                </summary>
                <div class="filter-body">
                    <section class="filter-group" aria-labelledby="loc-danhmuc">
                        <h2 id="loc-danhmuc">Danh mục</h2>
                        <ul>
                            <li><a href="<%: Loc.Url("danhmuc", null, "loaida", null) %>"<%= Loc.DanhMuc == "" ? " aria-current=\"true\"" : "" %>>Tất cả</a></li>
                            <asp:Repeater ID="rpt_danhmuc" runat="server">
                                <ItemTemplate>
                                    <li><a href="<%#: Loc.Url("danhmuc", (string)Eval("Ma"), "loaida", null) %>"<%# (string)Eval("Ma") == Loc.DanhMuc ? " aria-current=\"true\"" : "" %>><%#: Eval("Ten") %><span class="count"><%# Eval("SoSanPham") %></span></a></li>
                                </ItemTemplate>
                            </asp:Repeater>
                        </ul>
                    </section>

                    <section class="filter-group" aria-labelledby="loc-loaida">
                        <h2 id="loc-loaida">Loại đá</h2>
                        <ul>
                            <li><a href="<%: Loc.Url("loaida", null) %>"<%= Loc.LoaiDa == "" ? " aria-current=\"true\"" : "" %>>Tất cả</a></li>
                            <asp:Repeater ID="rpt_loaida" runat="server">
                                <ItemTemplate>
                                    <li><a href="<%#: Loc.Url("loaida", (string)Eval("Ma")) %>"<%# (string)Eval("Ma") == Loc.LoaiDa ? " aria-current=\"true\"" : "" %>><%#: Eval("Ten") %><span class="count"><%# Eval("SoSanPham") %></span></a></li>
                                </ItemTemplate>
                            </asp:Repeater>
                        </ul>
                    </section>

                    <section class="filter-group" aria-labelledby="loc-gia">
                        <h2 id="loc-gia">Khoảng giá</h2>
                        <ul>
                            <% foreach (KhoangGia k in BoLocSanPham.KhoangGiaGoiY) { %>
                            <li><a href="<%: Loc.Url("giatu", k.Tu.HasValue ? k.Tu.Value.ToString("0") : null, "giaden", k.Den.HasValue ? k.Den.Value.ToString("0") : null) %>"<%= Loc.GiaTu == k.Tu && Loc.GiaDen == k.Den ? " aria-current=\"true\"" : "" %>><%: k.Nhan %></a></li>
                            <% } %>
                        </ul>
                        <div class="price-range">
                            <label for="txt_giatu">Từ</label>
                            <asp:TextBox ID="txt_giatu" runat="server" inputmode="numeric" MaxLength="15" placeholder="0" autocomplete="off" />
                            <label for="txt_giaden">Đến</label>
                            <asp:TextBox ID="txt_giaden" runat="server" inputmode="numeric" MaxLength="15" placeholder="100.000.000" autocomplete="off" />
                            <asp:Button ID="btn_gia" runat="server" Text="Áp dụng" CssClass="btn btn-outline btn-small" OnClick="btn_gia_Click" CausesValidation="false" />
                        </div>
                        <asp:Label ID="lbl_loigia" runat="server" CssClass="field-error" Visible="false" role="alert" />
                    </section>

                    <section class="filter-group" aria-labelledby="loc-tinhtrang">
                        <h2 id="loc-tinhtrang">Tình trạng</h2>
                        <a class="toggle-link" href="<%: Loc.Url("conhang", Loc.ConHang ? null : "1") %>" role="switch" aria-checked="<%= Loc.ConHang ? "true" : "false" %>">
                            <span class="switch" aria-hidden="true"></span>Chỉ hiện hàng còn bán
                        </a>
                    </section>
                </div>
            </details>

            <div class="catalog-main">
                <div class="catalog-toolbar">
                    <p class="result-count" role="status"><asp:Literal ID="lit_tong" runat="server" /></p>
                    <div class="sort">
                        <label for="ddl_sapxep">Sắp xếp</label>
                        <asp:DropDownList ID="ddl_sapxep" runat="server" AutoPostBack="true" OnSelectedIndexChanged="ddl_sapxep_SelectedIndexChanged" />
                    </div>
                </div>

                <% if (Loc.DangLoc) { %>
                <ul class="active-filters" aria-label="Điều kiện đang lọc">
                    <% if (Loc.TuKhoa != "") { %><li><a href="<%: Loc.Url("q", null) %>">“<%: Loc.TuKhoa %>”<%= BieuTuong.Svg("x") %><span class="visually-hidden">Bỏ điều kiện này</span></a></li><% } %>
                    <% if (TenDanhMuc != "") { %><li><a href="<%: Loc.Url("danhmuc", null, "loaida", null) %>"><%: TenDanhMuc %><%= BieuTuong.Svg("x") %><span class="visually-hidden">Bỏ điều kiện này</span></a></li><% } %>
                    <% if (TenLoaiDa != "") { %><li><a href="<%: Loc.Url("loaida", null) %>"><%: TenLoaiDa %><%= BieuTuong.Svg("x") %><span class="visually-hidden">Bỏ điều kiện này</span></a></li><% } %>
                    <% if (Loc.GiaTu.HasValue || Loc.GiaDen.HasValue) { %><li><a href="<%: Loc.Url("giatu", null, "giaden", null) %>"><%: NhanKhoangGia %><%= BieuTuong.Svg("x") %><span class="visually-hidden">Bỏ điều kiện này</span></a></li><% } %>
                    <% if (Loc.ConHang) { %><li><a href="<%: Loc.Url("conhang", null) %>">Còn hàng<%= BieuTuong.Svg("x") %><span class="visually-hidden">Bỏ điều kiện này</span></a></li><% } %>
                    <li><a class="clear-all" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xóa bộ lọc</a></li>
                </ul>
                <% } %>

                <gw:TheSanPham ID="ds_sanpham" runat="server" />

                <asp:Panel ID="pnl_trong" runat="server" Visible="false" CssClass="empty-state">
                    <h2>Không có sản phẩm phù hợp</h2>
                    <p>Thử bỏ bớt điều kiện lọc hoặc tìm bằng từ khóa ngắn hơn, ví dụ “sapphire” hay mã “GW-N001”.</p>
                    <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xóa bộ lọc</a>
                </asp:Panel>

                <asp:PlaceHolder ID="ph_phantrang" runat="server" />
            </div>
        </asp:Panel>
    </div>
</asp:Content>
