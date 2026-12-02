"""Kiểm thử F07: vận hành đơn hàng trong khu quản trị.

Chạy: python tests/http/kiem-tra-don-quan-tri.py scripts/tai-khoan-thu.local.json
Tạo 3 sản phẩm thử mã "KT-DH*" (tồn riêng, không đụng hàng thật) và các đơn thử; cuối bài xóa đơn, sổ kho,
giao dịch, yêu cầu hoàn, sản phẩm thử và nhật ký phát sinh.
"""
import html, http.cookiejar, json, os, re, subprocess, sys, time, urllib.parse, urllib.request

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


def gui(op, path, data=None):
    body = None
    if data is not None:
        body = urllib.parse.urlencode({TEN.get(k, k): v for k, v in data.items()}).encode()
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


def bam(op, path, page, nut, them=None):
    """Bấm nút submit có id `nut` trên trang đã tải, kèm các ô nhập trong `them`."""
    f = hidden(page)
    f.update(them or {})
    f[nut] = "x"
    return gui(op, path, f)


def lien_ket(op, path, page, khoi_chua, ten_nut, them=None):
    """Bấm LinkButton (postback qua __doPostBack) nằm trong khối <li>/<tr> có chứa `khoi_chua`."""
    p = html.unescape(page)
    for khoi in re.findall(r"<(?:li|tr)\b.*?</(?:li|tr)>", p, re.S):
        if khoi_chua in khoi:
            t = re.findall(r"__doPostBack\('([^']*" + ten_nut + r")'", khoi)
            if t:
                f = hidden(page)
                f.update(them or {})
                f["__EVENTTARGET"] = t[0]
                f["__EVENTARGUMENT"] = ""
                return gui(op, path, f)
    raise AssertionError("Không thấy nút " + ten_nut + " cạnh " + khoi_chua)


def don(i, cot):
    return sql("SELECT CONVERT(nvarchar(100), %s) FROM dbo.DON_HANG WHERE Id = %d" % (cot, i))


def sp(ma, cot):
    return int(sql("SELECT %s FROM dbo.SAN_PHAM WHERE Ma = '%s'" % (cot, ma)))


def so_kho_khop():
    """Bất biến F04 trên các sản phẩm thử: tổng sổ kho = tồn vật lý và lượng giữ."""
    return sql("SELECT COUNT(*) FROM dbo.SAN_PHAM s WHERE s.Ma LIKE 'KT-DH%' AND (s.TonVatLy <> "
               "(SELECT SUM(ChenhLechTon) FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id) OR s.SoLuongGiu <> "
               "(SELECT SUM(ChenhLechGiu) FROM dbo.BIEN_DONG_TON_KHO b WHERE b.SanPhamId = s.Id))") == "0"


def tao_don_sql(nguoi, dong, ten="Khách Thử Quầy"):
    xml = "<gio>" + "".join("<sp id=''%d'' sl=''%d''/>" % (SP[m], n) for m, n in dong) + "</gio>"
    r = sql_rows("DECLARE @g uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_TaoNhap @MaGuiLap = @g, @TenNguoiNhan = N'%s', "
                 "@DienThoai = '0987654321', @DiaChi = N'Số 9 đường Kiểm Thử, Bãi Cháy, Hạ Long', @GhiChu = N'', "
                 "@DanhSach = '%s', @NguoiId = %d" % (ten, xml, nguoi))
    return int(r[0][1])


def chuyen_sql(i, cu, moi, nguoi, ly_do="Kiểm thử"):
    return sql("DECLARE @m uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_ChuyenTrangThai @DonHangId = %d, @TrangThaiCu = '%s', "
               "@TrangThaiMoi = '%s', @NguoiId = %d, @MaThaoTac = @m, @LyDo = N'%s'" % (i, cu, moi, nguoi, ly_do))


def rv(i):
    return sql("SELECT CONVERT(varchar(20), CAST(RowVersion AS binary(8)), 1) FROM dbo.DON_HANG WHERE Id = %d" % i)


ADMIN = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'quanly'"))
STAFF = int(sql("SELECT Id FROM dbo.TAI_KHOAN WHERE TenDangNhap = 'nhanvien'"))
DM = int(sql("SELECT Id FROM dbo.DANH_MUC WHERE Ma = 'nhan'"))
MOC_DON = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.DON_HANG"))
MOC_NK = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.NHAT_KY_HE_THONG"))
PHI = int(sql("SELECT CAST(PhiGiaoHang AS int) FROM dbo.THONG_TIN_CUA_HANG WHERE Id = 1"))

sql("""INSERT dbo.SAN_PHAM (Ma, DanhMucId, Ten, LoaiHang, ChatLieu, Gia, TonVatLy, QuanLyRiengLe, TrangThai) VALUES
    ('KT-DH1', %d, N'Nhẫn kiểm thử đơn quầy', 'trang_suc', N'Bạc 925', 1000000, 5, 0, 'hien_thi'),
    ('KT-DH2', %d, N'Dây chuyền kiểm thử đơn quầy', 'trang_suc', N'Bạc 925', 2500000, 3, 0, 'hien_thi'),
    ('KT-DH3', %d, N'Mặt dây kiểm thử độc bản', 'trang_suc', N'Vàng 14K', 9000000, 1, 1, 'hien_thi');
INSERT dbo.BIEN_DONG_TON_KHO (SanPhamId, Loai, ChenhLechTon, ChenhLechGiu, LyDo, MaThamChieu)
SELECT Id, 'dau_ky', TonVatLy, 0, N'Kiểm thử', 'dau_ky' FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DH%%';""" % (DM, DM, DM))
SP = {r[0]: int(r[1]) for r in sql_rows("SELECT Ma, Id FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DH%'")}
khoi_dong_lai()

try:
    op_nv = login("nhanvien")
    op = login("quanly")
    an_danh = session()

    # ================= Truy cập, danh sách =================
    s, h, _ = gui(an_danh, "/Admin/DonHang.aspx")
    check("Anonymous user is sent to admin login", s == 302 and "DangNhap.aspx" in h.get("Location", ""), s)
    s, h, p = gui(op_nv, "/Admin/DonHang.aspx")
    check("Staff opens order list (menu entry is a real link)", s == 200 and 'href="/Admin/DonHang.aspx"' in p and "status-tabs" in p, s)
    check("Staff sees 'create order' button", "TaoDonHang.aspx" in p)

    # ================= Tạo đơn tại quầy (staff, giao diện) =================
    path = "/Admin/TaoDonHang.aspx"
    s, h, p = gui(op_nv, path)
    check("Create-order page opens with product picker", s == 200 and "Thêm sản phẩm" in chu(p) and "Lưu đơn nháp" in p, s)
    s, h, p = bam(op_nv, path, p, "btn_tim", {"txt_timsp": "KT-DH"})
    check("Search finds the test products", s == 200 and all(m in p for m in ("KT-DH1", "KT-DH2", "KT-DH3")), s)
    s, h, p = lien_ket(op_nv, path, p, "KT-DH1", "lnk_them")
    s, h, p = lien_ket(op_nv, path, p, "KT-DH2", "lnk_them")
    check("Two products added to the draft", s == 200 and "2 món" in chu(p) and "Nhẫn kiểm thử đơn quầy" in chu(p), s)
    hidden(p)
    s, h, p = bam(op_nv, path, p, "btn_capnhat", {"AdminContent_rpt_dong_txt_soluong_0": "2", "AdminContent_rpt_dong_txt_soluong_1": "1"})
    check("Quantity update recalculates totals", s == 200 and "4.500.000" in chu(p) and "3 món" in chu(p), chu(p)[:0])
    s, h, p2 = bam(op_nv, path, p, "btn_capnhat", {"AdminContent_rpt_dong_txt_soluong_0": "11", "AdminContent_rpt_dong_txt_soluong_1": "1"})
    check("Quantity above 10 refused", s == 200 and "Số lượng mỗi dòng từ 1 đến 10" in chu(p2))
    form_nhan = {"txt_ten": "Trần Thị Quầy", "txt_dienthoai": "0912 000 111", "txt_diachi": "Số 5 phố Kiểm Thử, Hồng Gai, Hạ Long",
                 "txt_ghichu": "Khách lấy tại cửa hàng", "AdminContent_rpt_dong_txt_soluong_0": "2", "AdminContent_rpt_dong_txt_soluong_1": "1"}
    s, h, p2 = bam(op_nv, path, p, "btn_luu", dict(form_nhan, txt_dienthoai="12345"))
    check("Invalid phone refused, nothing saved", s == 200 and "Số điện thoại gồm 10 chữ số" in chu(p2)
          and sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON) == "0")
    giu_truoc = sp("KT-DH1", "SoLuongGiu")
    f_luu = hidden(p)
    f_luu.update(form_nhan)
    f_luu["btn_luu"] = "x"
    s, h, _ = gui(op_nv, path, f_luu)
    D1 = int(sql("SELECT ISNULL(MAX(Id), 0) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON) or 0)
    check("Save creates a draft and redirects to its detail page",
          s == 302 and "ChiTietDonHang.aspx?id=%d&ok=tao" % D1 in h.get("Location", ""), (s, h.get("Location")))
    check("Draft stored: staff as creator, phone normalised, 2 lines, totals, no hold",
          don(D1, "TrangThai") == "nhap" and don(D1, "NguoiTaoId") == str(STAFF) and don(D1, "DienThoai") == "0912000111"
          and sql("SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = %d" % D1) == "2"
          and don(D1, "TienHang") == "4500000" and don(D1, "HetHanGiuLuc") == "NULL"
          and sp("KT-DH1", "SoLuongGiu") == giu_truoc)
    s, h, _ = gui(op_nv, path, f_luu)
    check("Re-sending the same create form returns the same draft (no duplicate)",
          s == 302 and "id=%d&ok=datontai" % D1 in h.get("Location", "")
          and sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON) == "1", h.get("Location"))

    # ================= Chi tiết đơn nháp (staff) =================
    ct = "/Admin/ChiTietDonHang.aspx?id=%d" % D1
    s, h, p = gui(op_nv, ct)
    check("Draft detail: staff sees submit + edit, no cancel/delete/payment form",
          s == 200 and "btn_guixuly" in p and "TaoDonHang.aspx?id=%d" % D1 in p and "btn_huy" not in p
          and "btn_xoa" not in p and "btn_ghitien" not in p and "Báo quản trị viên duyệt hủy" in chu(p), s)
    s2, _, _ = bam(op_nv, ct, p, "btn_xoa")
    check("Staff forged delete (hidden button) does nothing", s2 in (200, 403, 500) and don(D1, "TrangThai") == "nhap", s2)

    # Sửa nháp: bỏ dòng KT-DH2, thêm món độc bản
    ed = "/Admin/TaoDonHang.aspx?id=%d" % D1
    s, h, p = gui(op_nv, ed)
    check("Edit page loads the draft lines and recipient", s == 200 and "Sửa đơn DH" in p and "Trần Thị Quầy" in p and "KT-DH2" in p, s)
    s, h, p = lien_ket(op_nv, ed, p, "KT-DH2", "lnk_bo")
    s, h, p = bam(op_nv, ed, p, "btn_tim", {"txt_timsp": "KT-DH3"})
    s, h, p = lien_ket(op_nv, ed, p, "Mặt dây kiểm thử", "lnk_them")
    hidden(p)
    s, h, p2 = bam(op_nv, ed, p, "btn_capnhat", {"AdminContent_rpt_dong_txt_soluong_0": "2", "AdminContent_rpt_dong_txt_soluong_1": "3"})
    check("Unique piece is capped at 1", s == 200 and "Món độc bản" in chu(p2) and "3 món" in chu(p2))
    s, h, _ = bam(op_nv, ed, p2, "btn_luu", dict(form_nhan, **{"AdminContent_rpt_dong_txt_soluong_0": "2", "AdminContent_rpt_dong_txt_soluong_1": "1"}))
    check("Draft edit saved (line removed, unique piece added)",
          s == 302 and "ok=sua" in h.get("Location", "") and don(D1, "TienHang") == "11000000"
          and sql("SELECT COUNT(*) FROM dbo.CHI_TIET_DON_HANG WHERE DonHangId = %d AND SanPhamId = %d" % (D1, SP["KT-DH2"])) == "0", s)

    # Gửi xử lý (staff)
    s, h, p = gui(op_nv, ct)
    giu1, giu3 = sp("KT-DH1", "SoLuongGiu"), sp("KT-DH3", "SoLuongGiu")
    f_gui = hidden(p)
    f_gui["btn_guixuly"] = "x"
    s, h, _ = gui(op_nv, ct, f_gui)
    check("Staff submits the draft: waiting for confirmation, 24h hold, stock held",
          s == 302 and "ok=cho_xac_nhan" in h.get("Location", "") and don(D1, "TrangThai") == "cho_xac_nhan"
          and sql("SELECT DATEDIFF(HOUR, NgayGuiXuLy, HetHanGiuLuc) FROM dbo.DON_HANG WHERE Id = %d" % D1) == "24"
          and sp("KT-DH1", "SoLuongGiu") == giu1 + 2 and sp("KT-DH3", "SoLuongGiu") == giu3 + 1
          and don(D1, "PhiGiao") == str(PHI), s)
    s, h, _ = gui(op_nv, ct, f_gui)
    check("Re-sending submit does not hold stock twice", sp("KT-DH1", "SoLuongGiu") == giu1 + 2
          and "ok=datontai" in h.get("Location", ""), h.get("Location"))
    s, h, p = gui(op_nv, ct)
    check("Detail shows hold deadline and 'confirm' for staff", s == 200 and "Hạn giữ hàng" in chu(p) and "btn_xacnhan" in p)

    # Sửa đơn đang giữ hàng: tăng KT-DH1 lên 3 → giữ thêm 1
    s, h, p = gui(op_nv, ed)
    check("Held-order edit page explains hold adjustment", s == 200 and "Đơn đang giữ hàng" in chu(p))
    s, h, _ = bam(op_nv, ed, p, "btn_luu", dict(form_nhan, **{"AdminContent_rpt_dong_txt_soluong_0": "3", "AdminContent_rpt_dong_txt_soluong_1": "1"}))
    check("Editing a held order adjusts the hold by the difference only", s == 302 and sp("KT-DH1", "SoLuongGiu") == giu1 + 3
          and so_kho_khop(), s)

    # Xung đột: staff mở trang, admin xác nhận trước, staff bấm xác nhận trên trang cũ
    s, h, p_cu = gui(op_nv, ct)
    s, h, p = gui(op, ct)
    s, h, _ = bam(op, ct, p, "btn_xacnhan")
    check("Admin confirms the order", s == 302 and don(D1, "TrangThai") == "da_xac_nhan", s)
    s, h, p = bam(op_nv, ct, p_cu, "btn_xacnhan")
    check("Stale confirm from staff -> conflict message with reload link",
          s == 200 and "vừa được người khác cập nhật" in chu(p) and "Tải lại đơn" in p and don(D1, "TrangThai") == "da_xac_nhan", s)

    # Giao hàng: trừ tồn một lần
    ton1 = sp("KT-DH1", "TonVatLy")
    s, h, p = gui(op_nv, ct)
    f_giao = hidden(p)
    f_giao["btn_giao"] = "x"
    s, h, _ = gui(op_nv, ct, f_giao)
    check("Staff ships: stock and hold reduced", s == 302 and don(D1, "TrangThai") == "dang_giao"
          and sp("KT-DH1", "TonVatLy") == ton1 - 3 and sp("KT-DH1", "SoLuongGiu") == giu1, s)
    gui(op_nv, ct, f_giao)
    check("Re-sending ship does not deduct twice", sp("KT-DH1", "TonVatLy") == ton1 - 3 and so_kho_khop())
    s, h, p = gui(op_nv, ct)
    s, h, _ = bam(op_nv, ct, p, "btn_hoanthanh")
    check("Staff marks delivered -> completed", s == 302 and don(D1, "TrangThai") == "hoan_thanh", s)

    # ================= Thu tiền (admin) =================
    tong = int(don(D1, "TongTien"))
    s, h, p = gui(op_nv, ct)
    check("Staff sees payments read-only", "btn_ghitien" not in p and "Chỉ quản trị viên ghi nhận thu và hoàn tiền" in chu(p))
    s, h, p = gui(op, ct)
    check("Admin payment form pre-filled with amount due", 'value="%d"' % tong in p and "btn_ghitien" in p)
    s, h, p2 = bam(op, ct, p, "btn_ghitien", {"ddl_loaitien": "thu", "txt_sotien": str(tong + 1), "txt_lydotien": "Shipper nộp COD"})
    check("Collecting more than the total is refused", s == 200 and "vượt số còn phải thu" in chu(p2) and don(D1, "DaThu") == "0")
    s, h, p2 = bam(op, ct, p, "btn_ghitien", {"ddl_loaitien": "thu", "txt_sotien": "1.000", "txt_lydotien": ""})
    check("Payment without a note is refused", s == 200 and "Ghi chú nguồn tiền" in chu(p2))
    f_thu = hidden(p)
    f_thu.update({TEN["ddl_loaitien"]: "thu", TEN["txt_sotien"]: "{:,}".format(tong).replace(",", "."), TEN["txt_lydotien"]: "Shipper nộp tiền COD"})
    f_thu["btn_ghitien"] = "x"
    s, h, _ = gui(op, ct, f_thu)
    check("Admin records full COD payment", s == 302 and "ok=thu" in h.get("Location", "") and don(D1, "DaThu") == str(tong), s)
    gui(op, ct, f_thu)
    check("Re-sending the payment form does not record it twice",
          sql("SELECT COUNT(*) FROM dbo.GIAO_DICH_THANH_TOAN WHERE DonHangId = %d" % D1) == "1" and don(D1, "DaThu") == str(tong))

    # ================= Hoàn hàng =================
    s, h, p = gui(op_nv, ct)
    s, h, p2 = bam(op_nv, ct, p, "btn_yeucauhoan", {"txt_lydohoan": ""})
    check("Return request needs a reason", s == 200 and "Ghi lý do khách muốn hoàn hàng" in chu(p2))
    s, h, _ = bam(op_nv, ct, p, "btn_yeucauhoan", {"txt_lydohoan": "Nhẫn không vừa cỡ"})
    check("Staff records a return request", s == 302 and sql("SELECT TrangThai FROM dbo.YEU_CAU_HOAN_HANG WHERE DonHangId = %d" % D1) == "cho_duyet", s)
    s, h, p = gui(op_nv, ct)
    check("Staff cannot approve (waiting for admin note shown)", "btn_duyethoan" not in p and "chờ quản trị viên duyệt" in chu(p))
    s, h, p = gui(op, ct)
    s, h, p2 = bam(op, ct, p, "btn_tuchoihoan", {"txt_ghichuduyet": ""})
    check("Rejecting needs a note", s == 200 and "Ghi lý do từ chối" in chu(p2))
    s, h, _ = bam(op, ct, p, "btn_duyethoan", {"txt_ghichuduyet": "Đồng ý đổi trả trong 7 ngày"})
    check("Admin approves the return", s == 302 and sql("SELECT TrangThai FROM dbo.YEU_CAU_HOAN_HANG WHERE DonHangId = %d" % D1) == "da_duyet", s)
    ton1, ton3 = sp("KT-DH1", "TonVatLy"), sp("KT-DH3", "TonVatLy")
    s, h, p = gui(op_nv, ct)
    f_nhan = hidden(p)
    f_nhan.update({TEN["rbl_ketqua_0"]: "ban_lai", TEN["txt_ghichunhan"]: "Hàng còn nguyên tem"})
    f_nhan["btn_nhanhoan"] = "x"
    s, h, _ = gui(op_nv, ct, f_nhan)
    check("Staff receives returned goods: stock added back once",
          s == 302 and sp("KT-DH1", "TonVatLy") == ton1 + 3 and sp("KT-DH3", "TonVatLy") == ton3 + 1, s)
    gui(op_nv, ct, f_nhan)
    check("Re-sending receive does not add stock twice", sp("KT-DH1", "TonVatLy") == ton1 + 3 and so_kho_khop())
    s, h, p = gui(op, ct)
    check("After return, admin form defaults to refund of the paid amount",
          "Hàng đã nhận lại" in chu(p) and re.search(r'<option selected="selected" value="hoan"', p) is not None)
    s, h, _ = bam(op, ct, p, "btn_ghitien", {"ddl_loaitien": "hoan", "txt_sotien": str(tong), "txt_lydotien": "Hoàn tiền hàng trả lại"})
    check("Admin refunds the customer", s == 302 and don(D1, "DaHoan") == str(tong), s)

    # ================= Lưu trữ =================
    s, h, p = gui(op_nv, ct)
    check("Staff has no archive button", "btn_luutru" not in p)
    s, h, p = gui(op, ct)
    s, h, _ = bam(op, ct, p, "btn_luutru")
    check("Admin archives the finished order", s == 302 and don(D1, "DaLuuTru") == "1", s)
    s, h, p = gui(op, "/Admin/DonHang.aspx?q=" + urllib.parse.quote(don(D1, "Ma")))
    check("Archived order hidden from the normal list", "ChiTietDonHang.aspx?id=%d" % D1 not in p)
    s, h, p = gui(op, "/Admin/DonHang.aspx?trangthai=luu_tru")
    check("Archived order listed under 'Lưu trữ'", "ChiTietDonHang.aspx?id=%d" % D1 in p)
    s, h, p = gui(op, ct)
    check("Archived detail: notice, no actions except unarchive",
          "Đơn đã lưu trữ" in chu(p) and "btn_ghitien" not in p and "btn_capkhoa" not in p and "btn_boluutru" in p)
    check("Payment on an archived order is refused in SQL", sql("DECLARE @m uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_GhiThanhToan "
          "@DonHangId = %d, @Loai = 'thu', @SoTien = 1000, @LyDo = N'Thử', @NguoiId = %d, @MaThaoTac = @m" % (D1, ADMIN)) == "khong_tim_thay")
    s, h, _ = bam(op, ct, p, "btn_boluutru")
    check("Admin unarchives", s == 302 and don(D1, "DaLuuTru") == "0", s)

    # ================= Hủy đơn (admin), nháp và đơn đang giữ =================
    D2 = tao_don_sql(ADMIN, [("KT-DH2", 2)])
    chuyen_sql(D2, "nhap", "cho_xac_nhan", ADMIN)
    giu2 = sp("KT-DH2", "SoLuongGiu")
    ct2 = "/Admin/ChiTietDonHang.aspx?id=%d" % D2
    s, h, p = gui(op, ct2)
    check("Admin sees the cancel form", "btn_huy" in p and "txt_lydohuy" in p)
    s, h, p2 = bam(op, ct2, p, "btn_huy", {"txt_lydohuy": ""})
    check("Cancel needs a reason", s == 200 and "Ghi lý do hủy" in chu(p2) and don(D2, "TrangThai") == "cho_xac_nhan")
    s, h, _ = bam(op, ct2, p, "btn_huy", {"txt_lydohuy": "Khách gọi điện đổi ý"})
    check("Admin cancels: hold returned once", s == 302 and don(D2, "TrangThai") == "da_huy"
          and sp("KT-DH2", "SoLuongGiu") == giu2 - 2 and so_kho_khop(), s)
    s, h, p = gui(op, ct2)
    check("Cancelled order shows the reason and archive button", "Khách gọi điện đổi ý" in chu(p) and "btn_luutru" in p)
    D9 = tao_don_sql(ADMIN, [("KT-DH1", 1)])
    check("Staff cannot cancel via procedure", chuyen_sql(D9, "nhap", "da_huy", STAFF, "Thử") == "khong_co_quyen"
          and don(D9, "TrangThai") == "nhap")

    # Lưu trữ bị chặn: chưa kết thúc / còn tiền
    D3 = tao_don_sql(ADMIN, [("KT-DH2", 1)])
    check("Archiving an unfinished order is refused", sql("EXEC dbo.sp_DonHang_LuuTru @DonHangId = %d, @RowVersion = %s, @LuuTru = 1, @NguoiId = %d"
          % (D3, rv(D3), ADMIN)) == "chua_ket_thuc")
    chuyen_sql(D3, "nhap", "cho_xac_nhan", ADMIN)
    sql("DECLARE @m uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_GhiThanhToan @DonHangId = %d, @Loai = 'thu', @SoTien = 500000, "
        "@LyDo = N'Khách đặt cọc', @NguoiId = %d, @MaThaoTac = @m" % (D3, ADMIN))
    chuyen_sql(D3, "cho_xac_nhan", "da_huy", ADMIN, "Hết hàng mẫu")
    check("Archiving a cancelled order with unrefunded money is refused",
          sql("EXEC dbo.sp_DonHang_LuuTru @DonHangId = %d, @RowVersion = %s, @LuuTru = 1, @NguoiId = %d" % (D3, rv(D3), ADMIN)) == "con_tien")
    s, h, p = gui(op, "/Admin/DonHang.aspx?trangthai=da_huy")
    check("List shows 'Cần hoàn' for cancelled order with money", "Cần hoàn 500.000" in chu(p))
    check("Staff cannot archive via procedure",
          sql("EXEC dbo.sp_DonHang_LuuTru @DonHangId = %d, @RowVersion = %s, @LuuTru = 1, @NguoiId = %d" % (D2, rv(D2), STAFF)) == "khong_co_quyen")

    # ================= Xóa nháp thử =================
    D4 = tao_don_sql(ADMIN, [("KT-DH1", 1)], ten="Nháp tạo nhầm")
    ma4 = don(D4, "Ma")
    ct4 = "/Admin/ChiTietDonHang.aspx?id=%d" % D4
    s, h, p = gui(op, ct4)
    check("Admin sees delete on an untouched draft", "btn_xoa" in p)
    s, h, _ = bam(op, ct4, p, "btn_xoa")
    check("Admin deletes the test draft", s == 302 and "daxoa=" + ma4 in h.get("Location", "")
          and sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id = %d" % D4) == "0"
          and sql("SELECT COUNT(*) FROM dbo.LICH_SU_DON_HANG WHERE DonHangId = %d" % D4) == "0", s)
    s, h, p = gui(op, "/Admin/DonHang.aspx?daxoa=" + ma4)
    check("List confirms the deletion", "Đã xóa đơn nháp " + ma4 in chu(p))
    s, h, p = gui(op, "/Admin/DonHang.aspx?daxoa=%3Cb%3EX")
    check("Deletion notice ignores a forged code", "<b>X" not in p and "Đã xóa đơn nháp" not in chu(p))
    check("Deleting a submitted order is refused (co_lich_su)",
          sql("EXEC dbo.sp_DonHang_XoaNhap @DonHangId = %d, @RowVersion = %s, @NguoiId = %d" % (D2, rv(D2), ADMIN)) == "co_lich_su")
    D5 = tao_don_sql(STAFF, [])
    check("Staff cannot delete a draft via procedure",
          sql("EXEC dbo.sp_DonHang_XoaNhap @DonHangId = %d, @RowVersion = %s, @NguoiId = %d" % (D5, rv(D5), STAFF)) == "khong_co_quyen")
    s, h, p = gui(op, "/Admin/ChiTietDonHang.aspx?id=%d" % D5)
    check("Empty draft: submit disabled with a hint to add products",
          'id="btn_guixuly" disabled="disabled"' in p and "Thêm sản phẩm vào đơn" in chu(p))
    check("Draft with no lines can be edited (recipient only)",
          sql("DECLARE @m uniqueidentifier = NEWID(); EXEC dbo.sp_DonHang_CapNhatChuaXacNhan @DonHangId = %d, @RowVersion = %s, "
              "@TenNguoiNhan = N'Đổi tên', @DienThoai = '0987654321', @DiaChi = N'Số 9 đường Kiểm Thử, Hạ Long', @GhiChu = N'', "
              "@DanhSach = '<gio/>', @NguoiId = %d, @MaThaoTac = @m" % (D5, rv(D5), STAFF)) == "thanh_cong")
    check("Submitting a draft with no lines is refused", chuyen_sql(D5, "nhap", "cho_xac_nhan", STAFF) == "khong_hop_le")

    # ================= Hết hạn giữ 24 giờ =================
    D6 = tao_don_sql(ADMIN, [("KT-DH2", 1)])
    chuyen_sql(D6, "nhap", "cho_xac_nhan", ADMIN)
    giu2 = sp("KT-DH2", "SoLuongGiu")
    ct6 = "/Admin/ChiTietDonHang.aspx?id=%d" % D6
    s, h, p_cu = gui(op_nv, ct6)
    sql("UPDATE dbo.DON_HANG SET NgayGuiXuLy = DATEADD(HOUR, -25, SYSUTCDATETIME()), HetHanGiuLuc = DATEADD(HOUR, -1, SYSUTCDATETIME()) WHERE Id = %d" % D6)
    s, h, p = bam(op_nv, ct6, p_cu, "btn_xacnhan")
    check("Confirming after the 24h deadline: order auto-cancelled, hold returned",
          s == 200 and "quá 24 giờ" in chu(p) and don(D6, "TrangThai") == "da_huy" and sp("KT-DH2", "SoLuongGiu") == giu2 - 1, s)
    D7 = tao_don_sql(ADMIN, [("KT-DH2", 1)])
    chuyen_sql(D7, "nhap", "cho_xac_nhan", ADMIN)
    sql("UPDATE dbo.DON_HANG SET NgayGuiXuLy = DATEADD(HOUR, -25, SYSUTCDATETIME()), HetHanGiuLuc = DATEADD(HOUR, -1, SYSUTCDATETIME()) WHERE Id = %d" % D7)
    gui(op, "/Admin/DonHang.aspx")
    check("Opening the order list sweeps expired holds", don(D7, "TrangThai") == "da_huy" and so_kho_khop())

    # ================= Liên kết tra cứu =================
    s, h, p = gui(op, ct)
    s, h, _ = bam(op, ct, p, "btn_capkhoa")
    check("Admin issues a lookup link", s == 302 and "ok=capkhoa" in h.get("Location", "") and don(D1, "CASE WHEN KhoaTraCuuBam IS NULL THEN 0 ELSE 1 END") == "1", s)
    s, h, p = gui(op, ct + "&ok=capkhoa")
    m = re.search(r'value="(http[^"]+TraCuuDonHang\.aspx\?khoa=[A-Za-z0-9_-]{43})"', p)
    check("New link shown once on the detail page", m is not None)
    lk1 = html.unescape(m.group(1)) if m else ""
    s, h, p = gui(op, ct + "&ok=capkhoa")
    check("Link is not shown again on reload", "TraCuuDonHang.aspx?khoa=" not in p)
    s, h, p = gui(session(), lk1.replace(BASE, ""))
    check("Customer lookup works with the new link", s == 200 and don(D1, "Ma") in p, s)
    check("Lookup key not written to history or audit log",
          sql("SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE Id > %d AND (ISNULL(Sau, N'') LIKE N'%%%s%%' OR ISNULL(LyDo, N'') LIKE N'%%%s%%')"
              % (MOC_NK, lk1[-43:], lk1[-43:])) == "0")
    s, h, p = gui(op, ct)
    bam(op, ct, p, "btn_capkhoa")
    s, h, p = gui(session(), lk1.replace(BASE, ""))
    check("Re-issuing invalidates the old link", don(D1, "Ma") not in p)

    # ================= Danh sách: tìm, lọc, đếm =================
    ma1 = don(D1, "Ma")
    s, h, p = gui(op, "/Admin/DonHang.aspx?q=" + ma1[-4:])
    check("Search by order number fragment", "ChiTietDonHang.aspx?id=%d" % D1 in p)
    s, h, p = gui(op, "/Admin/DonHang.aspx?q=" + urllib.parse.quote("0912 000"))
    check("Search by phone with spaces", "ChiTietDonHang.aspx?id=%d" % D1 in p and "ChiTietDonHang.aspx?id=%d" % D2 not in p)
    s, h, p = gui(op, "/Admin/DonHang.aspx?q=" + urllib.parse.quote("Trần Thị Quầy"))
    check("Search by recipient name (Vietnamese)", "ChiTietDonHang.aspx?id=%d" % D1 in p)
    s, h, p = gui(op, "/Admin/DonHang.aspx?q=%25")
    check("LIKE wildcard in search is treated literally", "ChiTietDonHang.aspx?id=%d" % D1 not in p)
    homnay = sql("SELECT CONVERT(varchar(10), CAST(DATEADD(HOUR, 7, SYSUTCDATETIME()) AS date), 23)")
    s, h, p = gui(op, "/Admin/DonHang.aspx?tungay=%s&denngay=%s" % (homnay, homnay))
    check("Date filter (Vietnam time) includes today's orders", "ChiTietDonHang.aspx?id=%d" % D1 in p)
    s, h, p = gui(op, "/Admin/DonHang.aspx?tungay=2030-01-01")
    check("Future date filter shows none", "ChiTietDonHang.aspx?id=%d" % D1 not in p and "Không có đơn nào khớp" in chu(p))
    s, h, p = gui(op, "/Admin/DonHang.aspx?tungay=abc&trangthai=xyz&trang=-5")
    check("Bad filter values are ignored", s == 200 and "Tất cả đơn" in chu(p), s)
    so_nhap = sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE TrangThai = 'nhap' AND DaLuuTru = 0")
    s, h, p = gui(op, "/Admin/DonHang.aspx?trangthai=nhap")
    check("Status tab count matches SQL", re.search(r'aria-current="page"[^>]*>Đơn nháp <span class="count">%s</span>' % so_nhap, html.unescape(p)) is not None, so_nhap)
    s, h, p = gui(op, "/Admin/DonHang.aspx?trangthai=hoan_hang")
    check("'Hoàn hàng' tab works", s == 200, s)

    # ================= An toàn hiển thị, bảng điều khiển =================
    D8 = tao_don_sql(ADMIN, [("KT-DH1", 1)], ten="<script>alert(1)</script>Khách")
    s, h, p = gui(op, "/Admin/ChiTietDonHang.aspx?id=%d" % D8)
    check("Recipient name is HTML-encoded on detail", "<script>alert(1)" not in p and "&lt;script&gt;" in p)
    s, h, p = gui(op, "/Admin/DonHang.aspx?trangthai=nhap")
    check("Recipient name is HTML-encoded in list", "<script>alert(1)" not in p)
    s, h, p = gui(op, "/Admin/ChiTietDonHang.aspx?id=999999")
    check("Unknown order id shows a friendly message", s == 200 and "Không tìm thấy đơn hàng" in chu(p), s)
    s, h, p = gui(op, "/Admin/Default.aspx")
    check("Dashboard links stat cards and latest orders to order pages",
          "DonHang.aspx?trangthai=cho_xac_nhan" in p and "ChiTietDonHang.aspx?id=" in p)
    s, h, p = gui(session(), "/")
    check("Customer site still has no admin links", "/Admin/" not in p)
    check("Stock ledger matches stock for test products", so_kho_khop())
finally:
    ids = "SELECT Id FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON
    sql("""DELETE dbo.GIAO_DICH_THANH_TOAN WHERE DonHangId IN (%s);
DELETE dbo.YEU_CAU_HOAN_HANG WHERE DonHangId IN (%s);
DELETE dbo.BIEN_DONG_TON_KHO WHERE DonHangId IN (%s) OR SanPhamId IN (SELECT Id FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DH%%');
DELETE dbo.CHI_TIET_DON_HANG WHERE DonHangId IN (%s);
DELETE dbo.LICH_SU_DON_HANG WHERE DonHangId IN (%s);
DELETE dbo.DON_HANG WHERE Id > %d;
DELETE dbo.SAN_PHAM WHERE Ma LIKE 'KT-DH%%';
DELETE dbo.NHAT_KY_HE_THONG WHERE Id > %d;""" % (ids, ids, ids, ids, ids, MOC_DON, MOC_NK))
    print("Dọn dữ liệu thử: còn %s đơn mới, %s sản phẩm KT-DH" % (
        sql("SELECT COUNT(*) FROM dbo.DON_HANG WHERE Id > %d" % MOC_DON), sql("SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE Ma LIKE 'KT-DH%'")))

ok = sum(1 for _, v in results if v)
print("\n%d/%d passed" % (ok, len(results)))
sys.exit(0 if ok == len(results) else 1)
