"""Kiểm thử xác thực/phân quyền GemWorld F02 trên IIS Express localhost:8089."""
import html, http.cookiejar, json, re, subprocess, sys, urllib.parse, urllib.request

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
CRED = json.load(open(sys.argv[1], encoding="utf-8"))
PW = {t["ten_dang_nhap"]: t["mat_khau"] for t in CRED["tai_khoan"]}
results = []


def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + (" — " + info if info else ""))


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def session():
    jar = http.cookiejar.CookieJar()
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar), NoRedirect)
    return op, jar


def req(op, path, data=None):
    if data is not None:
        data = {IDMAP.get(k, k): v for k, v in data.items()}
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    try:
        r = op.open(BASE + path, body, timeout=30)
        return r.status, r.headers, html.unescape(r.read().decode("utf-8", "replace"))
    except urllib.error.HTTPError as e:
        return e.code, e.headers, html.unescape(e.read().decode("utf-8", "replace"))


IDMAP = {}


def fields(page):
    for m in re.finditer(r'<(?:input|select|textarea)[^>]*>', page):
        i = re.search(r'id="([^"]+)"', m.group(0))
        n = re.search(r'name="([^"]+)"', m.group(0))
        if i and n:
            IDMAP[i.group(1)] = n.group(1)
    out = {}
    for m in re.finditer(r'<input[^>]+type="hidden"[^>]*>', page):
        n = re.search(r'name="([^"]+)"', m.group(0))
        v = re.search(r'value="([^"]*)"', m.group(0))
        if n:
            out[n.group(1)] = html.unescape(v.group(1) if v else "")
    return out


def login(op, user, pw, ret=""):
    path = "/Admin/DangNhap.aspx" + ("?ReturnUrl=" + urllib.parse.quote(ret) if ret else "")
    s, h, p = req(op, path)
    f = fields(p)
    f.update({"txt_tendangnhap": user, "txt_matkhau": pw, "btn_dangnhap": "Đăng nhập"})
    return req(op, path, f)


def sql(q):
    return csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-d", "GemWorld", "-b", "-h-1", "-W", "-Q", "SET NOCOUNT ON;" + q],
                          capture_output=True, text=True).stdout.strip()


# 1. Chưa đăng nhập vào quản trị -> về trang đăng nhập
op, jar = session()
s, h, _ = req(op, "/Admin/Default.aspx")
check("Anonymous /Admin/Default.aspx redirects to login", s == 302 and "/Admin/DangNhap.aspx?ReturnUrl=" in h.get("Location", ""), str(s) + " " + h.get("Location", ""))
s, h, _ = req(op, "/admin/default.aspx")
check("Lowercase /admin redirects to canonical /Admin", s == 301 and h.get("Location", "").startswith("/Admin/"), h.get("Location", ""))
s, h, _ = req(op, "/Admin/HoSo.aspx")
check("Anonymous profile page redirects to login", s == 302 and "DangNhap" in h.get("Location", ""))

# 2. Sai mật khẩu, tên không tồn tại -> cùng một thông báo chung
s, h, p = login(op, "quanly", "sai-mat-khau-123")
s2, h2, p2 = login(op, "khong-ton-tai", "sai-mat-khau-123")
generic = "Tên đăng nhập hoặc mật khẩu không đúng."
check("Wrong password shows generic error", s == 200 and generic in p)
check("Unknown user shows the same generic error", s2 == 200 and generic in p2)
check("No auth cookie after failed login", not any(c.name == ".GemWorld.Auth" and c.value for c in jar))

# 3. Đăng nhập admin, quay lại ReturnUrl, cookie gắn /Admin
op, jar = session()
s, h, _ = login(op, "QuanLy ", PW["quanly"], "/Admin/HoSo.aspx")
check("Admin login (case/space-insensitive username) redirects to ReturnUrl", s == 302 and h.get("Location") == "/Admin/HoSo.aspx", str(s) + " " + str(h.get("Location")))
auth = [c for c in jar if c.name == ".GemWorld.Auth"]
check("Auth cookie path is /Admin and HttpOnly", len(auth) == 1 and auth[0].path == "/Admin" and auth[0].has_nonstandard_attr("HttpOnly"), str([(c.path) for c in auth]))
s, h, p = req(op, "/Admin/Default.aspx")
check("Admin dashboard opens with name", s == 200 and "Nguyễn Minh Anh" in p)
check("Admin sees Accounts menu link", 'href="/Admin/TaiKhoan.aspx"' in p)
check("Admin pages are no-store", "no-store" in h.get("Cache-Control", ""), h.get("Cache-Control", ""))
s, h, p = req(op, "/")
check("Customer home does not reveal admin session", s == 200 and "Nguyễn Minh Anh" not in p and "/Admin/" not in p)
s, h, _ = login(op, "quanly", PW["quanly"])
s, h, _ = req(op, "/Admin/DangNhap.aspx")
check("Logged-in admin opening login page goes to dashboard", s == 302 and h.get("Location") == "/Admin/Default.aspx")

# 4. Open redirect bị chặn
op2, _ = session()
s, h, _ = login(op2, "quanly", PW["quanly"], "http://evil.example/x")
check("External ReturnUrl ignored", s == 302 and h.get("Location") == "/Admin/Default.aspx", str(h.get("Location")))
s, h, _ = login(op2, "quanly", PW["quanly"], "/Admin//evil.example")
s, h, _ = req(op2, "/Admin/DangNhap.aspx?ReturnUrl=%2F%2Fevil.example")
check("Protocol-relative ReturnUrl ignored", s == 302 and h.get("Location") == "/Admin/Default.aspx", str(h.get("Location")))

# 5. Nhân viên: menu Tài khoản bị khóa, URL trực tiếp bị 403
ops, jars = session()
s, h, _ = login(ops, "nhanvien", PW["nhanvien"])
s, h, p = req(ops, "/Admin/Default.aspx")
check("Staff dashboard opens", s == 200 and "Trần Thu Hà" in p)
check("Staff sees Accounts as locked, no link", 'href="/Admin/TaiKhoan.aspx"' not in p and "is-locked" in p)
for path in ["/Admin/TaiKhoan.aspx", "/Admin/TaiKhoanSua.aspx?id=1", "/Admin/DanhMucSua.aspx", "/Admin/NhatKy.aspx"]:
    s, h, p = req(ops, path)
    check("Staff direct URL " + path + " -> 403", s == 403 and "không có quyền" in p, str(s))
s, h, p = req(ops, "/Admin/TaiKhoan.aspx", {"x": "1"})
check("Staff POST to admin-only page -> 403", s == 403, str(s))
s, h, p = req(op, "/Admin/TaiKhoan.aspx")
check("Admin passes guard for Accounts page (F06)", s == 200 and "Tài khoản" in html.unescape(p), str(s))

# 6. CSRF
s, h, p = req(ops, "/Admin/DangXuat.aspx", {"gemworld_csrf": "sai"})
check("Logout POST with wrong CSRF token -> 403", s == 403, str(s))
s, h, p = req(ops, "/Admin/HoSo.aspx")
check("Session still valid after rejected CSRF", s == 200)
s, h, p = req(ops, "/Admin/HoSo.aspx")
f = fields(p)
f.update({"txt_hoten": "Trần Thu Hà", "txt_email": "", "txt_dienthoai": "", "btn_luu": "Lưu thay đổi"})
f_bad = dict(f)
f_bad["gemworld_csrf"] = "x" * len(f.get("gemworld_csrf", "x"))
s, h, p = req(ops, "/Admin/HoSo.aspx", f_bad)
check("Profile POST with forged CSRF -> 403", s == 403, str(s))

# 7. Hồ sơ: lưu, kiểm tra lỗi trường, ghi nhật ký
s, h, p = req(ops, "/Admin/HoSo.aspx")
f = fields(p)
f.update({"txt_hoten": "Trần Thu Hà", "txt_email": "email-sai", "txt_dienthoai": "12", "btn_luu": "Lưu thay đổi"})
s, h, p = req(ops, "/Admin/HoSo.aspx", f)
check("Invalid email/phone shows field errors", s == 200 and "Email chưa đúng định dạng." in p and "Số điện thoại gồm 9 đến 14 chữ số." in p)
f = fields(p)
f.update({"txt_hoten": "Trần Thu Hà", "txt_email": "ha.tran@gemworld.vn", "txt_dienthoai": "0962 392 723", "btn_luu": "Lưu thay đổi"})
s, h, p = req(ops, "/Admin/HoSo.aspx", f)
check("Valid profile saves and redirects", s == 302 and "daluu=1" in h.get("Location", ""))
check("Profile stored in DB", sql("SELECT Email + '|' + DienThoai FROM TAI_KHOAN WHERE TenDangNhap='nhanvien'") == "ha.tran@gemworld.vn|0962392723")
check("Profile change logged", sql("SELECT COUNT(*) FROM NHAT_KY_HE_THONG WHERE HanhDong='sua_ho_so'") != "0")

# 8. Đổi mật khẩu: phiên khác mất hiệu lực, phiên hiện tại giữ
other, _ = session()
login(other, "nhanvien", PW["nhanvien"])
s, h, _ = req(other, "/Admin/Default.aspx")
check("Second staff session active before password change", s == 200)
new_pw = PW["nhanvien"] + "-moi"
s, h, p = req(ops, "/Admin/DoiMatKhau.aspx")
f = fields(p)
f.update({"txt_matkhaucu": "sai-cu-123456", "txt_matkhaumoi": new_pw, "txt_nhaplai": new_pw, "btn_doi": "Đổi mật khẩu"})
s, h, p = req(ops, "/Admin/DoiMatKhau.aspx", f)
check("Wrong current password rejected", s == 200 and "Mật khẩu hiện tại không đúng." in p)
f = fields(p)
f.update({"txt_matkhaucu": PW["nhanvien"], "txt_matkhaumoi": "ngan", "txt_nhaplai": "ngan", "btn_doi": "Đổi mật khẩu"})
s, h, p = req(ops, "/Admin/DoiMatKhau.aspx", f)
check("Short new password rejected", s == 200 and "ít nhất 10 ký tự" in p)
f = fields(p)
f.update({"txt_matkhaucu": PW["nhanvien"], "txt_matkhaumoi": new_pw, "txt_nhaplai": new_pw, "btn_doi": "Đổi mật khẩu"})
s, h, p = req(ops, "/Admin/DoiMatKhau.aspx", f)
check("Password changed", s == 302 and "dadoi=1" in h.get("Location", ""), str(s))
s, h, _ = req(ops, "/Admin/Default.aspx")
check("Current session keeps working after password change", s == 200, str(s))
s, h, _ = req(other, "/Admin/Default.aspx")
check("Other session revoked after password change", s == 302 and "DangNhap" in h.get("Location", ""), str(s))
s, h, _ = login(session()[0], "nhanvien", PW["nhanvien"])
check("Old password no longer works", s == 200)
# đổi lại mật khẩu cũ để file tài khoản thử vẫn đúng
s, h, p = req(ops, "/Admin/DoiMatKhau.aspx")
f = fields(p)
f.update({"txt_matkhaucu": new_pw, "txt_matkhaumoi": PW["nhanvien"], "txt_nhaplai": PW["nhanvien"], "btn_doi": "Đổi mật khẩu"})
s, h, p = req(ops, "/Admin/DoiMatKhau.aspx", f)
check("Password restored for test file", s == 302)

# 9. Khóa tài khoản: phiên đang mở bị thu hồi, đăng nhập báo khóa
lk, _ = session()
login(lk, "nhanvien", PW["nhanvien"])
sql("UPDATE TAI_KHOAN SET HoatDong=0, PhienBanXacThuc=PhienBanXacThuc+1 WHERE TenDangNhap='nhanvien'")
s, h, _ = req(lk, "/Admin/Default.aspx")
check("Locked account session revoked on next request", s == 302 and "DangNhap" in h.get("Location", ""))
s, h, p = login(session()[0], "nhanvien", PW["nhanvien"])
check("Locked account cannot log in (clear message)", s == 200 and "đang bị khóa" in p)
sql("UPDATE TAI_KHOAN SET HoatDong=1 WHERE TenDangNhap='nhanvien'")

# 10. Đăng xuất bằng POST + token đúng
s, h, p = req(op, "/Admin/Default.aspx")
token = re.search(r'name="gemworld_csrf" value="([^"]+)"', p).group(1)
s, h, _ = req(op, "/Admin/DangXuat.aspx")
check("GET logout only shows confirmation", s == 200)
s, h, _ = req(op, "/Admin/Default.aspx")
check("Still logged in after GET logout page", s == 200)
s, h, _ = req(op, "/Admin/DangXuat.aspx", {"gemworld_csrf": html.unescape(token)})
check("POST logout redirects to login", s == 302 and "dangxuat=1" in h.get("Location", ""), str(s))
s, h, _ = req(op, "/Admin/Default.aspx")
check("After logout admin area requires login", s == 302 and "DangNhap" in h.get("Location", ""))
check("Login/logout written to log", sql("SELECT COUNT(*) FROM NHAT_KY_HE_THONG WHERE HanhDong IN ('dang_nhap','dang_xuat')") not in ("", "0"))

# 11. Giới hạn thử: tài khoản ảo, lượt 11 bị chặn
rl, _ = session()
msgs = [login(rl, "thu-gioi-han", "sai-mat-khau-123")[2] for _ in range(11)]
check("10 tries allowed then blocked for that username", all(generic in m for m in msgs[:10]) and "quá nhiều lần" in msgs[10])

# 12. Khách vẫn ẩn danh
for path in ["/", "/SanPham.aspx", "/ChiTietSanPham.aspx?ma=GW-N001"]:
    s, h, p = req(session()[0], path)
    check("Customer page " + path + " open without login", s == 200 and "DangNhap" not in p)

print("\n%d/%d passed" % (sum(1 for _, ok in results if ok), len(results)))
