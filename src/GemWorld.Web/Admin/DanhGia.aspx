<%@ Page Title="Đánh giá | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DanhGia.aspx.cs" Inherits="QuanTri_DanhGia" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("star") %></div>
            <div>
                <h1>Đánh giá</h1>
                <p class="page-title-subheading">Chỉ bài đã duyệt hiện trên trang sản phẩm và được tính vào điểm trung bình.</p>
            </div>
        </div>
        <% if (CoQuyen("danhgia.them") && CoQuyen("danhgia.sua")) { %>
        <div class="page-title-actions">
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/DanhGiaSua.aspx") %>"><%= BieuTuong.Svg("plus") %>Thêm đánh giá</a>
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
                    <asp:TextBox ID="txt_tukhoa" runat="server" CssClass="form-control" MaxLength="60" placeholder="Tên người gửi, nội dung, mã hoặc tên sản phẩm" />
                </div>
                <div class="form-group">
                    <label for="ddl_sosao">Số sao</label>
                    <asp:DropDownList ID="ddl_sosao" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Tất cả" />
                        <asp:ListItem Value="5" Text="5 sao" />
                        <asp:ListItem Value="4" Text="4 sao" />
                        <asp:ListItem Value="3" Text="3 sao" />
                        <asp:ListItem Value="2" Text="2 sao" />
                        <asp:ListItem Value="1" Text="1 sao" />
                    </asp:DropDownList>
                </div>
                <div class="form-group">
                    <label for="ddl_nguon">Nguồn</label>
                    <asp:DropDownList ID="ddl_nguon" runat="server" CssClass="form-control">
                        <asp:ListItem Value="" Text="Tất cả" />
                        <asp:ListItem Value="quan_tri" Text="Cửa hàng nhập" />
                        <asp:ListItem Value="du_lieu_mau" Text="Dữ liệu mẫu" />
                    </asp:DropDownList>
                </div>
                <div class="filter-actions">
                    <asp:Button ID="btn_loc" runat="server" Text="Lọc" CssClass="btn btn-primary" OnClick="btn_loc_Click" />
                    <% if (DangLoc) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DanhGia.aspx") %>">Xóa lọc</a><% } %>
                </div>
            </div>

            <div class="table-wrap">
                <asp:GridView ID="gv_danhgia" runat="server" AutoGenerateColumns="false" CssClass="table" GridLines="None"
                    DataKeyNames="Id" UseAccessibleHeader="true" OnRowCommand="gv_danhgia_RowCommand" ClientIDMode="Predictable">
                    <Columns>
                        <asp:TemplateField HeaderText="">
                            <ItemTemplate><img class="cell-thumb" src="<%#: HienThiSanPham.UrlAnhQuanTri(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="48" height="48" loading="lazy" /></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Sản phẩm">
                            <ItemTemplate>
                                <span class="cell-title cell-plain"><%#: Eval("TenSanPham") %></span>
                                <span class="cell-sub"><%#: Eval("MaSanPham") %></span>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Đánh giá">
                            <ItemTemplate>
                                <div class="review-excerpt">
                                    <%# HienThiDanhGia.Sao(Eval("SoSao")) %> <strong><%#: Eval("TenNguoiGui") %></strong>
                                    <span class="cell-sub"><%#: TomTat(Eval("NoiDung")) %></span>
                                    <span class="cell-sub"><%#: HienThiDanhGia.Ngay(Eval("NgayDanhGia")) %> · <%#: HienThiDanhGia.TenNguon(Eval("Nguon")) %><%# (bool)Eval("DaMuaHang") ? " · Đã mua hàng" : "" %><%# Eval("PhanHoiCuaHang") == DBNull.Value ? "" : " · Đã phản hồi" %></span>
                                </div>
                            </ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="Trạng thái">
                            <ItemTemplate><%# HienThiDanhGia.NhanTrangThai(Eval("TrangThai")) %></ItemTemplate>
                        </asp:TemplateField>
                        <asp:TemplateField HeaderText="" ItemStyle-CssClass="actions">
                            <ItemTemplate>
                                <div class="row-actions">
                                    <asp:LinkButton ID="lnk_duyet" runat="server" CssClass="btn btn-outline btn-sm" CommandName="da_duyet"
                                        CommandArgument='<%# Eval("Id") + "|" + Eval("TrangThai") %>' Visible='<%# DuyetDuoc && (string)Eval("TrangThai") != "da_duyet" %>'><%# BieuTuong.Svg("check") %><%# (string)Eval("TrangThai") == "an" ? "Hiện lại" : "Duyệt" %></asp:LinkButton>
                                    <asp:LinkButton ID="lnk_an" runat="server" CssClass="btn btn-light btn-sm" CommandName="an"
                                        CommandArgument='<%# Eval("Id") + "|" + Eval("TrangThai") %>' Visible='<%# DuyetDuoc && (string)Eval("TrangThai") != "an" %>'><%# BieuTuong.Svg("eye-off") %>Ẩn</asp:LinkButton>
                                    <%# CoQuyen("danhgia.sua") ? "<a class=\"btn btn-light btn-sm\" href=\"" + ResolveUrl("~/Admin/DanhGiaSua.aspx?id=" + Eval("Id")) + "\">" + BieuTuong.Svg("pencil") + "Sửa</a>" : "" %>
                                </div>
                            </ItemTemplate>
                        </asp:TemplateField>
                    </Columns>
                    <EmptyDataTemplate>
                        <div class="empty-table">
                            <p><%# DangLoc ? "Không có đánh giá nào khớp bộ lọc." : "Chưa có đánh giá nào." %></p>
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
