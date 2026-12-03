<%@ Page Title="Tài khoản | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="TaiKhoan.aspx.cs" Inherits="QuanTri_TaiKhoan" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("users") %></div>
            <div>
                <h1>Tài khoản</h1>
                <p class="page-title-subheading">Quản trị viên và nhân viên được đăng nhập khu quản trị. Khóa hoặc lưu trữ thay vì xóa khi tài khoản đã có lịch sử.</p>
            </div>
        </div>
        <div class="page-title-actions">
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/TaiKhoanSua.aspx") %>"><%= BieuTuong.Svg("plus") %>Thêm tài khoản</a>
        </div>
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
                    <asp:TextBox ID="txt_tukhoa" runat="server" CssClass="form-control" MaxLength="100" placeholder="Tên đăng nhập, họ tên, email, điện thoại" />
                </div>
                <div class="form-group">
                    <label for="ddl_vaitro">Vai trò</label>
                    <asp:DropDownList ID="ddl_vaitro" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Tất cả" />
                        <asp:ListItem Value="admin" Text="Quản trị viên" />
                        <asp:ListItem Value="staff" Text="Nhân viên" />
                    </asp:DropDownList>
                </div>
                <div class="form-group">
                    <label for="ddl_trangthai">Trạng thái</label>
                    <asp:DropDownList ID="ddl_trangthai" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Đang dùng (chưa lưu trữ)" />
                        <asp:ListItem Value="hoat_dong" Text="Hoạt động" />
                        <asp:ListItem Value="khoa" Text="Đang khóa" />
                        <asp:ListItem Value="luu_tru" Text="Đã lưu trữ" />
                    </asp:DropDownList>
                </div>
                <div class="filter-actions">
                    <asp:Button ID="btn_loc" runat="server" Text="Lọc" CssClass="btn btn-primary" OnClick="btn_loc_Click" />
                    <% if (DangLoc) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/TaiKhoan.aspx") %>">Xóa lọc</a><% } %>
                </div>
            </div>

            <div class="table-wrap">
                <asp:GridView ID="gv_taikhoan" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None"
                    DataKeyNames="Id" UseAccessibleHeader="true" EnableViewState="false">
                    <Columns>
                        <asp:TemplateField HeaderText="Tài khoản">
                            <ItemTemplate>
                                <a class="cell-title" href="<%# ResolveUrl("~/Admin/TaiKhoanSua.aspx?id=" + Eval("Id")) %>"><%#: Eval("HoTen") %></a>
                                <span class="cell-sub"><%#: Eval("TenDangNhap") %><%# (int)Eval("Id") == NguoiDung.Id ? " · bạn" : "" %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:BoundField DataField="Email" HeaderText="Email" NullDisplayText="—" HtmlEncode="true" />
                        <asp:BoundField DataField="DienThoai" HeaderText="Điện thoại" NullDisplayText="—" HtmlEncode="true" />
                        <asp:TemplateField HeaderText="Vai trò">
                            <ItemTemplate><span class="badge <%# (string)Eval("VaiTro") == "admin" ? "badge-primary" : "badge-info" %>"><%# (string)Eval("VaiTro") == "admin" ? "Quản trị viên" : "Nhân viên" %></span></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Trạng thái">
                            <ItemTemplate><%# NhanTrangThai((bool)Eval("HoatDong"), (bool)Eval("DaLuuTru")) %></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Đăng nhập gần nhất">
                            <ItemTemplate><%#: Eval("LanDangNhapCuoi") == DBNull.Value ? "Chưa đăng nhập" : HienThiDonHang.Gio(Eval("LanDangNhapCuoi")) %></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="" ItemStyle-CssClass="actions">
                            <ItemTemplate><a class="btn btn-light btn-sm" href="<%# ResolveUrl("~/Admin/TaiKhoanSua.aspx?id=" + Eval("Id")) %>"><%# BieuTuong.Svg("pencil") %>Sửa</a></ItemTemplate>
                        </asp:TemplateField>
                    </Columns>
                    <EmptyDataTemplate>
                        <div class="empty-table">
                            <p>Không có tài khoản nào khớp bộ lọc.</p>
                            <a href="<%# ResolveUrl("~/Admin/TaiKhoan.aspx") %>">Xem tất cả tài khoản</a>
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
