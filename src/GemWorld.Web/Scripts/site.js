// GemWorld — tương tác nhỏ phía khách. Trang vẫn dùng được khi tắt JavaScript.
(function () {
    "use strict";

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
