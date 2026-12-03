// GemWorld — trang Đặt hàng: tránh gửi biểu mẫu hai lần khi khách bấm liên tục.
// Máy chủ vẫn chống lặp bằng mã lượt đặt; đoạn này chỉ để khách thấy đơn đang được gửi.
(function () {
    "use strict";
    var nut = document.querySelector("[data-dat-hang]");
    if (!nut || !nut.form) return;
    var dangGui = false;
    nut.form.addEventListener("submit", function (e) {
        if (dangGui) {
            e.preventDefault();
            return;
        }
        // Validator của WebForms đã chặn (thiếu thông tin): chưa gửi, để khách sửa rồi bấm lại.
        if (e.defaultPrevented || window.Page_IsValid === false) return;
        dangGui = true;
        nut.setAttribute("aria-busy", "true");
        nut.classList.add("is-busy");
        nut.value = "Đang gửi đơn…";
    });
})();
