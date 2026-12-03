// GemWorld — vá nhỏ cho script FreeTextBox 3.1 trên trình duyệt hiện tại.
// GetParentElement có thể trả về null hoặc document khi khung soạn thảo chưa có vùng chọn (Chrome, Edge, Safari);
// nút Unlink gọi .tagName trên kết quả đó, làm hỏng hàm khởi tạo nên FTB_API không có và nội dung không được gửi khi lưu.
// Ở đây bảo đảm hàm luôn trả về một phần tử, mặc định là body của khung soạn thảo.
(function () {
    "use strict";
    if (typeof window.FTB_FreeTextBox !== "function") return;
    var proto = window.FTB_FreeTextBox.prototype;
    var goc = proto.GetParentElement;
    if (typeof goc !== "function" || goc.__gemworld) return;

    function phanTuThan(ftb) {
        try {
            return ftb.designEditor.document.body;
        } catch (e) {
            return null;
        }
    }

    var vaLai = function () {
        var p = null;
        try {
            p = goc.apply(this, arguments);
        } catch (e) {
            p = null;
        }
        while (p && p.nodeType !== 1) p = p.parentNode;
        return p || phanTuThan(this) || document.body;
    };
    vaLai.__gemworld = true;
    proto.GetParentElement = vaLai;
})();
