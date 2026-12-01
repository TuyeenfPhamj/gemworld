// GemWorld — tương tác nhỏ phía khách. Trang vẫn dùng được khi tắt JavaScript.
(function () {
    "use strict";

    // Bảng giá: trên điện thoại thu gọn bộ lọc, mở bằng nút "Bộ lọc". Desktop luôn hiện.
    var boLoc = document.querySelector("[data-filter-panel]");
    if (boLoc && window.matchMedia("(max-width: 860px)").matches) {
        boLoc.removeAttribute("open");
    }

    var nut = document.querySelector("[data-menu-toggle]");
    var menu = document.getElementById("menu-chinh");
    if (!nut || !menu) return;

    nut.addEventListener("click", function () {
        var mo = menu.classList.toggle("is-open");
        nut.setAttribute("aria-expanded", mo ? "true" : "false");
    });

    document.addEventListener("keydown", function (e) {
        if (e.key === "Escape" && menu.classList.contains("is-open")) {
            menu.classList.remove("is-open");
            nut.setAttribute("aria-expanded", "false");
            nut.focus();
        }
    });
})();
