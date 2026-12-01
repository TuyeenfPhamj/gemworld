// GemWorld quản trị — đóng/mở sidebar. Desktop: thu gọn còn icon (nhớ lựa chọn); mobile: trượt vào từ trái.
(function () {
    "use strict";

    var body = document.body;
    var nut = document.querySelector("[data-sidebar-toggle]");
    var nen = document.querySelector("[data-sidebar-close]");
    var desktop = window.matchMedia("(min-width: 992px)");

    function capNhatNut() {
        if (!nut) return;
        var mo = desktop.matches ? !body.classList.contains("sidebar-collapsed") : body.classList.contains("sidebar-open");
        nut.setAttribute("aria-expanded", mo ? "true" : "false");
    }

    function luu(giaTri) {
        try { localStorage.setItem("gw.sidebar", giaTri); } catch (e) { /* trình duyệt chặn lưu trữ: bỏ qua */ }
    }

    if (nut) {
        nut.addEventListener("click", function () {
            if (desktop.matches) {
                var gon = body.classList.toggle("sidebar-collapsed");
                luu(gon ? "collapsed" : "expanded");
            } else {
                body.classList.toggle("sidebar-open");
            }
            capNhatNut();
        });
    }

    if (nen) {
        nen.addEventListener("click", function () {
            body.classList.remove("sidebar-open");
            capNhatNut();
        });
    }

    document.addEventListener("keydown", function (e) {
        if (e.key === "Escape" && body.classList.contains("sidebar-open")) {
            body.classList.remove("sidebar-open");
            capNhatNut();
            if (nut) nut.focus();
        }
    });

    desktop.addEventListener("change", function () {
        body.classList.remove("sidebar-open");
        capNhatNut();
    });

    capNhatNut();
})();
