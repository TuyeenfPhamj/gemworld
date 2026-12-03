<%@ Page Title="Không thực hiện được | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="Loi.aspx.cs" Inherits="TrangLoi" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container">
        <section class="empty-state" aria-labelledby="tieu-de-loi">
            <h1 id="tieu-de-loi"><%: TieuDe %></h1>
            <p><%: ThongBao %></p>
            <div class="empty-actions">
                <a class="btn btn-primary" href="<%= ResolveUrl("~/Default.aspx") %>">Về trang chủ</a>
                <a class="btn btn-outline" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem bảng giá</a>
            </div>
            <p class="empty-help">Cần hỗ trợ? <a href="<%= ResolveUrl("~/LienHe.aspx") %>">Liên hệ cửa hàng</a><%: ThongTinCuaHang.HoacGoi %>.</p>
        </section>
    </div>
</asp:Content>
