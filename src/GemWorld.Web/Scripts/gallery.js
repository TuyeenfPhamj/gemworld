// GemWorld — đổi ảnh lớn khi chọn ảnh nhỏ ở trang chi tiết. Không có JavaScript thì ảnh nhỏ mở ảnh gốc.
(function () {
    "use strict";

    var anhChinh = document.getElementById("anh-chinh");
    var cacAnh = document.querySelectorAll("[data-gallery-thumb]");
    if (!anhChinh || cacAnh.length === 0) return;

    Array.prototype.forEach.call(cacAnh, function (nut) {
        nut.addEventListener("click", function (e) {
            e.preventDefault();
            anhChinh.src = nut.getAttribute("href");
            anhChinh.alt = nut.getAttribute("data-alt") || "";
            Array.prototype.forEach.call(cacAnh, function (khac) { khac.removeAttribute("aria-current"); });
            nut.setAttribute("aria-current", "true");
        });
    });
})();
