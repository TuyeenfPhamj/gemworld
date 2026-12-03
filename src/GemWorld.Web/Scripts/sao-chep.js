// GemWorld — nút "Sao chép" cho ô chỉ đọc (liên kết theo dõi đơn). Không có JavaScript thì khách vẫn chọn và chép tay được.
(function () {
    "use strict";
    Array.prototype.forEach.call(document.querySelectorAll("[data-copy-target]"), function (nut) {
        var o = document.getElementById(nut.getAttribute("data-copy-target"));
        if (!o) return;
        var nhanGoc = nut.textContent;

        function daChep() {
            nut.textContent = nut.getAttribute("data-copied-text") || "Đã sao chép";
            window.setTimeout(function () { nut.textContent = nhanGoc; }, 2000);
        }

        o.addEventListener("focus", function () { o.select(); });
        nut.addEventListener("click", function () {
            if (navigator.clipboard && window.isSecureContext) {
                navigator.clipboard.writeText(o.value).then(daChep, function () { o.select(); });
            } else {
                o.select();
                try {
                    if (document.execCommand("copy")) daChep();
                } catch (e) { /* để khách tự chép */ }
            }
        });
    });
})();
