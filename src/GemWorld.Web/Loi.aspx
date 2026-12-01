<%@ Page Title="Không thực hiện được | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="Loi.aspx.cs" Inherits="TrangLoi" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container">
        <section class="empty-state" aria-labelledby="tieu-de-loi">
            <h1 id="tieu-de-loi"><%: TieuDe %></h1>
            <p><%: ThongBao %></p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem bảng giá</a>
        </section>
    </div>
</asp:Content>
