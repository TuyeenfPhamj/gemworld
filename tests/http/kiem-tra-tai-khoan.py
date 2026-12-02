"""Kiểm thử F06: quản trị tài khoản — danh sách, thêm/sửa/vai trò, mật khẩu, khóa/lưu trữ/xóa, admin cuối, thu hồi phiên.

Chạy: python tests/http/kiem-tra-tai-khoan.py scripts/tai-khoan-thu.local.json
Tạo các tài khoản thử tên bắt đầu bằng "kt."; cuối bài xóa chúng (kèm nhật ký liên quan) và trả lại ma trận quyền.
"""
import html, http.cookiejar, json, os, re, subprocess, sys, threading, time, urllib.parse, urllib.request, uuid

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

sys.stdout.reconfigure(encoding="utf-8")
BASE = "http://localhost:8089"
GOC = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEB = os.path.join(GOC, "src", "GemWorld.Web")
PW = {t["ten_dang_nhap"]: t["mat_khau"] for t in json.load(open(sys.argv[1], encoding="utf-8"))["tai_khoan"]}
MK_THU = "Mat-khau-kiem-thu-2026"
results = []


def check(name, ok, info=""):
    results.append((name, ok))
    print(("PASS " if ok else "FAIL ") + name + (" — " + str(info) if info not in ("", None) else ""))


def sql_rows(q):
    r = csdl.chay(["sqlcmd", "-S", "localhost", "-E", "-C", "-I", "-f", "65001", "-d", "GemWorld", "-b", "-h-1", "-W",
                        "-s", "|", "-Q", "SET NOCOUNT ON;" + q], capture_output=True)
    if r.returncode != 0:
        raise RuntimeError("sqlcmd: " + (r.stdout + r.stderr).decode("utf-8", "replace").strip())
    return [l.split("|") for l in r.stdout.decode("utf-8", "replace").splitlines() if l.strip()]


def sql(q):
    rows = sql_rows(q)
    return rows[0][0] if rows else ""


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


def login(user, pw):
    op = session()
    s, h, p = req(op, "/Admin/DangNhap.aspx")
    f = hidden(p)
    f.update({"txt_tendangnhap": user, "txt_matkhau": pw, "btn_dangnhap": "Đăng nhập"})
    s, h, p = req(op, "/Admin/DangNhap.aspx", f)
    return op, s == 302, p


def con_dang_nhap(op):
    s, h, _ = req(op, "/Admin/HoSo.aspx")
    return s == 200


def khoi_dong_lai():
    os.utime(os.path.join(WEB, "Web.config"))
    time.sleep(2)
    for _ in range(30):
        try:
            urllib.request.urlopen(BASE + "/", timeout=30).read()
            return
        except Exception:
            time.sleep(1)


def id_tk(ten):
    v = sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = '%s'" % ten)
    return int(v) if v else None


def rv(i):
    return sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.TAI_KHOAN WHERE Id = %d" % i)


def trang_thai_sql(i, hanh_dong, nguoi):
    return sql("EXEC dbo.sp_QuanTriTaiKhoan_DatTrangThai @Id = %d, @RowVersion = %s, @HanhDong = '%s', @NguoiId = %d" % (i, rv(i), hanh_dong, nguoi))


def tao_form(op, ten, ho_ten, vai_tro="staff", mk=MK_THU, nhap_lai=None):
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx")
    f = hidden(p)
    f.update({"txt_tendangnhap": ten, "txt_hoten": ho_ten, "txt_email": "", "txt_dienthoai": "", "ddl_vaitro": vai_tro,
              "txt_matkhau": mk, "txt_nhaplai": mk if nhap_lai is None else nhap_lai, "btn_luu": "Tạo tài khoản"})
    return req(op, "/Admin/TaiKhoanSua.aspx", f)


ADMIN = id_tk("quanly")
STAFF = id_tk("nhanvien")
GOC_TK = sql_rows("SELECT TenDangNhap, VaiTro, CAST(HoatDong AS int), CAST(DaLuuTru AS int) FROM dbo.TAI_KHOAN WHERE Id IN (%d, %d) ORDER BY Id" % (ADMIN, STAFF))
MOC_NK = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.NHAT_KY_HE_THONG"))
# Quản trị viên khác (vd. quocbao của bộ demo F10) được tạm khóa trong ca "admin cuối" rồi mở lại ở finally.
KHAC_ADMIN = ""
khoi_dong_lai()

try:
    # ---------- Quyền truy cập (KT08) ----------
    s, h, _ = req(session(), "/Admin/TaiKhoan.aspx")
    check("Anonymous account list redirects to login", s == 302 and "DangNhap" in h.get("Location", ""), s)
    op_nv, ok, _ = login("nhanvien", PW["nhanvien"])
    s1, _, _ = req(op_nv, "/Admin/TaiKhoan.aspx")
    s2, _, _ = req(op_nv, "/Admin/TaiKhoanSua.aspx?id=%d" % ADMIN)
    s3, _, _ = req(op_nv, "/Admin/TaiKhoanSua.aspx?id=%d" % ADMIN, {"btn_xoa": "Xóa tài khoản", "x": "1"})
    check("Staff gets 403 on list, edit page and direct POST", (s1, s2, s3) == (403, 403, 403), (s1, s2, s3))
    check("KT08 staff calling delete/lock procedures directly is refused",
          sql("EXEC dbo.sp_QuanTriTaiKhoan_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (ADMIN, rv(ADMIN), STAFF)) == "khong_co_quyen"
          and trang_thai_sql(ADMIN, "khoa", STAFF) == "khong_co_quyen")
    check("Staff cannot raise own role through the procedure",
          sql("EXEC dbo.sp_QuanTriTaiKhoan_CapNhat @Id = %d, @RowVersion = %s, @HoTen = N'x', @VaiTro = 'admin', @NguoiId = %d" % (STAFF, rv(STAFF), STAFF)) == "khong_co_quyen"
          and sql("SELECT VaiTro FROM dbo.TAI_KHOAN WHERE Id = %d" % STAFF) == "staff")

    # ---------- Danh sách ----------
    op, ok, _ = login("quanly", PW["quanly"])
    s, h, p = req(op, "/Admin/TaiKhoan.aspx")
    check("Admin list opens with both accounts", s == 200 and "quanly" in p and "nhanvien" in p, s)
    check("List never shows password hashes", re.search(r"\$2[aby]\$\d\d\$", p) is None and "$2" not in chu(p))
    s, h, p = req(op, "/Admin/TaiKhoan.aspx?q=nhanvien")
    check("Search filters by username", "nhanvien" in chu(p) and "quanly" not in chu(p).replace("quanly@", ""))
    s, h, p = req(op, "/Admin/TaiKhoan.aspx?vaitro=admin")
    check("Role filter shows only admins", "Quản trị viên" in chu(p) and "Trần Thu Hà" not in chu(p))
    s, h, p = req(op, "/Admin/TaiKhoan.aspx?q=%25")
    check("Search is literal ('%' matches nothing, no error)", s == 200 and "Không có tài khoản nào khớp bộ lọc" in chu(p))

    # ---------- Thêm ----------
    s, h, p = tao_form(op, "quanly", "Trùng Tên")
    check("Duplicate username refused", s == 200 and "đã có người dùng" in chu(p))
    s, h, p = tao_form(op, "kt.yeu", "Mật Khẩu Yếu", mk="ngan")
    check("Weak password refused, nothing created", s == 200 and "ít nhất 10 ký tự" in chu(p) and id_tk("kt.yeu") is None)
    s, h, p = tao_form(op, "KT.NhanVien ", "Nhân Viên Kiểm Thử")
    nv = id_tk("kt.nhanvien")
    check("Create staff (username normalised) redirects to edit page", s == 302 and nv is not None and "ok=tao" in h.get("Location", ""), s)
    bam = sql("SELECT MatKhauBam FROM dbo.TAI_KHOAN WHERE Id = %d" % nv)
    check("Password stored as BCrypt hash, never plaintext", bam.startswith("$2") and MK_THU not in bam)
    check("Creation audited", sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'tao_tai_khoan' AND DoiTuongId = '%d'" % nv) == "1")

    # ---------- Đổi vai trò thu hồi phiên ----------
    op_kt, ok, _ = login("kt.nhanvien", MK_THU)
    check("New staff can log in", ok and con_dang_nhap(op_kt))
    s, h, p = req(op_kt, "/Admin/TaiKhoan.aspx")
    check("New staff has no access to accounts", s == 403, s)
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv)
    f = hidden(p)
    f.update({"txt_tendangnhap": "kt.nhanvien", "txt_hoten": "Nhân Viên Lên Quản Trị", "txt_email": "", "txt_dienthoai": "",
              "ddl_vaitro": "admin", "btn_luu": "Lưu thay đổi"})
    form_cu = dict(f)
    s, h, _ = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv, f)
    check("Admin promotes staff to admin", s == 302 and sql("SELECT VaiTro FROM dbo.TAI_KHOAN WHERE Id = %d" % nv) == "admin", s)
    check("Role change revokes the open session at next request", not con_dang_nhap(op_kt))
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv, form_cu)
    check("Saving a stale form -> conflict message", s == 200 and "vừa được người khác cập nhật" in chu(p))

    # ---------- Đặt lại mật khẩu ----------
    op_kt, ok, _ = login("kt.nhanvien", MK_THU)
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv)
    f = hidden(p)
    f.update({"txt_matkhaudat": "Mat-khau-moi-kiem-thu", "txt_nhaplaidat": "Mat-khau-moi-kiem-thu", "btn_datmatkhau": "Đặt lại mật khẩu"})
    s, h, _ = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv, f)
    check("Admin resets another account's password", s == 302 and "ok=matkhau" in h.get("Location", ""), s)
    check("Reset revokes the open session", not con_dang_nhap(op_kt))
    check("Old password no longer works, new one does", not login("kt.nhanvien", MK_THU)[1] and login("kt.nhanvien", "Mat-khau-moi-kiem-thu")[1])
    check("Password reset audited without hash", sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'dat_lai_mat_khau' AND DoiTuongId = '%d' "
                                                       "AND Truoc IS NULL AND Sau IS NULL" % nv) == "1")

    # ---------- Khóa / mở ----------
    op_kt, ok, _ = login("kt.nhanvien", "Mat-khau-moi-kiem-thu")
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv)
    f = hidden(p)
    f["btn_khoa"] = "Khóa tài khoản"
    s, h, _ = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv, f)
    check("Lock account", s == 302 and sql("SELECT CAST(HoatDong AS int) FROM dbo.TAI_KHOAN WHERE Id = %d" % nv) == "0", s)
    check("Lock revokes session and blocks login", not con_dang_nhap(op_kt) and "đang bị khóa" in chu(login("kt.nhanvien", "Mat-khau-moi-kiem-thu")[2]))
    check("Locking an already locked account -> invalid", trang_thai_sql(nv, "khoa", ADMIN) == "khong_hop_le")
    check("Unlock account", trang_thai_sql(nv, "mo", ADMIN) == "thanh_cong" and login("kt.nhanvien", "Mat-khau-moi-kiem-thu")[1])

    # ---------- Xóa / lưu trữ ----------
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nv)
    check("Account with history shows no delete button", 'id="btn_xoa"' not in p and "không xóa được" in chu(p))
    check("Deleting an account with history is refused (co_lich_su)",
          sql("EXEC dbo.sp_QuanTriTaiKhoan_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (nv, rv(nv), ADMIN)) == "co_lich_su")
    check("Archive account with history", trang_thai_sql(nv, "luu_tru", ADMIN) == "thanh_cong")
    s, h, p = req(op, "/Admin/TaiKhoan.aspx")
    s2, h2, p2 = req(op, "/Admin/TaiKhoan.aspx?trangthai=luu_tru")
    check("Archived account hidden from default list, shown in archive filter", "kt.nhanvien" not in p and "kt.nhanvien" in p2)
    check("Archived account cannot log in", not login("kt.nhanvien", "Mat-khau-moi-kiem-thu")[1])
    check("Restore keeps account locked until unlocked",
          trang_thai_sql(nv, "khoi_phuc", ADMIN) == "thanh_cong" and sql("SELECT CAST(HoatDong AS int) FROM dbo.TAI_KHOAN WHERE Id = %d" % nv) == "0")

    s, h, p = tao_form(op, "kt.taonham", "Tài Khoản Tạo Nhầm")
    nham = id_tk("kt.taonham")
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nham)
    check("Fresh account without history shows delete button", 'id="btn_xoa"' in p)
    f = hidden(p)
    f["btn_xoa"] = "Xóa tài khoản"
    s, h, _ = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % nham, f)
    check("Delete test account without history", s == 302 and "daxoa=1" in h.get("Location", "") and id_tk("kt.taonham") is None, s)
    check("Deletion audited", sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'xoa_tai_khoan' AND DoiTuongId = '%d'" % nham) == "1")

    # ---------- Tự thao tác lên chính mình ----------
    s, h, p = req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % ADMIN)
    check("Own account page hides status/password actions and locks role",
          "Đây là tài khoản của bạn" in chu(p) and 'id="btn_khoa"' not in p and 'id="btn_datmatkhau"' not in p and 'disabled="disabled"' in p)
    f = hidden(p)
    f.update({"txt_tendangnhap": "quanly", "txt_hoten": GOC_TK[0][0] and sql("SELECT HoTen FROM dbo.TAI_KHOAN WHERE Id = %d" % ADMIN),
              "txt_email": sql("SELECT ISNULL(Email, '') FROM dbo.TAI_KHOAN WHERE Id = %d" % ADMIN), "txt_dienthoai": "",
              "ddl_vaitro": "staff", "btn_luu": "Lưu thay đổi"})
    req(op, "/Admin/TaiKhoanSua.aspx?id=%d" % ADMIN, f)
    check("Forged POST cannot demote yourself", sql("SELECT VaiTro FROM dbo.TAI_KHOAN WHERE Id = %d" % ADMIN) == "admin")
    check("Procedures refuse self lock/delete/password reset",
          trang_thai_sql(ADMIN, "khoa", ADMIN) == "tu_thao_tac"
          and sql("EXEC dbo.sp_QuanTriTaiKhoan_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (ADMIN, rv(ADMIN), ADMIN)) == "tu_thao_tac"
          and sql("EXEC dbo.sp_QuanTriTaiKhoan_DatMatKhau @Id = %d, @MatKhauBam = '%s', @NguoiId = %d" % (ADMIN, "$2" + "x" * 58, ADMIN)) == "tu_thao_tac")

    # ---------- Admin cuối và thao tác đồng thời ----------
    tao_form(op, "kt.admin1", "Quản Trị Thử Một", vai_tro="admin")
    tao_form(op, "kt.admin2", "Quản Trị Thử Hai", vai_tro="admin")
    a1, a2 = id_tk("kt.admin1"), id_tk("kt.admin2")
    ket_qua = {}
    def khoa_cheo(nguoi, muc_tieu):
        ket_qua[nguoi] = trang_thai_sql(muc_tieu, "khoa", nguoi)
    luong = [threading.Thread(target=khoa_cheo, args=(a1, a2)), threading.Thread(target=khoa_cheo, args=(a2, a1))]
    [x.start() for x in luong]
    [x.join() for x in luong]
    hoat_dong = int(sql("SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE Id IN (%d, %d) AND HoatDong = 1" % (a1, a2)))
    check("Two admins locking each other at once: exactly one succeeds, one admin stays active",
          sorted(ket_qua.values()) == ["khong_co_quyen", "thanh_cong"] and hoat_dong == 1, ket_qua)
    trang_thai_sql(a1, "khoa", ADMIN) if sql("SELECT CAST(HoatDong AS int) FROM dbo.TAI_KHOAN WHERE Id = %d" % a1) == "1" else None
    trang_thai_sql(a2, "khoa", ADMIN) if sql("SELECT CAST(HoatDong AS int) FROM dbo.TAI_KHOAN WHERE Id = %d" % a2) == "1" else None

    # Cấp tạm quyền quản lý tài khoản cho staff để thử hạ/khóa/xóa quản trị viên hoạt động cuối cùng.
    sql("INSERT dbo.VAI_TRO_QUYEN (VaiTro, QuyenMa) SELECT 'staff', 'taikhoan.quanly' WHERE NOT EXISTS "
        "(SELECT 1 FROM dbo.VAI_TRO_QUYEN WHERE VaiTro = 'staff' AND QuyenMa = 'taikhoan.quanly')")
    KHAC_ADMIN = sql("SELECT ISNULL(STRING_AGG(CONVERT(varchar(10), Id), ','), '') FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' "
                     "AND HoatDong = 1 AND DaLuuTru = 0 AND Id <> %d AND TenDangNhap NOT LIKE 'kt.%%'" % ADMIN)
    if KHAC_ADMIN:
        sql("UPDATE dbo.TAI_KHOAN SET HoatDong = 0 WHERE Id IN (%s)" % KHAC_ADMIN)
    so_admin = sql("SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE VaiTro = 'admin' AND HoatDong = 1 AND DaLuuTru = 0")
    r1 = trang_thai_sql(ADMIN, "khoa", STAFF)
    r2 = sql("EXEC dbo.sp_QuanTriTaiKhoan_CapNhat @Id = %d, @RowVersion = %s, @HoTen = N'%s', @VaiTro = 'staff', @NguoiId = %d"
             % (ADMIN, rv(ADMIN), sql("SELECT HoTen FROM dbo.TAI_KHOAN WHERE Id = %d" % ADMIN), STAFF))
    r3 = trang_thai_sql(ADMIN, "luu_tru", STAFF)
    check("Last active admin cannot be locked, demoted or archived (admin_cuoi)",
          so_admin == "1" and (r1, r2, r3) == ("admin_cuoi", "admin_cuoi", "admin_cuoi")
          and sql("SELECT VaiTro + ':' + CAST(HoatDong AS varchar) FROM dbo.TAI_KHOAN WHERE Id = %d" % ADMIN) == "admin:1", (so_admin, r1, r2, r3))
finally:
    if KHAC_ADMIN:
        sql("UPDATE dbo.TAI_KHOAN SET HoatDong = 1 WHERE Id IN (%s)" % KHAC_ADMIN)
    sql("DELETE dbo.VAI_TRO_QUYEN WHERE VaiTro = 'staff' AND QuyenMa = 'taikhoan.quanly'")
    sql("SET XACT_ABORT ON; BEGIN TRAN; "
        "DELETE dbo.NHAT_KY_HE_THONG WHERE NguoiId IN (SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap LIKE 'kt.%'); "
        "DELETE dbo.NHAT_KY_HE_THONG WHERE Id > " + str(MOC_NK) + " AND LoaiDoiTuong = 'tai_khoan'; "
        "DELETE dbo.TAI_KHOAN WHERE TenDangNhap LIKE 'kt.%'; COMMIT;")
    for ten, vai_tro, hoat_dong, luu_tru in GOC_TK:
        sql("UPDATE dbo.TAI_KHOAN SET VaiTro = '%s', HoatDong = %s, DaLuuTru = %s WHERE TenDangNhap = '%s'" % (vai_tro, hoat_dong, luu_tru, ten))
    khoi_dong_lai()

check("Test data restored (test accounts removed, matrix and original accounts unchanged)",
      sql("SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE TenDangNhap LIKE 'kt.%'") == "0"
      and sql("SELECT COUNT(*) FROM dbo.VAI_TRO_QUYEN WHERE VaiTro = 'staff' AND QuyenMa = 'taikhoan.quanly'") == "0"
      and sql_rows("SELECT TenDangNhap, VaiTro, CAST(HoatDong AS int), CAST(DaLuuTru AS int) FROM dbo.TAI_KHOAN WHERE Id IN (%d, %d) ORDER BY Id" % (ADMIN, STAFF)) == GOC_TK)

print()
print("%d/%d passed" % (sum(1 for _, ok in results if ok), len(results)))
sys.exit(0 if all(ok for _, ok in results) else 1)
