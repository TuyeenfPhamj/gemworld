<%@ Control Language="C#" AutoEventWireup="true" CodeFile="TheSanPham.ascx.cs" Inherits="Controls_TheSanPham" %>
<asp:Repeater ID="rpt_sanpham" runat="server">
    <HeaderTemplate><ul class="product-grid"></HeaderTemplate>
    <ItemTemplate>
        <li class="product-card">
            <a class="product-link" href="<%# HienThiSanPham.UrlChiTiet(Eval("Ma")) %>">
                <span class="product-media">
                    <img src="<%# HienThiSanPham.UrlAnh(Eval("AnhId"), Eval("AnhMaBam")) %>" alt="<%#: Eval("MoTaAnh") %>"
                         width="1200" height="1200" loading="lazy" decoding="async" />
                    <span class="<%# HienThiSanPham.LopTinhTrang((System.Data.DataRowView)Container.DataItem) %>"><%# HienThiSanPham.TinhTrang((System.Data.DataRowView)Container.DataItem) %></span>
                </span>
                <span class="product-body">
                    <span class="product-category"><%#: Eval("TenDanhMuc") %></span>
                    <span class="product-name"><%#: Eval("Ten") %></span>
                    <span class="product-spec"><%#: HienThiSanPham.ThongSoNgan((System.Data.DataRowView)Container.DataItem) %></span>
                    <span class="product-price"><%# HienThiSanPham.Gia(Eval("Gia")) %></span>
                </span>
            </a>
        </li>
    </ItemTemplate>
    <FooterTemplate></ul></FooterTemplate>
</asp:Repeater>
