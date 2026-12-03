<%@ Page Title="Tạo đơn tại cửa hàng | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="TaoDonHang.aspx.cs" Inherits="QuanTri_TaoDonHang" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("clipboard-list") %></div>
            <div>
                <h1><%: LaTaoMoi ? "Tạo đơn tại cửa hàng" : "Sửa đơn " + MaDon %></h1>
                <p class="page-title-subheading"><%: LaTaoMoi
                    ? "Đơn được lưu ở dạng nháp, chưa giữ hàng. Gửi xử lý ở trang chi tiết đơn để giữ hàng cho khách."
                    : DangGiuHang ? "Đơn đang giữ hàng: thêm hoặc tăng số lượng sẽ giữ thêm, bớt đi sẽ trả lại tồn bán. Hạn xác nhận không đổi."
                    : "Đơn nháp: chưa giữ hàng, giá được chốt khi gửi xử lý." %></p>
            </div>
        </div>
        <div class="page-title-actions">
            <a class="btn btn-light" href="<%: UrlQuayLai %>"><%= BieuTuong.Svg("arrow-left") %><%: LaTaoMoi ? "Danh sách đơn" : "Về chi tiết đơn" %></a>
        </div>
    </div>

    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /><asp:Literal ID="lit_tailai" runat="server" Mode="PassThrough" /></span>
    </asp:Panel>

    <asp:PlaceHolder ID="ph_form" runat="server">
    <div class="grid grid-editor">
        <div>
            <section class="main-card" aria-labelledby="the-dong">
                <h2 id="the-dong" class="card-header"><span>Sản phẩm trong đơn</span><span class="card-header-meta"><%: SoMon %> món</span></h2>
                <div class="table-wrap">
                    <asp:Repeater ID="rpt_dong" runat="server" OnItemCommand="rpt_dong_ItemCommand" ClientIDMode="Predictable">
                        <HeaderTemplate>
                            <table class="table">
                                <thead><tr><th scope="col"></th><th scope="col">Sản phẩm</th><th scope="col" class="num">Đơn giá</th><th scope="col" class="num">Số lượng</th><th scope="col" class="num">Thành tiền</th><th scope="col"><span class="visually-hidden">Bỏ</span></th></tr></thead>
                                <tbody>
                        </HeaderTemplate>
                        <ItemTemplate>
                            <tr>
                                <td><img class="cell-thumb" src="<%#: HienThiSanPham.UrlAnhQuanTri(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="48" height="48" loading="lazy" /></td>
                                <td>
                                    <span class="cell-title cell-plain"><%#: Eval("Ten") %></span>
                                    <span class="cell-sub"><%#: Eval("Ma") %><%#: Convert.ToString(Eval("ThongSo")) == "" ? "" : " · " + Eval("ThongSo") %></span>
                                    <%# CanhBao(Container.DataItem) %>
                                </td>
                                <td class="num"><%# HienThiSanPham.Gia(Eval("DonGia")) %></td>
                                <td class="num">
                                    <asp:TextBox ID="txt_soluong" runat="server" CssClass="form-control qty-input" TextMode="Number" MaxLength="2"
                                        Text='<%# Eval("SoLuong") %>' min="1" max='<%# ToiDa(Container.DataItem) %>' aria-label='<%# "Số lượng " + Eval("Ten") %>' />
                                </td>
                                <td class="num"><%# HienThiSanPham.Gia(Convert.ToDecimal(Eval("DonGia")) * Convert.ToInt32(Eval("SoLuong"))) %></td>
                                <td class="actions">
                                    <asp:LinkButton ID="lnk_bo" runat="server" CommandName="bo" CommandArgument='<%# Eval("SanPhamId") %>' CssClass="btn btn-light btn-sm" CausesValidation="false"
                                        ToolTip="Bỏ khỏi đơn"><%# BieuTuong.Svg("trash-2") %><span class="visually-hidden">Bỏ <%#: Eval("Ten") %> khỏi đơn</span></asp:LinkButton>
                                </td>
                            </tr>
                        </ItemTemplate>
                        <FooterTemplate></tbody></table></FooterTemplate>
                    </asp:Repeater>
                    <% if (SoDong == 0) { %><div class="empty-table"><p>Chưa có sản phẩm. Tìm và thêm ở mục bên dưới.</p></div><% } %>
                </div>
                <dl class="totals">
                    <div><dt>Tiền hàng</dt><dd><%: HienThiSanPham.Gia(TienHang) %></dd></div>
                    <div><dt>Phí giao hàng</dt><dd><%: HienThiSanPham.Gia(PhiGiao) %></dd></div>
                    <div class="totals-sum"><dt>Tổng cộng</dt><dd><%: HienThiSanPham.Gia(TienHang + PhiGiao) %></dd></div>
                </dl>
                <% if (SoDong > 0) { %>
                <div class="card-footer card-footer-split">
                    <span class="form-text">Đổi số lượng rồi bấm Cập nhật để xem lại tổng tiền.</span>
                    <asp:Button ID="btn_capnhat" runat="server" Text="Cập nhật số lượng" CssClass="btn btn-light" CausesValidation="false" OnClick="btn_capnhat_Click" />
                </div>
                <% } %>
            </section>

            <section class="main-card" aria-labelledby="the-tim">
                <h2 id="the-tim" class="card-header">Thêm sản phẩm</h2>
                <div class="card-body">
                    <asp:Panel ID="pnl_tim" runat="server" DefaultButton="btn_tim" CssClass="form-inline-row">
                        <div class="form-group form-grow">
                            <label for="txt_timsp">Tìm theo mã hoặc tên</label>
                            <asp:TextBox ID="txt_timsp" runat="server" CssClass="form-control" MaxLength="60" placeholder="vd. GW-N001, nhẫn sapphire" />
                        </div>
                        <asp:Button ID="btn_tim" runat="server" Text="Tìm" CssClass="btn btn-light" CausesValidation="false" OnClick="btn_tim_Click" />
                    </asp:Panel>
                    <asp:Repeater ID="rpt_ketqua" runat="server" OnItemCommand="rpt_ketqua_ItemCommand" ClientIDMode="Predictable">
                        <HeaderTemplate><ul class="pick-list"></HeaderTemplate>
                        <ItemTemplate>
                            <li>
                                <img class="cell-thumb" src="<%#: HienThiSanPham.UrlAnhQuanTri(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="48" height="48" loading="lazy" />
                                <div class="pick-info">
                                    <span class="cell-title cell-plain"><%#: Eval("Ten") %></span>
                                    <span class="cell-sub"><%#: Eval("Ma") %> · <%# HienThiSanPham.Gia(Eval("Gia")) %> · <%# Convert.ToInt32(Eval("CoTheBan")) > 0 ? "còn " + Eval("CoTheBan") : "<span class=\"text-danger\">hết hàng</span>" %><%# (bool)Eval("QuanLyRiengLe") ? " · độc bản" : "" %></span>
                                </div>
                                <asp:LinkButton ID="lnk_them" runat="server" CommandName="them" CommandArgument='<%# Eval("Id") %>' CausesValidation="false"
                                    CssClass="btn btn-outline btn-sm" Enabled='<%# Convert.ToInt32(Eval("CoTheBan")) > 0 %>'><%# BieuTuong.Svg("plus") %>Thêm</asp:LinkButton>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ul></FooterTemplate>
                    </asp:Repeater>
                    <asp:Literal ID="lit_ketqua" runat="server" Mode="Encode" />
                </div>
            </section>
        </div>

        <div>
            <section class="main-card" aria-labelledby="the-nhan">
                <h2 id="the-nhan" class="card-header">Người nhận</h2>
                <div class="card-body">
                    <div class="form-group">
                        <label for="txt_ten">Họ tên <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_ten" runat="server" CssClass="form-control" MaxLength="100" autocomplete="off" />
                        <asp:RequiredFieldValidator ID="rfv_ten" runat="server" ControlToValidate="txt_ten" Display="Dynamic" CssClass="field-error"
                            ErrorMessage="Nhập họ tên người nhận." ValidationGroup="don" />
                        <asp:Label ID="lbl_ten" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                    <div class="form-group">
                        <label for="txt_dienthoai">Điện thoại <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_dienthoai" runat="server" CssClass="form-control" MaxLength="20" TextMode="Phone" autocomplete="off" />
                        <asp:RequiredFieldValidator ID="rfv_dienthoai" runat="server" ControlToValidate="txt_dienthoai" Display="Dynamic" CssClass="field-error"
                            ErrorMessage="Nhập số điện thoại." ValidationGroup="don" />
                        <asp:Label ID="lbl_dienthoai" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                    <div class="form-group">
                        <label for="txt_diachi">Địa chỉ nhận hàng <span class="required" aria-hidden="true">*</span></label>
                        <asp:TextBox ID="txt_diachi" runat="server" CssClass="form-control" MaxLength="300" TextMode="MultiLine" Rows="3" />
                        <asp:RequiredFieldValidator ID="rfv_diachi" runat="server" ControlToValidate="txt_diachi" Display="Dynamic" CssClass="field-error"
                            ErrorMessage="Nhập địa chỉ nhận hàng." ValidationGroup="don" />
                        <asp:Label ID="lbl_diachi" runat="server" CssClass="field-error" Visible="false" />
                        <span class="form-text">Khách nhận tại cửa hàng: ghi địa chỉ cửa hàng.</span>
                    </div>
                    <div class="form-group">
                        <label for="txt_ghichu">Ghi chú</label>
                        <asp:TextBox ID="txt_ghichu" runat="server" CssClass="form-control" MaxLength="500" TextMode="MultiLine" Rows="3" placeholder="vd. Khắc chữ, giao giờ hành chính" />
                        <asp:Label ID="lbl_ghichu" runat="server" CssClass="field-error" Visible="false" />
                    </div>
                </div>
                <div class="card-footer">
                    <a class="btn btn-light" href="<%: UrlQuayLai %>">Hủy</a>
                    <asp:Button ID="btn_luu" runat="server" CssClass="btn btn-primary" ValidationGroup="don" OnClick="btn_luu_Click" />
                </div>
            </section>
        </div>
    </div>
    </asp:PlaceHolder>
</asp:Content>
