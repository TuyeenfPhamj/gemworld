<%@ Page Title="Đơn hàng | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DonHang.aspx.cs" Inherits="QuanTri_DonHang" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("clipboard-list") %></div>
            <div>
                <h1>Đơn hàng</h1>
                <p class="page-title-subheading">Đơn chờ xác nhận tự hủy và trả hàng sau 24 giờ. Xác nhận sớm để giữ hàng cho khách.</p>
            </div>
        </div>
        <% if (CoQuyen("donhang.tao")) { %>
        <div class="page-title-actions">
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/TaoDonHang.aspx") %>"><%= BieuTuong.Svg("plus") %>Tạo đơn tại cửa hàng</a>
        </div>
        <% } %>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thanhcong" runat="server" Mode="Encode" /></span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <nav class="status-tabs" aria-label="Lọc nhanh theo trạng thái">
        <asp:Literal ID="lit_tabs" runat="server" Mode="PassThrough" />
    </nav>

    <section class="main-card" aria-labelledby="the-danhsach">
        <h2 id="the-danhsach" class="card-header">
            <span><asp:Literal ID="lit_tieude" runat="server" Mode="Encode" /></span>
            <span class="card-header-meta"><asp:Literal ID="lit_tong" runat="server" Mode="Encode" /></span>
        </h2>
        <div class="card-body">
            <div class="filter-bar">
                <div class="form-group form-grow">
                    <label for="txt_tukhoa">Tìm</label>
                    <asp:TextBox ID="txt_tukhoa" runat="server" CssClass="form-control" MaxLength="60" placeholder="Mã đơn, tên hoặc số điện thoại người nhận" />
                </div>
                <div class="form-group">
                    <label for="txt_tungay">Từ ngày</label>
                    <asp:TextBox ID="txt_tungay" runat="server" CssClass="form-control" TextMode="Date" />
                </div>
                <div class="form-group">
                    <label for="txt_denngay">Đến ngày</label>
                    <asp:TextBox ID="txt_denngay" runat="server" CssClass="form-control" TextMode="Date" />
                </div>
                <div class="filter-actions">
                    <asp:Button ID="btn_loc" runat="server" Text="Lọc" CssClass="btn btn-primary" OnClick="btn_loc_Click" />
                    <% if (DangLoc) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DonHang.aspx") %>">Xóa lọc</a><% } %>
                </div>
            </div>
            <asp:Label ID="lbl_ngay" runat="server" CssClass="field-error" Visible="false" />

            <div class="table-wrap">
                <asp:GridView ID="gv_donhang" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None"
                    DataKeyNames="Id" UseAccessibleHeader="true" EnableViewState="false">
                    <Columns>
                        <asp:TemplateField HeaderText="Đơn">
                            <ItemTemplate>
                                <a class="cell-title" href="<%# UrlChiTiet(Eval("Id")) %>"><%#: Eval("Ma") %></a>
                                <span class="cell-sub"><%#: HienThiDonHang.Gio(Eval("NgayTao")) %></span>
                                <span class="cell-sub"><%#: Eval("NguoiTao") == DBNull.Value ? "Khách đặt trên website" : "Tại cửa hàng · " + Eval("NguoiTao") %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Người nhận">
                            <ItemTemplate>
                                <span class="cell-title cell-plain"><%#: Eval("TenNguoiNhan") %></span>
                                <span class="cell-sub"><%#: Eval("DienThoai") %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Số món" ItemStyle-CssClass="num" HeaderStyle-CssClass="num">
                            <ItemTemplate><%# Eval("SoMon") %></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Tổng tiền" ItemStyle-CssClass="num" HeaderStyle-CssClass="num">
                            <ItemTemplate>
                                <%# HienThiSanPham.Gia(Eval("TongTien")) %>
                                <span class="cell-sub"><%#: ThanhToan(Eval("DaThu"), Eval("DaHoan"), Eval("TongTien"), Eval("TrangThai")) %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Trạng thái">
                            <ItemTemplate>
                                <%# HienThiDonHang.NhanQuanTri(Eval("TrangThai")) %>
                                <%# GhiChuTrangThai(Eval("TrangThai"), Eval("HetHanGiuLuc"), Eval("TrangThaiHoan")) %>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="" ItemStyle-CssClass="actions">
                            <ItemTemplate><a class="btn btn-light btn-sm" href="<%# UrlChiTiet(Eval("Id")) %>"><%# BieuTuong.Svg("eye") %>Xem</a></ItemTemplate>
                        </asp:TemplateField>
                    </Columns>
                    <EmptyDataTemplate>
                        <div class="empty-table">
                            <p><%# DangLoc ? "Không có đơn nào khớp bộ lọc." : "Chưa có đơn hàng nào." %></p>
                            <%# DangLoc ? "<a href=\"" + ResolveUrl("~/Admin/DonHang.aspx") + "\">Xem tất cả đơn</a>" : "" %>
                        </div>
                    </EmptyDataTemplate>
                </asp:GridView>
            </div>

            <% if (SoTrang > 1) { %>
            <nav class="pager" aria-label="Phân trang">
                <% for (int i = 1; i <= SoTrang; i++) { %>
                <a href="<%: UrlTrang(i) %>"<%= i == Trang ? " aria-current=\"page\"" : "" %>><%= i %></a>
                <% } %>
            </nav>
            <% } %>
        </div>
    </section>
</asp:Content>
