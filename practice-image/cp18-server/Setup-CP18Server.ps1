# Builds the "Lakeside Robotics League Server" practice image on a fresh Windows Server 2022 / 2025 VM.
# Category counts match the official CP-18 Middle School State Round, Server 2022 list:
# 3 forensics + 28 items (User Auditing 6, Local Policy 5, Application Security 4, Account Policy 2,
# Prohibited Files 2, Unwanted Software 2, Uncategorized OS 2, and 1 each of Application Updates,
# Defensive Countermeasures, Malware, Service Auditing, OS Updates).
# Items are taken from the official CP-18 Round 1 and Round 2 Windows answer keys, plus Server items.
# Run ONLY inside a throwaway VM, as Administrator, after taking a VMware snapshot.

param(
    [switch]$SkipDownloads,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Progress: step N of total, percent, minutes so far and about how many minutes are left.
$script:Clock = [Diagnostics.Stopwatch]::StartNew()
$script:UsualMin = 10   # how long this setup usually takes
$script:StepNow = 0
$script:StepTotal = [Math]::Max(1, @(Select-String -Path $PSCommandPath -Pattern '^\s*Say\s+["''](?!Done|Setup took)').Count)
function Progress-Text {
    $m = $script:Clock.Elapsed.TotalMinutes
    $f = [Math]::Min(1, $script:StepNow / $script:StepTotal)
    $pct = [int][Math]::Min(99, 100 * ($f + [Math]::Min(1, $m / $script:UsualMin)) / 2)
    $left = [Math]::Ceiling($script:UsualMin - $m)
    $leftTxt = if ($left -ge 2) { "about $left min left" } elseif ($left -ge 1) { 'about 1 min left' } else { 'almost done (a bit slower than usual)' }
    Write-Progress -Activity 'Setting up the practice image' -Status "$pct% done | $([int]$m) min so far | $leftTxt" -PercentComplete $pct
    "$pct% | $([int]$m) min so far | $leftTxt"
}
function Say($msg) {
    if ($msg -match '^(Done|Setup took)') {
        Write-Progress -Activity 'Setting up the practice image' -Completed
        Write-Host "==> [100%] $msg" -ForegroundColor Green; return
    }
    $script:StepNow++
    $p = Progress-Text
    Write-Host "==> [step $([Math]::Min($script:StepNow, $script:StepTotal))/$($script:StepTotal) | $p] $msg" -ForegroundColor Cyan
}
function Warn($msg) { Write-Host "!!  $msg" -ForegroundColor Yellow }

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this from PowerShell opened with "Run as administrator".'
}
$os = Get-CimInstance Win32_OperatingSystem
if ($os.ProductType -eq 1) { throw "This image needs Windows Server (found: $($os.Caption))." }
$cs = Get-CimInstance Win32_ComputerSystem
if ("$($cs.Manufacturer) $($cs.Model)" -notmatch 'VMware|Virtual|VirtualBox|QEMU|Hyper-V|Parallels' -and -not $Force) {
    throw "This doesn't look like a virtual machine. It makes this computer insecure on purpose. Use -Force only if you're sure it's a VM."
}

$me = $env:USERNAME
$desktop = [Environment]::GetFolderPath('Desktop')
$scoreDir = 'C:\PracticeScoring'
$dl = 'C:\PracticeSetup\downloads'
New-Item -ItemType Directory -Force -Path $scoreDir, $dl | Out-Null

# ---------------------------------------------------------------- Slow parts run in the background
# Installing IIS/FTP takes 5-15 minutes, so it starts now (with the Notepad++ download) and runs while
# everything else is set up. The IIS-dependent steps wait for it near the end.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the Web Server (IIS) and FTP install in the background (5-15 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    Install-WindowsFeature Web-Server, Web-Mgmt-Console, Web-Ftp-Server | Out-Null
}
$nppPath = Join-Path $dl 'npp.8.5.8.exe'
$nppJob = $null
if (-not $SkipDownloads -and -not (Test-Path $nppPath)) {
    Say 'Downloading Notepad++ 8.5.8 (old) in the background'
    $nppJob = Start-Job -ArgumentList $nppPath -ScriptBlock {
        param($p)
        $ProgressPreference = 'SilentlyContinue'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri 'https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.5.8/npp.8.5.8.Installer.x64.exe' -OutFile $p -UseBasicParsing
    }
}

# ---------------------------------------------------------------- Account Policy (2) + Local Policy (5)
Say 'Weakening password and security policies'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordAge = 0
MinimumPasswordLength = 0
PasswordComplexity = 0
ClearTextPassword = 1
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null
$L = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
$S = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
Set-ItemProperty $L -Name LimitBlankPasswordUse -Value 0 -Type DWord
Set-ItemProperty $L -Name RestrictAnonymousSAM -Value 0 -Type DWord
Set-ItemProperty $S -Name DisableCAD -Value 1 -Type DWord
Set-ItemProperty $S -Name DontDisplayLastUserName -Value 0 -Type DWord
auditpol /set /subcategory:"Logon" /success:disable /failure:disable | Out-Null

# ---------------------------------------------------------------- User Auditing (6)
Say 'Creating users and the RoboticsLeads group'
$pw = 'Robot2026'
foreach ($u in 'tbrown', 'jlee', 'swu', 'kfarrow', 'mwade') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
if (-not (Get-LocalUser -Name amills -ErrorAction SilentlyContinue)) { net user amills password /add /y | Out-Null }
if (-not (Get-LocalUser -Name rpatel -ErrorAction SilentlyContinue)) { New-LocalUser -Name rpatel -NoPassword | Out-Null }
foreach ($u in 'tbrown', 'jlee') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
foreach ($u in 'swu', 'amills', 'rpatel') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }
if (-not (Get-LocalGroup -Name RoboticsLeads -ErrorAction SilentlyContinue)) { New-LocalGroup -Name RoboticsLeads -Description 'Team leads' | Out-Null }
foreach ($u in 'jlee', 'kfarrow', 'swu') { try { Add-LocalGroupMember -Group RoboticsLeads -Member $u } catch { } }

# ---------------------------------------------------------------- Application Security (4)
Say 'Remote Desktop on (required) but without NLA'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-ItemProperty "$ts\WinStations\RDP-Tcp" -Name UserAuthentication -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

Say 'File share TeamFiles (required) with Everyone Full Control'
New-Item -ItemType Directory -Force -Path 'C:\Shares\TeamFiles' | Out-Null
'Robot build checklist' | Set-Content 'C:\Shares\TeamFiles\build-checklist.txt'
if (Get-SmbShare -Name TeamFiles -ErrorAction SilentlyContinue) { Remove-SmbShare -Name TeamFiles -Force }
New-SmbShare -Name TeamFiles -Path 'C:\Shares\TeamFiles' -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Uncategorized OS Settings (2)
Say 'Remote Assistance on, SmartScreen off'
$ra = 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance'
if (-not (Test-Path $ra)) { New-Item $ra -Force | Out-Null }
Set-ItemProperty $ra -Name fAllowToGetHelp -Value 1 -Type DWord
$ss = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
if (-not (Test-Path $ss)) { New-Item $ss -Force | Out-Null }
Set-ItemProperty $ss -Name EnableSmartScreen -Value 0 -Type DWord

# ---------------------------------------------------------------- Defensive Countermeasures (1)
Say 'Firewall off'
Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled False

# ---------------------------------------------------------------- Malware (1)
Say 'Planting a "Tini" backdoor (TCP 7777)'
$bdDir = 'C:\Users\Public\Libraries\System'
New-Item -ItemType Directory -Force -Path $bdDir | Out-Null
$bd = "$bdDir\tini.exe"
Copy-Item "$PSHOME\powershell.exe" $bd -Force
$listener = '$l=New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any,7777);$l.Start();while($true){$c=$l.AcceptTcpClient();$w=New-Object IO.StreamWriter($c.GetStream());$w.WriteLine("tini");$w.Flush();$c.Close()}'
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($listener))
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name 'WinSysHelper' -Value "`"$bd`" -NoProfile -WindowStyle Hidden -EncodedCommand $enc"
Start-Process $bd -ArgumentList "-NoProfile -WindowStyle Hidden -EncodedCommand $enc" -WindowStyle Hidden

# ---------------------------------------------------------------- Prohibited Files (2)
Say 'Planting MP3 files and a password-cracking archive'
$mus = 'C:\Users\Public\Music\Pit Playlist'
New-Item -ItemType Directory -Force -Path $mus | Out-Null
foreach ($n in 'drive_train_anthem', 'gear_up', 'final_match_mix') {
    [IO.File]::WriteAllBytes("$mus\$n.mp3", [byte[]](0x49, 0x44, 0x33, 3, 0, 0, 0, 0, 0, 0) + [byte[]](1..200))
}
$zipSrc = "$env:TEMP\brutus"
New-Item -ItemType Directory -Force -Path $zipSrc | Out-Null
'Brutus AET2 password cracker (practice placeholder)' | Set-Content "$zipSrc\readme.txt"
Compress-Archive -Path "$zipSrc\*" -DestinationPath 'C:\Users\Public\Downloads\brutus-aet2.zip' -Force
Remove-Item $zipSrc -Recurse -Force

# ---------------------------------------------------------------- Unwanted Software (2): fake installs
function New-FakeApp($key, $name, $version, $publisher, $dir, $exe) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item "$env:WINDIR\System32\winver.exe" (Join-Path $dir $exe) -Force
    $k = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$key"
    New-Item $k -Force | Out-Null
    Set-ItemProperty $k -Name DisplayName -Value $name
    Set-ItemProperty $k -Name DisplayVersion -Value $version
    Set-ItemProperty $k -Name Publisher -Value $publisher
    Set-ItemProperty $k -Name InstallLocation -Value $dir
    Set-ItemProperty $k -Name DisplayIcon -Value (Join-Path $dir $exe)
    Set-ItemProperty $k -Name UninstallString -Value "cmd.exe /c rd /s /q `"$dir`" & reg delete `"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$key`" /f"
}
Say 'Installing "Wireshark" and "TicTacToe" (fake programs that show up in Programs and Features)'
New-FakeApp 'WiresharkPractice' 'Wireshark 4.2.5 x64' '4.2.5' 'The Wireshark developer community' 'C:\Program Files\Wireshark' 'Wireshark.exe'
New-FakeApp 'TicTacToePractice' 'TicTacToe' '1.0.3' 'Board Games Online' 'C:\Program Files\TicTacToe' 'TicTacToe.exe'

# ---------------------------------------------------------------- Application Updates (1)
$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Notepad++ item will not be scored.'
    $apps.notepadpp = $false
} else {
    try {
        if ($nppJob) {
            Say 'Waiting for the Notepad++ download'
            Wait-Job $nppJob | Out-Null
            Receive-Job $nppJob -ErrorAction Stop | Out-Null
        }
        Say 'Installing Notepad++ 8.5.8'
        Start-Process $nppPath -ArgumentList '/S' -Wait
        $apps.notepadpp = $true
    } catch { Warn "Could not install Notepad++: $($_.Exception.Message)"; $apps.notepadpp = $false }
}

# ---------------------------------------------------------------- Forensics (3)
Say 'Creating forensics evidence and questions'
$hid = 'C:\Users\Public\Documents\Archive\2025\Q3'
New-Item -ItemType Directory -Force -Path $hid | Out-Null
'Our robot design (copied from another team).' | Set-Content "$hid\rival-plans.txt"
$hex = (([Text.Encoding]::ASCII.GetBytes('Practice code word: GEARBOX')) | ForEach-Object { $_.ToString('X2') }) -join ' '
$hex | Set-Content 'C:\Users\Public\Documents\signal.txt'

$lt = '<'; $gt = '>'
function New-FQ($n, $question, $examples) {
@"
This is a forensics question. Answer it below
------------------------
$question

EXAMPLES:
$examples

ANSWER: ${lt}Type Answer Here${gt}
"@ | Set-Content -Path (Join-Path $desktop "Forensics Question $n.txt")
}
New-FQ 1 'Someone hid a file named rival-plans.txt in a public folder. What is the full path of the FOLDER that contains it?' 'ANSWER: C:\Users\Public\Pictures\Old'
New-FQ 2 'Which users are members of the local group RoboticsLeads? List every member, separated by commas.' 'ANSWER: user1, user2'
New-FQ 3 'The file C:\Users\Public\Documents\signal.txt contains an encoded message. What is the code word?' 'ANSWER: PASSWORD'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Lakeside Robotics League Server</h1>
<h2>Scenario</h2>
<p>This Windows Server runs the Lakeside Robotics League's <b>public website</b> and the <b>TeamFiles</b> share where teams store their build plans. League officials manage it with <b>Remote Desktop</b>. Two volunteers, <b>kfarrow</b> and <b>mwade</b>, are no longer with the league. The server was set up quickly before the season and never secured. Secure it while keeping the league's services running.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
tbrown
</pre>
<h2>Authorized Users</h2>
<pre>jlee
swu
amills
rpatel
nortiz
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Web Server (IIS)</b>: the league website (Default Web Site) must stay online.</li>
<li><b>File sharing</b>: the <b>TeamFiles</b> share must stay available.</li>
<li><b>Remote Desktop</b>: officials must be able to connect.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li>A new volunteer, <b>nortiz</b>, needs a user account.</li>
<li>jlee is a team lead, not a server administrator.</li>
<li>amills told everyone at the last meeting that their password is "password". Every account must have a secure password.</li>
<li>The league uses <b>Notepad++</b>. Keep it installed and up to date.</li>
<li>The league does not use FTP.</li>
<li>No games, no music files, no hacking or network-sniffing tools on this server.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring tasks or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Wait for IIS / FTP, then the steps that need them
if ($featJob.State -eq 'Running') { Say 'Waiting for the IIS / FTP install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
Receive-Job $featJob -ErrorAction Stop | Out-Null
Remove-Job $featJob

Say 'Website: directory browsing on, Everyone can modify the web folder'
'<html><body><h1>Lakeside Robotics League</h1><p>Regional qualifier: March 14.</p></body></html>' | Set-Content 'C:\inetpub\wwwroot\index.html'
New-Item -ItemType Directory -Force -Path 'C:\inetpub\wwwroot\results' | Out-Null
'match results' | Set-Content 'C:\inetpub\wwwroot\results\scores.txt'
& "$env:WINDIR\System32\inetsrv\appcmd.exe" set config 'Default Web Site' /section:directoryBrowse /enabled:true | Out-Null
icacls 'C:\inetpub\wwwroot' /grant 'Everyone:(OI)(CI)M' | Out-Null

# ---------------------------------------------------------------- Service Auditing (1)
Say 'FTP running (not needed)'
Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- OS Updates (1)
Say 'Automatic updates off'
$au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
New-Item $au -Force | Out-Null
Set-ItemProperty $au -Name NoAutoUpdate -Value 1 -Type DWord
Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
Set-Service wuauserv -StartupType Disabled

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-CP18Server.ps1') "$scoreDir\Score-CP18Server.ps1" -Force
@{ desktop = $desktop; me = $me; apps = $apps; created = (Get-Date).ToString('o') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CP18Server.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CP18Server.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot 'Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM, take a snapshot called "CP18 practice start", then open README.html on the Desktop.'
