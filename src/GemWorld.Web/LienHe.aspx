<%@ Page Title="Liên hệ | GemWorld" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" CodeFile="LienHe.aspx.cs" Inherits="TrangLienHe" %>

<asp:Content ID="MainBody" ContentPlaceHolderID="MainContent" runat="server">
    <div class="container page-contact">
        <nav class="breadcrumb" aria-label="Vị trí trang">
            <ol>
                <li><a href="<%= ResolveUrl("~/Default.aspx") %>">Trang chủ</a></li>
                <li aria-current="page">Liên hệ</li>
            </ol>
        </nav>

        <header class="catalog-head">
            <h1>Liên hệ GemWorld</h1>
            <p class="catalog-intro">Cần tư vấn chọn size, chọn đá hay hỏi về một món cụ thể? Gọi cho cửa hàng hoặc ghé xem trực tiếp, nhân viên GemWorld hỗ trợ bạn trong giờ mở cửa.</p>
        </header>

        <% if (!CoThongTin) { %>
        <section class="empty-state" aria-labelledby="loi-lienhe">
            <h2 id="loi-lienhe">Thông tin liên hệ tạm thời chưa tải được</h2>
            <p>Hệ thống đang bận. Bạn vui lòng tải lại trang sau ít phút.</p>
            <a class="btn btn-primary" href="<%= ResolveUrl("~/SanPham.aspx") %>">Xem bảng giá</a>
        </section>
        <% } else { %>
        <div class="contact-grid">
            <% if (ThongTinCuaHang.DienThoai.Length > 0) { %>
            <section class="contact-card contact-card-main" aria-labelledby="lh-goi">
                <span class="contact-icon"><%= BieuTuong.Svg("phone") %></span>
                <h2 id="lh-goi">Gọi cửa hàng</h2>
                <p class="contact-phone"><a href="tel:<%: ThongTinCuaHang.DienThoaiLienKet %>"><%: ThongTinCuaHang.DienThoai %></a></p>
                <% if (ThongTinCuaHang.GioMoCua.Length > 0) { %><p class="contact-meta"><%= BieuTuong.Svg("clock") %>Nghe máy <%: ThongTinCuaHang.GioMoCua %></p><% } %>
                <a class="btn btn-primary" href="tel:<%: ThongTinCuaHang.DienThoaiLienKet %>"><%= BieuTuong.Svg("phone") %>Gọi ngay</a>
            </section>
            <% } %>

            <% if (ThongTinCuaHang.DiaChi.Length > 0) { %>
            <section class="contact-card" aria-labelledby="lh-cuahang">
                <span class="contact-icon"><%= BieuTuong.Svg("store") %></span>
                <h2 id="lh-cuahang">Ghé cửa hàng</h2>
                <p class="contact-value"><%: ThongTinCuaHang.DiaChi %></p>
                <% if (ThongTinCuaHang.GioMoCua.Length > 0) { %><p class="contact-meta"><%= BieuTuong.Svg("clock") %>Mở cửa <%: ThongTinCuaHang.GioMoCua %></p><% } %>
                <p class="contact-meta">Xem tận tay trước khi mua, thử size nhẫn và so màu đá dưới ánh sáng thật.</p>
                <% if (ThongTinCuaHang.BanDoUrl.Length > 0) { %>
                <a class="btn btn-outline" href="<%: ThongTinCuaHang.BanDoUrl %>" target="_blank" rel="noopener"><%= BieuTuong.Svg("map-pin") %>Xem bản đồ</a>
                <% } %>
            </section>
            <% } %>

            <% if (ThongTinCuaHang.Zalo.Length > 0) { %>
            <section class="contact-card" aria-labelledby="lh-zalo">
                <span class="contact-icon"><%= BieuTuong.Svg("message-circle") %></span>
                <h2 id="lh-zalo">Nhắn Zalo</h2>
                <p class="contact-meta">Gửi ảnh mẫu bạn thích hoặc mã sản phẩm, cửa hàng trả lời trong giờ mở cửa.</p>
                <a class="btn btn-outline" href="<%: ThongTinCuaHang.ZaloUrl %>" target="_blank" rel="noopener">Mở Zalo</a>
            </section>
            <% } %>

            <% if (ThongTinCuaHang.Email.Length > 0) { %>
            <section class="contact-card" aria-labelledby="lh-email">
                <span class="contact-icon"><%= BieuTuong.Svg("mail") %></span>
                <h2 id="lh-email">Email</h2>
                <p class="contact-value"><a href="mailto:<%: ThongTinCuaHang.Email %>"><%: ThongTinCuaHang.Email %></a></p>
                <p class="contact-meta">Phù hợp cho câu hỏi cần gửi kèm ảnh hoặc giấy tờ.</p>
            </section>
            <% } %>

            <% if (ThongTinCuaHang.FacebookUrl.Length > 0) { %>
            <section class="contact-card" aria-labelledby="lh-facebook">
                <span class="contact-icon"><%= BieuTuong.Svg("users") %></span>
                <h2 id="lh-facebook">Facebook</h2>
                <p class="contact-meta">Xem mẫu mới và nhắn tin cho cửa hàng qua trang Facebook.</p>
                <a class="btn btn-outline" href="<%: ThongTinCuaHang.FacebookUrl %>" target="_blank" rel="noopener">Mở trang Facebook</a>
            </section>
            <% } %>
        </div>

        <p class="contact-status"><%= BieuTuong.Svg("info") %><span><%: TinhTrangKenh %></span></p>

        <section class="contact-help" aria-labelledby="lh-hotro">
            <h2 id="lh-hotro">Cửa hàng hỗ trợ bạn</h2>
            <ul class="story-points">
                <li><strong>Tư vấn trước khi mua</strong><span>Chọn size nhẫn, so sánh các loại đá, chất liệu và hàm lượng vàng phù hợp với ngân sách.</span></li>
                <li><strong>Hỏi về một sản phẩm</strong><span>Đọc mã sản phẩm ghi trên trang chi tiết, ví dụ GW-N001, để nhân viên tra đúng món và số lượng còn lại.</span></li>
                <% if (DieuHuong.CoTraCuuDon) { %>
                <li><strong>Đơn đã đặt</strong><span>Đọc mã đơn trong liên kết tra cứu. Muốn hủy đơn chưa giao, gọi cửa hàng để được xử lý.</span></li>
                <% } else { %>
                <li><strong>Đặt hàng qua điện thoại</strong><span>Đọc mã các sản phẩm trong giỏ, cửa hàng lên đơn và xác nhận lại tổng tiền với bạn.</span></li>
                <% } %>
                <li><strong>Thanh toán và giao hàng</strong><span>Thanh toán khi nhận hàng, phí giao <%: HienThiSanPham.Gia(ThongTinCuaHang.PhiGiaoHang) %> cho mỗi đơn.</span></li>
            </ul>
        </section>
        <% } %>
    </div>
</asp:Content>
