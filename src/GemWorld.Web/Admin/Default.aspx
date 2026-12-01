<%@ Page Title="Bảng điều khiển | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="QuanTri_TongQuan" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("layout-dashboard") %></div>
            <div>
                <h1>Bảng điều khiển</h1>
                <p class="page-title-subheading">Đi nhanh tới các việc thường làm trong ngày.</p>
            </div>
        </div>
        <div class="page-title-actions">
            <a class="btn btn-primary" href="<%= ResolveUrl("~/Admin/TaoDonHang.aspx") %>"><%= BieuTuong.Svg("plus") %>Tạo đơn tại quầy</a>
        </div>
    </div>

    <section class="main-card" aria-labelledby="loi-tat">
        <h2 id="loi-tat" class="card-header">Lối tắt</h2>
        <div class="card-body">
            <ul class="module-links">
                <li><a href="<%= ResolveUrl("~/Admin/DonHang.aspx") %>"><%= BieuTuong.Svg("clipboard-list") %>Đơn hàng</a></li>
                <li><a href="<%= ResolveUrl("~/Admin/SanPham.aspx") %>"><%= BieuTuong.Svg("gem") %>Sản phẩm</a></li>
                <li><a href="<%= ResolveUrl("~/Admin/DanhMuc.aspx") %>"><%= BieuTuong.Svg("tags") %>Danh mục</a></li>
                <li><a href="<%= ResolveUrl("~/Admin/DanhGia.aspx") %>"><%= BieuTuong.Svg("star") %>Đánh giá</a></li>
                <li><a href="<%= ResolveUrl("~/Admin/TaiKhoan.aspx") %>"><%= BieuTuong.Svg("users") %>Tài khoản</a></li>
            </ul>
        </div>
    </section>
</asp:Content>
