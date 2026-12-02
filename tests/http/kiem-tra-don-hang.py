"""Kiểm thử F04: đặt đơn COD, tra cứu bằng khóa, giao dịch tồn/tiền/hoàn hàng và hết hạn giữ 24 giờ.

Chạy: python tests/http/kiem-tra-don-hang.py scripts/tai-khoan-thu.local.json
Gọi website thật (localhost:8089) và gọi thẳng procedure qua sqlcmd. Mọi đơn, dòng sổ kho, giao dịch và nhật ký tạo
trong lúc chạy đều bị xóa ở cuối; giá, tồn, lượng giữ, trạng thái sản phẩm được trả lại như trước.
Không chỉnh đồng hồ máy: mốc 24 giờ được kiểm bằng cách lùi NgayGuiXuLy/HetHanGiuLuc của đơn thử.
"""
import html, http.cookiejar, json, os, re, subprocess, sys, threading, time, urllib.parse, urllib.request, uuid

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
GOC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEB = os.path.join(GOC, "src", "GemWorld.Web")
CRED = json.load(open(sys.argv[1], encoding="utf-8"))
results = []

P1, P2, P_RIENG = "GW-B002", "GW-N004", "GW-R004"   # hàng thường, hàng thường, món độc bản (tồn 1)


def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + (" — " + str(info) if info not in ("", None) else ""))


# ---------------- SQL ----------------

def sql_rows(q):
    r = csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-f", "65001", "-d", "GemWorld", "-b", "-h-1", "-W",
                        "-s", "|", "-Q", "SET NOCOUNT ON;" + q], capture_output=True)
    if r.returncode != 0:
        raise RuntimeError("sqlcmd: " + (r.stdout + r.stderr).decode("utf-8", "replace").strip())
    return [l.split("|") for l in r.stdout.decode("utf-8", "replace").splitlines() if l.strip()]


def sql(q):
    rows = sql_rows(q)
    return rows[0][0] if rows else ""


def sp(q):
    """Gọi một procedure, trả dòng đầu của kết quả đầu (KetQua, ...)."""
    rows = sql_rows(q)
    return rows[0] if rows else [""]


def g():
    return str(uuid.uuid4())


def sp_state(ma):
    r = sql_rows("SELECT TonVatLy, SoLuongGiu FROM dbo.SAN_PHAM WHERE Ma = '%s'" % ma)[0]
    return int(r[0]), int(r[1])


def sp_id(ma):
    return int(sql("SELECT Id FROM dbo.SAN_PHAM WHERE Ma = '%s'" % ma))


def gia(ma):
    return int(sql("SELECT CONVERT(varchar(20), CAST(Gia AS bigint)) FROM dbo.SAN_PHAM WHERE Ma = '%s'" % ma))


def dat_sql(dong, ten="Khách Kiểm Thử", ma_gui=None, bam="noi-dung", phi=30000):
    """sp_DonHang_Dat với dong = [(ma_sp, so_luong, gia_xem)]. Trả (KetQua, DonHangId)."""
    # Nháy đơn nhân đôi trong chuỗi T-SQL: nháy kép làm sqlcmd trên Windows tách sai tham số -Q.
    xml = "<gio>" + "".join("<sp id=''%d'' sl=''%d'' gia=''%d''/>" % (sp_id(m), sl, gx) for m, sl, gx in dong) + "</gio>"
    ma_gui = ma_gui or g()
    r = sp("EXEC dbo.sp_DonHang_Dat @MaGuiLap = '%s', @MaBamNoiDung = 0x%s, @KhoaTraCuuBam = 0x%s, "
           "@TenNguoiNhan = N'%s', @DienThoai = '0987654321', @DiaChi = N'Số 1 đường Kiểm Thử, Hạ Long', @GhiChu = N'', "
           "@DanhSach = N'%s', @PhiGiaoDaXem = %d"
           % (ma_gui, (bam.encode().hex() + "00" * 32)[:64], uuid.uuid4().hex + uuid.uuid4().hex, ten, xml, phi))
    return r[0], (int(r[1]) if len(r) > 1 and r[1] not in ("NULL", "") else None)


def chuyen(don, cu, moi, nguoi, ma=None, ly_do="Kiểm thử"):
    r = sp("EXEC dbo.sp_DonHang_ChuyenTrangThai @DonHangId = %d, @TrangThaiCu = '%s', @TrangThaiMoi = '%s', @NguoiId = %d, "
           "@MaThaoTac = '%s', @LyDo = N'%s'" % (don, cu, moi, nguoi, ma or g(), ly_do))
    return r[0]


def trang_thai(don):
    return sql("SELECT TrangThai FROM dbo.DON_HANG WHERE Id = %d" % don)


def so_kho_khop():
    lech = sql("SELECT COUNT(*) FROM dbo.SAN_PHAM s OUTER APPLY (SELECT SUM(ChenhLechTon) T, SUM(ChenhLechGiu) G "
               "FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id) x WHERE ISNULL(x.T, -1) <> s.TonVatLy OR ISNULL(x.G, -1) <> s.SoLuongGiu")
    return lech == "0"


# ---------------- HTTP ----------------

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def session():
    return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()), NoRedirect)


TEN = {}


def req(op, path, data=None):
    if data is not None:
        data = {TEN.get(k, k): v for k, v in data.items()}
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    try:
        r = op.open(BASE + path, body, timeout=60)
        return r.status, r.headers, r.read().decode("utf-8", "replace")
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


def them_gio(op, ma, so_luong):
    s, h, p = req(op, "/ChiTietSanPham.aspx?ma=" + ma)
    f = hidden(p)
    f["txt_soluong"] = str(so_luong)
    f["btn_themgio"] = "Thêm vào giỏ hàng"
    return req(op, "/ChiTietSanPham.aspx?ma=" + ma, f)


def form_dat(page, ten="Nguyễn Thị Kiểm Thử", dt="0912 345 678", dia_chi="Số 12 đường Kiểm Thử, Hồng Gai, Hạ Long, Quảng Ninh", ghi_chu=""):
    f = hidden(page)
    f.update({"txt_ten": ten, "txt_dienthoai": dt, "txt_diachi": dia_chi, "txt_ghichu": ghi_chu, "btn_dathang": "Đặt hàng"})
    return f


def khoi_dong_lai():
    os.utime(os.path.join(WEB, "Web.config"))
    time.sleep(2)
    for _ in range(30):
        try:
            urllib.request.urlopen(BASE + "/", timeout=30).read()
            return
        except Exception:
            time.sleep(1)


# ---------------- Chuẩn bị ----------------

ADMIN = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'quanly'"))
STAFF = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'nhanvien'"))
MOC_DON = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.DON_HANG"))
MOC_SO = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.BIEN_DONG_TON_KHO"))
MOC_NK = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.NHAT_KY_HE_THONG"))
GOC_SP = {r[0]: r[1:] for r in sql_rows("SELECT Ma, CONVERT(varchar(20), CAST(Gia AS bigint)), TonVatLy, SoLuongGiu, TrangThai "
                                         "FROM dbo.SAN_PHAM WHERE Ma IN ('%s', '%s', '%s')" % (P1, P2, P_RIENG))}
check("Ledger matches stock before tests", so_kho_khop())
khoi_dong_lai()

try:
    # ================= Luồng khách trên website =================
    op = session()
    s, h, _ = req(op, "/DatHang.aspx")
    check("Checkout with empty cart redirects to cart", s == 302 and h.get("Location", "").endswith("/GioHang.aspx"), s)

    them_gio(op, P1, 2)
    s, h, p = req(op, "/DatHang.aspx")
    check("Checkout page opens with cart lines and COD", s == 200 and P1 in p and "Thanh toán khi nhận hàng (COD)" in chu(p), s)
    tong_vnd = "{:,}".format(gia(P1) * 2 + 30000).replace(",", ".") + "đ"
    check("Checkout shows server fee and total", "30.000đ" in p and tong_vnd in p, tong_vnd)
    trang_dat = p
    ton0, giu0 = sp_state(P1)

    # Server kiểm tra lại dữ liệu nhập (bỏ qua kiểm tra trên trình duyệt).
    s, h, p = req(op, "/DatHang.aspx", form_dat(trang_dat, dt="12345", dia_chi="ngắn"))
    t = chu(p)
    check("Server rejects bad phone/address, no order", s == 200 and "Số điện thoại gồm 10 chữ số" in t and "Nhập địa chỉ nhận hàng đầy đủ" in t
          and int(sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON)) == 0)

    s, h, p = req(op, "/DatHang.aspx", form_dat(trang_dat, dt="+84 912.345.678"))
    check("Valid order redirects to success page (PRG)", s == 302 and h.get("Location", "").endswith("/DatHangThanhCong.aspx"), s)
    don1 = int(sql("SELECT MAX(Id) FROM dbo.DON_HANG"))
    r = sql_rows("SELECT Ma, TrangThai, DienThoai, CAST(TienHang AS bigint), CAST(PhiGiao AS bigint), CAST(TongTien AS bigint), "
                 "DATEDIFF(SECOND, NgayGuiXuLy, HetHanGiuLuc), CASE WHEN KhoaTraCuuBam IS NULL THEN 0 ELSE 1 END FROM dbo.DON_HANG WHERE Id = %d" % don1)[0]
    ma1 = r[0]
    check("Order stored as Chờ xác nhận with normalized phone", r[1] == "cho_xac_nhan" and r[2] == "0912345678", r)
    check("Totals: lines + server fee, hold exactly 24 h, lookup hash stored",
          int(r[3]) == gia(P1) * 2 and int(r[4]) == 30000 and int(r[5]) == int(r[3]) + 30000 and r[6] == "86400" and r[7] == "1", r)
    check("Order reserves stock, physical stock unchanged", sp_state(P1) == (ton0, giu0 + 2), sp_state(P1))
    check("Ledger, history and audit written in same order",
          sql("SELECT COUNT(*) FROM dbo.BIEN_DONG_TON_KHO WHERE DonHangId = %d AND Loai = 'giu'" % don1) == "1"
          and sql("SELECT COUNT(*) FROM dbo.LICH_SU_DON_HANG WHERE DonHangId = %d" % don1) == "1"
          and sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'dat_don' AND DoiTuongId = '%s'" % ma1) == "1")
    check("Line snapshot keeps code, name, spec, price",
          sql("SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = %d AND MaSanPhamChot = '%s' AND DonGiaChot = %d AND SoLuong = 2 "
              "AND LEN(ThongSoChot) > 0" % (don1, P1, gia(P1))) == "1")

    s, h, p = req(op, "/DatHangThanhCong.aspx")
    m = re.search(r'value="(http[^"]+TraCuuDonHang\.aspx\?khoa=([A-Za-z0-9_-]{43}))"', p)
    check("Success page shows order code, masked phone and private link", s == 200 and ma1 in p and "0912 *** 678" in p and m is not None)
    khoa1 = m.group(2) if m else ""
    check("Success page is no-store and no-referrer", "no-store" in h.get("Cache-Control", "") and h.get("Referrer-Policy") == "no-referrer")
    s, h, p = req(op, "/GioHang.aspx")
    check("Ordered lines removed from cart", "Giỏ hàng đang trống" in chu(p))

    # KT05: gửi lại đúng biểu mẫu (bấm hai lần / mất phản hồi) -> cùng một đơn.
    s, h, p = req(op, "/DatHang.aspx", form_dat(trang_dat, dt="+84 912.345.678"))
    check("KT05 replay same form returns same order, no second hold",
          s == 302 and int(sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON)) == 1 and sp_state(P1) == (ton0, giu0 + 2))
    s, h, p = req(op, "/DatHang.aspx", form_dat(trang_dat, ten="Người Khác Hẳn", dt="+84 912.345.678"))
    check("Same checkout token with different content is refused", s == 200 and "Chưa đặt được đơn với thông tin này" in chu(p)
          and int(sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON)) == 1)

    # Tra cứu (KT09).
    s, h, p = req(session(), "/TraCuuDonHang.aspx?khoa=" + khoa1)
    t = chu(p)
    check("Lookup with key shows only that order", s == 200 and ma1 in t and "Chờ xác nhận" in t and "0912 *** 678" in t and "0912345678" not in p, s)
    check("Lookup is no-store, no-referrer, noindex",
          "no-store" in h.get("Cache-Control", "") and h.get("Referrer-Policy") == "no-referrer" and "noindex" in h.get("X-Robots-Tag", ""))
    check("Lookup shows no internal actor/audit data", "quanly" not in p and "nhanvien" not in p and "Kiểm thử" not in t)
    khong_thay = "Không tìm thấy đơn hàng với liên kết này"
    s1, _, p1 = req(session(), "/TraCuuDonHang.aspx?khoa=" + ("A" * 43))
    s2, _, p2 = req(session(), "/TraCuuDonHang.aspx?khoa=abc")
    s3, _, p3 = req(session(), "/TraCuuDonHang.aspx?khoa=" + khoa1[:-1] + ("A" if khoa1[-1] != "A" else "B"))
    s4, _, p4 = req(session(), "/TraCuuDonHang.aspx?ma=" + ma1)
    check("KT09 wrong, malformed or altered key -> same generic 404", (s1, s2, s3) == (404, 404, 404)
          and all(khong_thay in chu(x) for x in (p1, p2, p3)) and all(ma1 not in x for x in (p1, p2, p3)))
    # Form WebForms lặp lại query string khách gõ trong thuộc tính action; kiểm tra phần chữ hiển thị.
    check("KT09 order code alone shows nothing", s4 == 200 and ma1 not in chu(p4) and "order-head" not in p4, s4)

    # KT04: giá đổi sau khi mở trang đặt hàng.
    op = session()
    them_gio(op, P2, 1)
    s, h, trang = req(op, "/DatHang.aspx")
    gia_cu = gia(P2)
    sql("UPDATE dbo.SAN_PHAM SET Gia = Gia + 100000 WHERE Ma = '%s'" % P2)
    s, h, p = req(op, "/DatHang.aspx", form_dat(trang))
    check("KT04 price changed: no order, customer asked to confirm new price",
          s == 200 and "Giá vừa được cửa hàng cập nhật" in chu(p) and int(sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON)) == 1)
    s, h, p2 = req(op, "/DatHang.aspx", form_dat(p))
    don2 = int(sql("SELECT MAX(Id) FROM dbo.DON_HANG"))
    check("KT04 confirming again orders at the new price",
          s == 302 and sql("SELECT CAST(DonGiaChot AS bigint) FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = %d" % don2) == str(gia_cu + 100000))
    sql("UPDATE dbo.SAN_PHAM SET Gia = %d WHERE Ma = '%s'" % (gia_cu, P2))
    check("KT04 old order keeps its locked price after price restore",
          sql("SELECT CAST(DonGiaChot AS bigint) FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = %d" % don2) == str(gia_cu + 100000))

    # KT02: không đủ tồn khi bấm đặt.
    op = session()
    them_gio(op, P2, 3)
    s, h, trang = req(op, "/DatHang.aspx")
    ton, giu = sp_state(P2)
    sql("UPDATE dbo.SAN_PHAM SET TonVatLy = SoLuongGiu + 1 WHERE Ma = '%s'" % P2)
    so_don = sql("SELECT COUNT(*) FROM dbo.DON_HANG")
    s, h, p = req(op, "/DatHang.aspx", form_dat(trang))
    check("KT02 not enough stock: message, no order, no partial hold",
          s == 200 and "không còn đủ" in chu(p) and sql("SELECT COUNT(*) FROM dbo.DON_HANG") == so_don and sp_state(P2)[1] == giu)
    sql("UPDATE dbo.SAN_PHAM SET TonVatLy = %d WHERE Ma = '%s'" % (ton, P2))

    # ================= Hợp đồng SQL =================
    # Nhiều dòng, một dòng thiếu tồn -> rollback toàn bộ.
    t1, t2 = sp_state(P1), sp_state(P2)
    sql("UPDATE dbo.SAN_PHAM SET TonVatLy = SoLuongGiu + 2 WHERE Ma = '%s'" % P2)
    kq, _ = dat_sql([(P1, 1, gia(P1)), (P2, 3, gia(P2))])
    sql("UPDATE dbo.SAN_PHAM SET TonVatLy = %d WHERE Ma = '%s'" % (t2[0], P2))
    check("Multi-line order with one short line rolls back entirely", kq == "khong_du_ton" and sp_state(P1) == t1, kq)

    # Sản phẩm ẩn không đặt được.
    sql("UPDATE dbo.SAN_PHAM SET TrangThai = 'an' WHERE Ma = '%s'" % P2)
    kq, _ = dat_sql([(P2, 1, gia(P2))])
    sql("UPDATE dbo.SAN_PHAM SET TrangThai = '%s' WHERE Ma = '%s'" % (GOC_SP[P2][3], P2))
    check("Hidden product cannot be ordered", kq == "khong_du_ton", kq)

    # KT03: hai khách cùng đặt món độc bản cuối cùng.
    ket_qua = []
    def dat_dong_thoi():
        ket_qua.append(dat_sql([(P_RIENG, 1, gia(P_RIENG))])[0])
    luong = [threading.Thread(target=dat_dong_thoi) for _ in range(2)]
    [x.start() for x in luong]
    [x.join() for x in luong]
    check("KT03 two customers race for the last unique piece: exactly one wins",
          sorted(ket_qua) == ["khong_du_ton", "thanh_cong"] and sp_state(P_RIENG)[1] == 1, ket_qua)
    don_rieng = int(sql("SELECT MAX(d.Id) FROM dbo.DON_HANG d JOIN dbo.CHI_TIET_DON_HANG c ON c.DonHangId = d.Id WHERE c.MaSanPhamChot = '%s'" % P_RIENG))
    kq, _ = dat_sql([(P_RIENG, 2, gia(P_RIENG))])
    check("Unique piece cannot be ordered with quantity 2", kq in ("khong_du_ton", "khong_hop_le"), kq)

    # Chuyển trạng thái, quyền và chống lặp (KT06, KT07).
    check("Staff cannot cancel (needs donhang.duyethuy)", chuyen(don1, "cho_xac_nhan", "da_huy", STAFF) == "khong_co_quyen")
    check("Cancel without reason is rejected", chuyen(don1, "cho_xac_nhan", "da_huy", ADMIN, ly_do="") == "khong_hop_le")
    check("Skipping a step is rejected", chuyen(don1, "cho_xac_nhan", "dang_giao", ADMIN) == "khong_hop_le")
    check("Stale status from UI -> conflict", chuyen(don1, "da_xac_nhan", "dang_giao", ADMIN) == "xung_dot")
    ma_xn = g()
    check("Staff confirms order", chuyen(don1, "cho_xac_nhan", "da_xac_nhan", STAFF, ma_xn) == "thanh_cong" and trang_thai(don1) == "da_xac_nhan")
    check("Replaying the same confirm click -> da_ton_tai", chuyen(don1, "cho_xac_nhan", "da_xac_nhan", STAFF, ma_xn) == "da_ton_tai")
    t = sp_state(P1)
    ma_giao = g()
    check("Ship order (Đang giao)", chuyen(don1, "da_xac_nhan", "dang_giao", STAFF, ma_giao) == "thanh_cong")
    check("Shipping deducts physical stock and releases hold once", sp_state(P1) == (t[0] - 2, t[1] - 2), sp_state(P1))
    r1 = chuyen(don1, "da_xac_nhan", "dang_giao", STAFF, ma_giao)
    r2 = chuyen(don1, "da_xac_nhan", "dang_giao", STAFF)
    check("KT07 repeated ship (same or new click) does not deduct again",
          r1 == "da_ton_tai" and r2 == "xung_dot" and sp_state(P1) == (t[0] - 2, t[1] - 2)
          and sql("SELECT COUNT(*) FROM dbo.BIEN_DONG_TON_KHO WHERE DonHangId = %d AND Loai = 'xuat'" % don1) == "1", (r1, r2))
    check("Cancel after shipping is rejected", chuyen(don1, "dang_giao", "da_huy", ADMIN) == "khong_hop_le")
    check("Complete order", chuyen(don1, "dang_giao", "hoan_thanh", STAFF) == "thanh_cong")
    s, h, p = req(session(), "/TraCuuDonHang.aspx?khoa=" + khoa1)
    check("Lookup reflects completed status and timeline", "Hoàn thành" in chu(p) and chu(p).count("Cửa hàng xác nhận") == 1)

    t2 = sp_state(P2)
    ma_huy = g()
    check("KT06 admin cancels unconfirmed order", chuyen(don2, "cho_xac_nhan", "da_huy", ADMIN, ma_huy, "Khách gọi hủy") == "thanh_cong")
    check("KT06 cancel releases hold, physical stock unchanged", sp_state(P2) == (t2[0], t2[1] - 1), sp_state(P2))
    r1 = chuyen(don2, "cho_xac_nhan", "da_huy", ADMIN, ma_huy, "Khách gọi hủy")
    r2 = chuyen(don2, "cho_xac_nhan", "da_huy", ADMIN, None, "Lần hai")
    check("KT06 repeated cancel does not release twice",
          r1 == "da_ton_tai" and r2 == "xung_dot" and sp_state(P2) == (t2[0], t2[1] - 1), (r1, r2))

    # Sửa đơn chưa xác nhận.
    kq, don3 = dat_sql([(P2, 1, gia(P2))])
    rv = sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.DON_HANG WHERE Id = %d" % don3)
    t2 = sp_state(P2)
    sua = ("EXEC dbo.sp_DonHang_CapNhatChuaXacNhan @DonHangId = %d, @RowVersion = %s, @TenNguoiNhan = N'Khách Đã Sửa', "
           "@DienThoai = '0987654321', @DiaChi = N'Số 2 đường Kiểm Thử, Hạ Long', @GhiChu = N'', "
           "@DanhSach = N'<gio><sp id=''%d'' sl=''3''/></gio>', @NguoiId = %d, @MaThaoTac = '%s'")
    check("Staff edits unconfirmed order quantity", sp(sua % (don3, rv, sp_id(P2), STAFF, g()))[0] == "thanh_cong")
    check("Edit adjusts hold by the difference, totals recomputed",
          sp_state(P2) == (t2[0], t2[1] + 2) and sql("SELECT CAST(TienHang AS bigint) FROM dbo.DON_HANG WHERE Id = %d" % don3) == str(gia(P2) * 3))
    check("Edit with stale RowVersion -> conflict", sp(sua % (don3, rv, sp_id(P2), STAFF, g()))[0] == "xung_dot")
    het_han_truoc = sql("SELECT CONVERT(varchar(30), HetHanGiuLuc, 126) FROM dbo.DON_HANG WHERE Id = %d" % don3)
    check("Editing does not extend the 24 h hold", het_han_truoc == sql("SELECT CONVERT(varchar(30), DATEADD(HOUR, 24, NgayGuiXuLy), 126) FROM dbo.DON_HANG WHERE Id = %d" % don3))

    # Hết hạn giữ 24 giờ: ngay trước, đúng/sau mốc, chạy dọn hai lần, xác nhận sau hạn.
    lui = "UPDATE dbo.DON_HANG SET NgayGuiXuLy = DATEADD(SECOND, %d, CAST(SYSUTCDATETIME() AS datetime2(0))), HetHanGiuLuc = DATEADD(SECOND, %d + 86400, CAST(SYSUTCDATETIME() AS datetime2(0))) WHERE Id = %d"
    sql(lui % (-86400 + 120, -86400 + 120, don3))
    sql("EXEC dbo.sp_DonHang_HetHanGiu")
    check("2 minutes before the 24 h mark the order is still held", trang_thai(don3) == "cho_xac_nhan")
    t2 = sp_state(P2)
    sql(lui % (-86400 - 60, -86400 - 60, don3))
    kq_script = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(GOC, "scripts", "don-het-han.ps1")],
                               capture_output=True)
    check("Cleanup script exits 0", kq_script.returncode == 0, kq_script.stderr.decode("utf-8", "replace")[:200])
    check("Past the mark: order cancelled with expiry reason, hold released, physical stock unchanged",
          trang_thai(don3) == "da_huy" and sql("SELECT LyDoHuy FROM dbo.DON_HANG WHERE Id = %d" % don3).startswith("Quá 24 giờ")
          and sp_state(P2) == (t2[0], t2[1] - 3), sp_state(P2))
    sql("EXEC dbo.sp_DonHang_HetHanGiu")
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(GOC, "scripts", "don-het-han.ps1")], capture_output=True)
    check("Running cleanup again releases nothing twice",
          sp_state(P2) == (t2[0], t2[1] - 3) and sql("SELECT COUNT(*) FROM dbo.BIEN_DONG_TON_KHO WHERE DonHangId = %d AND Loai = 'tra_giu'" % don3) == "1")
    check("Expiry recorded in history by system (no actor) and audit log",
          sql("SELECT COUNT(*) FROM dbo.LICH_SU_DON_HANG WHERE DonHangId = %d AND TrangThaiMoi = 'da_huy' AND NguoiThucHienId IS NULL" % don3) == "1"
          and int(sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'het_han_giu' AND Id > %d" % MOC_NK)) >= 1)

    kq, don4 = dat_sql([(P2, 1, gia(P2))])
    sql(lui % (-86400 - 5, -86400 - 5, don4))
    t2 = sp_state(P2)
    check("Confirming after the deadline (before sweep) -> het_han, order cancelled",
          chuyen(don4, "cho_xac_nhan", "da_xac_nhan", ADMIN) == "het_han" and trang_thai(don4) == "da_huy" and sp_state(P2) == (t2[0], t2[1] - 1))

    kq, don5 = dat_sql([(P2, 1, gia(P2))])
    chuyen(don5, "cho_xac_nhan", "da_xac_nhan", ADMIN)
    sql(lui % (-90000, -90000, don5))
    sql("EXEC dbo.sp_DonHang_HetHanGiu")
    check("Confirmed order past the old deadline is not cancelled by cleanup", trang_thai(don5) == "da_xac_nhan")

    # Retry checkout cũ sau khi đơn đã hết hạn vẫn trả đơn cũ (đã hủy), không tạo đơn mới.
    ma_cu = sql("SELECT CONVERT(varchar(36), MaGuiLap) FROM dbo.DON_HANG WHERE Id = %d" % don4)
    so_don = sql("SELECT COUNT(*) FROM dbo.DON_HANG")
    kq, id_lai = dat_sql([(P2, 1, gia(P2))], ma_gui=ma_cu)
    check("Retrying an expired checkout returns the old order, no new order", kq == "da_ton_tai" and id_lai == don4 and sql("SELECT COUNT(*) FROM dbo.DON_HANG") == so_don, kq)

    # Thu/hoàn tiền.
    tong1 = int(sql("SELECT CAST(TongTien AS bigint) FROM dbo.DON_HANG WHERE Id = %d" % don1))
    tien = "EXEC dbo.sp_DonHang_GhiThanhToan @DonHangId = %d, @Loai = '%s', @SoTien = %d, @LyDo = N'Kiểm thử', @NguoiId = %d, @MaThaoTac = '%s'"
    check("Staff cannot record payment", sp(tien % (don1, "thu", 100000, STAFF, g()))[0] == "khong_co_quyen")
    ma_thu = g()
    check("Admin records partial COD payment", sp(tien % (don1, "thu", 100000, ADMIN, ma_thu))[0] == "thanh_cong")
    check("Replaying the same payment -> da_ton_tai, not recorded twice",
          sp(tien % (don1, "thu", 100000, ADMIN, ma_thu))[0] == "da_ton_tai"
          and sql("SELECT CAST(DaThu AS bigint) FROM dbo.DON_HANG WHERE Id = %d" % don1) == "100000")
    check("Collecting more than the order total is refused", sp(tien % (don1, "thu", tong1, ADMIN, g()))[0] == "vuot_so_tien")
    check("Collect the remainder", sp(tien % (don1, "thu", tong1 - 100000, ADMIN, g()))[0] == "thanh_cong")
    check("Refund more than collected is refused", sp(tien % (don1, "hoan", tong1 + 1, ADMIN, g()))[0] == "vuot_so_tien")
    check("Payment on a cancelled order is refused", sp(tien % (don2, "thu", 1000, ADMIN, g()))[0] == "khong_hop_le")
    s, h, p = req(session(), "/TraCuuDonHang.aspx?khoa=" + khoa1)
    check("Lookup shows paid status", "Đã thanh toán" in chu(p))

    # Hoàn hàng (toàn đơn).
    yc = "EXEC dbo.sp_HoanHang_YeuCau @DonHangId = %d, @LyDo = N'Khách đổi ý', @NguoiId = %d"
    check("Return request on an unshipped order is refused", sp(yc % (don5, STAFF))[0] == "khong_hop_le")
    r = sp(yc % (don1, STAFF))
    yc1 = int(r[1]) if len(r) > 1 and r[1] != "NULL" else 0
    check("Staff records return request for shipped order", r[0] == "thanh_cong" and yc1 > 0, r)
    check("Second request while one is open -> da_ton_tai", sp(yc % (don1, STAFF))[0] == "da_ton_tai")
    nhan = "EXEC dbo.sp_HoanHang_Nhan @YeuCauId = %d, @BanLai = 1, @GhiChu = N'Hàng nguyên tem', @NguoiId = %d"
    check("Receiving before approval is refused", sp(nhan % (yc1, STAFF))[0] == "khong_hop_le")
    duyet = "EXEC dbo.sp_HoanHang_Duyet @YeuCauId = %d, @DongY = 1, @GhiChu = N'', @NguoiId = %d"
    check("Staff cannot approve returns", sp(duyet % (yc1, STAFF))[0] == "khong_co_quyen")
    check("Admin approves return", sp(duyet % (yc1, ADMIN))[0] == "thanh_cong")
    t = sp_state(P1)
    check("Staff receives inspected goods; stock added back once",
          sp(nhan % (yc1, STAFF))[0] == "thanh_cong" and sp_state(P1) == (t[0] + 2, t[1]), sp_state(P1))
    check("Receiving twice does not add stock again", sp(nhan % (yc1, STAFF))[0] == "da_ton_tai" and sp_state(P1) == (t[0] + 2, t[1]))
    check("Refund recorded separately after return", sp(tien % (don1, "hoan", tong1, ADMIN, g()))[0] == "thanh_cong"
          and sql("SELECT COUNT(*) FROM dbo.GIAO_DICH_THANH_TOAN WHERE DonHangId = %d" % don1) == "3")

    # Điều chỉnh kho (hợp đồng cho F05).
    dc = "EXEC dbo.sp_SanPham_DieuChinhTon @SanPhamId = %d, @ChenhLech = %d, @LyDo = N'Kiểm kê thử', @NguoiId = %d, @MaThaoTac = '%s'"
    t = sp_state(P1)
    ma_dc = g()
    check("Stock adjustment +5 by staff with sanpham.sua", sp(dc % (sp_id(P1), 5, STAFF, ma_dc))[0] == "thanh_cong" and sp_state(P1) == (t[0] + 5, t[1]))
    check("Replaying adjustment -> da_ton_tai", sp(dc % (sp_id(P1), 5, STAFF, ma_dc))[0] == "da_ton_tai" and sp_state(P1) == (t[0] + 5, t[1]))
    dat_sql([(P1, 1, gia(P1))])   # tạo lượng giữ để thử hạ tồn xuống dưới mức đang giữ
    ton_hien, giu_hien = sp_state(P1)
    check("Adjustment below reserved quantity is refused",
          giu_hien >= 1 and sp(dc % (sp_id(P1), -(ton_hien - giu_hien + 1), ADMIN, g()))[0] == "khong_hop_le" and sp_state(P1) == (ton_hien, giu_hien))

    check("Ledger still matches stock and holds for every product", so_kho_khop())
finally:
    # Dọn dữ liệu thử.
    sql("SET XACT_ABORT ON; BEGIN TRAN; "
        "DELETE dbo.BIEN_DONG_TON_KHO WHERE Id > %d; "
        "DELETE dbo.GIAO_DICH_THANH_TOAN WHERE DonHangId > %d; "
        "DELETE dbo.YEU_CAU_HOAN_HANG WHERE DonHangId > %d; "
        "DELETE dbo.LICH_SU_DON_HANG WHERE DonHangId > %d; "
        "DELETE dbo.CHI_TIET_DON_HANG WHERE DonHangId > %d; "
        "DELETE dbo.DON_HANG WHERE Id > %d; "
        "DELETE dbo.NHAT_KY_HE_THONG WHERE Id > %d AND LoaiDoiTuong IN ('don_hang', 'san_pham'); COMMIT;"
        % (MOC_SO, MOC_DON, MOC_DON, MOC_DON, MOC_DON, MOC_DON, MOC_NK))
    for ma, (gia_g, ton_g, giu_g, tt_g) in GOC_SP.items():
        sql("UPDATE dbo.SAN_PHAM SET Gia = %s, TonVatLy = %s, SoLuongGiu = %s, TrangThai = '%s' WHERE Ma = '%s'" % (gia_g, ton_g, giu_g, tt_g, ma))
    sql("DECLARE @m int = (SELECT ISNULL(MAX(Id), 0) FROM dbo.DON_HANG); DBCC CHECKIDENT('dbo.DON_HANG', RESEED, @m) WITH NO_INFOMSGS;")

check("Test data restored (orders removed, stock and ledger consistent)",
      sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON) == "0" and so_kho_khop()
      and all(sql_rows("SELECT CONVERT(varchar(20), CAST(Gia AS bigint)), TonVatLy, SoLuongGiu, TrangThai FROM dbo.SAN_PHAM WHERE Ma = '%s'" % m)[0] == v
              for m, v in GOC_SP.items()))

# Giới hạn tra cứu: 30 lượt/5 phút mỗi IP (bộ đếm trong bộ nhớ, khởi động lại để bắt đầu từ 0).
khoi_dong_lai()
ma_loi = [req(session(), "/TraCuuDonHang.aspx?khoa=" + ("Z" * 43))[0] for _ in range(31)]
check("Lookup rate limit: 30 attempts per 5 minutes, then 429", ma_loi[:30] == [404] * 30 and ma_loi[30] == 429, ma_loi[-3:])
khoi_dong_lai()

print()
print("%d/%d passed" % (sum(1 for _, ok in results if ok), len(results)))
sys.exit(0 if all(ok for _, ok in results) else 1)
