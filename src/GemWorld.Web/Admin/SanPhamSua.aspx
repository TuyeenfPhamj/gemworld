<%@ Page Title="Sản phẩm | Quản trị GemWorld" Language="C#" MasterPageFile="~/Admin/Admin.master" AutoEventWireup="true" CodeFile="SanPhamSua.aspx.cs" Inherits="QuanTri_SanPhamSua" %>

<asp:Content ID="AdminBody" ContentPlaceHolderID="AdminContent" runat="server">
    <div class="app-page-title">
        <div class="page-title-heading">
            <div class="page-title-icon"><%= BieuTuong.Svg("gem") %></div>
            <div>
                <h1><%: LaTaoMoi ? "Thêm sản phẩm" : TenHienThi %></h1>
                <p class="page-title-subheading"><%: LaTaoMoi ? "Tạo sản phẩm ở trạng thái nháp, thêm đủ 3 ảnh rồi chuyển sang Đang bán." : "Mã " + MaHienThi %></p>
            </div>
        </div>
        <div class="page-title-actions">
            <% if (!LaTaoMoi && DangBan) { %><a class="btn btn-light" href="<%: UrlCuaHang %>" target="_blank" rel="noopener"><%= BieuTuong.Svg("store") %>Xem trên cửa hàng</a><% } %>
            <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/SanPham.aspx") %>"><%= BieuTuong.Svg("arrow-left") %>Danh sách</a>
        </div>
    </div>

    <asp:Panel ID="pnl_thanhcong" runat="server" Visible="false" CssClass="alert alert-success" role="status">
        <%= BieuTuong.Svg("circle-check") %><span><asp:Literal ID="lit_thanhcong" runat="server" Mode="Encode" /></span>
    </asp:Panel>
    <asp:Panel ID="pnl_loi" runat="server" Visible="false" CssClass="alert alert-danger" role="alert">
        <%= BieuTuong.Svg("circle-alert") %><div><asp:Literal ID="lit_loi" runat="server" Mode="Encode" />
            <asp:Repeater ID="rpt_loianh" runat="server" EnableViewState="false"><HeaderTemplate><ul class="error-list"></HeaderTemplate><ItemTemplate><li><%#: Container.DataItem %></li></ItemTemplate><FooterTemplate></ul></FooterTemplate></asp:Repeater></div>
    </asp:Panel>

    <asp:PlaceHolder ID="ph_form" runat="server">
    <div class="grid grid-editor">
        <div>
            <section class="main-card" aria-labelledby="the-ban">
                <h2 id="the-ban" class="card-header">Thông tin bán hàng</h2>
                <div class="card-body">
                    <div class="form-row">
                        <div class="form-group">
                            <label for="txt_ten">Tên sản phẩm <span class="required" aria-hidden="true">*</span></label>
                            <asp:TextBox ID="txt_ten" runat="server" CssClass="form-control" MaxLength="120" />
                            <asp:RequiredFieldValidator ID="rfv_ten" runat="server" ControlToValidate="txt_ten" Display="Dynamic" CssClass="field-error"
                                ErrorMessage="Nhập tên sản phẩm." ValidationGroup="sanpham" />
                        </div>
                        <div class="form-group">
                            <label for="txt_ma">Mã sản phẩm <span class="required" aria-hidden="true">*</span></label>
                            <asp:TextBox ID="txt_ma" runat="server" CssClass="form-control" MaxLength="30" placeholder="vd. GW-N011" />
                            <asp:RequiredFieldValidator ID="rfv_ma" runat="server" ControlToValidate="txt_ma" Display="Dynamic" CssClass="field-error"
                                ErrorMessage="Nhập mã sản phẩm." ValidationGroup="sanpham" />
                            <asp:RegularExpressionValidator ID="rev_ma" runat="server" ControlToValidate="txt_ma" Display="Dynamic" CssClass="field-error"
                                ValidationExpression="^\s*[A-Za-z0-9-]{3,30}\s*$" ErrorMessage="3–30 ký tự: chữ không dấu, số, gạch ngang." ValidationGroup="sanpham" />
                        </div>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label for="ddl_danhmuc">Danh mục</label>
                            <asp:DropDownList ID="ddl_danhmuc" runat="server" CssClass="form-control" />
                            <asp:RequiredFieldValidator ID="rfv_danhmuc" runat="server" ControlToValidate="ddl_danhmuc" InitialValue="" Display="Dynamic"
                                CssClass="field-error" ErrorMessage="Chọn danh mục." ValidationGroup="sanpham" />
                        </div>
                        <div class="form-group">
                            <label for="ddl_loaihang">Loại hàng</label>
                            <asp:DropDownList ID="ddl_loaihang" runat="server" CssClass="form-control">
                                <asp:ListItem Value="trang_suc" Text="Trang sức hoàn chỉnh" />
                                <asp:ListItem Value="da_roi" Text="Đá rời (bắt buộc loại đá và carat)" />
                            </asp:DropDownList>
                        </div>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label for="txt_gia">Giá bán (đồng) <span class="required" aria-hidden="true">*</span></label>
                            <asp:TextBox ID="txt_gia" runat="server" CssClass="form-control" MaxLength="15" inputmode="numeric" placeholder="vd. 28900000" />
                            <asp:RequiredFieldValidator ID="rfv_gia" runat="server" ControlToValidate="txt_gia" Display="Dynamic" CssClass="field-error"
                                ErrorMessage="Nhập giá bán." ValidationGroup="sanpham" />
                            <asp:Label ID="lbl_gia" runat="server" CssClass="field-error" Visible="false" />
                            <span class="form-text">Đổi giá không ảnh hưởng đơn đã đặt (đơn giữ giá đã chốt).</span>
                        </div>
                        <div class="form-group">
                            <label for="ddl_trangthai">Trạng thái</label>
                            <asp:DropDownList ID="ddl_trangthai" runat="server" CssClass="form-control">
                                <asp:ListItem Value="nhap" Text="Nháp — chưa hiện trên cửa hàng" />
                                <asp:ListItem Value="hien_thi" Text="Đang bán — cần ít nhất 3 ảnh" />
                                <asp:ListItem Value="an" Text="Ẩn tạm thời" />
                                <asp:ListItem Value="luu_tru" Text="Lưu trữ (ngừng kinh doanh)" />
                            </asp:DropDownList>
                        </div>
                    </div>
                    <div class="form-row">
                        <asp:PlaceHolder ID="ph_tonbandau" runat="server">
                            <div class="form-group">
                                <label for="txt_tonbandau">Tồn kho ban đầu</label>
                                <asp:TextBox ID="txt_tonbandau" runat="server" CssClass="form-control" MaxLength="6" TextMode="Number" Text="0" />
                                <asp:RangeValidator ID="rv_tonbandau" runat="server" ControlToValidate="txt_tonbandau" Type="Integer" MinimumValue="0" MaximumValue="100000"
                                    Display="Dynamic" CssClass="field-error" ErrorMessage="Tồn từ 0 đến 100.000." ValidationGroup="sanpham" />
                                <span class="form-text">Sau khi tạo, tồn chỉ đổi qua mục Tồn kho (có ghi sổ và lý do).</span>
                            </div>
                        </asp:PlaceHolder>
                        <div class="form-group">
                            <span class="label-like">Tùy chọn</span>
                            <label class="check-line"><asp:CheckBox ID="chk_noibat" runat="server" /> Nổi bật trên trang chủ</label>
                            <label class="check-line"><asp:CheckBox ID="chk_riengle" runat="server" /> Món độc bản (tồn tối đa 1, mỗi đơn 1 chiếc)</label>
                        </div>
                    </div>
                </div>
            </section>

            <section class="main-card" aria-labelledby="the-thongso">
                <h2 id="the-thongso" class="card-header">Thông số</h2>
                <div class="card-body">
                    <div class="form-row">
                        <div class="form-group"><label for="txt_kieudang">Kiểu dáng</label><asp:TextBox ID="txt_kieudang" runat="server" CssClass="form-control" MaxLength="60" placeholder="vd. Nhẫn halo" /></div>
                        <div class="form-group"><label for="txt_chatlieu">Chất liệu</label><asp:TextBox ID="txt_chatlieu" runat="server" CssClass="form-control" MaxLength="60" placeholder="vd. Vàng trắng 14K" /></div>
                    </div>
                    <div class="form-row">
                        <div class="form-group"><label for="txt_hamluong">Hàm lượng kim loại</label><asp:TextBox ID="txt_hamluong" runat="server" CssClass="form-control" MaxLength="30" placeholder="vd. 58,5%" /></div>
                        <div class="form-group"><label for="txt_kichco">Kích cỡ</label><asp:TextBox ID="txt_kichco" runat="server" CssClass="form-control" MaxLength="60" placeholder="vd. Ni 12" /></div>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label for="ddl_loaida">Loại đá chính</label>
                            <asp:DropDownList ID="ddl_loaida" runat="server" CssClass="form-control" />
                        </div>
                        <div class="form-group">
                            <label for="txt_carat">Trọng lượng đá (ct)</label>
                            <asp:TextBox ID="txt_carat" runat="server" CssClass="form-control" MaxLength="7" inputmode="decimal" placeholder="vd. 1.02" />
                            <asp:Label ID="lbl_carat" runat="server" CssClass="field-error" Visible="false" />
                        </div>
                    </div>
                    <div class="form-row">
                        <div class="form-group"><label for="txt_kichthuoc">Kích thước đá</label><asp:TextBox ID="txt_kichthuoc" runat="server" CssClass="form-control" MaxLength="60" placeholder="vd. 7,0 × 5,0 mm" /></div>
                        <div class="form-group"><label for="txt_hinhdang">Hình dạng, giác cắt</label><asp:TextBox ID="txt_hinhdang" runat="server" CssClass="form-control" MaxLength="40" placeholder="vd. Oval" /></div>
                    </div>
                    <div class="form-row">
                        <div class="form-group"><label for="txt_nguongoc">Nguồn gốc</label><asp:TextBox ID="txt_nguongoc" runat="server" CssClass="form-control" MaxLength="60" /></div>
                        <div class="form-group"><label for="txt_xuly">Xử lý</label><asp:TextBox ID="txt_xuly" runat="server" CssClass="form-control" MaxLength="60" /></div>
                    </div>
                    <div class="form-group"><label for="txt_chungthu">Chứng thư</label><asp:TextBox ID="txt_chungthu" runat="server" CssClass="form-control" MaxLength="120" />
                        <span class="form-text">Để trống nguồn gốc, xử lý, chứng thư nếu chưa có: cửa hàng hiển thị “Chưa xác định”, không tự khẳng định.</span></div>
                </div>
                <div class="card-footer">
                    <a class="btn btn-light" href="<%= ResolveUrl("~/Admin/SanPham.aspx") %>">Hủy</a>
                    <asp:Button ID="btn_luu" runat="server" CssClass="btn btn-primary" ValidationGroup="sanpham" OnClick="btn_luu_Click" />
                </div>
            </section>

            <asp:PlaceHolder ID="ph_mota" runat="server">
                <section class="main-card" aria-labelledby="the-mota">
                    <h2 id="the-mota" class="card-header"><span>Mô tả</span><a class="btn btn-light btn-sm" href="<%: UrlMoTa %>"><%= BieuTuong.Svg("file-text") %>Soạn mô tả</a></h2>
                    <div class="card-body">
                        <% if (string.IsNullOrEmpty(MoTaHtml)) { %><p class="form-text">Chưa có mô tả.</p><% } else { %><div class="prose"><%= MoTaHtml %></div><% } %>
                    </div>
                </section>
            </asp:PlaceHolder>
        </div>

        <asp:PlaceHolder ID="ph_ben" runat="server">
        <div>
            <section class="main-card" aria-labelledby="the-ton">
                <h2 id="the-ton" class="card-header">Tồn kho</h2>
                <div class="card-body">
                    <div class="stock-figures">
                        <div><strong><asp:Literal ID="lit_conban" runat="server" /></strong><span>Còn bán</span></div>
                        <div><strong><asp:Literal ID="lit_ton" runat="server" /></strong><span>Tồn vật lý</span></div>
                        <div><strong><asp:Literal ID="lit_giu" runat="server" /></strong><span>Đang giữ cho đơn</span></div>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label for="ddl_huongton">Điều chỉnh</label>
                            <asp:DropDownList ID="ddl_huongton" runat="server" CssClass="form-control">
                                <asp:ListItem Value="1" Text="Nhập thêm" />
                                <asp:ListItem Value="-1" Text="Giảm (kiểm kê, hỏng)" />
                            </asp:DropDownList>
                        </div>
                        <div class="form-group">
                            <label for="txt_soluongton">Số lượng</label>
                            <asp:TextBox ID="txt_soluongton" runat="server" CssClass="form-control" MaxLength="6" TextMode="Number" />
                        </div>
                    </div>
                    <div class="form-group">
                        <label for="txt_lydoton">Lý do</label>
                        <asp:TextBox ID="txt_lydoton" runat="server" CssClass="form-control" MaxLength="300" placeholder="vd. Nhập lô tháng 12, kiểm kê cuối tháng" />
                    </div>
                    <asp:Label ID="lbl_ton" runat="server" CssClass="field-error" Visible="false" />
                    <p class="form-text">Không giảm được thấp hơn số đang giữ cho đơn. Mỗi lần điều chỉnh được ghi vào sổ kho.</p>
                </div>
                <div class="card-footer">
                    <asp:Button ID="btn_dieuchinhton" runat="server" Text="Ghi điều chỉnh" CssClass="btn btn-outline" OnClick="btn_dieuchinhton_Click" />
                </div>
            </section>

            <section class="main-card" aria-labelledby="the-anh">
                <h2 id="the-anh" class="card-header"><span>Ảnh</span><span class="card-header-meta"><asp:Literal ID="lit_soanh" runat="server" Mode="Encode" /></span></h2>
                <div class="card-body">
                    <asp:Repeater ID="rpt_anh" runat="server" OnItemCommand="rpt_anh_ItemCommand">
                        <HeaderTemplate><ul class="image-grid"></HeaderTemplate>
                        <ItemTemplate>
                            <li<%# (bool)Eval("LaAnhChinh") ? " class=\"is-main\"" : "" %>>
                                <img src="<%#: HienThiSanPham.UrlAnhQuanTri(Eval("Id"), Eval("MaBam")) %>" alt="<%#: Eval("MoTaAnh") %>" width="160" height="160" loading="lazy" />
                                <span class="image-order"><%# Eval("ThuTu") %><%# (bool)Eval("LaAnhChinh") ? " · Ảnh chính" : "" %></span>
                                <div class="image-actions">
                                    <asp:LinkButton runat="server" CommandName="len" CommandArgument='<%# Eval("Id") %>' ToolTip="Đưa lên trước" Visible='<%# (int)Eval("ThuTu") > 1 %>'><%# BieuTuong.Svg("chevron-left") %><span class="visually-hidden">Đưa lên trước</span></asp:LinkButton>
                                    <asp:LinkButton runat="server" CommandName="xuong" CommandArgument='<%# Eval("Id") %>' ToolTip="Đưa ra sau" Visible='<%# (int)Eval("ThuTu") < SoAnh %>'><%# BieuTuong.Svg("chevron-right") %><span class="visually-hidden">Đưa ra sau</span></asp:LinkButton>
                                    <asp:LinkButton runat="server" CommandName="chinh" CommandArgument='<%# Eval("Id") %>' Visible='<%# !(bool)Eval("LaAnhChinh") %>'>Đặt làm ảnh chính</asp:LinkButton>
                                    <asp:LinkButton runat="server" CommandName="xoa" CommandArgument='<%# Eval("Id") %>' CssClass="link-danger"
                                        OnClientClick="return confirm('Xóa ảnh này?');"><%# BieuTuong.Svg("trash-2") %><span class="visually-hidden">Xóa ảnh</span></asp:LinkButton>
                                </div>
                            </li>
                        </ItemTemplate>
                        <FooterTemplate></ul></FooterTemplate>
                    </asp:Repeater>
                    <% if (SoAnh < 8) { %>
                    <div class="form-group upload-box">
                        <label for="fu_anh">Thêm ảnh (chọn được nhiều tệp)</label>
                        <asp:FileUpload ID="fu_anh" runat="server" AllowMultiple="true" accept=".jpg,.jpeg,.png,image/jpeg,image/png" CssClass="form-control" />
                        <span class="form-text">JPEG hoặc PNG, tối đa 2 MB mỗi ảnh, cạnh ngắn từ 600 px. Ảnh được cắt vuông 1200 px, sản phẩm nằm giữa; nên chụp trên nền trơn. Mỗi sản phẩm 3–8 ảnh.</span>
                    </div>
                    <asp:Button ID="btn_taianh" runat="server" Text="Tải ảnh lên" CssClass="btn btn-outline" OnClick="btn_taianh_Click" />
                    <% } %>
                </div>
            </section>

            <% if (CoQuyen("sanpham.xoa")) { %>
            <section class="main-card" aria-labelledby="the-xoa">
                <h2 id="the-xoa" class="card-header">Xóa sản phẩm</h2>
                <div class="card-body">
                    <p class="form-text"><asp:Literal ID="lit_goiyxoa" runat="server" Mode="Encode" /></p>
                    <asp:Button ID="btn_xoa" runat="server" Text="Xóa sản phẩm thử" CssClass="btn btn-danger" OnClick="btn_xoa_Click"
                        OnClientClick="return confirm('Xóa vĩnh viễn sản phẩm này cùng ảnh? Không hoàn tác được.');" />
                </div>
            </section>
            <% } %>
        </div>
        </asp:PlaceHolder>
    </div>
    </asp:PlaceHolder>
</asp:Content>
