<%@ Page Title="Sản phẩm | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="SanPham.aspx.cs" Inherits="QuanTri_SanPham" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("gem") %></div>
            <div>
                <h1>Sản phẩm</h1>
                <p class="page-title-subheading">Giá, tồn kho, ảnh và trạng thái hiển thị. Sản phẩm cần ít nhất 3 ảnh để bán trên cửa hàng.</p>
            </div>
        </div>
        <% if (CoQuyen("sanpham.them") && CoQuyen("sanpham.sua")) { %>
        <div class="page-title-actions">
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/SanPhamSua.aspx") %>"><%= BieuTuong.Svg("plus") %>Thêm sản phẩm</a>
        </div>
        <% } %>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thanhcong" runat="server" Mode="Encode" /></span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <section class="main-card" aria-labelledby="the-danhsach">
        <h2 id="the-danhsach" class="card-header">
            <span>Danh sách</span>
            <span class="card-header-meta"><asp:Literal ID="lit_tong" runat="server" Mode="Encode" /></span>
        </h2>
        <div class="card-body">
            <div class="filter-bar">
                <div class="form-group form-grow">
                    <label for="txt_tukhoa">Tìm</label>
                    <asp:TextBox ID="txt_tukhoa" runat="server" CssClass="form-control" MaxLength="100" placeholder="Mã hoặc tên sản phẩm" />
                </div>
                <div class="form-group">
                    <label for="ddl_danhmuc">Danh mục</label>
                    <asp:DropDownList ID="ddl_danhmuc" runat="server" CssClass="form-control" />
                </div>
                <div class="form-group">
                    <label for="ddl_trangthai">Trạng thái</label>
                    <asp:DropDownList ID="ddl_trangthai" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Tất cả (trừ lưu trữ)" />
                        <asp:ListItem Value="hien_thi" Text="Đang bán" />
                        <asp:ListItem Value="nhap" Text="Nháp" />
                        <asp:ListItem Value="an" Text="Đang ẩn" />
                        <asp:ListItem Value="luu_tru" Text="Đã lưu trữ" />
                    </asp:DropDownList>
                </div>
                <div class="form-group">
                    <label for="ddl_tonkho">Tồn kho</label>
                    <asp:DropDownList ID="ddl_tonkho" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Tất cả" />
                        <asp:ListItem Value="sap_het" Text="Sắp hết (1–3)" />
                        <asp:ListItem Value="het" Text="Hết hàng" />
                    </asp:DropDownList>
                </div>
                <div class="filter-actions">
                    <asp:Button ID="btn_loc" runat="server" Text="Lọc" CssClass="btn btn-primary" OnClick="btn_loc_Click" />
                    <% if (DangLoc) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/SanPham.aspx") %>">Xóa lọc</a><% } %>
                </div>
            </div>

            <div class="table-wrap">
                <asp:GridView ID="gv_sanpham" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None"
                    DataKeyNames="Id" UseAccessibleHeader="true" EnableViewState="false">
                    <Columns>
                        <asp:TemplateField HeaderText="">
                            <ItemTemplate><img class="cell-thumb" src="<%#: HienThiSanPham.UrlAnhQuanTri(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="48" height="48" loading="lazy" /></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Sản phẩm">
                            <ItemTemplate>
                                <%# LienKetSua(Eval("Id"), Eval("Ten")) %>
                                <span class="cell-sub"><%#: Eval("Ma") %> · <%#: Eval("TenDanhMuc") %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Giá" ItemStyle-CssClass="num" HeaderStyle-CssClass="num">
                            <ItemTemplate><%# HienThiSanPham.Gia(Eval("Gia")) %></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Còn bán" ItemStyle-CssClass="num" HeaderStyle-CssClass="num">
                            <ItemTemplate>
                                <span class="<%# Convert.ToInt32(Eval("CoTheBan")) <= 0 ? "text-danger" : Convert.ToInt32(Eval("CoTheBan")) <= 3 ? "text-warning" : "" %>"><%# Eval("CoTheBan") %></span>
                                <span class="cell-sub">Tồn <%# Eval("TonVatLy") %> · giữ <%# Eval("SoLuongGiu") %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Ảnh" ItemStyle-CssClass="num" HeaderStyle-CssClass="num">
                            <ItemTemplate><span class="<%# Convert.ToInt32(Eval("SoAnh")) < 3 ? "text-warning" : "" %>"><%# Eval("SoAnh") %>/8</span></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Trạng thái">
                            <ItemTemplate><%# NhanTrangThai(Eval("TrangThai")) %><%# (bool)Eval("NoiBat") ? " <span class=\"badge badge-primary\">Nổi bật</span>" : "" %></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="" ItemStyle-CssClass="actions">
                            <ItemTemplate><%# CoQuyen("sanpham.sua") ? "<a class=\"btn btn-light btn-sm\" href=\"" + ResolveUrl("~/Admin/SanPhamSua.aspx?id=" + Eval("Id")) + "\">" + BieuTuong.Svg("pencil") + "Sửa</a>" : "" %></ItemTemplate>
                        </asp:TemplateField>
                    </Columns>
                    <EmptyDataTemplate>
                        <div class="empty-table">
                            <p>Không có sản phẩm nào khớp bộ lọc.</p>
                            <a href="<%# ResolveUrl("~/Admin/SanPham.aspx") %>">Xem tất cả sản phẩm</a>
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
