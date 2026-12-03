using System;
using System.Reflection;
using FreeTextBoxControls;
using FreeTextBoxControls.Support;

/// <summary>
/// Cho FreeTextBox 3.1 (thư viện bắt buộc của dự án) chạy đủ chức năng trên trình duyệt hiện tại.
/// <para>
/// FreeTextBox nhận diện trình duyệt bằng chuỗi User-Agent đời 2006: chỉ IE 5–7 và Firefox có "Gecko/yyyymmdd"
/// được coi là soạn thảo được. Với Chrome, Edge, Safari, Firefox mới, nó bỏ thanh công cụ, gói ngôn ngữ và script,
/// chỉ còn ô văn bản thô. Các trình duyệt này đều hỗ trợ designMode/execCommand mà nhánh Gecko của FreeTextBox dùng,
/// nên chỉ cần đánh dấu lại kết quả nhận diện ngay sau OnInit của control.
/// </para>
/// Gọi <see cref="BatCheDoSoanThao"/> trong Page_Init của trang (Init của control con chạy trước Init của trang).
/// </summary>
public static class TrinhSoanThao
{
    private const BindingFlags RiengTu = BindingFlags.NonPublic | BindingFlags.Instance;

    private static readonly FieldInfo TruongNhanDien = typeof(FreeTextBox).GetField("browserInfo", RiengTu);
    private static readonly FieldInfo TruongCoTheSoan = typeof(BrowserInfo).GetField("isRichCapable", RiengTu);
    private static readonly FieldInfo TruongGecko = typeof(BrowserInfo).GetField("isGecko", RiengTu);
    private static readonly FieldInfo TruongSoanGecko = typeof(BrowserInfo).GetField("isMozillaEditor", RiengTu);
    private static readonly FieldInfo TruongIe = typeof(BrowserInfo).GetField("isMSHTML", RiengTu);

    /// <summary>
    /// Bật khung soạn thảo đầy đủ (thanh công cụ theo ToolbarLayout, script, nhãn nút) cho trình duyệt hiện tại.
    /// Trả false nếu không áp dụng được (phiên bản FreeTextBox khác); khi đó control vẫn dùng RenderMode đã khai báo.
    /// </summary>
    public static bool BatCheDoSoanThao(FreeTextBox trinhSoan)
    {
        if (trinhSoan == null) throw new ArgumentNullException("trinhSoan");
        if (TruongNhanDien == null || TruongCoTheSoan == null || TruongGecko == null || TruongSoanGecko == null || TruongIe == null)
            return false;

        BrowserInfo nhanDien = TruongNhanDien.GetValue(trinhSoan) as BrowserInfo;
        if (nhanDien == null) return false;
        if (nhanDien.IsRichCapable) return true;   // IE cũ, Firefox cũ: FreeTextBox tự xử lý.

        TruongIe.SetValue(nhanDien, false);
        TruongGecko.SetValue(nhanDien, true);
        TruongSoanGecko.SetValue(nhanDien, true);
        TruongCoTheSoan.SetValue(nhanDien, true);

        // OnInit đã bỏ qua bước tạo thanh công cụ vì lúc đó trình duyệt bị coi là không soạn được.
        if (trinhSoan.Toolbars.Count == 0 && trinhSoan.AutoGenerateToolbarsFromString && !string.IsNullOrEmpty(trinhSoan.ToolbarLayout))
        {
            foreach (Toolbar thanh in ToolbarGenerator.ToolbarsFromString(trinhSoan.ToolbarLayout))
                trinhSoan.Toolbars.Add(thanh);
        }
        return true;
    }
}
