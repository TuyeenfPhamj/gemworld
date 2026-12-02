"""Kiểm thử v1.1 (BS01–BS03): FreeTextBox soạn mô tả, lọc HTML, phân quyền và DAO qua SqlDataAccess.

Chạy: python tests/http/kiem-tra-thu-vien.py scripts/tai-khoan-thu.local.json
Script tạm sửa mô tả của một sản phẩm và tạm gỡ quyền sanpham.sua của vai trò staff, rồi trả lại như cũ.
"""
import base64, hashlib, html, http.cookiejar, json, os, re, subprocess, sys, time, urllib.parse, urllib.request

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
GOC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEB = os.path.join(GOC, "src", "GemWorld.Web")
CRED = json.load(open(sys.argv[1], encoding="utf-8"))
PW = {t["ten_dang_nhap"]: t["mat_khau"] for t in CRED["tai_khoan"]}
MA_SP = "GW-D004"
results = []


def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + (" — " + info if info else ""))


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


def session():
    jar = http.cookiejar.CookieJar()
    return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar), NoRedirect), jar


TEN_TRUONG = {}   # id phần tử → name khi post (master page đổi name thành ctl00$...)


def req(op, path, data=None):
    """Trả (mã, header, HTML thô). Không giải mã entity: kiểm tra mã độc phải nhìn đúng chuỗi trình duyệt nhận."""
    if data is not None:
        data = {TEN_TRUONG.get(k, k): v for k, v in data.items()}
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    try:
        r = op.open(BASE + path, body, timeout=60)
        return r.status, r.headers, r.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.headers, e.read().decode("utf-8", "replace")


def hidden(page):
    for m in re.finditer(r'<(?:input|select|textarea)[^>]*>', page):
        i = re.search(r'id="([^"]+)"', m.group(0))
        n = re.search(r'name="([^"]+)"', m.group(0))
        if i and n:
            TEN_TRUONG[i.group(1)] = n.group(1)
    out = {}
    for m in re.finditer(r'<input[^>]+type="hidden"[^>]*>', page):
        n = re.search(r'name="([^"]+)"', m.group(0))
        v = re.search(r'value="([^"]*)"', m.group(0))
        if n:
            out[n.group(1)] = html.unescape(v.group(1) if v else "")
    return out


def login(op, user):
    s, h, p = req(op, "/Admin/DangNhap.aspx")
    f = hidden(p)
    f.update({"txt_tendangnhap": user, "txt_matkhau": PW[user], "btn_dangnhap": "Đăng nhập"})
    s, h, p = req(op, "/Admin/DangNhap.aspx", f)
    return s == 302


def sql(q, dai=False):
    """Chạy truy vấn, trả ô đầu. dai=True cho giá trị dài (-y 0 không đi cùng -h: bỏ dòng tiêu đề, lấy dòng cuối)."""
    tuy_chon = ["-y", "0"] if dai else ["-h-1", "-W"]
    r = csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-f", "65001", "-d", "GemWorld", "-b"] + tuy_chon +
                       ["-Q", "SET NOCOUNT ON;" + q], capture_output=True)
    if r.returncode != 0:
        raise RuntimeError("sqlcmd: " + (r.stdout + r.stderr).decode("utf-8", "replace").strip())
    dong = [d.strip() for d in r.stdout.decode("utf-8", "replace").splitlines() if d.strip()]
    if dai:
        dong = [d for d in dong if set(d) != {"-"}][-1:]
    return dong[0] if dong else ""


def mo_ta():
    """Mô tả hiện tại, đọc dạng base64 UTF-16 để không phụ thuộc bảng mã console."""
    b64 = sql("SELECT CAST(N'' AS xml).value('xs:base64Binary(sql:column(''b''))', 'varchar(max)') FROM "
              "(SELECT CAST(MoTa AS varbinary(max)) AS b FROM dbo.SAN_PHAM WHERE Ma = '" + MA_SP + "') x", dai=True)
    return base64.b64decode(b64).decode("utf-16-le")


def dat_mo_ta(noi_dung):
    b64 = base64.b64encode(noi_dung.encode("utf-16-le")).decode()
    sql("UPDATE dbo.SAN_PHAM SET MoTa = CAST(CAST(N'' AS xml).value('xs:base64Binary(''" + b64 + "'')', 'varbinary(max)') AS nvarchar(4000)) "
        "WHERE Ma = '" + MA_SP + "'")


def khoi_dong_lai():
    """Đổi giờ sửa Web.config để IIS Express nạp lại ứng dụng (xóa bộ đệm quyền, bộ đếm đăng nhập, Session)."""
    os.utime(os.path.join(WEB, "Web.config"))
    time.sleep(2)
    for _ in range(30):
        try:
            urllib.request.urlopen(BASE + "/", timeout=30).read()
            return
        except Exception:
            time.sleep(1)


def prose(page):
    m = re.search(r'<div class="prose">(.*?)</div>\s*</section>', page, re.S)
    return m.group(1) if m else ""


sp_id = sql("SELECT Id FROM dbo.SAN_PHAM WHERE Ma = '" + MA_SP + "'")
mo_ta_goc = mo_ta()
khoi_dong_lai()

try:
    # ---------- BS03: DAO đi qua SqlDataAccess ----------
    app_code = os.path.join(WEB, "App_Code")
    nguon = {}
    for thu_muc, _, tep in os.walk(WEB):
        if os.sep + "Bin" in thu_muc or os.sep + "obj" in thu_muc:
            continue
        for t in tep:
            if t.endswith(".cs"):
                nguon[os.path.relpath(os.path.join(thu_muc, t), WEB)] = open(os.path.join(thu_muc, t), encoding="utf-8-sig").read()
    tho = [k for k, v in nguon.items() if re.search(r"new SqlCommand|SqlDataAdapter|\.ExecuteReader\(|\.ExecuteNonQuery\(|\.ExecuteScalar\(", v)
           and not re.search(r"SqlDataAccess\.Execute", v)]
    check("BS03 no direct SqlCommand/DataAdapter/Execute* outside SqlDataAccess", not tho, ", ".join(tho))
    ket_noi = [k for k, v in nguon.items() if "new SqlConnection(" in v and not k.endswith("DAO_CoSo.cs")]
    check("BS03 SqlConnection only created in DAO_CoSo (transaction helper)", not ket_noi, ", ".join(ket_noi))
    co_so = nguon[os.path.join("App_Code", "DAO_CoSo.cs")]
    check("BS03 DAO_CoSo uses SqlDataAccess.ExecuteDataset/NonQuery/Scalar",
          all(x in co_so for x in ["using DataAccess;", "SqlDataAccess.ExecuteDataset(", "SqlDataAccess.ExecuteNonQuery(", "SqlDataAccess.ExecuteScalar("]))
    check("BS03 DAO_CoSo uses StoredProcedure and SqlTransaction overloads",
          "CommandType.StoredProcedure" in co_so and "SqlDataAccess.ExecuteDataset(giaoDich" in co_so and "BeginTransaction()" in co_so)
    dao = [k for k, v in nguon.items() if re.search(r"class DAO_\w+", v) and not k.endswith("DAO_CoSo.cs")]
    check("BS03 every DAO inherits DAO_CoSo", dao and all(re.search(r"class DAO_\w+ : DAO_CoSo", nguon[k]) for k in dao), ", ".join(dao))
    for dll in ["SqlDataAccess.dll", "FreeTextBox.dll"]:
        lib = os.path.join(GOC, "lib", dll)
        refresh = open(os.path.join(WEB, "Bin", dll + ".refresh"), encoding="utf-8").read().strip()
        check("BS03 Bin/" + dll + ".refresh points to lib", refresh == "..\\..\\lib\\" + dll, refresh)
        bin_dll = os.path.join(WEB, "Bin", dll)
        same = os.path.exists(bin_dll) and hashlib.sha256(open(bin_dll, "rb").read()).digest() == hashlib.sha256(open(lib, "rb").read()).digest()
        check("BS03 Bin/" + dll + " identical to lib copy (SHA-256)", same)
    s, _, p = req(session()[0], "/ChiTietSanPham.aspx?ma=" + MA_SP)
    check("BS03 customer pages read through SqlDataAccess (detail page 200)", s == 200 and MA_SP in p, str(s))

    # ---------- BS02: chưa đăng nhập ----------
    anon, _ = session()
    s, h, _ = req(anon, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    check("BS02 anonymous editor URL redirects to login", s == 302 and "DangNhap" in h.get("Location", ""), str(s))

    # ---------- BS01: admin mở trình soạn thảo ----------
    op, _ = session()
    check("Admin login", login(op, "quanly"))
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    check("BS01 editor page opens", s == 200, str(s))
    check("BS01 FreeTextBox renders toolbar for modern browser", 'id="ftb_mota_toolbarArea"' in p and "FTB_FreeTextBox" in p)
    check("BS01 FreeTextBox design iframe + posted textarea", 'id="ftb_mota_designEditor"' in p and 'name="ftb_mota"' in p)
    check("BS01 compatibility shim and editor CSS loaded", "ftb-tuong-thich.js" in p and "ftb-noidung.css" in p)
    check("BS01 toolbar limited (no image/HTML mode buttons)", "insertimage" not in p.lower() and "ftb_mota_HtmlModeTab" not in p)
    form_cu = hidden(p)

    gui = ('<P><STRONG>Bảo hành</STRONG> trọn đời phần đá</P><p><ul><li>Kiểm định kèm giấy chứng nhận</li><li>Đổi size miễn phí 30 ngày</li></ul></p>'
           '<script>alert(1)</script><img src=x onerror=alert(2)><a href="javascript:alert(3)">x</a>'
           '<a href="https://example.com/huong-dan-do-size" onclick="alert(4)" target="_blank">Hướng dẫn đo size</a>'
           '<p style="color:red" onmouseover="alert(5)">Màu chữ bị bỏ</p><iframe src="https://example.com"></iframe>')
    mong_doi = ('<p><strong>Bảo hành</strong> trọn đời phần đá</p><ul><li>Kiểm định kèm giấy chứng nhận</li><li>Đổi size miễn phí 30 ngày</li></ul>'
                'x<a href="https://example.com/huong-dan-do-size" rel="nofollow noopener noreferrer">Hướng dẫn đo size</a><p>Màu chữ bị bỏ</p>')
    f = dict(form_cu)
    f.update({"ftb_mota": gui, "btn_luu": "Lưu mô tả"})
    s, h, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id, f)
    check("BS01 save with HTML in editor passes request validation and redirects (PRG)",
          s == 302 and h.get("Location", "").endswith("id=" + sp_id + "&daluu=1"), str(s) + " " + h.get("Location", ""))
    luu = mo_ta()
    check("BS01/BS02 stored HTML is filtered, Vietnamese kept", luu == mong_doi, luu)
    nhat_ky = sql("SELECT TOP 1 HanhDong + '|' + LoaiDoiTuong + '|' + DoiTuongId FROM dbo.NHAT_KY_HE_THONG ORDER BY Id DESC")
    check("BS01 audit log entry written", nhat_ky == "sua_mo_ta|san_pham|" + sp_id, nhat_ky)

    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id + "&daluu=1")
    check("BS01 reopen shows saved message and content", s == 200 and "Đã lưu mô tả" in p and "Kiểm định kèm giấy chứng nhận" in html.unescape(p))

    s, _, p = req(session()[0], "/ChiTietSanPham.aspx?ma=" + MA_SP)
    ps = prose(p)
    check("BS01 customer page renders formatting", "<strong>Bảo hành</strong>" in ps and "<li>Đổi size miễn phí 30 ngày</li>" in ps, ps[:200])
    check("BS02 customer page has no script/handlers/javascript: links",
          ps and not re.search(r"<script|onerror|onclick|onmouseover|javascript:|<iframe|style=", ps, re.I), ps)
    check("BS02 meta description is plain text", re.search(r'<meta name="description" content="Bảo hành trọn đời phần đá', p) is not None)

    # Dữ liệu cũ sửa tay trong SQL vẫn được lọc khi hiển thị.
    dat_mo_ta('<p>Cũ</p><script>alert("sql")</script><a href="javascript:alert(1)" onclick="x">l</a>')
    s, _, p = req(session()[0], "/ChiTietSanPham.aspx?ma=" + MA_SP)
    ps = prose(p)
    check("BS02 unsafe HTML inserted directly in SQL is filtered on display", ps == "<p>Cũ</p>l", ps)

    # Ghi đè đồng thời: form cũ mang RowVersion cũ.
    truoc = mo_ta()
    f = dict(form_cu)
    f.update({"ftb_mota": "<p>Bản cũ</p>", "btn_luu": "Lưu mô tả"})
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id, f)
    check("BS01 stale form is rejected (RowVersion)", s == 200 and "vừa được người khác cập nhật" in html.unescape(p) and mo_ta() == truoc)

    # Vượt độ dài sau khi lọc.
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    f = hidden(p)
    f.update({"ftb_mota": "<p>" + "Đá quý " * 700 + "</p>", "btn_luu": "Lưu mô tả"})
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id, f)
    check("BS01 over-length description rejected with message", s == 200 and "tối đa 4.000" in html.unescape(p) and mo_ta() == truoc)

    # CSRF và request validation ở ô khác.
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    f = hidden(p)
    f.pop("gemworld_csrf", None)
    f.update({"ftb_mota": "<p>Không token</p>", "btn_luu": "Lưu mô tả"})
    s, _, _ = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id, f)
    check("BS02 POST without CSRF token -> 403, not saved", s == 403 and mo_ta() == truoc, str(s))
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    f = hidden(p)
    f.update({"ftb_mota": "<p>ok</p>", "ddl_sanpham": "<script>x</script>", "btn_luu": "Lưu mô tả"})
    s, _, p = req(op, "/Admin/MoTaSanPham.aspx?id=" + sp_id, f)
    check("BS02 HTML in other fields still blocked by request validation (400)", s == 400 and "ký tự không được phép" in html.unescape(p) and mo_ta() == truoc, str(s))

    # ---------- BS02: quyền ----------
    st, _ = session()
    check("Staff login", login(st, "nhanvien"))
    s, _, p = req(st, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    check("BS02 staff with sanpham.sua can open editor", s == 200 and 'id="ftb_mota_toolbarArea"' in p, str(s))
    form_nv = hidden(p)

    sql("DELETE dbo.VAI_TRO_QUYEN WHERE VaiTro = 'staff' AND QuyenMa = 'sanpham.sua'")
    khoi_dong_lai()
    st, _ = session()
    login(st, "nhanvien")
    s, _, p = req(st, "/Admin/MoTaSanPham.aspx?id=" + sp_id)
    check("BS02 staff without sanpham.sua -> 403 on editor", s == 403, str(s))
    s, _, p = req(st, "/Admin/Default.aspx")
    check("BS02 staff without sanpham.sua gets no product editor link", 'href="/Admin/MoTaSanPham.aspx' not in p and 'href="/Admin/SanPhamSua.aspx' not in p)
    f = dict(form_nv)
    f.update({"ftb_mota": "<p>Nhân viên không có quyền</p>", "btn_luu": "Lưu mô tả"})
    s, _, _ = req(st, "/Admin/MoTaSanPham.aspx?id=" + sp_id, f)
    check("BS02 staff POST without permission -> 403, not saved", s == 403 and mo_ta() == truoc, str(s))
finally:
    sql("IF NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO_QUYEN WHERE VaiTro = 'staff' AND QuyenMa = 'sanpham.sua') "
        "INSERT dbo.VAI_TRO_QUYEN (VaiTro, QuyenMa) VALUES ('staff', 'sanpham.sua')")
    dat_mo_ta(mo_ta_goc)
    khoi_dong_lai()

check("Test data restored (description, staff permission)",
      mo_ta() == mo_ta_goc and sql("SELECT COUNT(*) FROM dbo.VAI_TRO_QUYEN WHERE VaiTro = 'staff' AND QuyenMa = 'sanpham.sua'") == "1")

print()
print("%d/%d passed" % (sum(1 for _, ok in results if ok), len(results)))
sys.exit(0 if all(ok for _, ok in results) else 1)
