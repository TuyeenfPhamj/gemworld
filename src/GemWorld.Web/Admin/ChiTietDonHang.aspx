<%@ Page Title="Chi tiết đơn hàng | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="ChiTietDonHang.aspx.cs" Inherits="QuanTri_ChiTietDonHang" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("clipboard-list") %></div>
            <div>
                <h1><%: CoDon ? "Đơn " + MaDon : "Chi tiết đơn hàng" %></h1>
                <p class="page-title-subheading"><%: NguonDon %></p>
            </div>
        </div>
        <div class="page-title-actions">
            <% if (CoDon && SuaDuoc) { %><a class="btn btn-light" href="<%= ResolveUrl("~/Admin/TaoDonHang.aspx?id=" + DonId) %>"><%= BieuTuong.Svg("pencil") %>Sửa đơn</a><% } %>
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/DonHang.aspx") %>"><%= BieuTuong.Svg("arrow-left") %>Danh sách đơn</a>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thanhcong" runat="server" Mode="Encode" /></span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><span><asp:Literal ID="lit_loi" runat="server" Mode="Encode" /><asp:Literal ID="lit_tailai" runat="server" Mode="PassThrough" /></span>
    </asp:Panel>

    <asp:PlaceHolder ID="ph_khoamoi" runat="server" Visible="false">
        <section class="main-card key-card" aria-labelledby="the-khoamoi">
            <h2 id="the-khoamoi" class="card-header">Liên kết tra cứu mới cho khách</h2>
            <div class="card-body">
                <p>Gửi liên kết này cho khách qua Zalo hoặc tin nhắn. Liên kết chỉ hiện <strong>một lần</strong>; liên kết cũ (nếu có) đã hết hiệu lực.</p>
                <div class="copy-field">
                    <input id="lien-ket-moi" class="form-control" type="text" readonly value="<%: LienKetMoi %>" aria-label="Liên kết tra cứu đơn" />
                    <button type="button" class="btn btn-outline" data-copy-target="lien-ket-moi">Sao chép</button>
                </div>
            </div>
        </section>
    </asp:PlaceHolder>

    <asp:PlaceHolder ID="ph_don" runat="server">
    <div class="grid grid-editor">
        <div>
            <section class="main-card" aria-labelledby="the-sanpham">
                <h2 id="the-sanpham" class="card-header"><span>Sản phẩm</span><span class="card-header-meta"><%: SoMon %> món</span></h2>
                <% if (TrangThai == "nhap") { %>
                <p class="alert alert-info inline-alert card-note"><%= BieuTuong.Svg("info") %><span>Đơn nháp chưa giữ hàng. Giá và phí giao được chốt lại theo giá hiện hành khi gửi xử lý.</span></p>
                <% } %>
                <div class="table-wrap">
                    <asp:Repeater ID="rpt_dong" runat="server" EnableViewState="false">
                        <HeaderTemplate>
                            <table class="table">
                                <thead><tr><th scope="col"></th><th scope="col">Sản phẩm</th><th scope="col" class="num">Đơn giá</th><th scope="col" class="num">SL</th><th scope="col" class="num">Thành tiền</th></tr></thead>
                                <tbody>
                        </HeaderTemplate>
                        <ItemTemplate>
                            <tr>
                                <td><img class="cell-thumb" src="<%#: HienThiSanPham.UrlAnhQuanTri(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="" width="48" height="48" loading="lazy" /></td>
                                <td>
                                    <%# LienKetSanPham(Eval("SanPhamId"), Eval("TenSanPhamChot")) %>
                                    <span class="cell-sub"><%#: Eval("MaSanPhamChot") %><%#: Convert.ToString(Eval("ThongSoChot")) == "" ? "" : " · " + Eval("ThongSoChot") %></span>
                                    <%# CanhBaoDong(Container.DataItem) %>
                                </td>
                                <td class="num"><%# HienThiSanPham.Gia(Eval("DonGiaChot")) %></td>
                                <td class="num"><%# Eval("SoLuong") %></td>
                                <td class="num"><%# HienThiSanPham.Gia(Eval("ThanhTien")) %></td>
                            </tr>
                        </ItemTemplate>
                        <FooterTemplate></tbody></table></FooterTemplate>
                    </asp:Repeater>
                    <% if (SoMon == 0) { %><div class="empty-table"><p>Đơn chưa có sản phẩm nào.</p><% if (SuaDuoc) { %><a href="<%= ResolveUrl("~/Admin/TaoDonHang.aspx?id=" + DonId) %>">Thêm sản phẩm vào đơn</a><% } %></div><% } %>
                </div>
                <dl class="totals">
                    <div><dt>Tiền hàng</dt><dd><%: HienThiSanPham.Gia(Tien("TienHang")) %></dd></div>
                    <div><dt>Phí giao hàng</dt><dd><%: HienThiSanPham.Gia(Tien("PhiGiao")) %></dd></div>
                    <div class="totals-sum"><dt>Tổng cộng</dt><dd><%: HienThiSanPham.Gia(Tien("TongTien")) %></dd></div>
                </dl>
            </section>

            <section class="main-card" aria-labelledby="the-thanhtoan">
                <h2 id="the-thanhtoan" class="card-header"><span>Thanh toán</span><span class="card-header-meta">Tiền mặt khi nhận hàng (COD)</span></h2>
                <div class="card-body">
                    <div class="stock-figures money-figures">
                        <div><strong><%: HienThiSanPham.Gia(Tien("DaThu")) %></strong><span>Đã thu</span></div>
                        <div><strong><%: HienThiSanPham.Gia(Tien("DaHoan")) %></strong><span>Đã hoàn</span></div>
                        <div class="<%= ConPhaiThu > 0 || CanHoan > 0 ? "is-due" : "" %>"><strong><%: HienThiSanPham.Gia(CanHoan > 0 ? CanHoan : ConPhaiThu) %></strong><span><%: CanHoan > 0 ? "Cần hoàn cho khách" : TrangThai == "nhap" ? "Chưa phát sinh" : "Còn phải thu" %></span></div>
                    </div>
                    <asp:Repeater ID="rpt_tien" runat="server" EnableViewState="false">
                        <HeaderTemplate><ul class="ledger"></HeaderTemplate>
                        <ItemTemplate>
                            <li>
                                <span class="badge <%# (string)Eval("Loai") == "thu" ? "badge-success" : "badge-warning" %>"><%# (string)Eval("Loai") == "thu" ? "Thu" : "Hoàn" %></span>
                                <strong><%# HienThiSanPham.Gia(Eval("SoTien")) %></strong>
                                <span class="ledger-meta"><%#: Eval("LyDo") %> · <%#: Eval("NguoiXacNhan") %>, <%#: HienThiDonHang.Gio(Eval("ThoiDiem")) %></span>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ul></FooterTemplate>
                    </asp:Repeater>

                    <asp:PlaceHolder ID="ph_formtien" runat="server">
                        <div class="subform">
                            <h3 class="subform-title">Ghi nhận tiền</h3>
                            <div class="form-row">
                                <div class="form-group">
                                    <label for="<%= ddl_loaitien.ClientID %>">Loại</label>
                                    <asp:DropDownList ID="ddl_loaitien" runat="server" CssClass="form-control">
                                        <asp:ListItem Value="thu" Text="Thu tiền của khách" />
                                        <asp:ListItem Value="hoan" Text="Hoàn tiền cho khách" />
                                    </asp:DropDownList>
                                </div>
                                <div class="form-group">
                                    <label for="<%= txt_sotien.ClientID %>">Số tiền (đồng)</label>
                                    <asp:TextBox ID="txt_sotien" runat="server" CssClass="form-control" MaxLength="15" inputmode="numeric" />
                                </div>
                            </div>
                            <div class="form-group">
                                <label for="<%= txt_lydotien.ClientID %>">Ghi chú</label>
                                <asp:TextBox ID="txt_lydotien" runat="server" CssClass="form-control" MaxLength="300" placeholder="vd. Shipper nộp tiền COD, khách chuyển khoản" />
                            </div>
                            <asp:Label ID="lbl_tien" runat="server" CssClass="field-error" Visible="false" />
                            <div class="subform-actions">
                                <asp:Button ID="btn_ghitien" runat="server" Text="Ghi nhận" CssClass="btn btn-outline" OnClick="btn_ghitien_Click" />
                            </div>
                        </div>
                    </asp:PlaceHolder>
                    <% if (!CoQuyen("donhang.thutien") && TrangThai != "nhap") { %><p class="form-text">Chỉ quản trị viên ghi nhận thu và hoàn tiền.</p><% } %>
                </div>
            </section>

            <asp:PlaceHolder ID="ph_hoan" runat="server">
            <section class="main-card" aria-labelledby="the-hoan">
                <h2 id="the-hoan" class="card-header">Hoàn hàng</h2>
                <div class="card-body">
                    <asp:Repeater ID="rpt_hoan" runat="server" EnableViewState="false">
                        <HeaderTemplate><ul class="return-list"></HeaderTemplate>
                        <ItemTemplate>
                            <li>
                                <p><span class="badge <%# LopHoan(Eval("TrangThai")) %>"><%#: TenHoan(Eval("TrangThai"), Eval("KetQuaKiemTra")) %></span></p>
                                <p><strong>Lý do:</strong> <%#: Eval("LyDo") %> <span class="ledger-meta">· <%#: Eval("NguoiTao") %>, <%#: HienThiDonHang.Gio(Eval("NgayTao")) %></span></p>
                                <%# Eval("NgayDuyet") == DBNull.Value ? "" : "<p><strong>" + ((string)Eval("TrangThai") == "tu_choi" ? "Từ chối" : "Duyệt") + ":</strong> " + HttpUtility.HtmlEncode(Convert.ToString(Eval("GhiChuDuyet")) == "" ? "Không có ghi chú" : Eval("GhiChuDuyet")) + " <span class=\"ledger-meta\">· " + HttpUtility.HtmlEncode(Eval("NguoiDuyet")) + ", " + HienThiDonHang.Gio(Eval("NgayDuyet")) + "</span></p>" %>
                                <%# Eval("NgayNhan") == DBNull.Value ? "" : "<p><strong>Nhận hàng:</strong> " + HttpUtility.HtmlEncode(Convert.ToString(Eval("GhiChuKiemTra")) == "" ? "Không có ghi chú" : Eval("GhiChuKiemTra")) + " <span class=\"ledger-meta\">· " + HttpUtility.HtmlEncode(Eval("NguoiNhan")) + ", " + HienThiDonHang.Gio(Eval("NgayNhan")) + "</span></p>" %>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ul></FooterTemplate>
                    </asp:Repeater>

                    <asp:PlaceHolder ID="ph_yeucauhoan" runat="server">
                        <div class="subform">
                            <h3 class="subform-title">Ghi nhận khách yêu cầu hoàn hàng</h3>
                            <p class="form-text">Hoàn toàn bộ đơn. Tồn kho chỉ được cộng lại khi cửa hàng nhận hàng và kiểm tra đạt.</p>
                            <div class="form-group">
                                <label for="<%= txt_lydohoan.ClientID %>">Lý do khách đưa ra</label>
                                <asp:TextBox ID="txt_lydohoan" runat="server" CssClass="form-control" MaxLength="300" placeholder="vd. Nhẫn không vừa cỡ, khách muốn trả lại" />
                            </div>
                            <asp:Label ID="lbl_yeucauhoan" runat="server" CssClass="field-error" Visible="false" />
                            <div class="subform-actions"><asp:Button ID="btn_yeucauhoan" runat="server" Text="Ghi nhận yêu cầu" CssClass="btn btn-outline" OnClick="btn_yeucauhoan_Click" /></div>
                        </div>
                    </asp:PlaceHolder>

                    <asp:PlaceHolder ID="ph_duyethoan" runat="server">
                        <div class="subform">
                            <h3 class="subform-title">Duyệt yêu cầu hoàn hàng</h3>
                            <div class="form-group">
                                <label for="<%= txt_ghichuduyet.ClientID %>">Ghi chú (bắt buộc khi từ chối)</label>
                                <asp:TextBox ID="txt_ghichuduyet" runat="server" CssClass="form-control" MaxLength="300" />
                            </div>
                            <asp:Label ID="lbl_duyethoan" runat="server" CssClass="field-error" Visible="false" />
                            <div class="subform-actions">
                                <asp:Button ID="btn_tuchoihoan" runat="server" Text="Từ chối" CssClass="btn btn-light" OnClick="btn_tuchoihoan_Click" />
                                <asp:Button ID="btn_duyethoan" runat="server" Text="Đồng ý cho hoàn" CssClass="btn btn-outline" OnClick="btn_duyethoan_Click" />
                            </div>
                        </div>
                    </asp:PlaceHolder>

                    <asp:PlaceHolder ID="ph_nhanhoan" runat="server">
                        <div class="subform">
                            <h3 class="subform-title">Nhận lại hàng hoàn</h3>
                            <div class="form-group">
                                <span class="label-like">Kết quả kiểm tra</span>
                                <asp:RadioButtonList ID="rbl_ketqua" runat="server" RepeatLayout="Flow" CssClass="radio-stack">
                                    <asp:ListItem Value="ban_lai" Text="Hàng đạt, đưa lại vào tồn bán" Selected="True" />
                                    <asp:ListItem Value="khong_ban_lai" Text="Hàng không đạt, không bán lại" />
                                </asp:RadioButtonList>
                            </div>
                            <div class="form-group">
                                <label for="<%= txt_ghichunhan.ClientID %>">Ghi chú kiểm tra (bắt buộc khi không bán lại)</label>
                                <asp:TextBox ID="txt_ghichunhan" runat="server" CssClass="form-control" MaxLength="300" />
                            </div>
                            <asp:Label ID="lbl_nhanhoan" runat="server" CssClass="field-error" Visible="false" />
                            <div class="subform-actions"><asp:Button ID="btn_nhanhoan" runat="server" Text="Ghi nhận đã nhận hàng" CssClass="btn btn-outline" OnClick="btn_nhanhoan_Click" /></div>
                        </div>
                    </asp:PlaceHolder>
                    <%= GhiChuHoan %>
                </div>
            </section>
            </asp:PlaceHolder>

            <section class="main-card" aria-labelledby="the-lichsu">
                <h2 id="the-lichsu" class="card-header">Lịch sử</h2>
                <div class="card-body">
                    <asp:Repeater ID="rpt_lichsu" runat="server" EnableViewState="false">
                        <HeaderTemplate><ol class="timeline"></HeaderTemplate>
                        <ItemTemplate>
                            <li>
                                <strong><%#: MoTaLichSu(Eval("TrangThaiCu"), Eval("TrangThaiMoi")) %></strong>
                                <%# Convert.ToString(Eval("LyDo")) == "" ? "" : "<span class=\"timeline-note\">" + HttpUtility.HtmlEncode(Eval("LyDo")) + "</span>" %>
                                <span class="timeline-meta"><%#: Eval("NguoiThucHien") == DBNull.Value ? "Hệ thống / khách" : Eval("NguoiThucHien") %> · <%#: HienThiDonHang.Gio(Eval("ThoiDiem")) %></span>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ol></FooterTemplate>
                    </asp:Repeater>
                </div>
            </section>
        </div>

        <div>
            <section class="main-card" aria-labelledby="the-xuly">
                <h2 id="the-xuly" class="card-header"><span>Xử lý đơn</span><%= HienThiDonHang.NhanQuanTri(TrangThai) %></h2>
                <div class="card-body">
                    <% if (DaLuuTru) { %><p class="alert alert-warning inline-alert"><%= BieuTuong.Svg("archive") %><span>Đơn đã lưu trữ: không nhận thêm thao tác và khách không tra cứu được.</span></p><% } %>
                    <dl class="info-list info-list-compact info-list-tight">
                        <div><dt>Ngày tạo</dt><dd><%: HienThiDonHang.Gio(Gia("NgayTao")) %></dd></div>
                        <% if (Gia("NgayGuiXuLy") != DBNull.Value) { %><div><dt>Gửi xử lý</dt><dd><%: HienThiDonHang.Gio(Gia("NgayGuiXuLy")) %></dd></div><% } %>
                        <% if (TrangThai == "cho_xac_nhan") { %><div><dt>Hạn giữ hàng</dt><dd class="<%= HienThiDonHang.SapHetHan(Gia("HetHanGiuLuc")) ? "text-warning" : "" %>"><%: HienThiDonHang.Gio(Gia("HetHanGiuLuc")) %> (<%: HienThiDonHang.ConLai(Gia("HetHanGiuLuc")) %>)</dd></div><% } %>
                        <% if (TrangThai == "da_huy") { %><div><dt>Lý do hủy</dt><dd><%: Convert.ToString(Gia("LyDoHuy")) %></dd></div><% } %>
                    </dl>

                    <asp:PlaceHolder ID="ph_buoc" runat="server">
                        <p class="next-step"><%: GoiYBuoc %></p>
                        <div class="status-actions">
                            <asp:Button ID="btn_guixuly" runat="server" Text="Gửi xử lý (giữ hàng)" CssClass="btn btn-primary" CommandArgument="cho_xac_nhan" OnCommand="btn_chuyen_Command" />
                            <asp:Button ID="btn_xacnhan" runat="server" Text="Xác nhận đơn" CssClass="btn btn-primary" CommandArgument="da_xac_nhan" OnCommand="btn_chuyen_Command" />
                            <asp:Button ID="btn_giao" runat="server" Text="Xuất kho, giao hàng" CssClass="btn btn-primary" CommandArgument="dang_giao" OnCommand="btn_chuyen_Command"
                                OnClientClick="return confirm('Xuất kho và chuyển đơn sang Đang giao? Tồn kho sẽ bị trừ.');" />
                            <asp:Button ID="btn_hoanthanh" runat="server" Text="Khách đã nhận hàng" CssClass="btn btn-primary" CommandArgument="hoan_thanh" OnCommand="btn_chuyen_Command" />
                        </div>
                    </asp:PlaceHolder>

                    <asp:PlaceHolder ID="ph_huy" runat="server">
                        <details class="danger-zone"<%= lbl_huy.Visible ? " open" : "" %>>
                            <summary><%= BieuTuong.Svg("ban") %>Hủy đơn</summary>
                            <p class="form-text"><%: TrangThai == "nhap" ? "Đơn nháp chưa giữ hàng." : "Hàng đang giữ cho đơn sẽ được trả lại tồn bán." %> Đơn đã hủy không mở lại được.</p>
                            <div class="form-group">
                                <label for="<%= txt_lydohuy.ClientID %>">Lý do hủy</label>
                                <asp:TextBox ID="txt_lydohuy" runat="server" CssClass="form-control" MaxLength="300" placeholder="vd. Khách gọi điện đổi ý, không nhận hàng" />
                            </div>
                            <asp:Label ID="lbl_huy" runat="server" CssClass="field-error" Visible="false" />
                            <asp:Button ID="btn_huy" runat="server" Text="Hủy đơn" CssClass="btn btn-danger" OnClick="btn_huy_Click"
                                OnClientClick="return confirm('Hủy đơn này? Thao tác không hoàn tác được.');" />
                        </details>
                    </asp:PlaceHolder>
                    <% if (HuyCanDuyet) { %><p class="form-text">Khách muốn hủy? Báo quản trị viên duyệt hủy đơn.</p><% } %>

                    <asp:PlaceHolder ID="ph_xoa" runat="server">
                        <div class="side-action">
                            <asp:Button ID="btn_xoa" runat="server" Text="Xóa đơn nháp" CssClass="btn btn-light link-danger" OnClick="btn_xoa_Click"
                                OnClientClick="return confirm('Xóa hẳn đơn nháp này? Chỉ dùng cho đơn tạo thử hoặc tạo nhầm.');" />
                            <span class="form-text">Chỉ xóa được đơn nháp chưa gửi xử lý, chưa có giao dịch.</span>
                        </div>
                    </asp:PlaceHolder>

                    <asp:PlaceHolder ID="ph_luutru" runat="server">
                        <div class="side-action">
                            <asp:Button ID="btn_luutru" runat="server" Text="Lưu trữ đơn" CssClass="btn btn-light" OnClick="btn_luutru_Click" />
                            <asp:Button ID="btn_boluutru" runat="server" Text="Bỏ lưu trữ" CssClass="btn btn-light" OnClick="btn_boluutru_Click" />
                            <span class="form-text"><%: DaLuuTru ? "Đưa đơn trở lại danh sách thường." : "Ẩn đơn đã kết thúc khỏi danh sách thường; lịch sử và giao dịch giữ nguyên." %></span>
                        </div>
                    </asp:PlaceHolder>
                </div>
            </section>

            <section class="main-card" aria-labelledby="the-nguoinhan">
                <h2 id="the-nguoinhan" class="card-header">Người nhận</h2>
                <div class="card-body">
                    <dl class="info-list info-list-compact info-list-tight">
                        <div><dt>Họ tên</dt><dd><%: Convert.ToString(Gia("TenNguoiNhan")) %></dd></div>
                        <div><dt>Điện thoại</dt><dd><a href="tel:<%: Convert.ToString(Gia("DienThoai")) %>"><%: Convert.ToString(Gia("DienThoai")) %></a></dd></div>
                        <div><dt>Địa chỉ</dt><dd><%: Convert.ToString(Gia("DiaChi")) %></dd></div>
                        <div><dt>Ghi chú</dt><dd><%: Convert.ToString(Gia("GhiChu")) == "" ? "Không có" : Convert.ToString(Gia("GhiChu")) %></dd></div>
                    </dl>
                </div>
            </section>

            <% if (TrangThai != "nhap") { %>
            <section class="main-card" aria-labelledby="the-tracuu">
                <h2 id="the-tracuu" class="card-header">Tra cứu của khách</h2>
                <div class="card-body">
                    <p class="form-text"><%: CoKhoaTraCuu ? "Khách đã có liên kết tra cứu đơn. Cửa hàng không xem lại được liên kết cũ." : "Đơn chưa có liên kết tra cứu (đơn tạo tại cửa hàng)." %></p>
                    <asp:PlaceHolder ID="ph_capkhoa" runat="server">
                        <asp:Button ID="btn_capkhoa" runat="server" CssClass="btn btn-light" OnClick="btn_capkhoa_Click" />
                        <p class="form-text">Chỉ cấp lại khi đã xác minh đúng khách (gọi lại số điện thoại của đơn). Liên kết cũ sẽ hết hiệu lực.</p>
                    </asp:PlaceHolder>
                </div>
            </section>
            <% } %>
        </div>
    </div>
    </asp:PlaceHolder>
    <script src="<%= TaiNguyenTinh.Url("~/Scripts/sao-chep.js") %>" defer></script>
</asp:Content>
