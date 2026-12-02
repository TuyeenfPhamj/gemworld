"""Kiểm thử giỏ hàng GemWorld F03 qua HTTP (IIS Express localhost:8089)."""
import html, http.cookiejar, re, subprocess, sys, urllib.parse, urllib.request

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
results = []


def dat_hang_mo(p):
    """Nút đặt hàng đang mở: trang DatHang.aspx (khi F04 có) hoặc nút gọi đặt hàng (trước F04)."""
    return 'href="/DatHang.aspx"' in p or "Gọi đặt hàng" in p


def check(name, ok, info=""):
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + name + (" — " + str(info) if info else ""))


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def session():
    jar = http.cookiejar.CookieJar()
    return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar), NoRedirect)


def req(op, path, data=None):
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    try:
        r = op.open(BASE + path, body, timeout=30)
        return r.status, r.headers, html.unescape(r.read().decode("utf-8", "replace"))
    except urllib.error.HTTPError as e:
        return e.code, e.headers, html.unescape(e.read().decode("utf-8", "replace"))


def hidden(page):
    out = {}
    for m in re.finditer(r'<input type="hidden" name="([^"]+)"[^>]*value="([^"]*)"', page):
        out[m.group(1)] = m.group(2)
    return out


def sql(q):
    return csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-d", "GemWorld", "-b", "-h-1", "-W", "-Q", "SET NOCOUNT ON;" + q],
                          capture_output=True, text=True).stdout.strip()


def add(op, ma, qty=1):
    s, h, p = req(op, "/ChiTietSanPham.aspx?ma=" + ma)
    f = hidden(p)
    name_btn = re.search(r'name="([^"]*btn_themgio)"', p)
    if not name_btn:
        return None, p
    f[name_btn.group(1)] = "x"
    qty_name = re.search(r'name="([^"]*txt_soluong)"', p)
    if qty_name:
        f[qty_name.group(1)] = str(qty)
    return req(op, "/ChiTietSanPham.aspx?ma=" + ma, f), p


def cart(op):
    return req(op, "/GioHang.aspx")


def postback(op, page, target_suffix, ma=None):
    """Gửi postback LinkButton trong giỏ; nếu có ma, chọn dòng chứa mã đó."""
    targets = re.findall(r"__doPostBack\('([^']+)'", page)
    if ma:
        block = page[page.index("Mã " + ma) - 3000: page.index("Mã " + ma) + 3000]
        targets = re.findall(r"__doPostBack\('([^']+)'", block)
    t = [x for x in targets if x.endswith(target_suffix)]
    f = hidden(page)
    f["__EVENTTARGET"] = t[0]
    f["__EVENTARGUMENT"] = ""
    return req(op, "/GioHang.aspx", f)


def qty_of(page, ma):
    i = page.index("Mã " + ma)
    return int(re.search(r'class="stepper-value"[^>]*>(\d+)<', page[i:]).group(1))


orig = sql("SELECT Ma + ':' + CAST(Gia AS varchar) + ':' + CAST(TonVatLy AS varchar) + ':' + TrangThai FROM SAN_PHAM WHERE Ma IN ('GW-N004','GW-B002','GW-D004') ORDER BY Ma")
# Đơn thật (F04) có thể đang giữ hàng: so lượng giữ trước/sau thay vì đòi bằng 0.
giu_truoc = sql("SELECT SUM(SoLuongGiu) FROM SAN_PHAM")
print("original:", orig.replace("\n", " "))

op = session()
s, h, p = cart(op)
check("Empty cart shows empty state", s == 200 and "Giỏ hàng đang trống" in p)

(r, _) = add(op, "GW-N004", 3)
check("Add 3 x GW-N004 redirects with confirmation", r[0] == 302 and "dathem=3" in r[1].get("Location", ""))
(r, _) = add(op, "GW-N004", 2)
s, h, p = cart(op)
check("Same product is merged (3+2=5)", qty_of(p, "GW-N004") == 5)
check("Header badge shows total quantity", re.search(r'class="cart-count"[^>]*>5<', p) is not None)
check("Subtotal = 5 x 2.450.000 = 12.250.000đ", "12.250.000đ" in p)
check("Shipping fee 30.000đ shown before checkout", "30.000đ" in p and "12.280.000đ" in p)

(r, _) = add(op, "GW-N004", 99)
check("Quantity above 10 rejected on detail page", r[0] == 200 and "Số lượng phải từ 1 đến" in r[2])
(r, _) = add(op, "GW-N004", 9)
s, h, p = cart(op)
check("Merged quantity capped at 10 per line", qty_of(p, "GW-N004") == 10)

(r, _) = add(op, "GW-R001")
(r2, pg) = add(op, "GW-R001")
s, h, p = cart(op)
check("One-of-a-kind item limited to 1", qty_of(p, "GW-R001") == 1)
check("Detail page disables add button when max already in cart", r2[0] is None or "Đã có trong giỏ hàng" in pg or "tối đa" in r2[2])

(r, pg) = add(op, "GW-N003")
check("Out-of-stock product has no add button", r is None and "Tạm hết hàng" in pg)
s, h, p = req(op, "/ChiTietSanPham.aspx?ma=GW-N003")
f = hidden(p)
f["btn_themgio"] = "x"
s, h, p = req(op, "/ChiTietSanPham.aspx?ma=GW-N003", f)
s, h, p = cart(op)
check("Forged add of out-of-stock item does not enter cart", "GW-N003" not in p)

# Tăng / giảm / xóa bằng postback
s, h, p = cart(op)
s, h, _ = postback(op, p, "btn_giam", "GW-N004")
s, h, p = cart(op)
check("Decrease button lowers quantity (10 -> 9)", qty_of(p, "GW-N004") == 9)
s, h, _ = postback(op, p, "btn_tang", "GW-N004")
s, h, p = cart(op)
check("Increase button raises quantity (9 -> 10)", qty_of(p, "GW-N004") == 10)
check("Increase disabled at the limit", re.search(r'aspNetDisabled[^>]*btn_tang|btn_tang[^>]*aspNetDisabled', p[p.index("Mã GW-N004"):]) is not None
      or 'class="stepper-btn aspNetDisabled"' in p[p.index("Mã GW-N004"):p.index("Mã GW-N004") + 3000])

# Refresh / phiên mới
s, h, p2 = cart(op)
check("Cart survives reload in the same session", "GW-N004" in p2 and "GW-R001" in p2)
s, h, p3 = cart(session())
check("New browser session has its own empty cart", "Giỏ hàng đang trống" in p3)

# CSRF
f = hidden(p)
f["gemworld_csrf"] = "x" * len(f.get("gemworld_csrf", "x"))
targets = re.findall(r"__doPostBack\('([^']+btn_xoa)'", p)
f["__EVENTTARGET"] = targets[0]
s, h, pe = req(op, "/GioHang.aspx", f)
check("Cart POST with forged CSRF token -> 403 page", s == 403 and "Biểu mẫu đã hết hạn" in pe, s)
s, h, p = cart(op)
check("Cart unchanged after rejected POST", "GW-N004" in p and "GW-R001" in p)

# Giá đổi
sql("UPDATE SAN_PHAM SET Gia = 2600000 WHERE Ma='GW-N004'")
s, h, p = cart(op)
check("Price change is flagged with old price", "Giá của một số sản phẩm đã thay đổi" in p and "Trước đây 2.450.000đ" in p)
check("Checkout blocked until new price accepted", not dat_hang_mo(p) and "Đồng ý giá mới" in p)
check("Totals use new SQL price (10 x 2.600.000)", "26.000.000đ" in p)
f = hidden(p)
f[re.search(r'name="([^"]*btn_dongygia)"', p).group(1)] = "x"
s, h, _ = req(op, "/GioHang.aspx", f)
s, h, p = cart(op)
check("After accepting, notice gone and checkout enabled", "đã thay đổi" not in p and dat_hang_mo(p))

# Tồn giảm dưới số trong giỏ
sql("UPDATE SAN_PHAM SET TonVatLy = 4 WHERE Ma='GW-N004'")
s, h, p = cart(op)
check("Quantity reduced to available stock with notice", qty_of(p, "GW-N004") == 4 and "đã giảm từ 10" in p)

# Hết hàng / ngừng bán
sql("UPDATE SAN_PHAM SET TonVatLy = 0 WHERE Ma='GW-N004'")
s, h, p = cart(op)
check("Out-of-stock line flagged and checkout blocked", "Đã hết hàng" in p and not dat_hang_mo(p))
check("Out-of-stock line excluded from subtotal", "46.030.000đ" in p)
sql("UPDATE SAN_PHAM SET TonVatLy = 12, TrangThai='an' WHERE Ma='GW-N004'")
s, h, p = cart(op)
check("Hidden product flagged as no longer sold", "Ngừng bán" in p)
s, h, _ = postback(op, p, "btn_xoa", "GW-N004")
s, h, p = cart(op)
check("Remove deletes the line", "GW-N004" not in p and "GW-R001" in p)

# Xóa hết
f = hidden(p)
f["__EVENTTARGET"] = re.search(r"__doPostBack\('([^']*btn_xoahet)'", p).group(1)
f["__EVENTARGUMENT"] = ""
s, h, _ = req(op, "/GioHang.aspx", f)
s, h, p = cart(op)
check("Clear all empties the cart", "Giỏ hàng đang trống" in p and 'class="cart-count"' not in p)

# Trả dữ liệu
sql("UPDATE SAN_PHAM SET Gia=2450000, TonVatLy=12, TrangThai='hien_thi' WHERE Ma='GW-N004'")
after = sql("SELECT Ma + ':' + CAST(Gia AS varchar) + ':' + CAST(TonVatLy AS varchar) + ':' + TrangThai FROM SAN_PHAM WHERE Ma IN ('GW-N004','GW-B002','GW-D004') ORDER BY Ma")
check("Test data restored", after == orig, after.replace("\n", " "))
check("Cart never changed stock reservations", sql("SELECT SUM(SoLuongGiu) FROM SAN_PHAM") == giu_truoc)

print("\n%d/%d passed" % (sum(results), len(results)))
