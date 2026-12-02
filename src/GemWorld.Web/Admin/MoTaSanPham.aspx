<%@ Page Title="Mô tả sản phẩm | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="MoTaSanPham.aspx.cs" Inherits="QuanTri_MoTaSanPham" %>
<%@ Register Assembly="FreeTextBox" Namespace="FreeTextBoxControls" TagPrefix="FTB" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("file-text") %></div>
            <div>
                <h1>Mô tả sản phẩm</h1>
                <p class="page-title-subheading">Soạn phần “Mô tả” trên trang chi tiết: đoạn văn, chữ đậm/nghiêng, danh sách và liên kết.</p>
            </div>
        </div>
        <div class="page-title-actions">
            <% if (!string.IsNullOrEmpty(Request.QueryString["id"])) { %><a class="btn btn-light" href="<%: ResolveUrl("~/Admin/SanPhamSua.aspx?id=" + HttpUtility.UrlEncode(Request.QueryString["id"])) %>"><%= BieuTuong.Svg("arrow-left") %>Về sản phẩm</a><% } %>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span>Đã lưu mô tả. Khách sẽ thấy nội dung mới ở lần tải trang tiếp theo.</span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /></span>
    </asp:Panel>

    <section class="main-card" aria-labelledby="the-chon">
        <h2 id="the-chon" class="card-header">Chọn sản phẩm</h2>
        <div class="card-body">
            <div class="form-inline-row">
                <div class="form-group form-grow">
                    <label for="ddl_sanpham">Sản phẩm <span class="required" aria-hidden="true">*</span></label>
                    <asp:DropDownList ID="ddl_sanpham" runat="server" CssClass="form-control" AutoPostBack="true"
                        OnSelectedIndexChanged="ddl_sanpham_SelectedIndexChanged" />
                    <asp:RequiredFieldValidator ID="rfv_sanpham" runat="server" ControlToValidate="ddl_sanpham" InitialValue="0"
                        ValidationGroup="chon" Display="Dynamic" CssClass="field-error" ErrorMessage="Chọn một sản phẩm để soạn mô tả." />
                </div>
                <asp:Button ID="btn_mo" runat="server" Text="Mở" CssClass="btn btn-light" ValidationGroup="chon" OnClick="btn_mo_Click" />
            </div>
        </div>
    </section>

    <asp:PlaceHolder ID="ph_soan" runat="server" Visible="false">
        <div class="grid grid-editor">
            <section class="main-card" aria-labelledby="the-soan">
                <h2 id="the-soan" class="card-header">
                    <span><asp:Literal ID="lit_ten" runat="server" Mode="Encode" /></span>
                    <span class="card-header-meta"><asp:Literal ID="lit_ma" runat="server" Mode="Encode" /></span>
                </h2>
                <div class="card-body">
                    <label class="visually-hidden" for="ftb_mota">Nội dung mô tả</label>
                    <FTB:FreeTextBox ID="ftb_mota" runat="server" Width="100%" Height="380px"
                        ToolbarLayout="Bold,Italic,Underline|BulletedList,NumberedList|CreateLink,Unlink|RemoveFormat|Undo,Redo"
                        EnableHtmlMode="false" StripAllScripting="true" RenderMode="Rich" BreakMode="Paragraph"
                        ToolbarStyleConfiguration="OfficeXP" BackColor="#F1F4F6" GutterBackColor="#F1F4F6"
                        ToolbarBackgroundImage="false" UseToolbarBackGroundImage="false"
                        EditorBorderColorLight="#CED6E0" EditorBorderColorDark="#CED6E0"
                        ValidateRequestMode="Disabled" />
                    <p class="form-text">
                        Chỉ giữ đoạn văn, chữ đậm, nghiêng, gạch chân, danh sách và liên kết http/https. Màu chữ, cỡ chữ, ảnh và mã nhúng
                        dán từ nơi khác sẽ tự bị bỏ khi lưu. Tối đa <%= DAO_QUAN_TRI_SAN_PHAM.DoDaiMoTaToiDa.ToString("#,##0", System.Globalization.CultureInfo.GetCultureInfo("vi-VN")) %> ký tự sau khi lọc.
                    </p>
                </div>
                <div class="card-footer">
                    <asp:Button ID="btn_luu" runat="server" Text="Lưu mô tả" CssClass="btn btn-primary" OnClick="btn_luu_Click" />
                    <a class="btn btn-light" href="<%: UrlCuaHang %>" target="_blank" rel="noopener"><%= BieuTuong.Svg("store") %>Xem trên cửa hàng</a>
                </div>
            </section>

            <section class="main-card" aria-labelledby="the-xemtruoc">
                <h2 id="the-xemtruoc" class="card-header">Khách đang thấy</h2>
                <div class="card-body">
                    <% if (string.IsNullOrEmpty(XemTruocHtml)) { %>
                    <p class="form-text">Sản phẩm chưa có mô tả.</p>
                    <% } else { %>
                    <div class="prose"><%= XemTruocHtml %></div>
                    <% } %>
                    <dl class="info-list info-list-compact">
                        <div><dt>Trạng thái</dt><dd><asp:Literal ID="lit_trangthai" runat="server" Mode="Encode" /></dd></div>
                        <div><dt>Cập nhật gần nhất</dt><dd><asp:Literal ID="lit_capnhat" runat="server" Mode="Encode" /></dd></div>
                    </dl>
                </div>
            </section>
        </div>
        <script src="<%= TaiNguyenTinh.Url("~/Scripts/ftb-tuong-thich.js") %>"></script>
    </asp:PlaceHolder>
</asp:Content>
