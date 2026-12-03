<%@ Page Title="Hồ sơ của tôi | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="HoSo.aspx.cs" Inherits="QuanTri_HoSo" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("user") %></div>
            <div>
                <h1>Hồ sơ của tôi</h1>
                <p class="page-title-subheading">Thông tin liên hệ hiển thị cho đồng nghiệp và trong nhật ký xử lý đơn.</p>
            </div>
        </div>
        <div class="page-title-actions">
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DoiMatKhau.aspx") %>"><%= BieuTuong.Svg("key-round") %>Đổi mật khẩu</a>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span>Đã lưu hồ sơ.</span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <div class="grid grid-profile">
        <section class="main-card" aria-labelledby="the-thongtin">
            <h2 id="the-thongtin" class="card-header">Thông tin cá nhân</h2>
            <div class="card-body">
                <div class="form-group">
                    <label for="txt_hoten">Họ và tên <span class="required" aria-hidden="true">*</span></label>
                    <asp:TextBox ID="txt_hoten" runat="server" CssClass="form-control" MaxLength="100" autocomplete="name" />
                    <asp:Label ID="lbl_hoten" runat="server" CssClass="field-error" Visible="false" />
                </div>
                <div class="form-row">
                    <div class="form-group">
                        <label for="txt_email">Email</label>
                        <asp:TextBox ID="txt_email" runat="server" CssClass="form-control" MaxLength="254" TextMode="Email" autocomplete="email" />
                        <asp:Label ID="lbl_email" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                    <div class="form-group">
                        <label for="txt_dienthoai">Điện thoại</label>
                        <asp:TextBox ID="txt_dienthoai" runat="server" CssClass="form-control" MaxLength="15" TextMode="Phone" autocomplete="tel" />
                        <asp:Label ID="lbl_dienthoai" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                </div>
            </div>
            <div class="card-footer">
                <asp:Button ID="btn_luu" runat="server" Text="Lưu thay đổi" CssClass="btn btn-primary" OnClick="btn_luu_Click" />
            </div>
        </section>

        <section class="main-card" aria-labelledby="the-taikhoan">
            <h2 id="the-taikhoan" class="card-header">Tài khoản</h2>
            <div class="card-body">
                <dl class="info-list">
                    <div><dt>Tên đăng nhập</dt><dd><%: NguoiDung.TenDangNhap %></dd></div>
                    <div><dt>Vai trò</dt><dd><span class="badge <%= NguoiDung.LaAdmin ? "badge-primary" : "badge-info" %>"><%: NguoiDung.TenVaiTro %></span></dd></div>
                    <div><dt>Đăng nhập gần nhất</dt><dd><%: LanDangNhap %></dd></div>
                </dl>
                <p class="form-text">Tên đăng nhập và vai trò do quản trị viên thay đổi trong mục Tài khoản.</p>
            </div>
        </section>
    </div>
</asp:Content>
