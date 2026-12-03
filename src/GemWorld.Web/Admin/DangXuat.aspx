<%@ Page Title="Đăng xuất | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DangXuat.aspx.cs" Inherits="QuanTri_DangXuat" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("log-out") %></div>
            <div>
                <h1>Đăng xuất</h1>
                <p class="page-title-subheading">Kết thúc phiên làm việc trên trình duyệt này.</p>
            </div>
        </div>
    </div>
    <section class="main-card narrow-card">
        <div class="card-body">
            <p>Sau khi đăng xuất, bạn cần nhập lại tên đăng nhập và mật khẩu để vào khu quản trị.</p>
        </div>
        <div class="card-footer">
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/Default.aspx") %>">Ở lại</a>
            <asp:Button ID="btn_dangxuat" runat="server" Text="Đăng xuất" CssClass="btn btn-primary" OnClick="btn_dangxuat_Click" />
        </div>
    </section>
</asp:Content>
