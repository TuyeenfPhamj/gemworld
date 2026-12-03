<%@ Page Title="Đổi mật khẩu | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DoiMatKhau.aspx.cs" Inherits="QuanTri_DoiMatKhau" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("key-round") %></div>
            <div>
                <h1>Đổi mật khẩu</h1>
                <p class="page-title-subheading">Sau khi đổi, mọi phiên đăng nhập khác của tài khoản này sẽ phải đăng nhập lại.</p>
            </div>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span>Đã đổi mật khẩu. Các thiết bị khác đã bị đăng xuất.</span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <section class="main-card narrow-card" aria-labelledby="the-matkhau">
        <h2 id="the-matkhau" class="card-header">Mật khẩu</h2>
        <div class="card-body">
            <div class="form-group">
                <label for="txt_matkhaucu">Mật khẩu hiện tại</label>
                <asp:TextBox ID="txt_matkhaucu" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="current-password" />
            </div>
            <div class="form-group">
                <label for="txt_matkhaumoi">Mật khẩu mới</label>
                <asp:TextBox ID="txt_matkhaumoi" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="new-password" aria-describedby="goi-y-matkhau" />
                <span id="goi-y-matkhau" class="form-text">Ít nhất 10 ký tự, không chứa tên đăng nhập. Nên dùng một cụm từ dễ nhớ.</span>
            </div>
            <div class="form-group">
                <label for="txt_nhaplai">Nhập lại mật khẩu mới</label>
                <asp:TextBox ID="txt_nhaplai" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="new-password" />
            </div>
        </div>
        <div class="card-footer">
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/HoSo.aspx") %>">Hủy</a>
            <asp:Button ID="btn_doi" runat="server" Text="Đổi mật khẩu" CssClass="btn btn-primary" OnClick="btn_doi_Click" />
        </div>
    </section>
</asp:Content>
