"""Kiểm thử F05: quản trị danh mục, sản phẩm, ảnh tải lên, tồn kho và bảng điều khiển.

Chạy: python tests/http/kiem-tra-catalog-quan-tri.py scripts/tai-khoan-thu.local.json
Cần Pillow để tạo ảnh thử. Tạo danh mục mã "kt-*" và sản phẩm mã "KT-*"; cuối bài xóa chúng (ảnh, sổ kho, nhật ký).
"""
import html, http.cookiejar, io, json, os, re, subprocess, sys, time, urllib.parse, urllib.request, uuid

import csdl  # sqlcmd đọc tiếng Việt qua tệp UTF-8, không qua pipe

from PIL import Image, ImageDraw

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


def gui(op, path, data=None, files=None):
    """GET, POST urlencoded, hoặc POST multipart khi có files = [(id_truong, ten_tep, bytes, kieu)]."""
    headers = {}
    body = None
    if data is not None or files:
        data = {TEN.get(k, k): v for k, v in (data or {}).items()}
        if files:
            ranh = "----gw" + uuid.uuid4().hex
            phan = []
            for k, v in data.items():
                phan.append(("--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n%s\r\n" % (ranh, k, v)).encode("utf-8"))
            for truong, ten, noi_dung, kieu in files:
                phan.append(("--%s\r\nContent-Disposition: form-data; name=\"%s\"; filename=\"%s\"\r\nContent-Type: %s\r\n\r\n"
                             % (ranh, TEN.get(truong, truong), ten, kieu)).encode("utf-8") + noi_dung + b"\r\n")
            phan.append(("--%s--\r\n" % ranh).encode())
            body = b"".join(phan)
            headers["Content-Type"] = "multipart/form-data; boundary=" + ranh
        else:
            body = urllib.parse.urlencode(data).encode()
    r = urllib.request.Request(BASE + path, body, headers)
    try:
        resp = op.open(r, timeout=120)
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


def anh(rong, cao, kieu="JPEG", trong_suot=False, mau=(30, 70, 160)):
    """Ảnh sản phẩm thử: nền trơn, một viên đá tròn lệch tâm."""
    img = Image.new("RGBA" if trong_suot else "RGB", (rong, cao), (0, 0, 0, 0) if trong_suot else (250, 249, 246))
    d = ImageDraw.Draw(img)
    r = min(rong, cao) // 5
    cx, cy = int(rong * 0.62), int(cao * 0.45)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=mau + ((255,) if trong_suot else ()))
    buf = io.BytesIO()
    img.save(buf, kieu, quality=92) if kieu == "JPEG" else img.save(buf, kieu)
    return buf.getvalue()


def form_sp(page, **thay):
    f = hidden(page)
    f.update({"txt_ten": "Nhẫn kiểm thử", "txt_ma": "KT-SP1", "ddl_danhmuc": str(DM_NHAN), "ddl_loaihang": "trang_suc",
              "txt_gia": "12.500.000", "ddl_trangthai": "nhap", "txt_tonbandau": "5", "txt_kieudang": "Nhẫn solitaire",
              "txt_chatlieu": "Vàng trắng 14K", "txt_hamluong": "58,5%", "txt_kichco": "Ni 12", "ddl_loaida": str(LD_SAPPHIRE),
              "txt_carat": "0,50", "txt_kichthuoc": "", "txt_hinhdang": "Tròn", "txt_nguongoc": "", "txt_xuly": "", "txt_chungthu": "",
              "btn_luu": "Tạo sản phẩm"})
    f.update(thay)
    return f


def sp_id(ma):
    v = sql("SELECT Id FROM dbo.SAN_PHAM WHERE Ma = '%s'" % ma)
    return int(v) if v else None


def rv_sp(i):
    return sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.SAN_PHAM WHERE Id = %d" % i)


ADMIN = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'quanly'"))
STAFF = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'nhanvien'"))
DM_NHAN = int(sql("SELECT Id FROM dbo.DANH_MUC WHERE Ma = 'nhan'"))
LD_SAPPHIRE = int(sql("SELECT Id FROM dbo.LOAI_DA WHERE Ma = 'sapphire'"))
MOC_NK = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.NHAT_KY_HE_THONG"))
khoi_dong_lai()

try:
    op_nv = login("nhanvien")
    op = login("quanly")

    # ================= Danh mục =================
    s, h, p = gui(op_nv, "/Admin/DanhMuc.aspx")
    check("Staff can list categories but has no add/edit links", s == 200 and "Nhẫn" in chu(p) and "DanhMucSua.aspx" not in p, s)
    s1, _, _ = gui(op_nv, "/Admin/DanhMucSua.aspx?id=%d" % DM_NHAN)
    s2, _, _ = gui(op_nv, "/Admin/DanhMucSua.aspx", {"x": "1"})
    check("Staff gets 403 on category edit page and POST", (s1, s2) == (403, 403), (s1, s2))

    s, h, p = gui(op, "/Admin/DanhMucSua.aspx")
    f = hidden(p)
    f.update({"txt_ten": "Kiểm thử", "txt_ma": "nhan", "txt_mota": "", "txt_thutu": "9", "chk_hoatdong": "on", "btn_luu": "Thêm danh mục"})
    s, h, p = gui(op, "/Admin/DanhMucSua.aspx", f)
    check("Duplicate category code refused", s == 200 and "Mã này đã được dùng" in chu(p))
    f.update({"txt_ma": "Kiểm Thử"})
    s, h, p = gui(op, "/Admin/DanhMucSua.aspx", f)
    check("Invalid category code refused (server-side validator)", s == 200 and sql("SELECT COUNT(*) FROM dbo.DANH_MUC WHERE Ten = N'Kiểm thử'") == "0")
    f.update({"txt_ma": "KT-Thu", "txt_mota": "Danh mục tạo để kiểm thử"})
    s, h, p = gui(op, "/Admin/DanhMucSua.aspx", f)
    dm_thu = sql("SELECT Id FROM dbo.DANH_MUC WHERE Ma = 'kt-thu'")
    check("Create category (code lower-cased) redirects to edit page", s == 302 and dm_thu != "" and "ok=tao" in h.get("Location", ""), s)
    dm_thu = int(dm_thu)
    rv_dm = sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.DANH_MUC WHERE Id = %d" % dm_thu)
    s, h, p = gui(op, "/Admin/DanhMucSua.aspx?id=%d" % dm_thu)
    form_cu = hidden(p)
    f = dict(form_cu)
    f.update({"txt_ten": "Kiểm thử đã sửa", "txt_ma": "kt-thu", "txt_mota": "", "txt_thutu": "9", "btn_luu": "Lưu thay đổi"})
    s, h, _ = gui(op, "/Admin/DanhMucSua.aspx?id=%d" % dm_thu, f)
    check("Edit category (turn off: unchecked)", s == 302 and sql("SELECT Ten + ':' + CAST(HoatDong AS varchar) FROM dbo.DANH_MUC WHERE Id = %d" % dm_thu) == "Kiểm thử đã sửa:0")
    f = dict(form_cu)
    f.update({"txt_ten": "Ghi đè", "txt_ma": "kt-thu", "txt_mota": "", "txt_thutu": "1", "btn_luu": "Lưu thay đổi"})
    s, h, p = gui(op, "/Admin/DanhMucSua.aspx?id=%d" % dm_thu, f)
    check("Stale category form -> conflict", s == 200 and "vừa được người khác cập nhật" in chu(p))
    check("Deleting a category with products is refused (co_san_pham)",
          sql("EXEC dbo.sp_QuanTriDanhMuc_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (
              DM_NHAN, sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.DANH_MUC WHERE Id = %d" % DM_NHAN), ADMIN)) == "co_san_pham")
    check("Staff cannot delete categories via procedure",
          sql("EXEC dbo.sp_QuanTriDanhMuc_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (
              dm_thu, sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.DANH_MUC WHERE Id = %d" % dm_thu), STAFF)) == "khong_co_quyen")
    s, h, p = gui(op, "/Admin/DanhMucSua.aspx?id=%d" % dm_thu)
    f = hidden(p)
    f["btn_xoa"] = "Xóa danh mục"
    s, h, _ = gui(op, "/Admin/DanhMucSua.aspx?id=%d" % dm_thu, f)
    check("Delete empty test category", s == 302 and "daxoa=1" in h.get("Location", "") and sql("SELECT COUNT(*) FROM dbo.DANH_MUC WHERE Id = %d" % dm_thu) == "0", s)

    # ================= Sản phẩm =================
    s, h, p = gui(op_nv, "/Admin/SanPham.aspx")
    check("Staff can list products", s == 200 and "GW-N001" in p, s)
    s, h, p = gui(op, "/Admin/SanPham.aspx?q=%25")
    check("Product search is literal ('%' matches nothing)", s == 200 and "Không có sản phẩm nào khớp bộ lọc" in chu(p))
    s, h, p = gui(op, "/Admin/SanPham.aspx?tonkho=het")
    check("Out-of-stock filter lists only products with 0 sellable", s == 200 and "GW-N003" in p and "GW-N001" not in p)

    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx")
    trang_tao = p
    check("Create form does not offer 'Đang bán' (no images yet) nor archive for staff",
          s == 200 and 'value="hien_thi"' not in p and 'value="luu_tru"' not in p, s)
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx", form_sp(trang_tao, txt_ten="", txt_gia="-5"))
    check("KT01 empty name / bad price refused", s == 200 and sp_id("KT-SP1") is None)
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx", form_sp(trang_tao, txt_ma="GW-N001"))
    check("KT01 duplicate product code refused", s == 200 and "Mã này đã được dùng" in chu(p))
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx", form_sp(trang_tao, ddl_loaihang="da_roi", ddl_loaida="", txt_carat=""))
    check("Loose stone without stone type/carat refused", s == 200 and "Đá rời cần chọn loại đá" in chu(p) and sp_id("KT-SP1") is None)
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx", form_sp(trang_tao))
    sp1 = sp_id("KT-SP1")
    check("Staff creates product (sanpham.them) as draft", s == 302 and sp1 is not None and "ok=tao" in h.get("Location", ""), s)
    r = sql_rows("SELECT CAST(Gia AS bigint), TonVatLy, SoLuongGiu, TrangThai, CONVERT(varchar(10), Carat) FROM dbo.SAN_PHAM WHERE Id = %d" % sp1)[0]
    check("Price parsed from '12.500.000', carat '0,50', stock 5, status draft", r == ["12500000", "5", "0", "nhap", "0.50"], r)
    check("Initial stock recorded as opening ledger entry",
          sql("SELECT COUNT(*) FROM dbo.BIEN_DONG_TON_KHO WHERE SanPhamId = %d AND Loai = 'dau_ky' AND ChenhLechTon = 5" % sp1) == "1")
    check("Publishing without 3 images is refused (thieu_anh)",
          sql("EXEC dbo.sp_QuanTriSanPham_Luu @Id = %d, @RowVersion = %s, @Ma = 'KT-SP1', @DanhMucId = %d, @Ten = N'x', @LoaiHang = 'trang_suc', "
              "@Gia = 1000, @TrangThai = 'hien_thi', @NguoiId = %d" % (sp1, rv_sp(sp1), DM_NHAN, ADMIN)) == "thieu_anh")
    check("Staff cannot archive (needs sanpham.xoa)",
          sql("EXEC dbo.sp_QuanTriSanPham_Luu @Id = %d, @RowVersion = %s, @Ma = 'KT-SP1', @DanhMucId = %d, @Ten = N'x', @LoaiHang = 'trang_suc', "
              "@Gia = 1000, @TrangThai = 'luu_tru', @NguoiId = %d" % (sp1, rv_sp(sp1), DM_NHAN, STAFF)) == "khong_co_quyen")

    # ---------- Ảnh tải lên ----------
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    f = hidden(p)
    f["btn_taianh"] = "Tải ảnh lên"
    tep_loi = [("fu_anh", "nho.jpg", anh(300, 300), "image/jpeg"),
               ("fu_anh", "gia.jpg", "đây không phải ảnh".encode("utf-8") * 50, "image/jpeg"),
               ("fu_anh", "lon.jpg", b"\xff\xd8\xff" + os.urandom(2 * 1024 * 1024 + 10), "image/jpeg"),
               ("fu_anh", "dong.gif", b"GIF89a" + b"\x00" * 100, "image/gif"),
               ("fu_anh", "nham-duoi.png", anh(800, 800), "image/png")]
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f, tep_loi)
    t = chu(p)
    check("Bad uploads rejected with a reason per file, nothing stored",
          s == 200 and "nho.jpg: Ảnh quá nhỏ" in t and "gia.jpg: Chỉ nhận ảnh JPEG" in t and "lon.jpg: ảnh lớn hơn 2 MB" in t
          and "dong.gif: Chỉ nhận ảnh JPEG" in t and "nham-duoi.png: Chỉ nhận ảnh JPEG" in t
          and sql("SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d" % sp1) == "0", t[t.find("Không tệp"):][:300])

    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    f = hidden(p)
    f["btn_taianh"] = "Tải ảnh lên"
    tot = [("fu_anh", "anh-1.jpg", anh(1600, 1200), "image/jpeg"),
           ("fu_anh", "anh-2.png", anh(900, 900, "PNG", trong_suot=True), "image/png"),
           ("fu_anh", "anh-3.jpg", anh(1200, 1600, mau=(160, 30, 60)), "image/jpeg")]
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f, tot)
    rows = sql_rows("SELECT ThuTu, CAST(LaAnhChinh AS int), Rong, Cao, KieuNoiDung, CAST(DATALENGTH(NoiDung) AS varchar) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d ORDER BY ThuTu" % sp1)
    check("Three valid uploads stored, PRG", s == 302 and len(rows) == 3, (s, len(rows)))
    check("Images normalised to 1200×1200 JPEG ≤ 2 MB, first is main",
          all(r[2:5] == ["1200", "1200", "image/jpeg"] and int(r[5]) <= 2097152 for r in rows) and [r[1] for r in rows] == ["1", "0", "0"], rows)
    id_anh = [int(x[0]) for x in sql_rows("SELECT Id FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d ORDER BY ThuTu" % sp1)]
    s_cong, _, _ = gui(session(), "/AnhSanPham.ashx?id=%d" % id_anh[1])
    check("Draft product images are not served publicly", s_cong == 404, s_cong)
    s_an, _, _ = gui(session(), "/Admin/Anh.ashx?id=%d" % id_anh[1])
    check("Admin image handler requires login", s_an == 302, s_an)
    # Ảnh PNG trong suốt: điểm góc phải sáng (nền trắng), không đen.
    r = op.open(BASE + "/Admin/Anh.ashx?id=%d" % id_anh[1]).read()
    goc = Image.open(io.BytesIO(r)).convert("RGB").getpixel((5, 5))
    check("Transparent PNG flattened on white (no black background)", min(goc) > 200, goc)
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    f = hidden(p)
    f["btn_taianh"] = "Tải ảnh lên"
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f, [("fu_anh", "lap.jpg", anh(1600, 1200), "image/jpeg")])
    check("Same picture uploaded again is detected", s == 200 and "ảnh này đã có trong sản phẩm" in chu(p))

    # ---------- Đăng bán và thao tác ảnh ----------
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    f = form_sp(p, ddl_trangthai="hien_thi", btn_luu="Lưu thay đổi", txt_gia="13500000")
    f.pop("txt_tonbandau", None)
    s, h, _ = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f)
    check("With 3 images the product can be published; price updated",
          s == 302 and sql("SELECT TrangThai + ':' + CAST(CAST(Gia AS bigint) AS varchar) FROM dbo.SAN_PHAM WHERE Id = %d" % sp1) == "hien_thi:13500000", s)
    s, h, p = gui(session(), "/ChiTietSanPham.aspx?ma=KT-SP1")
    check("Published product appears on the store with its images", s == 200 and "Nhẫn kiểm thử" in chu(p) and "AnhSanPham.ashx?id=%d" % id_anh[0] in p, s)
    check("Audit log records product edit", int(sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE HanhDong = 'sua_san_pham' AND DoiTuongId = 'KT-SP1'")) >= 1)

    thao = "EXEC dbo.sp_QuanTriAnh_ThaoTac @AnhId = %d, @HanhDong = '%s', @NguoiId = %d"
    check("Deleting below 3 images on a published product is refused", sql(thao % (id_anh[2], "xoa", STAFF)) == "thieu_anh")
    check("Move image 3 up", sql(thao % (id_anh[2], "len", STAFF)) == "thanh_cong"
          and sql("SELECT ThuTu FROM dbo.ANH_SAN_PHAM WHERE Id = %d" % id_anh[2]) == "2" and sql("SELECT ThuTu FROM dbo.ANH_SAN_PHAM WHERE Id = %d" % id_anh[1]) == "3")
    check("Moving the first image up is refused", sql(thao % (id_anh[0], "len", STAFF)) == "khong_hop_le")
    check("Set another image as main (only one main)", sql(thao % (id_anh[2], "chinh", STAFF)) == "thanh_cong"
          and sql("SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d AND LaAnhChinh = 1" % sp1) == "1"
          and sql("SELECT CAST(LaAnhChinh AS int) FROM dbo.ANH_SAN_PHAM WHERE Id = %d" % id_anh[2]) == "1")
    them = ("EXEC dbo.sp_QuanTriAnh_Them @SanPhamId = %d, @NoiDung = 0x%s, @KieuNoiDung = 'image/jpeg', @Rong = 1200, @Cao = 1200, "
            "@MaBam = '%s', @NguoiId = %d")
    ket_qua = [sql(them % (sp1, os.urandom(16).hex(), uuid.uuid4().hex + uuid.uuid4().hex, STAFF)) for _ in range(6)]
    check("Maximum 8 images per product (9th refused)", ket_qua == ["thanh_cong"] * 5 + ["du_anh"], ket_qua)
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    check("Upload box hidden when 8 images", 'id="fu_anh"' not in p and "8/8" in chu(p))
    chinh_cu = id_anh[2]
    check("Deleting the main image promotes the first image, order stays compact",
          sql(thao % (chinh_cu, "xoa", STAFF)) == "thanh_cong"
          and sql("SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d AND LaAnhChinh = 1 AND ThuTu = 1" % sp1) == "1"
          and sql("SELECT CAST(MAX(ThuTu) AS varchar) + '/' + CAST(COUNT(*) AS varchar) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d" % sp1) == "7/7")

    # ---------- Tồn kho qua hợp đồng F04 ----------
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    f = hidden(p)
    f.update({"ddl_huongton": "1", "txt_soluongton": "3", "txt_lydoton": "Nhập lô thử", "btn_dieuchinhton": "Ghi điều chỉnh"})
    s1, h1, _ = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f)
    s2, h2, _ = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f)
    check("Stock +3 via adjustment; replaying the same form does not add again",
          s1 == 302 and s2 == 302 and sql("SELECT TonVatLy FROM dbo.SAN_PHAM WHERE Id = %d" % sp1) == "8"
          and sql("SELECT COUNT(*) FROM dbo.BIEN_DONG_TON_KHO WHERE SanPhamId = %d AND Loai = 'dieu_chinh'" % sp1) == "1")
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1)   # trang mới: mã thao tác mới
    f = hidden(p)
    f.update({"ddl_huongton": "-1", "txt_soluongton": "9", "txt_lydoton": "Giảm quá tồn", "btn_dieuchinhton": "Ghi điều chỉnh"})
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f)
    check("Reducing below zero/held quantity refused", s == 200 and "Không điều chỉnh được" in chu(p) and sql("SELECT TonVatLy FROM dbo.SAN_PHAM WHERE Id = %d" % sp1) == "8")
    s, h, p = gui(op_nv, "/Admin/SanPhamSua.aspx?id=%d" % sp1, form_sp(p, btn_luu="Lưu thay đổi", ddl_trangthai="hien_thi", txt_gia="13500000"))
    check("Saving product fields never changes stock", sql("SELECT TonVatLy FROM dbo.SAN_PHAM WHERE Id = %d" % sp1) == "8")

    # ---------- Xóa / lưu trữ ----------
    s, h, p = gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    check("Product with stock/history has no delete button", 'id="btn_xoa"' not in p and "Chỉ xóa được sản phẩm nháp" in chu(p))
    check("Deleting product with history refused (co_lich_su)",
          sql("EXEC dbo.sp_QuanTriSanPham_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (sp1, rv_sp(sp1), ADMIN)) == "co_lich_su")
    s, h, p = gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp1)
    f = form_sp(p, btn_luu="Lưu thay đổi", ddl_trangthai="luu_tru", txt_gia="13500000")
    f.pop("txt_tonbandau", None)
    s, h, _ = gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp1, f)
    check("Admin archives product", s == 302 and sql("SELECT TrangThai FROM dbo.SAN_PHAM WHERE Id = %d" % sp1) == "luu_tru", s)
    s, h, p = gui(op, "/Admin/SanPham.aspx")
    s2, _, p2 = gui(session(), "/ChiTietSanPham.aspx?ma=KT-SP1")
    check("Archived product hidden from default list and from the store", "KT-SP1" not in p and s2 == 404, s2)

    s, h, p = gui(op, "/Admin/SanPhamSua.aspx")
    s, h, _ = gui(op, "/Admin/SanPhamSua.aspx", form_sp(p, txt_ma="KT-XOA", txt_ten="Sản phẩm tạo nhầm", txt_tonbandau="0"))
    sp2 = sp_id("KT-XOA")
    s, h, p = gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp2)
    f = hidden(p)
    f["btn_taianh"] = "Tải ảnh lên"
    gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp2, f, [("fu_anh", "x.jpg", anh(1000, 1000, mau=(20, 120, 60)), "image/jpeg")])
    s, h, p = gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp2)
    check("Draft with stock 0 and no history shows delete button", 'id="btn_xoa"' in p)
    check("Staff cannot delete products (procedure)",
          sql("EXEC dbo.sp_QuanTriSanPham_Xoa @Id = %d, @RowVersion = %s, @NguoiId = %d" % (sp2, rv_sp(sp2), STAFF)) == "khong_co_quyen")
    f = hidden(p)
    f["btn_xoa"] = "Xóa sản phẩm thử"
    s, h, _ = gui(op, "/Admin/SanPhamSua.aspx?id=%d" % sp2, f)
    check("Admin deletes test product together with its images",
          s == 302 and sp_id("KT-XOA") is None and sql("SELECT COUNT(*) FROM dbo.ANH_SAN_PHAM WHERE SanPhamId = %d" % sp2) == "0", s)

    # ================= Bảng điều khiển =================
    s, h, p = gui(op, "/Admin/Default.aspx")
    dang_ban = sql("SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE TrangThai = 'hien_thi'")
    sap_het = sql("SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE TrangThai = 'hien_thi' AND TonVatLy - SoLuongGiu BETWEEN 1 AND 3")
    t = chu(p)
    check("Dashboard shows live SQL counts", s == 200 and (dang_ban + " Đang bán trên cửa hàng") in t and (sap_het + " Sắp hết") in t, (dang_ban, sap_het))
    check("Dashboard links low-stock products to their edit page", "SanPhamSua.aspx?id=" in p)
    check("Sidebar: orders (F07) and reviews (F08) are real links, nothing left as 'Sắp có'",
          "Sắp có" not in t and 'href="/Admin/DanhGia.aspx"' in p and 'href="/Admin/DonHang.aspx"' in p)
finally:
    sql("SET XACT_ABORT ON; BEGIN TRAN; "
        "DELETE dbo.ANH_SAN_PHAM WHERE SanPhamId IN (SELECT Id FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-%'); "
        "DELETE dbo.BIEN_DONG_TON_KHO WHERE SanPhamId IN (SELECT Id FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-%'); "
        "DELETE dbo.SAN_PHAM WHERE Ma LIKE 'KT-%'; DELETE dbo.DANH_MUC WHERE Ma LIKE 'kt-%'; "
        "DELETE dbo.NHAT_KY_HE_THONG WHERE Id > " + str(MOC_NK) + " AND LoaiDoiTuong IN ('san_pham', 'danh_muc'); COMMIT;")
    khoi_dong_lai()

check("Test data removed and ledger still matches stock",
      sql("SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-%'") == "0" and sql("SELECT COUNT(*) FROM dbo.DANH_MUC WHERE Ma LIKE 'kt-%'") == "0"
      and sql("SELECT COUNT(*) FROM dbo.SAN_PHAM s OUTER APPLY (SELECT SUM(ChenhLechTon) T, SUM(ChenhLechGiu) G FROM dbo.BIEN_DONG_TON_KHO b "
              "WHERE b.SanPhamId = s.Id) x WHERE ISNULL(x.T, -1) <> s.TonVatLy OR ISNULL(x.G, -1) <> s.SoLuongGiu") == "0")

print()
print("%d/%d passed" % (sum(1 for _, ok in results if ok), len(results)))
sys.exit(0 if all(ok for _, ok in results) else 1)
