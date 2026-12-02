"""Gọi sqlcmd cho các bộ kiểm thử mà vẫn giữ đúng tiếng Việt.

Khi stdout là pipe, sqlcmd đổi kết quả nvarchar sang bảng mã của console (vd. "Hạ Long" thành "H? Long"), kể cả với
`-f 65001`. Bộ kiểm thử nào đọc một giá trị rồi ghi ngược lại (vd. khôi phục thông tin cửa hàng) sẽ làm hỏng dữ liệu thật.
Hàm ở đây ghi kết quả ra tệp tạm (`-o`, UTF-8) rồi đọc lại, trả về như subprocess.run nên chỗ gọi không phải đổi.

Chạy bộ kiểm thử trên máy chủ/database khác (vd. sau khi chuyển máy, BS12): đặt biến môi trường
GW_MAY_CHU (thay `-S localhost`) và GW_CSDL (thay `-d GemWorld`), cùng database mà ConnectionStrings.config của website trỏ tới.
"""
import os
import subprocess
import tempfile


def chay(tham_so, capture_output=True, text=False):
    """tham_so: danh sách đối số bắt đầu bằng "sqlcmd" (giống subprocess.run). Trả CompletedProcess."""
    doi = list(tham_so)
    for co, bien in (("-S", "GW_MAY_CHU"), ("-d", "GW_CSDL")):
        if os.environ.get(bien) and co in doi:
            doi[doi.index(co) + 1] = os.environ[bien]
    if "-f" not in doi:
        doi[1:1] = ["-f", "65001"]
    else:
        doi[doi.index("-f") + 1] = "65001"
    fd, tep = tempfile.mkstemp(prefix="gw-sql-", suffix=".txt")
    os.close(fd)
    try:
        r = subprocess.run(doi + ["-o", tep], capture_output=True)
        with open(tep, "rb") as f:
            ra = f.read()
    finally:
        os.remove(tep)
    if ra.startswith(b"\xef\xbb\xbf"):
        ra = ra[3:]
    ra += r.stdout
    if text:
        return subprocess.CompletedProcess(doi, r.returncode, ra.decode("utf-8", "replace"), r.stderr.decode("utf-8", "replace"))
    return subprocess.CompletedProcess(doi, r.returncode, ra, r.stderr)
