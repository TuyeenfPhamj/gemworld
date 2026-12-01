<%@ Page Title="Không thực hiện được | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="Loi.aspx.cs" Inherits="QuanTri_Loi" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <section class="main-card narrow-card error-card" aria-labelledby="tieu-de-loi">
        <div class="card-body">
            <div class="error-icon"><%= BieuTuong.Svg(MaLoi == 403 ? "lock" : "circle-alert") %></div>
            <h1 id="tieu-de-loi"><%: TieuDe %></h1>
            <p><%: ThongBao %></p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/Default.aspx") %>">Về bảng điều khiển</a>
        </div>
    </section>
</asp:Content>
