"""Kiểm thử F08: đánh giá sản phẩm (công khai, duyệt/ẩn, thêm/sửa/xóa quản trị, gắn đơn đã mua).

Chạy: python tests/http/kiem-tra-danh-gia.py scripts/tai-khoan-thu.local.json
Tạo sản phẩm thử "KT-DG*", đơn thử và các bài đánh giá thử; cuối bài xóa chúng cùng nhật ký phát sinh.
"""
import html, http.cookiejar, json, os, re, sys, time, urllib.parse, urllib.request

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
GOC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEB = os.path.join(GOC, "src", "GemWorld.Web")
PW = {t["ten_dang_nhap"]: t["mat_khau"] for t in json.load(open(sys.argv[1], encoding="utf-8"))["tai_khoan"]}
results = []


def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + (" — " + str(info) if info not in ("", None) else ""))


def sql_rows(q):
    r = csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-d", "GemWorld", "-b", "-h-1", "-W", "-s", "|",
                   "-Q", "SET NOCOUNT ON;" + q], text=True)
    if r.returncode != 0:
        raise RuntimeError("sqlcmd: " + r.stdout.strip())
    return [l.split("|") for l in r.stdout.splitlines() if l.strip()]


def sql(q):
    rows = sql_rows(q)
    return rows[0][0] if rows else ""


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def session():
    return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()), NoRedirect)


TEN = {}


def gui(op, path, data=None):
    body = urllib.parse.urlencode({TEN.get(k, k): v for k, v in data.items()}).encode() if data is not None else None
    try:
        resp = op.open(urllib.request.Request(BASE + path, body), timeout=120)
        return resp.status, resp.headers, resp.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.headers, e.read().decode("utf-8", "replace")


def hidden(page):
    for m in re.finditer(r'<(?:input|select|textarea)[^>]*>', page):
        i, n = re.search(r'id="([^"]+)"', m.group(0)), re.search(r'name="([^"]+)"', m.group(0))
        if i and n:
            TEN[i.group(1)] = n.group(1)
    out = {}
    for m in re.finditer(r'<input[^>]+type="hidden"[^>]*>', page):
        n, v = re.search(r'name="([^"]+)"', m.group(0)), re.search(r'value="([^"]*)"', m.group(0))
        if n:
            out[n.group(1)] = html.unescape(v.group(1) if v else "")
    return out


def chu(p):
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", p)))


def login(user):
    op = session()
    s, h, p = gui(op, "/Admin/DangNhap.aspx")
    f = hidden(p)
    f.update({"txt_tendangnhap": user, "txt_matkhau": PW[user], "btn_dangnhap": "Đăng nhập"})
    gui(op, "/Admin/DangNhap.aspx", f)
    return op


def khoi_dong_lai():
    os.utime(os.path.join(WEB, "Web.config"))
    time.sleep(2)
    for _ in range(30):
        try:
            urllib.request.urlopen(BASE + "/", timeout=30).read()
            return
        except Exception:
            time.sleep(1)


def bam_dong(op, path, page, khoi_chua, ten_nut):
    """Bấm LinkButton trong dòng bảng có chứa `khoi_chua`."""
    p = html.unescape(page)
    for khoi in re.findall(r"<tr\b.*?</tr>", p, re.S):
        if khoi_chua in khoi:
            t = re.findall(r"__doPostBack\('([^']*" + ten_nut + r")'", khoi)
            if t:
                f = hidden(page)
                f["__EVENTTARGET"], f["__EVENTARGUMENT"] = t[0], ""
                return gui(op, path, f)
    raise AssertionError("Không thấy nút " + ten_nut + " cạnh " + khoi_chua)


def them_sql(sp_id, ten, sao, noi_dung, trang_thai="da_duyet", nguoi=None):
    """Thêm bài qua procedure (nguồn quan_tri); trả Id."""
    r = sql_rows("EXEC dbo.sp_QuanTriDanhGia_Luu @SanPhamId = %d, @TenNguoiGui = N'%s', @SoSao = %d, @NoiDung = N'%s', "
                 "@NgayDanhGia = '2026-11-20', @TrangThai = '%s', @NguoiId = %d" % (sp_id, ten, sao, noi_dung, trang_thai, nguoi or ADMIN))
    return r[0]


def rv(i):
    return sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.DANH_GIA WHERE Id = %d" % i)


def tom_tat_cong_khai(p):
    m = re.search(r'class="reviews-score"><strong>([0-9,]+)</strong>', p)
    n = re.search(r"Dựa trên (\d+) đánh giá", chu(p))
    return (m.group(1) if m else None, int(n.group(1)) if n else 0)


ADMIN = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'quanly'"))
STAFF = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'nhanvien'"))
DM = int(sql("SELECT Id FROM dbo.DANH_MUC WHERE Ma = 'nhan'"))
MOC_DG = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.DANH_GIA"))
MOC_DON = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.DON_HANG"))
MOC_NK = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.NHAT_KY_HE_THONG"))
sql("""INSERT dbo.SAN_PHAM (Ma, DanhMucId, Ten, LoaiHang, ChatLieu, Gia, TonVatLy, TrangThai) VALUES
    ('KT-DG1', %d, N'Nhẫn kiểm thử đánh giá', 'trang_suc', N'Bạc 925', 1500000, 5, 'hien_thi'),
    ('KT-DG2', %d, N'Nhẫn nháp kiểm thử đánh giá', 'trang_suc', N'Bạc 925', 900000, 0, 'nhap');
INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, Loai, ChenhLechTon, ChenhLechGiu, LyDo, MaThamChieu)
SELECT Id, 'dau_ky', TonVatLy, 0, N'Kiểm thử', 'dau_ky' FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DG%%';""" % (DM, DM))
SP1 = int(sql("SELECT Id FROM dbo.SAN_PHAM WHERE Ma = 'KT-DG1'"))
SP2 = int(sql("SELECT Id FROM dbo.SAN_PHAM WHERE Ma = 'KT-DG2'"))
URL1 = "/ChiTietSanPham.aspx?ma=KT-DG1"
khoi_dong_lai()

try:
    op_nv = login("nhanvien")
    op = login("quanly")
    khach = session()

    # ================= Dữ liệu mẫu =================
    check("Every catalog product has at least one approved review",
          sql("SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.Ma LIKE 'GW-%' AND NOT EXISTS "
              "(SELECT 1 FROM dbo.DANH_GIA d WHERE d.SanPhamId = s.Id AND d.TrangThai = 'da_duyet')") == "0")
    check("Sample data includes pending and hidden reviews, source marked as sample",
          sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE MaNhanDien LIKE 'mau-%' AND TrangThai = 'cho_duyet'") != "0"
          and sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE MaNhanDien LIKE 'mau-%' AND TrangThai = 'an'") != "0"
          and sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE MaNhanDien LIKE 'mau-%' AND Nguon <> 'du_lieu_mau'") == "0")
    r = csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-b", "-i", os.path.join(GOC, "database", "021_reviews_seed.sql")], text=True)
    check("Re-running the seed adds nothing", r.returncode == 0 and "mới thêm: 0" in r.stdout, r.stdout.strip()[-60:])

    # ================= Công khai =================
    ma_mau = "GW-N001"
    s, h, p = gui(khach, "/ChiTietSanPham.aspx?ma=" + ma_mau)
    diem_sql = sql("SELECT CAST(ROUND(AVG(CAST(d.SoSao AS decimal(5,2))), 1) AS decimal(3,1)) FROM dbo.DANH_GIA d JOIN dbo.SAN_PHAM s "
                   "ON s.Id = d.SanPhamId WHERE s.Ma = '%s' AND d.TrangThai = 'da_duyet'" % ma_mau).replace(".", ",")
    so_sql = int(sql("SELECT COUNT(*) FROM dbo.DANH_GIA d JOIN dbo.SAN_PHAM s ON s.Id = d.SanPhamId WHERE s.Ma = '%s' AND d.TrangThai = 'da_duyet'" % ma_mau))
    check("Product page shows average and count of approved reviews", s == 200 and tom_tat_cong_khai(p) == (diem_sql, so_sql), (tom_tat_cong_khai(p), diem_sql, so_sql))
    check("Rating line under the title links to the reviews", 'class="rating-line" href="#danh-gia"' in p and "%s/5 · %d đánh giá" % (diem_sql, so_sql) in chu(p))
    s, h, p = gui(khach, "/ChiTietSanPham.aspx?ma=GW-N004")
    check("Hidden sample review (spam) is not public", "Nhận gia công trang sức giá sỉ" not in p)
    s, h, p = gui(khach, "/ChiTietSanPham.aspx?ma=GW-N002")
    check("Pending sample review is not public", "Vừa nhận nhẫn hôm qua" not in p)
    s, h, p = gui(khach, URL1)
    check("Product without reviews shows an empty state, no rating line", s == 200 and "chưa có đánh giá" in chu(p) and "rating-line" not in p, s)

    # ================= Quyền =================
    s, h, p = gui(op_nv, "/Admin/DanhGia.aspx")
    check("Staff opens the review list with approve/hide but no edit/add", s == 200 and "lnk_duyet" in p and "DanhGiaSua.aspx" not in p, s)
    s1, _, _ = gui(op_nv, "/Admin/DanhGiaSua.aspx")
    s2, _, _ = gui(op_nv, "/Admin/DanhGiaSua.aspx?id=1")
    check("Staff gets 403 on the add/edit page", (s1, s2) == (403, 403), (s1, s2))
    check("Staff cannot add, edit or delete via procedures",
          them_sql(SP1, "Thử quyền", 5, "Nhân viên thử thêm đánh giá", nguoi=STAFF)[0] == "khong_co_quyen"
          and sql("EXEC dbo.sp_QuanTriDanhGia_Xoa @Id = 1, @RowVersion = %s, @NguoiId = %d" % (rv(1), STAFF)) == "khong_co_quyen")
    s, h, _ = gui(khach, "/Admin/DanhGia.aspx")
    check("Anonymous visitor is sent to admin login", s == 302 and "DangNhap.aspx" in h.get("Location", ""), s)

    # ================= Thêm (admin, giao diện) =================
    them = "/Admin/DanhGiaSua.aspx?sanpham=%d" % SP1
    s, h, p = gui(op, them)
    check("Admin add form preselects the product", s == 200 and re.search(r'<option selected="selected" value="%d"' % SP1, p) is not None, s)
    form = hidden(p)
    co_ban = {"ddl_sanpham": str(SP1), "txt_ten": "Chị Kiểm Thử", "txt_ngay": "2026-11-25", "rbl_sosao": "5",
              "txt_noidung": "Nhẫn đẹp, đeo vừa tay, cửa hàng tư vấn kỹ.", "txt_phanhoi": "", "ddl_trangthai": "cho_duyet",
              "txt_madon": "", "btn_luu": "x"}
    TEN["rbl_sosao"] = TEN.get("rbl_sosao_0", "ctl00$AdminContent$rbl_sosao")

    def gui_form(**thay):
        f = dict(form)
        f.update(co_ban)
        f.update(thay)
        return gui(op, them, f)

    dem = lambda: int(sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE SanPhamId = %d" % SP1))
    s, h, p = gui_form(rbl_sosao="6")
    check("Out-of-range star value refused (forged post rejected)", s in (200, 500) and dem() == 0, s)
    s, h, p = gui_form(txt_noidung="Ngắn quá")
    check("Content under 10 characters refused", s == 200 and "Nội dung từ 10" in chu(p) and dem() == 0)
    s, h, p = gui_form(txt_ngay="2030-01-01")
    check("Future review date refused", s == 200 and "không sau hôm nay" in chu(p) and dem() == 0)
    s, h, p = gui_form(txt_madon="DH999999")
    check("Unknown order code refused", s == 200 and "Không tìm thấy đơn" in chu(p) and dem() == 0)
    s, h, p = gui_form(txt_noidung="<script>alert('x')</script> Nhẫn rất đẹp, đeo vừa tay.")
    check("HTML in the form is rejected by request validation, nothing saved", s == 400 and dem() == 0, s)
    s, h, p = gui_form()
    check("Admin adds a pending review (redirect to edit page)", s == 302 and "ok=tao" in h.get("Location", "") and dem() == 1, s)
    DG1 = int(sql("SELECT MAX(Id) FROM dbo.DANH_GIA WHERE SanPhamId = %d" % SP1))
    check("New review stored as 'quan_tri', pending, with creator", sql("SELECT Nguon + '/' + TrangThai + '/' + CAST(NguoiNhapId AS varchar) "
          "FROM dbo.DANH_GIA WHERE Id = %d" % DG1) == "quan_tri/cho_duyet/%d" % ADMIN)
    s, h, p = gui(khach, URL1)
    check("Pending review not on product page yet", "chưa có đánh giá" in chu(p))

    # ================= Duyệt/ẩn (nhân viên, danh sách) =================
    ds = "/Admin/DanhGia.aspx?sanpham=%d" % SP1
    s, h, p = gui(op_nv, ds)
    s, h, _ = bam_dong(op_nv, ds, p, "Chị Kiểm Thử", "lnk_duyet")
    check("Staff approves from the list", s == 302 and "ok=duyet" in h.get("Location", "")
          and sql("SELECT TrangThai FROM dbo.DANH_GIA WHERE Id = %d" % DG1) == "da_duyet", s)
    s, h, p = gui(khach, URL1)
    check("Approved review is public", tom_tat_cong_khai(p) == ("5,0", 1) and "Chị Kiểm Thử" in p)
    DG2 = int(them_sql(SP1, "Anh Hai Sao", 2, "Giao chậm hơn hẹn, đá đẹp nhưng hộp bị móp.")[1])
    s, h, p = gui(khach, URL1)
    check("Average recalculated with a second review (5 and 2 -> 3,5)", tom_tat_cong_khai(p) == ("3,5", 2), tom_tat_cong_khai(p))
    s, h, p_cu = gui(op_nv, ds)
    s, h, p = gui(op, ds)
    s, h, _ = bam_dong(op, ds, p, "Anh Hai Sao", "lnk_an")
    check("Admin hides a review", s == 302 and sql("SELECT TrangThai FROM dbo.DANH_GIA WHERE Id = %d" % DG2) == "an", s)
    s, h, p = gui(khach, URL1)
    check("Hidden review removed from page and average (KT11)", tom_tat_cong_khai(p) == ("5,0", 1) and "Anh Hai Sao" not in p)
    s, h, p = bam_dong(op_nv, ds, p_cu, "Anh Hai Sao", "lnk_an")
    check("Hiding again from a stale page reports already done", s == 302 and "ok=datontai" in h.get("Location", ""), h.get("Location"))
    check("Stale approve (page showed approved, now hidden) is a conflict",
          sql("EXEC dbo.sp_QuanTriDanhGia_DoiTrangThai @Id = %d, @TrangThaiCu = 'cho_duyet', @TrangThaiMoi = 'da_duyet', @NguoiId = %d" % (DG2, STAFF)) == "xung_dot")
    s, h, p = gui(op, "/Admin/DanhGia.aspx?trangthai=an&sanpham=%d" % SP1)
    s, h, _ = bam_dong(op, "/Admin/DanhGia.aspx?trangthai=an&sanpham=%d" % SP1, p, "Anh Hai Sao", "lnk_duyet")
    check("Hidden review can be shown again", sql("SELECT TrangThai FROM dbo.DANH_GIA WHERE Id = %d" % DG2) == "da_duyet")

    them_sql(SP1, "<b>Khách</b> Lạ", 5, "<script>alert(1)</script> Nhẫn đẹp, nhập thẳng vào SQL.")
    s, h, p = gui(khach, URL1)
    check("Review text from the database is HTML-encoded on the product page",
          "<script>alert(1)" not in p and "&lt;script&gt;" in p and "<b>Khách" not in p)
    s, h, p = gui(op, "/Admin/DanhGia.aspx?sanpham=%d" % SP1)
    check("Review text is HTML-encoded in the admin list", "<script>alert(1)" not in p and "<b>Khách" not in p)

    # Phân trang công khai: 9 bài đã duyệt → 2 trang
    for i in range(6):
        them_sql(SP1, "Khách số %d" % (i + 1), 4, "Nhận xét kiểm thử phân trang số %d." % (i + 1))
    s, h, p = gui(khach, URL1)
    check("Reviews paginate 6 per page", len(re.findall(r'<li class="review">', p)) == 6 and "dg=2#danh-gia" in html.unescape(p))
    s, h, p = gui(khach, URL1 + "&dg=2")
    check("Second page shows the rest", len(re.findall(r'<li class="review">', p)) == 3, len(re.findall(r'<li class="review">', p)))
    s, h, p = gui(khach, URL1 + "&dg=abc")
    check("Bad page number falls back to page 1", s == 200 and len(re.findall(r'<li class="review">', p)) == 6)

    # ================= Sửa (admin) =================
    sua = "/Admin/DanhGiaSua.aspx?id=%d" % DG1
    s, h, p = gui(op, sua)
    check("Edit page loads the review with source, people and reason field",
          s == 200 and "Cửa hàng nhập" in chu(p) and "Lý do chỉnh sửa" in chu(p) and "Nguyễn Minh Anh" in chu(p), s)
    f_cu = hidden(p)

    def sua_form(base, **thay):
        f = dict(base)
        f.update({"ddl_sanpham": str(SP1), "txt_ten": "Chị Kiểm Thử", "txt_ngay": "2026-11-25", "rbl_sosao": "5",
                  "txt_noidung": "Nhẫn đẹp, đeo vừa tay, cửa hàng tư vấn kỹ.", "txt_phanhoi": "",
                  "ddl_trangthai": "da_duyet", "txt_madon": "", "txt_lydo": "", "btn_luu": "x"})
        f.update(thay)
        return gui(op, sua, f)

    s, h, p = sua_form(f_cu, txt_phanhoi="Cảm ơn chị đã tin chọn GemWorld.")
    check("Adding a shop reply needs no reason", s == 302 and sql("SELECT PhanHoiCuaHang FROM dbo.DANH_GIA WHERE Id = %d" % DG1) == "Cảm ơn chị đã tin chọn GemWorld.", s)
    s, h, p = sua_form(f_cu, txt_noidung="Nội dung bị sửa bằng biểu mẫu cũ.", txt_lydo="Thử")
    check("Stale edit form -> conflict", s == 200 and "vừa được người khác cập nhật" in chu(p))
    s, h, p = gui(op, sua)
    f_moi = hidden(p)
    s, h, p = sua_form(f_moi, txt_noidung="Nhẫn rất đẹp, đeo vừa tay, cửa hàng tư vấn kỹ.", txt_phanhoi="Cảm ơn chị đã tin chọn GemWorld.")
    check("Changing customer's words without a reason is refused", s == 200 and "Ghi lý do chỉnh sửa" in chu(p))
    s, h, p = sua_form(f_moi, txt_noidung="Nhẫn rất đẹp, đeo vừa tay, cửa hàng tư vấn kỹ.", txt_phanhoi="Cảm ơn chị đã tin chọn GemWorld.",
                       txt_lydo="Khách gọi lại xin sửa câu chữ")
    check("Edit with a reason is saved", s == 302 and sql("SELECT NoiDung FROM dbo.DANH_GIA WHERE Id = %d" % DG1) == "Nhẫn rất đẹp, đeo vừa tay, cửa hàng tư vấn kỹ.", s)
    nk = sql_rows("SELECT TOP (1) HanhDong, LyDo, CASE WHEN Truoc LIKE N'%%Nhẫn đẹp,%%' AND Sau LIKE N'%%Nhẫn rất đẹp%%' THEN 1 ELSE 0 END FROM dbo.NHAT_KY_HE_THONG "
                  "WHERE LoaiDoiTuong = 'danh_gia' AND DoiTuongId = '%d' ORDER BY Id DESC" % DG1)
    check("Audit log keeps before/after and the reason", nk and nk[0] == ["sua_danh_gia", "Khách gọi lại xin sửa câu chữ", "1"], nk)
    s, h, p = gui(khach, URL1)
    check("Public page shows the edited text and the shop reply",
          "Nhẫn rất đẹp, đeo vừa tay, cửa hàng tư vấn kỹ." in chu(p) and "Phản hồi từ GemWorld" in chu(p), chu(p)[chu(p).find("Đánh giá của khách"):][:300])

    # ================= Gắn đơn đã mua =================
    g = sql_rows("DECLARE @g uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_TaoNhap @MaGuiLap = @g, @TenNguoiNhan = N'Khách Đã Mua', "
                 "@DienThoai = '0987000111', @DiaChi = N'Số 1 đường Thử, Hạ Long', @GhiChu = N'', "
                 "@DanhSach = '<gio><sp id=''%d'' sl=''1''/></gio>', @NguoiId = %d" % (SP1, ADMIN))
    DON = int(g[0][1])
    ma_don = sql("SELECT Ma FROM dbo.DON_HANG WHERE Id = %d" % DON)
    for cu, moi in (("nhap", "cho_xac_nhan"), ("cho_xac_nhan", "da_xac_nhan")):
        sql("DECLARE @m uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_ChuyenTrangThai @DonHangId = %d, @TrangThaiCu = '%s', "
            "@TrangThaiMoi = '%s', @NguoiId = %d, @MaThaoTac = @m" % (DON, cu, moi, ADMIN))
    s, h, p = gui(op, them)
    form = hidden(p)
    s, h, p = gui_form(txt_madon=ma_don, txt_ten="Khách Đã Mua", txt_noidung="Đơn chưa giao mà đã đánh giá thử.")
    check("Order not yet shipped cannot be linked", s == 200 and "Không tìm thấy đơn" in chu(p))
    sql("DECLARE @m uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_ChuyenTrangThai @DonHangId = %d, @TrangThaiCu = 'da_xac_nhan', "
        "@TrangThaiMoi = 'dang_giao', @NguoiId = %d, @MaThaoTac = @m" % (DON, ADMIN))
    s, h, p = gui(op, them)
    form = hidden(p)
    s, h, p = gui_form(txt_madon=ma_don.lower(), txt_ten="Khách Đã Mua", txt_noidung="Nhận hàng đúng hẹn, nhẫn sáng đẹp.", ddl_trangthai="da_duyet")
    DG3 = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.DANH_GIA WHERE TenNguoiGui = N'Khách Đã Mua'") or 0)
    check("Review linked to a shipped order (code is case-insensitive)", s == 302 and DG3 > 0
          and sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE Id = %d AND ChiTietDonHangId IS NOT NULL" % DG3) == "1", s)
    s, h, p = gui(khach, URL1)
    check("Public page marks it 'Đã mua hàng'", "Đã mua hàng" in p)
    s, h, p = gui(op, them)
    form = hidden(p)
    s, h, p = gui_form(txt_madon=ma_don, txt_ten="Khách Khác", txt_noidung="Một đánh giá nữa cho cùng dòng đơn.")
    check("Same order line cannot be reviewed twice", s == 200 and "đã có đánh giá khác" in chu(p))
    check("Purchased review cannot be deleted, only hidden",
          sql("EXEC dbo.sp_QuanTriDanhGia_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (DG3, rv(DG3), ADMIN)) == "co_lich_su")
    s, h, p = gui(op, "/Admin/DanhGiaSua.aspx?id=%d" % DG3)
    check("Delete button hidden for a purchased review", "btn_xoa" not in p)

    # ================= Xóa =================
    s, h, p = gui(op, sua)
    check("Delete button shown for a shop-entered review", "btn_xoa" in p)
    f = hidden(p)
    f["btn_xoa"] = "x"
    s, h, _ = gui(op, sua, f)
    check("Admin deletes a test review", s == 302 and "ok=xoa" in h.get("Location", "")
          and sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE Id = %d" % DG1) == "0", s)
    check("Deleted content kept in the audit log",
          sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'xoa_danh_gia' AND DoiTuongId = '%d' AND Truoc LIKE N'%%tư vấn kỹ%%'" % DG1) == "1")
    s, h, p = gui(op, "/Admin/DanhGia.aspx?ok=xoa")
    check("List confirms deletion", "Đã xóa đánh giá" in chu(p))

    # ================= Liên kết dữ liệu khác =================
    them_sql(SP2, "Khách Nháp", 4, "Đánh giá cho sản phẩm nháp để thử xóa sản phẩm.", trang_thai="cho_duyet")
    rv_sp = sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.SAN_PHAM WHERE Id = %d" % SP2)
    check("Product with reviews cannot be deleted (archive instead)",
          sql("EXEC dbo.sp_QuanTriSanPham_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (SP2, rv_sp, ADMIN)) == "co_lich_su")
    s, h, p = gui(op, "/Admin/DanhGia.aspx?trangthai=cho_duyet")
    so_cho = sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE TrangThai = 'cho_duyet'")
    check("Pending tab count matches SQL", re.search(r'aria-current="page"[^>]*>Chờ duyệt <span class="count">%s</span>' % so_cho, html.unescape(p)) is not None, so_cho)
    s, h, p = gui(op, "/Admin/DanhGia.aspx?q=%25&sao=9&nguon=xyz&trang=-1")
    check("Bad filters ignored, % searched literally", s == 200 and "Không có đánh giá nào khớp" in chu(p), s)
    s, h, p = gui(op, "/Admin/DanhGia.aspx?sao=2&sanpham=%d" % SP1)
    check("Star filter works", "Anh Hai Sao" in p and "Khách số 1" not in p)
    s, h, p = gui(op, "/Admin/Default.aspx")
    check("Dashboard shows pending reviews linked to the list", "DanhGia.aspx?trangthai=cho_duyet" in p and "Đánh giá chờ duyệt" in chu(p))
    check("Sidebar 'Đánh giá' is a real link now", 'href="/Admin/DanhGia.aspx"' in p and "Sắp có" not in chu(p))
    s, h, p = gui(khach, "/")
    check("Customer site still has no admin links", "/Admin/" not in p)
finally:
    sql("""DELETE dbo.DANH_GIA WHERE Id > %d OR SanPhamId IN (SELECT Id FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DG%%');
DELETE dbo.BIEN_DONG_TON_KHO WHERE DonHangId > %d OR SanPhamId IN (SELECT Id FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DG%%');
DELETE dbo.CHI_TIET_DON_HANG WHERE DonHangId > %d;
DELETE dbo.LICH_SU_DON_HANG WHERE DonHangId > %d;
DELETE dbo.DON_HANG WHERE Id > %d;
DELETE dbo.SAN_PHAM WHERE Ma LIKE 'KT-DG%%';
DELETE dbo.NHAT_KY_HE_THONG WHERE Id > %d;""" % (MOC_DG, MOC_DON, MOC_DON, MOC_DON, MOC_DON, MOC_NK))
    print("Dọn dữ liệu thử: còn %s bài thử, %s đơn thử, %s sản phẩm KT-DG" % (
        sql("SELECT COUNT(*) FROM dbo.DANH_GIA WHERE Id > %d" % MOC_DG), sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON),
        sql("SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DG%'")))

ok = sum(1 for _, v in results if v)
print("\n%d/%d passed" % (ok, len(results)))
sys.exit(0 if ok == len(results) else 1)
