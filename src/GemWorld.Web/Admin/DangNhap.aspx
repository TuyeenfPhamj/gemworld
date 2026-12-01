<%@ Page Language="C#" AutoEventWireup="true" CodeFile="DangNhap.aspx.cs" Inherits="QuanTri_DangNhap" %>
<!DOCTYPE html>
<html lang="vi">
<head runat="server">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <meta name="robots" content="noindex, nofollow" />
    <title>Đăng nhập quản trị | GemWorld</title>
    <link rel="icon" type="image/svg+xml" href="<%= TaiNguyenTinh.Url("~/Images/brand/mark.svg") %>" />
    <link href="<%= TaiNguyenTinh.Url("~/Content/fonts.css") %>" rel="stylesheet" />
    <link href="<%= TaiNguyenTinh.Url("~/Content/admin.css") %>" rel="stylesheet" />
</head>
<body class="admin auth-page">
    <main class="auth-layout">
        <section class="auth-brand" aria-hidden="true">
            <img src="<%= TaiNguyenTinh.Url("~/Images/brand/mark-light.svg") %>" alt="" width="48" height="48" />
            <p class="auth-brand-name">GemWorld</p>
            <p class="auth-brand-text">Khu quản trị cửa hàng dành cho quản trị viên và nhân viên.</p>
            <img class="auth-gem" src="<%= TaiNguyenTinh.Url("~/Images/brand/sapphire-cut.svg") %>" alt="" width="320" height="320" />
        </section>

        <section class="auth-panel" aria-labelledby="tieu-de">
            <form id="form_dangnhap" runat="server" class="auth-form" novalidate="novalidate">
                <h1 id="tieu-de">Đăng nhập</h1>
                <p class="auth-lead">Dùng tên đăng nhập do quản trị viên cấp.</p>

                <asp:Panel ID="pnl_thongbao" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
                    <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_thongbao" runat="server" Mode="Encode" /></span>
                </asp:Panel>
                <asp:Panel ID="pnl_dadangxuat" runat="server" Visible="false" CssClass="alert alert-success" role="status">
                    <%= BieuTuong.Svg("circle-check") %><span>Bạn đã đăng xuất.</span>
                </asp:Panel>

                <div class="form-group">
                    <label for="txt_tendangnhap">Tên đăng nhập</label>
                    <asp:TextBox ID="txt_tendangnhap" runat="server" CssClass="form-control" MaxLength="50"
                        autocomplete="username" autocapitalize="none" spellcheck="false" />
                </div>
                <div class="form-group">
                    <label for="txt_matkhau">Mật khẩu</label>
                    <div class="password-field">
                        <asp:TextBox ID="txt_matkhau" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="current-password" />
                        <button type="button" class="password-toggle" data-password-toggle="txt_matkhau" aria-pressed="false">
                            <%= BieuTuong.Svg("eye") %><span class="visually-hidden">Hiện mật khẩu</span>
                        </button>
                    </div>
                </div>
                <asp:Button ID="btn_dangnhap" runat="server" Text="Đăng nhập" CssClass="btn btn-primary btn-lg btn-block" OnClick="btn_dangnhap_Click" />
                <p class="auth-help">Quên mật khẩu? Liên hệ quản trị viên cửa hàng để được đặt lại.</p>
            </form>
        </section>
    </main>
    <script src="<%= TaiNguyenTinh.Url("~/Scripts/admin.js") %>" defer></script>
</body>
</html>
