"""Kiểm thử F09: trang Liên hệ, thông tin cửa hàng từ SQL, kênh chỉ hiện khi đã cấu hình, điều hướng và trang lỗi.

Chạy: python tests/http/kiem-tra-lien-he.py
Script tạm sửa/xóa dòng THONG_TIN_CUA_HANG rồi trả lại như cũ; khởi động lại website để xóa bộ đệm 5 phút.
"""
import html, http.cookiejar, os, re, subprocess, sys, time, urllib.parse, urllib.request

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
GOC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEB = os.path.join(GOC, "src", "GemWorld.Web")
results = []


def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + (" — " + info if info else ""))


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def session():
    jar = http.cookiejar.CookieJar()
    return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar), NoRedirect)


def req(op, path, data=None):
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    try:
        r = op.open(BASE + path, body, timeout=60)
        return r.status, r.headers, r.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.headers, e.read().decode("utf-8", "replace")


def sql(q):
    r = csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-f", "65001", "-d", "GemWorld", "-b", "-h-1", "-W",
                        "-Q", "SET NOCOUNT ON;" + q], capture_output=True)
    if r.returncode != 0:
        raise RuntimeError("sqlcmd: " + (r.stdout + r.stderr).decode("utf-8", "replace").strip())
    return r.stdout.decode("utf-8", "replace").strip()


def khoi_dong_lai():
    os.utime(os.path.join(WEB, "Web.config"))
    time.sleep(2)
    for _ in range(30):
        try:
            urllib.request.urlopen(BASE + "/", timeout=30).read()
            return
        except Exception:
            time.sleep(1)


def chu(p):
    """Chữ của trang đã giải mã entity, gom khoảng trắng."""
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", p)))


def footer(p):
    m = re.search(r'<footer class="site-footer">(.*?)</footer>', p, re.S)
    return m.group(1) if m else ""


dem_goc = sql("SELECT COUNT(*) FROM dbo.THONG_TIN_CUA_HANG")
ban_goc = sql("SELECT DiaChi + '|' + DienThoai + '|' + GioMoCua + '|' + ISNULL(Email,'') + '|' + ISNULL(Zalo,'') + '|' "
              "+ ISNULL(FacebookUrl,'') + '|' + ISNULL(BanDoUrl,'') FROM dbo.THONG_TIN_CUA_HANG WHERE Id = 1")
check("Store info row exists (script 028)", dem_goc == "1", dem_goc)
goc = ban_goc.split("|")


def tra_lai():
    def q(v):
        return "NULL" if v == "" else "N'" + v.replace("'", "''") + "'"
    sql("IF NOT EXISTS (SELECT 1 FROM dbo.THONG_TIN_CUA_HANG WHERE Id = 1) "
        "INSERT dbo.THONG_TIN_CUA_HANG (Id, DiaChi, DienThoai, GioMoCua) VALUES (1, N'x', '0', N'x'); "
        "UPDATE dbo.THONG_TIN_CUA_HANG SET DiaChi = " + q(goc[0]) + ", DienThoai = " + q(goc[1]) + ", GioMoCua = " + q(goc[2])
        + ", Email = " + q(goc[3]) + ", Zalo = " + q(goc[4]) + ", FacebookUrl = " + q(goc[5]) + ", BanDoUrl = " + q(goc[6])
        + " WHERE Id = 1")


khoi_dong_lai()
op = session()
try:
    # ---------- F09.01 Trang liên hệ ----------
    s, h, p = req(op, "/LienHe.aspx")
    t = chu(p)
    check("Contact page opens", s == 200 and "Liên hệ GemWorld" in t, str(s))
    check("Shows address, phone, opening hours from SQL", goc[0] in t and goc[1] in t and goc[2] in t)
    check("Phone link uses international tel: format", 'href="tel:+84962392723"' in p)
    check("Menu marks Liên hệ as current page", re.search(r'href="/LienHe.aspx" aria-current="page"', p) is not None)
    check("States honestly that the website does not take messages", "Website chưa nhận lời nhắn trực tuyến" in t)
    check("No message form (no textarea / text inputs besides search)",
          "<textarea" not in p and not re.search(r'<input[^>]+type="(?:text|email|tel)"', p))
    check("Unconfigured channels hidden (no mailto, Zalo, Facebook, map)",
          "mailto:" not in p and "zalo.me" not in p and "facebook.com" not in p and "Xem bản đồ" not in t)
    check("Meta description mentions address and phone", re.search(r'<meta name="description" content="Liên hệ GemWorld tại ' + re.escape(goc[0]), p) is not None)
    check("Contact page has breadcrumb back to home", 'class="breadcrumb"' in p and 'href="/Default.aspx">Trang chủ' in p)

    # Kênh đã cấu hình thì hiện, giá trị độc hại được mã hóa.
    sql("UPDATE dbo.THONG_TIN_CUA_HANG SET Email = N'lienhe@cuahang.example', Zalo = '0962392723', "
        "FacebookUrl = 'https://www.facebook.com/gemworld.example', BanDoUrl = 'https://maps.example/ha-long', "
        "DiaChi = N'<script>alert(1)</script> Hạ Long' WHERE Id = 1")
    khoi_dong_lai()
    s, h, p = req(op, "/LienHe.aspx")
    t = chu(p)
    check("Configured email shown on contact page and footer",
          'href="mailto:lienhe@cuahang.example"' in p and "mailto:lienhe@cuahang.example" in footer(p))
    check("Configured Zalo shown", 'href="https://zalo.me/0962392723"' in p)
    check("Configured Facebook and map shown", "https://www.facebook.com/gemworld.example" in p and "https://maps.example/ha-long" in p)
    check("Channel status lists configured channels", "điện thoại, Zalo, email, Facebook và trực tiếp tại cửa hàng" in t, t[t.find("GemWorld nhận"):][:140])
    check("Store values are HTML-encoded (no script injection)", "<script>alert(1)</script>" not in p and "&lt;script&gt;alert(1)&lt;/script&gt;" in p)
    s, h, p = req(op, "/")
    check("Home footer also encodes store values", "<script>alert(1)</script>" not in p and "&lt;script&gt;" in footer(p))

    # Không có thông tin: trang báo lỗi tạm thời, các trang khác vẫn chạy và không bịa số.
    sql("DELETE dbo.THONG_TIN_CUA_HANG WHERE Id = 1")
    khoi_dong_lai()
    s, h, p = req(op, "/LienHe.aspx")
    check("Missing store info -> contact page 503 with retry message", s == 503 and "Thông tin liên hệ tạm thời chưa tải được" in chu(p), str(s))
    s, h, p = req(op, "/SanPham.aspx")
    check("Catalog still works without store info; no empty tel: links", s == 200 and 'href="tel:"' not in p and "Tư vấn:" not in chu(p), str(s))
    s, h, p = req(op, "/khongco.aspx")
    check("Error page without phone has no dangling 'hoặc gọi'", s == 404 and "hoặc gọi" not in chu(p) and re.search(r"Liên hệ cửa hàng\s*\.", chu(p)) is not None, str(s))
finally:
    tra_lai()
    khoi_dong_lai()

check("Store info restored", sql("SELECT DiaChi + '|' + DienThoai + '|' + GioMoCua + '|' + ISNULL(Email,'') + '|' + ISNULL(Zalo,'') + '|' "
                                 "+ ISNULL(FacebookUrl,'') + '|' + ISNULL(BanDoUrl,'') FROM dbo.THONG_TIN_CUA_HANG WHERE Id = 1") == ban_goc)

# ---------- F09.02 Điều hướng ----------
op = session()
trang = ["/", "/SanPham.aspx", "/SanPham.aspx?danhmuc=nhan", "/ChiTietSanPham.aspx?ma=GW-N001", "/GioHang.aspx", "/LienHe.aspx"]
lien_ket = set()
for u in trang:
    s, h, p = req(op, u)
    check("Page " + u + " opens", s == 200, str(s))
    check("Page " + u + " has no admin link", "/Admin" not in p)
    co_tra_cuu = os.path.exists(os.path.join(WEB, "TraCuuDonHang.aspx"))
    check("Page " + u + " links order lookup only if the page exists", ("TraCuuDonHang.aspx" in p) == co_tra_cuu)
    check("Page " + u + " has mobile call shortcut in menu", 'class="nav-call"><a href="tel:+84962392723"' in p)
    for m in re.finditer(r'href="(/[^"#]*)"', p):
        lien_ket.add(html.unescape(m.group(1)))

hong = []
for u in sorted(lien_ket):
    if u.startswith("/WebResource.axd") or u.startswith("/ScriptResource.axd"):
        continue
    s, h, _ = req(op, u)
    if s >= 400:
        hong.append(u + " " + str(s))
check("No broken internal links on customer pages (%d links)" % len(lien_ket), not hong, ", ".join(hong))

# Giỏ có hàng trước F04: nút gọi đặt hàng thay cho trang đặt hàng chưa có.
s, h, p = req(op, "/ChiTietSanPham.aspx?ma=GW-N002")
f = {}
for m in re.finditer(r'<input[^>]+type="hidden"[^>]*>', p):
    n = re.search(r'name="([^"]+)"', m.group(0))
    v = re.search(r'value="([^"]*)"', m.group(0))
    if n:
        f[n.group(1)] = html.unescape(v.group(1) if v else "")
f[re.search(r'name="([^"]*btn_themgio)"', p).group(1)] = "Thêm vào giỏ hàng"
req(op, "/ChiTietSanPham.aspx?ma=GW-N002", f)
s, h, p = req(op, "/GioHang.aspx")
co_dat_hang = os.path.exists(os.path.join(WEB, "DatHang.aspx"))
if co_dat_hang:
    check("Cart links to checkout page (F04 present)", 'href="/DatHang.aspx"' in p)
else:
    check("Cart offers phone ordering instead of a missing checkout page",
          'href="/DatHang.aspx"' not in p and "Gọi đặt hàng 0962 392 723" in chu(p) and 'href="tel:+84962392723"' in p)

# ---------- Trang lỗi ----------
for u, mo_ta in [("/khongco.aspx", "missing .aspx"), ("/khongco.html", "missing static file"), ("/Content/khongco.css", "missing asset")]:
    s, h, p = req(op, u)
    t = chu(p)
    check("404 for " + mo_ta + " uses store error page", s == 404 and "Không tìm thấy trang" in t and "GemWorld" in t, str(s))
s, h, p = req(op, "/khongco.html")
check("Error page offers home, catalog and contact",
      'href="/Default.aspx">Về trang chủ' in p and 'href="/SanPham.aspx">Xem bảng giá' in p and 'href="/LienHe.aspx">Liên hệ cửa hàng' in p)
s, h, p = req(op, "/ChiTietSanPham.aspx?ma=KHONG-CO")
check("Unknown product returns 404 with catalog link", s == 404 and 'href="/SanPham.aspx"' in p, str(s))

print()
print("%d/%d passed" % (sum(1 for _, ok in results if ok), len(results)))
sys.exit(0 if all(ok for _, ok in results) else 1)
