<%@ Page Title="Đánh giá | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="DanhGiaSua.aspx.cs" Inherits="QuanTri_DanhGiaSua" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("star") %></div>
            <div>
                <h1><%: LaTaoMoi ? "Thêm đánh giá" : "Sửa đánh giá" %></h1>
                <p class="page-title-subheading"><%: LaTaoMoi
                    ? "Nhập lại nhận xét khách gửi qua điện thoại, Zalo hoặc tại cửa hàng. Ghi đúng lời khách."
                    : "Sửa tên, số sao hay nội dung của khách cần ghi lý do; trước và sau được lưu vào nhật ký." %></p>
            </div>
        </div>
        <div class="page-title-actions">
            <% if (!LaTaoMoi && UrlCuaHang != "") { %><a class="btn btn-light" href="<%: UrlCuaHang %>" target="_blank" rel="noopener"><%= BieuTuong.Svg("store") %>Xem trên cửa hàng</a><% } %>
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DanhGia.aspx") %>"><%= BieuTuong.Svg("arrow-left") %>Danh sách</a>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thanhcong" runat="server" Mode="Encode" /></span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <asp:PlaceHolder ID="ph_form" runat="server">
    <div class="grid grid-editor">
        <section class="main-card" aria-labelledby="the-noidung">
            <h2 id="the-noidung" class="card-header">Nội dung đánh giá</h2>
            <div class="card-body">
                <div class="form-row">
                    <div class="form-group">
                        <label for="ddl_sanpham">Sản phẩm <span class="required" aria-hidden="true">*</span></label>
                        <asp:DropDownList ID="ddl_sanpham" runat="server" CssClass="form-control" />
                        <asp:RequiredFieldValidator ID="rfv_sanpham" runat="server" ControlToValidate="ddl_sanpham" InitialValue="" Display="Dynamic"
                            CssClass="field-error" ErrorMessage="Chọn sản phẩm được đánh giá." ValidationGroup="danhgia" />
                    </div>
                    <div class="form-group">
                        <label for="txt_madon">Mã đơn đã mua (nếu có)</label>
                        <asp:TextBox ID="txt_madon" runat="server" CssClass="form-control" MaxLength="12" placeholder="vd. DH000123" />
                        <asp:RegularExpressionValidator ID="rev_madon" runat="server" ControlToValidate="txt_madon" Display="Dynamic" CssClass="field-error"
                            ValidationExpression="^\s*[Dd][Hh][0-9]{6,10}\s*$" ErrorMessage="Mã đơn có dạng DH000123." ValidationGroup="danhgia" />
                        <span class="form-text">Đơn đã giao hoặc hoàn thành có sản phẩm này; đánh giá hiện nhãn “Đã mua hàng”.</span>
                    </div>
                </div>
                <div class="form-row">
                    <div class="form-group">
                        <label for="txt_ten">Tên người gửi <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_ten" runat="server" CssClass="form-control" MaxLength="60" placeholder="vd. Chị Thu Hà" />
                        <asp:RequiredFieldValidator ID="rfv_ten" runat="server" ControlToValidate="txt_ten" Display="Dynamic" CssClass="field-error"
                            ErrorMessage="Nhập tên người gửi." ValidationGroup="danhgia" />
                    </div>
                    <div class="form-group">
                        <label for="txt_ngay">Ngày đánh giá <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_ngay" runat="server" CssClass="form-control" TextMode="Date" />
                        <asp:Label ID="lbl_ngay" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                </div>
                <div class="form-group">
                    <span class="label-like">Số sao <span class="required" aria-hidden="true">*</span></span>
                    <asp:RadioButtonList ID="rbl_sosao" runat="server" RepeatLayout="Flow" RepeatDirection="Horizontal" CssClass="star-pick">
                        <asp:ListItem Value="5" Text="5 sao" />
                        <asp:ListItem Value="4" Text="4 sao" />
                        <asp:ListItem Value="3" Text="3 sao" />
                        <asp:ListItem Value="2" Text="2 sao" />
                        <asp:ListItem Value="1" Text="1 sao" />
                    </asp:RadioButtonList>
                    <asp:RequiredFieldValidator ID="rfv_sosao" runat="server" ControlToValidate="rbl_sosao" Display="Dynamic" CssClass="field-error"
                        ErrorMessage="Chọn số sao." ValidationGroup="danhgia" />
                </div>
                <div class="form-group">
                    <label for="txt_noidung">Nội dung <span class="required" aria-hidden="true">*</span></label>
                    <asp:TextBox ID="txt_noidung" runat="server" CssClass="form-control" TextMode="MultiLine" Rows="5" MaxLength="1000" />
                    <asp:RequiredFieldValidator ID="rfv_noidung" runat="server" ControlToValidate="txt_noidung" Display="Dynamic" CssClass="field-error"
                        ErrorMessage="Nhập nội dung đánh giá." ValidationGroup="danhgia" />
                    <asp:Label ID="lbl_noidung" runat="server" CssClass="field-error" Visible="false" />
                    <span class="form-text">10–1.000 ký tự, văn bản thuần (không nhận HTML).</span>
                </div>
                <div class="form-group">
                    <label for="txt_phanhoi">Phản hồi của cửa hàng</label>
                    <asp:TextBox ID="txt_phanhoi" runat="server" CssClass="form-control" TextMode="MultiLine" Rows="3" MaxLength="500" />
                    <asp:Label ID="lbl_phanhoi" runat="server" CssClass="field-error" Visible="false" />
                </div>
                <% if (!LaTaoMoi) { %>
                <div class="form-group">
                    <label for="txt_lydo">Lý do chỉnh sửa</label>
                    <asp:TextBox ID="txt_lydo" runat="server" CssClass="form-control" MaxLength="300" placeholder="vd. Khách gọi lại xin sửa lỗi chính tả" />
                    <span class="form-text">Bắt buộc khi đổi tên, số sao, nội dung hoặc sản phẩm.</span>
                </div>
                <% } %>
            </div>
            <div class="card-footer">
                <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DanhGia.aspx") %>">Hủy</a>
                <asp:Button ID="btn_luu" runat="server" CssClass="btn btn-primary" ValidationGroup="danhgia" OnClick="btn_luu_Click" />
            </div>
        </section>

        <div>
            <section class="main-card" aria-labelledby="the-trangthai">
                <h2 id="the-trangthai" class="card-header">Hiển thị</h2>
                <div class="card-body">
                    <div class="form-group">
                        <label for="ddl_trangthai">Trạng thái</label>
                        <asp:DropDownList ID="ddl_trangthai" runat="server" CssClass="form-control">
                            <asp:ListItem Value="cho_duyet" Text="Chờ duyệt — chưa hiện" />
                            <asp:ListItem Value="da_duyet" Text="Đã duyệt — hiện trên trang sản phẩm" />
                            <asp:ListItem Value="an" Text="Đã ẩn" />
                        </asp:DropDownList>
                    </div>
                    <% if (!LaTaoMoi) { %>
                    <dl class="info-list info-list-compact info-list-tight">
                        <div><dt>Nguồn</dt><dd><%: NguonHienThi %></dd></div>
                        <div><dt>Nhập bởi</dt><dd><%: NguoiNhap %></dd></div>
                        <div><dt>Duyệt/ẩn bởi</dt><dd><%: NguoiDuyet %></dd></div>
                        <div><dt>Cập nhật</dt><dd><%: CapNhat %></dd></div>
                    </dl>
                    <% } %>
                </div>
            </section>

            <asp:PlaceHolder ID="ph_xoa" runat="server">
                <section class="main-card" aria-labelledby="the-xoa">
                    <h2 id="the-xoa" class="card-header">Xóa đánh giá</h2>
                    <div class="card-body">
                        <p class="form-text">Dùng cho bài nhập thử hoặc dữ liệu mẫu. Bài của khách đã mua (gắn đơn) chỉ được ẩn. Nội dung bị xóa vẫn lưu trong nhật ký.</p>
                        <asp:Button ID="btn_xoa" runat="server" Text="Xóa đánh giá" CssClass="btn btn-light link-danger" OnClick="btn_xoa_Click"
                            OnClientClick="return confirm('Xóa hẳn đánh giá này?');" />
                    </div>
                </section>
            </asp:PlaceHolder>
        </div>
    </div>
    </asp:PlaceHolder>
</asp:Content>
