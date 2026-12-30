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
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
function Save-Screen($n){ $r=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $bmp=New-Object Drawing.Bitmap $r.Width,$r.Height
  $g=[Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($r.Location,[Drawing.Point]::Empty,$r.Size); $bmp.Save("$out\$n.png"); $g.Dispose(); $bmp.Dispose() }
function Write-Title($t){ Write-Result ("$t " + ((Get-Process KindlePreviewerApp -ErrorAction SilentlyContinue | ForEach-Object { $_.MainWindowTitle }) -join ' / ')) }
$book = "$env:RUNNER_TEMP\book.epub"
Copy-Item sample\tate.epub $book -Force
Start-Process $cli -ArgumentList "`"$book`" --showpreview --locale ja"; Start-Sleep 75; Save-Screen reopen-1; Write-Title '修正前'
Get-Process KindlePreviewerApp -ErrorAction SilentlyContinue | ForEach-Object { Write-Result "終了の指示 $($_.CloseMainWindow())" }
Start-Sleep 10; Write-Result "終了後に残った画面 $(@(Get-Process KindlePreviewerApp -ErrorAction SilentlyContinue).Count)"
Copy-Item sample\tate_fixed.epub $book -Force; Write-Result "上書き $?"
Start-Process $cli -ArgumentList "`"$book`" --showpreview --locale ja"; Start-Sleep 75; Save-Screen reopen-2; Write-Title '修正後'
exit 0
