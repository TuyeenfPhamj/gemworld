<%@ Control Language="C#" AutoEventWireup="true" CodeFile="DanhGiaSanPham.ascx.cs" Inherits="Controls_DanhGiaSanPham" %>
<section class="reviews" id="danh-gia" aria-labelledby="tieu-de-danh-gia">
    <div class="section-row">
        <h2 id="tieu-de-danh-gia">Đánh giá của khách</h2>
    </div>
    <% if (SoDanhGia == 0) { %>
    <div class="reviews-empty">
        <p>Sản phẩm này chưa có đánh giá.</p>
        <p class="reviews-note">Đã mua tại GemWorld? Gọi <a href="tel:<%: ThongTinCuaHang.DienThoaiLienKet %>"><%: ThongTinCuaHang.DienThoai %></a> hoặc ghé cửa hàng để gửi nhận xét, cửa hàng sẽ đăng sau khi xác nhận.</p>
    </div>
    <% } else { %>
    <div class="reviews-layout">
        <div class="reviews-summary">
            <p class="reviews-score"><strong><%: HienThiDanhGia.DiemTrungBinh(DiemTrungBinh) %></strong><span>/5</span></p>
            <%= HienThiDanhGia.Sao(DiemTrungBinh) %>
            <p class="reviews-count">Dựa trên <%= SoDanhGia %> đánh giá</p>
            <ul class="reviews-bars" aria-label="Phân bố số sao">
                <% for (int s = 5; s >= 1; s--) { %>
                <li>
                    <span class="bar-label"><%= s %> sao</span>
                    <span class="bar-track" aria-hidden="true"><span class="bar-fill" style="width:<%= PhanTram(s) %>%"></span></span>
                    <span class="bar-count"><%= SoBai(s) %></span>
                </li>
                <% } %>
            </ul>
            <p class="reviews-note">Cửa hàng đăng đánh giá khách gửi qua điện thoại, Zalo hoặc tại cửa hàng sau khi xác nhận.</p>
        </div>
        <div>
            <asp:Repeater ID="rpt_danhgia" runat="server" EnableViewState="false">
                <HeaderTemplate><ol class="review-list"></HeaderTemplate>
                <ItemTemplate>
                    <li class="review">
                        <div class="review-head">
                            <%# HienThiDanhGia.Sao(Eval("SoSao")) %>
                            <strong class="review-name"><%#: Eval("TenNguoiGui") %></strong>
                            <%# (bool)Eval("DaMuaHang") ? "<span class=\"review-badge\">Đã mua hàng</span>" : "" %>
                            <time class="review-date"><%#: HienThiDanhGia.Ngay(Eval("NgayDanhGia")) %></time>
                        </div>
                        <p class="review-text"><%# HienThiDanhGia.VanBan(Eval("NoiDung")) %></p>
                        <%# Eval("PhanHoiCuaHang") == DBNull.Value ? "" : "<div class=\"review-reply\"><strong>Phản hồi từ GemWorld</strong><p>" + HienThiDanhGia.VanBan(Eval("PhanHoiCuaHang")) + "</p></div>" %>
                    </li>
                </ItemTemplate>
                <FooterTemplate></ol></FooterTemplate>
            </asp:Repeater>
            <% if (SoTrang > 1) { %>
            <nav class="pager" aria-label="Trang đánh giá">
                <% for (int i = 1; i <= SoTrang; i++) { %>
                <a href="<%: UrlTrang(i) %>"<%= i == Trang ? " aria-current=\"page\"" : "" %>><%= i %></a>
                <% } %>
            </nav>
            <% } %>
        </div>
    </div>
    <% } %>
</section>
