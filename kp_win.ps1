$ErrorActionPreference = "Continue"
$out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null
function Write-Result($t){ Write-Host $t; Add-Content -Path "$out\result.txt" -Value $t -Encoding utf8 }
$exe = "$env:RUNNER_TEMP\KP.exe"
Write-Result ("Windows " + (Get-CimInstance Win32_OperatingSystem).Caption)
curl.exe -fsSL --retry 3 -o $exe https://d3mb67z9ki82yk.cloudfront.net/KindlePreviewerSetup.exe; Write-Result "ダウンロード 終了コード $LASTEXITCODE"
$s = Get-AuthenticodeSignature $exe; Write-Result "署名 $($s.Status) $($s.SignerCertificate.Subject)"
$fs = [IO.File]::OpenRead($exe); $buf = New-Object byte[] 4000000; [void]$fs.Read($buf,0,$buf.Length); $fs.Close()
$m = [regex]::Match([Text.Encoding]::ASCII.GetString($buf),'requestedExecutionLevel[^>]*'); Write-Result "必要な権限 $($m.Value)"
$p = Start-Process $exe -ArgumentList '/S' -PassThru; if(-not $p.WaitForExit(600000)){ Write-Result 'インストールが時間内に終わらない' } else { Write-Result "インストール 終了コード $($p.ExitCode)" }
Get-AppxPackage *KindlePreviewer* | Format-List Name,Version,PackageFamilyName,InstallLocation | Out-String | Add-Content "$out\result.txt" -Encoding utf8
$cli = "$env:LOCALAPPDATA\Microsoft\WindowsApps\kindlepreviewer4.exe"; Write-Result "起動用ファイル $(Test-Path $cli)"
foreach($b in 'yoko','tate'){
  New-Item -ItemType Directory -Force "$out\convert-$b" | Out-Null
  $p = Start-Process $cli -ArgumentList "`"$PWD\sample\$b.epub`" --convert --log --qualitychecks --locale ja --output `"$out\convert-$b`"" -PassThru -NoNewWindow -RedirectStandardOutput "$out\convert-$b.txt"
  if($p.WaitForExit(400000)){ Write-Result "$b 変換 終了コード $($p.ExitCode)" } else { Write-Result "$b 変換が時間内に終わらない" }
}
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
foreach($b in 'yoko','tate'){
  Start-Process $cli -ArgumentList "`"$PWD\sample\$b.epub`" --showpreview --locale ja"
  1..4 | ForEach-Object { Start-Sleep 25
    $r=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $bmp=New-Object Drawing.Bitmap $r.Width,$r.Height
    $g=[Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($r.Location,[Drawing.Point]::Empty,$r.Size); $bmp.Save("$out\screen-$b-$_.png"); $g.Dispose(); $bmp.Dispose() }
}
Get-Process | Where-Object { $_.ProcessName -match 'kindle|kpr|java' } | Format-Table ProcessName,MainWindowTitle -AutoSize | Out-String | Set-Content "$out\process.txt" -Encoding utf8
exit 0
