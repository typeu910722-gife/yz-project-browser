$ErrorActionPreference='Continue'; $ProgressPreference='SilentlyContinue'
New-Item -ItemType Directory -Force out | Out-Null; Start-Transcript out\log.txt | Out-Null
$PUB='CN=505DA6D2-7487-4DE5-B663-97E158DFE4D7'; $env:PFN='YZProJect.YZProJect_jqr94est38v94'; $env:LISTTOOL='list_games'
$kit=(Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\10.*\x64\makeappx.exe' | Sort-Object FullName | Select-Object -Last 1).DirectoryName; "KIT $kit"
& "$kit\makepri.exe" createconfig /cf pri.xml /dq zh-Hant-TW /o | Out-Null
[xml]$x=Get-Content pri.xml; $p=$x.resources.SelectSingleNode('packaging'); if($p){[void]$x.resources.RemoveChild($p)}; $x.Save("$pwd\pri.xml")
& "$kit\makepri.exe" new /pr pkg /cf pri.xml /mn pkg\AppxManifest.xml /of pkg\resources.pri /o | Select-Object -Last 4
& "$kit\makeappx.exe" pack /d pkg /p YZProJect.msix /o | Select-Object -Last 3
Get-Item YZProJect.msix | Select-Object Name,Length | Format-List
# 測試用的簽章（只在這台測試機器有效，正式的由微軟簽）
$c=New-SelfSignedCertificate -Type Custom -Subject $PUB -KeyUsage DigitalSignature -FriendlyName t -CertStoreLocation Cert:\CurrentUser\My -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3','2.5.29.19={text}')
Export-Certificate -Cert $c -FilePath t.cer | Out-Null; Import-Certificate -FilePath t.cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null
Copy-Item YZProJect.msix signed.msix; & "$kit\signtool.exe" sign /fd SHA256 /sha1 $c.Thumbprint signed.msix | Select-Object -Last 3
Add-AppxPackage signed.msix; $a=Get-AppxPackage YZProJect.YZProJect; if($a){"PASS installed $($a.PackageFullName)"}else{"FAIL install"}; if($a.PackageFamilyName -eq $env:PFN){'PASS family name matches the Store'}else{"FAIL family $($a.PackageFamilyName)"}
npm i -g @anthropic-ai/claude-code 2>&1 | Select-Object -Last 1; claude --version
Start-Process "shell:AppsFolder\$($env:PFN)!YZProJect"; Start-Sleep 14; if(Get-Process YZProJect -ErrorAction SilentlyContinue){'PASS opens from Start menu'}else{'FAIL start menu'}
powershell -NoProfile -File test\shot.ps1 out\0-start.png; Get-Process YZProJect -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | ForEach-Object {[void]$_.CloseMainWindow()}; Start-Sleep 5; if(Get-Process YZProJect -ErrorAction SilentlyContinue){'FAIL did not close';taskkill /f /im YZProJect.exe}
Remove-Item "$env:LOCALAPPDATA\Packages\$env:PFN\LocalCache\YZProJect" -Recurse -Force -ErrorAction SilentlyContinue
node test\win.mjs 2>&1
Remove-Item "$env:APPDATA\ToyboxBrowser" -Recurse -ErrorAction SilentlyContinue
$d="$env:LOCALAPPDATA\Packages\$env:PFN"; Get-AppxPackage YZProJect.YZProJect | Remove-AppxPackage; Start-Sleep 4; if(Test-Path "$d\LocalCache\YZProJect"){'FAIL leftovers after uninstall'}else{'PASS uninstall cleans up'}
$w='C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe'
if(Test-Path $w){ & $w reset | Out-Null; & $w test -appxpackagepath "$pwd\signed.msix" -reportoutputpath "$pwd\out\wack.xml" | Select-Object -Last 5; if(Test-Path out\wack.xml){[xml]$r=Get-Content out\wack.xml; "WACK overall $($r.REPORT.OVERALL_RESULT)"; $r.SelectNodes('//TEST') | ForEach-Object {"  $($_.RESULT.InnerText) | $($_.NAME)"; if($_.RESULT.InnerText -match 'FAIL|WARN'){$_.MESSAGES.MESSAGE | ForEach-Object {"     $($_.TEXT)"}}} } } else {'WACK not here'}
Stop-Transcript | Out-Null
exit 0
