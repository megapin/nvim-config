# ime-en.cs → ime-en.exe (윈도우에 들어 있는 .NET Framework 컴파일러만 씀, 따로 설치할 것 없음)
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /optimize /target:exe "/out:$PSScriptRoot\ime-en.exe" "$PSScriptRoot\ime-en.cs"
