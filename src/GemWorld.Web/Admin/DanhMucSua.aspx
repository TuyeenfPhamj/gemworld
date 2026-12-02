<%@ Page Title="Danh mục | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DanhMucSua.aspx.cs" Inherits="QuanTri_DanhMucSua" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("tags") %></div>
            <div>
                <h1><%: LaTaoMoi ? "Thêm danh mục" : TenHienThi %></h1>
                <p class="page-title-subheading">Mã danh mục là một phần đường dẫn trên cửa hàng (ví dụ ?danhmuc=nhan); nên đặt ngắn, không dấu.</p>
            </div>
        </div>
        <div class="page-title-actions">
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DanhMuc.aspx") %>"><%= BieuTuong.Svg("arrow-left") %>Danh sách</a>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thanhcong" runat="server" Mode="Encode" /></span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <asp:PlaceHolder ID="ph_form" runat="server">
    <div class="grid grid-profile">
        <section class="main-card" aria-labelledby="the-thongtin">
            <h2 id="the-thongtin" class="card-header">Thông tin danh mục</h2>
            <div class="card-body">
                <div class="form-row">
                    <div class="form-group">
                        <label for="txt_ten">Tên danh mục <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_ten" runat="server" CssClass="form-control" MaxLength="60" />
                        <asp:RequiredFieldValidator ID="rfv_ten" runat="server" ControlToValidate="txt_ten" Display="Dynamic"
                            CssClass="field-error" ErrorMessage="Nhập tên danh mục." ValidationGroup="danhmuc" />
                    </div>
                    <div class="form-group">
                        <label for="txt_ma">Mã <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_ma" runat="server" CssClass="form-control" MaxLength="30" placeholder="vd. nhan-cuoi" />
                        <asp:RequiredFieldValidator ID="rfv_ma" runat="server" ControlToValidate="txt_ma" Display="Dynamic"
                            CssClass="field-error" ErrorMessage="Nhập mã danh mục." ValidationGroup="danhmuc" />
                        <asp:RegularExpressionValidator ID="rev_ma" runat="server" ControlToValidate="txt_ma" Display="Dynamic"
                            ValidationExpression="^\s*[a-zA-Z0-9-]{2,30}\s*$" CssClass="field-error" ValidationGroup="danhmuc"
                            ErrorMessage="2–30 ký tự: chữ không dấu, số, gạch ngang." />
                    </div>
                </div>
                <div class="form-group">
                    <label for="txt_mota">Mô tả ngắn</label>
                    <asp:TextBox ID="txt_mota" runat="server" CssClass="form-control" TextMode="MultiLine" Rows="3" MaxLength="300" />
                    <span class="form-text">Hiện ở đầu trang bảng giá khi khách chọn danh mục. Tối đa 300 ký tự.</span>
                    <asp:Label ID="lbl_mota" runat="server" CssClass="field-error" Visible="false" />
                </div>
                <div class="form-row">
                    <div class="form-group">
                        <label for="txt_thutu">Thứ tự trên menu</label>
                        <asp:TextBox ID="txt_thutu" runat="server" CssClass="form-control" MaxLength="3" TextMode="Number" Text="0" />
                        <asp:RangeValidator ID="rv_thutu" runat="server" ControlToValidate="txt_thutu" Type="Integer" MinimumValue="0" MaximumValue="999"
                            Display="Dynamic" CssClass="field-error" ErrorMessage="Thứ tự từ 0 đến 999." ValidationGroup="danhmuc" />
                    </div>
                    <div class="form-group">
                        <label for="chk_hoatdong">Hiển thị</label>
                        <label class="check-line"><asp:CheckBox ID="chk_hoatdong" runat="server" Checked="true" /> Đang dùng (hiện trên menu cửa hàng)</label>
                    </div>
                </div>
            </div>
            <div class="card-footer">
                <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DanhMuc.aspx") %>">Hủy</a>
                <asp:Button ID="btn_luu" runat="server" CssClass="btn btn-primary" ValidationGroup="danhmuc" OnClick="btn_luu_Click" />
            </div>
        </section>

        <asp:PlaceHolder ID="ph_thongtin" runat="server">
            <section class="main-card" aria-labelledby="the-sanpham">
                <h2 id="the-sanpham" class="card-header">Sản phẩm</h2>
                <div class="card-body">
                    <dl class="info-list">
                        <div><dt>Tổng số</dt><dd><asp:Literal ID="lit_sosanpham" runat="server" Mode="Encode" /></dd></div>
                        <div><dt>Đang bán</dt><dd><asp:Literal ID="lit_dangban" runat="server" Mode="Encode" /></dd></div>
                        <div><dt>Cập nhật</dt><dd><asp:Literal ID="lit_capnhat" runat="server" Mode="Encode" /></dd></div>
                    </dl>
                    <p><a href="<%: UrlSanPham %>">Xem sản phẩm của danh mục</a></p>
                    <% if (CoQuyen("danhmuc.xoa")) { %>
                    <asp:Button ID="btn_xoa" runat="server" Text="Xóa danh mục" CssClass="btn btn-danger" OnClick="btn_xoa_Click"
                        OnClientClick="return confirm('Xóa vĩnh viễn danh mục này? Không hoàn tác được.');" />
                    <p class="form-text"><asp:Literal ID="lit_goiyxoa" runat="server" Mode="Encode" /></p>
                    <% } %>
                </div>
            </section>
        </asp:PlaceHolder>
    </div>
    </asp:PlaceHolder>
</asp:Content>
