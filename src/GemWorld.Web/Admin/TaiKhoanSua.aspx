<%@ Page Title="Tài khoản | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="TaiKhoanSua.aspx.cs" Inherits="QuanTri_TaiKhoanSua" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("users") %></div>
            <div>
                <h1><%: LaTaoMoi ? "Thêm tài khoản" : TenHienThi %></h1>
                <p class="page-title-subheading"><%: LaTaoMoi ? "Tạo tài khoản đăng nhập khu quản trị cho quản trị viên hoặc nhân viên." : "Sửa thông tin, vai trò, mật khẩu và trạng thái tài khoản." %></p>
            </div>
        </div>
        <div class="page-title-actions">
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/TaiKhoan.aspx") %>"><%= BieuTuong.Svg("arrow-left") %>Danh sách</a>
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
        <div>
            <section class="main-card" aria-labelledby="the-thongtin">
                <h2 id="the-thongtin" class="card-header">Thông tin tài khoản</h2>
                <div class="card-body">
                    <% if (LaBanThan) { %>
                    <p class="alert alert-info inline-alert"><%= BieuTuong.Svg("info") %><span>Đây là tài khoản của bạn. Vai trò, khóa và mật khẩu của chính mình không đổi ở đây; dùng <a href="<%= ResolveUrl("~/Admin/HoSo.aspx") %>">Hồ sơ</a> và <a href="<%= ResolveUrl("~/Admin/DoiMatKhau.aspx") %>">Đổi mật khẩu</a>.</span></p>
                    <% } %>
                    <div class="form-row">
                        <div class="form-group">
                            <label for="txt_tendangnhap">Tên đăng nhập <span class="required" aria-hidden="true">*</span></label>
                            <asp:TextBox ID="txt_tendangnhap" runat="server" CssClass="form-control" MaxLength="50" autocomplete="off" />
                            <asp:RequiredFieldValidator ID="rfv_tendangnhap" runat="server" ControlToValidate="txt_tendangnhap" Display="Dynamic"
                                CssClass="field-error" ErrorMessage="Nhập tên đăng nhập." ValidationGroup="thongtin" />
                            <asp:RegularExpressionValidator ID="rev_tendangnhap" runat="server" ControlToValidate="txt_tendangnhap" Display="Dynamic"
                                ValidationExpression="^\s*[A-Za-z0-9._-]{3,50}\s*$" CssClass="field-error" ValidationGroup="thongtin"
                                ErrorMessage="3–50 ký tự: chữ không dấu, số, dấu chấm, gạch dưới, gạch ngang." />
                            <asp:Label ID="lbl_tendangnhap" runat="server" CssClass="field-error" Visible="false" />
                            <% if (!LaTaoMoi) { %><span class="form-text">Tên đăng nhập không đổi sau khi tạo.</span><% } %>
                        </div>
                        <div class="form-group">
                            <label for="txt_hoten">Họ và tên <span class="required" aria-hidden="true">*</span></label>
                            <asp:TextBox ID="txt_hoten" runat="server" CssClass="form-control" MaxLength="100" autocomplete="off" />
                            <asp:RequiredFieldValidator ID="rfv_hoten" runat="server" ControlToValidate="txt_hoten" Display="Dynamic"
                                CssClass="field-error" ErrorMessage="Nhập họ tên." ValidationGroup="thongtin" />
                            <asp:Label ID="lbl_hoten" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label for="txt_email">Email</label>
                            <asp:TextBox ID="txt_email" runat="server" CssClass="form-control" MaxLength="254" TextMode="Email" autocomplete="off" />
                            <asp:Label ID="lbl_email" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                        <div class="form-group">
                            <label for="txt_dienthoai">Điện thoại</label>
                            <asp:TextBox ID="txt_dienthoai" runat="server" CssClass="form-control" MaxLength="15" TextMode="Phone" autocomplete="off" />
                            <asp:Label ID="lbl_dienthoai" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                    </div>
                    <div class="form-group">
                        <label for="ddl_vaitro">Vai trò</label>
                        <asp:DropDownList ID="ddl_vaitro" runat="server" CssClass="form-control">
                            <asp:ListItem Value="staff" Text="Nhân viên — xem và xử lý đơn, sản phẩm, đánh giá" />
                            <asp:ListItem Value="admin" Text="Quản trị viên — toàn quyền, gồm tài khoản và tiền" />
                        </asp:DropDownList>
                        <% if (!LaTaoMoi && !LaBanThan) { %><span class="form-text">Đổi vai trò sẽ đăng xuất tài khoản này khỏi mọi thiết bị.</span><% } %>
                    </div>

                    <asp:PlaceHolder ID="ph_matkhaumoi" runat="server">
                        <div class="form-row">
                            <div class="form-group">
                                <label for="txt_matkhau">Mật khẩu <span class="required" aria-hidden="true">*</span></label>
                                <asp:TextBox ID="txt_matkhau" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                                <span class="form-text">Ít nhất 10 ký tự, không chứa tên đăng nhập.</span>
                            </div>
                            <div class="form-group">
                                <label for="txt_nhaplai">Nhập lại mật khẩu <span class="required" aria-hidden="true">*</span></label>
                                <asp:TextBox ID="txt_nhaplai" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                            </div>
                        </div>
                        <asp:Label ID="lbl_matkhau" runat="server" CssClass="field-error" Visible="false" />
                    </asp:PlaceHolder>
                </div>
                <div class="card-footer">
                    <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/TaiKhoan.aspx") %>">Hủy</a>
                    <asp:Button ID="btn_luu" runat="server" CssClass="btn btn-primary" ValidationGroup="thongtin" OnClick="btn_luu_Click" />
                </div>
            </section>

            <asp:PlaceHolder ID="ph_datmatkhau" runat="server">
                <section class="main-card" aria-labelledby="the-matkhau">
                    <h2 id="the-matkhau" class="card-header">Đặt lại mật khẩu</h2>
                    <div class="card-body">
                        <p class="form-text">Dùng khi nhân viên quên mật khẩu. Tài khoản sẽ bị đăng xuất khỏi mọi thiết bị; báo mật khẩu mới trực tiếp cho người dùng.</p>
                        <div class="form-row">
                            <div class="form-group">
                                <label for="txt_matkhaudat">Mật khẩu mới</label>
                                <asp:TextBox ID="txt_matkhaudat" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                            </div>
                            <div class="form-group">
                                <label for="txt_nhaplaidat">Nhập lại</label>
                                <asp:TextBox ID="txt_nhaplaidat" runat="server" CssClass="form-control" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                            </div>
                        </div>
                        <asp:Label ID="lbl_matkhaudat" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                    <div class="card-footer">
                        <asp:Button ID="btn_datmatkhau" runat="server" Text="Đặt lại mật khẩu" CssClass="btn btn-outline" OnClick="btn_datmatkhau_Click" />
                    </div>
                </section>
            </asp:PlaceHolder>
        </div>

        <asp:PlaceHolder ID="ph_trangthai" runat="server">
            <section class="main-card" aria-labelledby="the-trangthai">
                <h2 id="the-trangthai" class="card-header">Trạng thái</h2>
                <div class="card-body">
                    <dl class="info-list">
                        <div><dt>Trạng thái</dt><dd><asp:Literal ID="lit_trangthai" runat="server" /></dd></div>
                        <div><dt>Tạo lúc</dt><dd><asp:Literal ID="lit_ngaytao" runat="server" Mode="Encode" /></dd></div>
                        <div><dt>Đăng nhập gần nhất</dt><dd><asp:Literal ID="lit_dangnhap" runat="server" Mode="Encode" /></dd></div>
                        <div><dt>Lịch sử</dt><dd><asp:Literal ID="lit_lichsu" runat="server" Mode="Encode" /></dd></div>
                    </dl>
                    <% if (!LaBanThan) { %>
                    <div class="status-actions">
                        <asp:Button ID="btn_khoa" runat="server" Text="Khóa tài khoản" CssClass="btn btn-light" CommandArgument="khoa" OnCommand="DoiTrangThai"
                            OnClientClick="return confirm('Khóa tài khoản này? Người dùng sẽ bị đăng xuất và không đăng nhập được cho tới khi mở lại.');" />
                        <asp:Button ID="btn_mo" runat="server" Text="Mở khóa" CssClass="btn btn-outline" CommandArgument="mo" OnCommand="DoiTrangThai" />
                        <asp:Button ID="btn_luutru" runat="server" Text="Lưu trữ" CssClass="btn btn-light" CommandArgument="luu_tru" OnCommand="DoiTrangThai"
                            OnClientClick="return confirm('Lưu trữ tài khoản này? Tài khoản bị ẩn khỏi danh sách thường và không đăng nhập được; lịch sử vẫn được giữ.');" />
                        <asp:Button ID="btn_khoiphuc" runat="server" Text="Khôi phục" CssClass="btn btn-outline" CommandArgument="khoi_phuc" OnCommand="DoiTrangThai" />
                        <asp:Button ID="btn_xoa" runat="server" Text="Xóa tài khoản" CssClass="btn btn-danger" OnClick="btn_xoa_Click"
                            OnClientClick="return confirm('Xóa vĩnh viễn tài khoản thử này? Không hoàn tác được.');" />
                    </div>
                    <p class="form-text"><asp:Literal ID="lit_goiyxoa" runat="server" Mode="Encode" /></p>
                    <% } %>
                </div>
            </section>
        </asp:PlaceHolder>
    </div>
    </asp:PlaceHolder>
</asp:Content>
