<%@ Page Title="Bảng điều khiển | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="QuanTri_TongQuan" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("layout-dashboard") %></div>
            <div>
                <h1>Bảng điều khiển</h1>
                <p class="page-title-subheading">Xin chào <%: NguoiDung.HoTen %>. Số liệu lấy trực tiếp từ cơ sở dữ liệu lúc <%: GioCapNhat %>.</p>
            </div>
        </div>
        <div class="page-title-actions">
            <% if (CoQuyen("sanpham.them") && CoQuyen("sanpham.sua")) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/SanPhamSua.aspx") %>"><%= BieuTuong.Svg("plus") %>Thêm sản phẩm</a><% } %>
            <% if (CoQuyen("donhang.tao") && DieuHuong.CoTrang("~/Admin/TaoDonHang.aspx")) { %><a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/TaoDonHang.aspx") %>"><%= BieuTuong.Svg("plus") %>Tạo đơn tại quầy</a><% } %>
        </div>
    </div>

    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span>Chưa tải được số liệu do hệ thống đang bận. Vui lòng tải lại trang sau ít phút.</span>
    </asp:Panel>

    <asp:PlaceHolder ID="ph_soLieu" runat="server">
        <% if (CoQuyen("donhang.xem")) { %>
        <h2 class="section-title">Đơn hàng</h2>
        <div class="stat-grid">
            <a class="stat-card<%= SoLieu("DonChoXacNhan") > 0 ? " is-warn" : "" %>" href="<%= ResolveUrl("~/Admin/DonHang.aspx?trangthai=cho_xac_nhan") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("clock") %></span>
                <div><span class="stat-number"><%= SoLieu("DonChoXacNhan") %></span><span class="stat-label">Chờ xác nhận</span>
                    <% if (SoLieu("DonSapHetHan") > 0) { %><span class="stat-note"><%= SoLieu("DonSapHetHan") %> đơn hết hạn giữ trong 2 giờ</span><% } %></div>
            </a>
            <a class="stat-card" href="<%= ResolveUrl("~/Admin/DonHang.aspx?trangthai=da_xac_nhan") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("circle-check") %></span>
                <div><span class="stat-number"><%= SoLieu("DonDaXacNhan") %></span><span class="stat-label">Đã xác nhận, chờ giao</span></div>
            </a>
            <a class="stat-card" href="<%= ResolveUrl("~/Admin/DonHang.aspx?trangthai=dang_giao") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("truck") %></span>
                <div><span class="stat-number"><%= SoLieu("DonDangGiao") %></span><span class="stat-label">Đang giao</span></div>
            </a>
            <div class="stat-card is-ok">
                <span class="stat-icon"><%= BieuTuong.Svg("banknote") %></span>
                <div><span class="stat-number"><%= SoLieu("DonHomNay") %></span><span class="stat-label">Đơn hôm nay · <%: HienThiSanPham.Gia(Tien("GiaTriDonHomNay")) %></span>
                    <span class="stat-label">Thực thu 30 ngày: <%: HienThiSanPham.Gia(Tien("ThuRong30Ngay")) %></span></div>
            </div>
        </div>
        <% } %>

        <% if (CoQuyen("sanpham.xem")) { %>
        <h2 class="section-title">Sản phẩm</h2>
        <div class="stat-grid">
            <a class="stat-card is-ok" href="<%= ResolveUrl("~/Admin/SanPham.aspx?trangthai=hien_thi") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("gem") %></span>
                <div><span class="stat-number"><%= SoLieu("SanPhamDangBan") %></span><span class="stat-label">Đang bán trên cửa hàng</span></div>
            </a>
            <a class="stat-card" href="<%= ResolveUrl("~/Admin/SanPham.aspx") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("eye-off") %></span>
                <div><span class="stat-number"><%= SoLieu("SanPhamChuaBan") %></span><span class="stat-label">Nháp hoặc đang ẩn</span></div>
            </a>
            <a class="stat-card<%= SoLieu("SapHet") > 0 ? " is-warn" : "" %>" href="<%= ResolveUrl("~/Admin/SanPham.aspx?tonkho=sap_het") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("package-search") %></span>
                <div><span class="stat-number"><%= SoLieu("SapHet") %></span><span class="stat-label">Sắp hết (còn 1–3)</span></div>
            </a>
            <a class="stat-card<%= SoLieu("HetHang") > 0 ? " is-danger" : "" %>" href="<%= ResolveUrl("~/Admin/SanPham.aspx?tonkho=het") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("circle-alert") %></span>
                <div><span class="stat-number"><%= SoLieu("HetHang") %></span><span class="stat-label">Đang bán nhưng hết hàng</span></div>
            </a>
            <% if (CoQuyen("danhgia.xem")) { %>
            <a class="stat-card<%= SoLieu("DanhGiaChoDuyet") > 0 ? " is-warn" : "" %>" href="<%= ResolveUrl("~/Admin/DanhGia.aspx?trangthai=cho_duyet") %>">
                <span class="stat-icon"><%= BieuTuong.Svg("star") %></span>
                <div><span class="stat-number"><%= SoLieu("DanhGiaChoDuyet") %></span><span class="stat-label">Đánh giá chờ duyệt</span></div>
            </a>
            <% } %>
        </div>
        <% } %>

        <div class="grid grid-2">
            <% if (CoQuyen("donhang.xem")) { %>
            <section class="main-card" aria-labelledby="don-moi">
                <h2 id="don-moi" class="card-header"><span>Đơn mới nhất</span><a class="card-header-meta" href="<%= ResolveUrl("~/Admin/DonHang.aspx") %>">Xem tất cả</a></h2>
                <div class="table-wrap">
                    <asp:GridView ID="gv_don" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None" UseAccessibleHeader="true" EnableViewState="false">
                        <Columns>
                            <asp:TemplateField HeaderText="Đơn"><ItemTemplate><a class="cell-title" href="<%# ResolveUrl("~/Admin/ChiTietDonHang.aspx?id=" + Eval("Id")) %>"><%#: Eval("Ma") %></a><span class="cell-sub"><%#: HienThiDonHang.Gio(Eval("NgayTao")) %></span></ItemTemplate></asp:TemplateField>
                            <asp:BoundField DataField="TenNguoiNhan" HeaderText="Người nhận" HtmlEncode="true" />
                            <asp:TemplateField HeaderText="Tổng" ItemStyle-CssClass="num" HeaderStyle-CssClass="num"><ItemTemplate><%# HienThiSanPham.Gia(Eval("TongTien")) %></ItemTemplate></asp:TemplateField>
                            <asp:TemplateField HeaderText="Trạng thái"><ItemTemplate><span class="badge <%# LopTrangThaiDon(Eval("TrangThai")) %>"><%#: HienThiDonHang.TenTrangThai(Eval("TrangThai")) %></span></ItemTemplate></asp:TemplateField>
                        </Columns>
                        <EmptyDataTemplate><div class="empty-table"><p>Chưa có đơn hàng nào.</p></div></EmptyDataTemplate>
                    </asp:GridView>
                </div>
            </section>
            <% } %>

            <% if (CoQuyen("sanpham.xem")) { %>
            <section class="main-card" aria-labelledby="sap-het">
                <h2 id="sap-het" class="card-header"><span>Cần nhập thêm</span><a class="card-header-meta" href="<%= ResolveUrl("~/Admin/SanPham.aspx?tonkho=sap_het") %>">Xem tất cả</a></h2>
                <div class="table-wrap">
                    <asp:GridView ID="gv_saphet" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None" UseAccessibleHeader="true" EnableViewState="false">
                        <Columns>
                            <asp:TemplateField HeaderText="Sản phẩm"><ItemTemplate><%# LienKetSanPham(Eval("Id"), Eval("Ten")) %><span class="cell-sub"><%#: Eval("Ma") %></span></ItemTemplate></asp:TemplateField>
                            <asp:TemplateField HeaderText="Còn bán" ItemStyle-CssClass="num" HeaderStyle-CssClass="num"><ItemTemplate><span class="<%# Convert.ToInt32(Eval("CoTheBan")) <= 0 ? "text-danger" : "text-warning" %>"><%# Eval("CoTheBan") %></span><span class="cell-sub">Tồn <%# Eval("TonVatLy") %> · giữ <%# Eval("SoLuongGiu") %></span></ItemTemplate></asp:TemplateField>
                        </Columns>
                        <EmptyDataTemplate><div class="empty-table"><p>Tất cả sản phẩm đang bán còn trên 3 chiếc.</p></div></EmptyDataTemplate>
                    </asp:GridView>
                </div>
            </section>
            <% } %>
        </div>
    </asp:PlaceHolder>
</asp:Content>
