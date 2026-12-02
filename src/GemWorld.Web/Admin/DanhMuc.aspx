<%@ Page Title="Danh mục | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DanhMuc.aspx.cs" Inherits="QuanTri_DanhMuc" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("tags") %></div>
            <div>
                <h1>Danh mục</h1>
                <p class="page-title-subheading">Nhóm sản phẩm hiển thị trên menu cửa hàng. Danh mục tắt sẽ ẩn cùng sản phẩm của nó.</p>
            </div>
        </div>
        <% if (CoQuyen("danhmuc.them")) { %>
        <div class="page-title-actions">
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/DanhMucSua.aspx") %>"><%= BieuTuong.Svg("plus") %>Thêm danh mục</a>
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
                    <asp:TextBox ID="txt_tukhoa" runat="server" CssClass="form-control" MaxLength="100" placeholder="Mã hoặc tên danh mục" />
                </div>
                <div class="form-group">
                    <label for="ddl_hoatdong">Trạng thái</label>
                    <asp:DropDownList ID="ddl_hoatdong" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Tất cả" />
                        <asp:ListItem Value="1" Text="Đang dùng" />
                        <asp:ListItem Value="0" Text="Đã tắt" />
                    </asp:DropDownList>
                </div>
                <div class="filter-actions">
                    <asp:Button ID="btn_loc" runat="server" Text="Lọc" CssClass="btn btn-primary" OnClick="btn_loc_Click" />
                    <% if (DangLoc) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DanhMuc.aspx") %>">Xóa lọc</a><% } %>
                </div>
            </div>

            <div class="table-wrap">
                <asp:GridView ID="gv_danhmuc" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None"
                    DataKeyNames="Id" UseAccessibleHeader="true" EnableViewState="false">
                    <Columns>
                        <asp:TemplateField HeaderText="Danh mục">
                            <ItemTemplate>
                                <%# CoQuyen("danhmuc.sua")
                                    ? "<a class=\"cell-title\" href=\"" + ResolveUrl("~/Admin/DanhMucSua.aspx?id=" + Eval("Id")) + "\">" + HttpUtility.HtmlEncode(Eval("Ten")) + "</a>"
                                    : "<span class=\"cell-title\">" + HttpUtility.HtmlEncode(Eval("Ten")) + "</span>" %>
                                <span class="cell-sub"><%#: Eval("Ma") %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:BoundField DataField="MoTa" HeaderText="Mô tả" HtmlEncode="true" ItemStyle-CssClass="cell-wrap" />
                        <asp:BoundField DataField="ThuTu" HeaderText="Thứ tự" ItemStyle-CssClass="num" HeaderStyle-CssClass="num" />
                        <asp:TemplateField HeaderText="Sản phẩm" ItemStyle-CssClass="num" HeaderStyle-CssClass="num">
                            <ItemTemplate><a href="<%# ResolveUrl("~/Admin/SanPham.aspx?danhmuc=" + Eval("Id")) %>"><%# Eval("SoSanPham") %></a><span class="cell-sub"><%# Eval("SoDangBan") %> đang bán</span></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Trạng thái">
                            <ItemTemplate><span class="badge <%# (bool)Eval("HoatDong") ? "badge-success" : "badge-muted" %>"><%# (bool)Eval("HoatDong") ? "Đang dùng" : "Đã tắt" %></span></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="" ItemStyle-CssClass="actions">
                            <ItemTemplate><%# CoQuyen("danhmuc.sua") ? "<a class=\"btn btn-light btn-sm\" href=\"" + ResolveUrl("~/Admin/DanhMucSua.aspx?id=" + Eval("Id")) + "\">" + BieuTuong.Svg("pencil") + "Sửa</a>" : "" %></ItemTemplate>
                        </asp:TemplateField>
                    </Columns>
                    <EmptyDataTemplate>
                        <div class="empty-table">
                            <p>Không có danh mục nào khớp bộ lọc.</p>
                            <a href="<%# ResolveUrl("~/Admin/DanhMuc.aspx") %>">Xem tất cả danh mục</a>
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
