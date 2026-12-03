# 클립보드에 HTML(+글자) 넣기. Set-Clipboard -AsHtml은 한글을 ANSI(CP949)로 넣어 브라우저에서 깨진다(2026-11-28 네이버 시험).
# 그래서 CF_HTML 머리말과 위치(바이트)를 UTF-8 기준으로 직접 만든다. 인자: HTML 조각 파일, 글자 파일(둘 다 UTF-8)
param([string]$HtmlPath, [string]$TextPath)
Add-Type -AssemblyName System.Windows.Forms
$enc = New-Object System.Text.UTF8Encoding($false)
$frag = [IO.File]::ReadAllText($HtmlPath, $enc)
$plain = [IO.File]::ReadAllText($TextPath, $enc)
$pre = "<html><head><meta charset=`"utf-8`"></head><body><!--StartFragment-->"
$post = "<!--EndFragment--></body></html>"
$hdr = "Version:0.9`r`nStartHTML:{0:D10}`r`nEndHTML:{1:D10}`r`nStartFragment:{2:D10}`r`nEndFragment:{3:D10}`r`n"
$startHtml = $enc.GetByteCount(($hdr -f 0, 0, 0, 0))
$startFrag = $startHtml + $enc.GetByteCount($pre)
$endFrag = $startFrag + $enc.GetByteCount($frag)
$endHtml = $endFrag + $enc.GetByteCount($post)
$all = ($hdr -f $startHtml, $endHtml, $startFrag, $endFrag) + $pre + $frag + $post
$data = New-Object System.Windows.Forms.DataObject
$data.SetData("HTML Format", (New-Object System.IO.MemoryStream(, $enc.GetBytes($all))))
$data.SetData([System.Windows.Forms.DataFormats]::UnicodeText, $plain)
[System.Windows.Forms.Clipboard]::SetDataObject($data, $true)
