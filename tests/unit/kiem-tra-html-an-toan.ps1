# Kiểm tra bộ lọc HTML của mô tả sản phẩm (HtmlAnToan.cs) mà không cần chạy website.
# Chạy: powershell -ExecutionPolicy Bypass -File tests\unit\kiem-tra-html-an-toan.ps1
$ErrorActionPreference = 'Stop'
$goc = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$nguon = Get-Content (Join-Path $goc 'src\GemWorld.Web\App_Code\HtmlAnToan.cs') -Raw -Encoding UTF8
Add-Type -TypeDefinition $nguon -ReferencedAssemblies System.Web

$dat = 0; $truot = 0
function KiemTra([string]$ten, [string]$thucTe, [string]$monDoi) {
    if ($thucTe -ceq $monDoi) { $script:dat++; Write-Host "PASS $ten" }
    else { $script:truot++; Write-Host "FAIL $ten`n     nhận: $thucTe`n     cần:  $monDoi" }
}

# Định dạng hợp lệ được giữ, thẻ in hoa của FreeTextBox được chuẩn hóa, đoạn trống bị bỏ.
KiemTra 'Giữ định dạng cơ bản' ([HtmlAnToan]::Loc('<P><STRONG>Đá</STRONG> &amp; <I>vàng</I></P><p>&nbsp;</p>')) '<p><strong>Đá</strong> &amp; <em>vàng</em></p>'
KiemTra 'Danh sách tự đóng li' ([HtmlAnToan]::Loc('<ul><li>a<li>b</ul>')) '<ul><li>a</li><li>b</li></ul>'
KiemTra 'Thẻ chưa đóng được đóng' ([HtmlAnToan]::Loc('<b>x <i>y')) '<strong>x <em>y</em></strong>'
KiemTra 'Thẻ đóng thừa bị bỏ' ([HtmlAnToan]::Loc('</p></b>z')) 'z'
KiemTra 'Danh sách trong p (Chrome)' ([HtmlAnToan]::Loc('<p>a</p><p><ul><li>b</li></ul></p>')) '<p>a</p><ul><li>b</li></ul>'
KiemTra 'p lồng p' ([HtmlAnToan]::Loc('<p>a<p>b</p>')) '<p>a</p><p>b</p>'
KiemTra 'p trong li giữ nguyên' ([HtmlAnToan]::Loc('<ul><li><p>a</p></li></ul>')) '<ul><li><p>a</p></li></ul>'
KiemTra 'div thành p' ([HtmlAnToan]::Loc('<div>dòng</div>')) '<p>dòng</p>'

# Mã độc bị loại.
KiemTra 'script bị xóa cả nội dung' ([HtmlAnToan]::Loc('<script>alert(1)</script>ok')) 'ok'
KiemTra 'SCRIPT in hoa, có khoảng trắng' ([HtmlAnToan]::Loc('<SCRIPT >alert(1)</SCRIPT >ok')) 'ok'
KiemTra 'style bị xóa' ([HtmlAnToan]::Loc('<style>p{}</style>ok')) 'ok'
KiemTra 'svg lồng script' ([HtmlAnToan]::Loc('<svg><script>alert(1)</script></svg>ok')) 'ok'
KiemTra 'iframe không đóng' ([HtmlAnToan]::Loc('<iframe src=x>bên trong</iframe')) ''
KiemTra 'img onerror' ([HtmlAnToan]::Loc('<img src=x onerror=alert(1)>chữ')) 'chữ'
KiemTra 'Thuộc tính sự kiện và style' ([HtmlAnToan]::Loc('<p style="color:red" onmouseover="x()">p</p>')) '<p>p</p>'
KiemTra 'Thẻ font bỏ, giữ chữ' ([HtmlAnToan]::Loc('<font color=red>f</font>')) 'f'
KiemTra 'Chú thích có script' ([HtmlAnToan]::Loc('<!-- <script>x</script> -->sau')) 'sau'
KiemTra 'Thẻ script lồng tên' ([HtmlAnToan]::Loc('<scr<script>ipt>alert(1)</script>')) '&lt;scr'
KiemTra 'Chữ đã mã hóa vẫn là chữ' ([HtmlAnToan]::Loc('&lt;script&gt;alert(1)&lt;/script&gt;')) '&lt;script&gt;alert(1)&lt;/script&gt;'
KiemTra 'Dấu < > trong câu' ([HtmlAnToan]::Loc('a < b > c')) 'a &lt; b &gt; c'

# Liên kết.
KiemTra 'javascript: bị bỏ' ([HtmlAnToan]::Loc('<a href="javascript:alert(1)">x</a>')) 'x'
KiemTra 'javascript: có tab mã hóa' ([HtmlAnToan]::Loc('<a href=" jav&#x09;ascript:alert(1)">y</a>')) 'y'
KiemTra 'data: bị bỏ' ([HtmlAnToan]::Loc('<a href="data:text/html,<b>1</b>">d</a>')) 'd'
KiemTra 'https giữ, thêm rel, bỏ target/onclick' ([HtmlAnToan]::Loc('<a href="https://example.com/a?b=1&amp;c=2" onclick="x()" target=_blank>l</a>')) '<a href="https://example.com/a?b=1&amp;c=2" rel="nofollow noopener noreferrer">l</a>'
KiemTra 'mailto giữ' ([HtmlAnToan]::Loc('<a href="mailto:ban@example.com">m</a>')) '<a href="mailto:ban@example.com" rel="nofollow noopener noreferrer">m</a>'

# Mô tả chữ thuần (trước khi có trình soạn thảo).
KiemTra 'Chữ thuần chia đoạn' ([HtmlAnToan]::TuMoTa("Dòng 1`nDòng 2`n`nĐoạn 2")) '<p>Dòng 1<br>Dòng 2</p><p>Đoạn 2</p>'
KiemTra 'Chữ thuần có dấu <' ([HtmlAnToan]::TuMoTa('Size < 5 & > 3')) '<p>Size &lt; 5 &amp; &gt; 3</p>'
KiemTra 'Văn bản thuần cho meta' ([HtmlAnToan]::VanBanThuan('<p>A&amp;B</p><ul><li>x</li></ul>')) 'A&B x'

Write-Host ""
Write-Host "$dat/$($dat + $truot) passed"
if ($truot -gt 0) { exit 1 }
