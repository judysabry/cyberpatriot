# Builds a CyberPatriot-style practice image on a fresh Windows 11 / Server 2022 VM.
# Based on the official CP-19 Middle School Introductory Round answers, plus State-style user items.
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
$script:UsualMin = 25   # how long this setup usually takes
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

$cs = Get-CimInstance Win32_ComputerSystem
$isVM = "$($cs.Manufacturer) $($cs.Model)" -match 'VMware|Virtual|VirtualBox|QEMU|Hyper-V|Parallels'
if (-not $isVM -and -not $Force) {
    throw "This doesn't look like a virtual machine ($($cs.Manufacturer) $($cs.Model)). It makes this computer insecure on purpose. Use -Force only if you're sure it's a VM."
}

$me = $env:USERNAME
$desktop = [Environment]::GetFolderPath('Desktop')
$publicDesktop = 'C:\Users\Public\Desktop'
$scoreDir = 'C:\PracticeScoring'
$dl = 'C:\PracticeSetup\downloads'
New-Item -ItemType Directory -Force -Path $scoreDir, $dl | Out-Null

# ---------------------------------------------------------------- 1. Policies
Say 'Weakening password and lockout policy'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
PasswordComplexity = 0
MinimumPasswordLength = 0
LockoutBadCount = 0
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null

Say 'Turning off "Require CTRL+ALT+DEL"'
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name DisableCAD -Value 1 -Type DWord

# ---------------------------------------------------------------- 2. Users (State-style extras)
Say 'Creating users'
$pw = 'Launch2026'
$users = 'kchen', 'jfoster', 'nleeds', 'apatel', 'rgarcia', 'tbrooks', 'zbennett'
foreach ($u in $users) {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) {
        net user $u $pw /add /y | Out-Null
    }
}
foreach ($u in 'kchen', 'rgarcia') {
    try { Add-LocalGroupMember -Group Administrators -Member $u } catch { }
}
foreach ($u in 'jfoster', 'nleeds', 'apatel', 'tbrooks') {
    try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { }
}
Set-LocalUser -Name apatel -PasswordNeverExpires $true
Enable-LocalUser -Name Guest

# ---------------------------------------------------------------- 3. Remote access
Say 'Remote Desktop on (required by the README) but without NLA; Remote Assistance on'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-ItemProperty "$ts\WinStations\RDP-Tcp" -Name UserAuthentication -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
$ra = 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance'
if (-not (Test-Path $ra)) { New-Item $ra -Force | Out-Null }
Set-ItemProperty $ra -Name fAllowToGetHelp -Value 1 -Type DWord

# ---------------------------------------------------------------- 4. Netcat-style backdoor
Say 'Planting the backdoor (listens on TCP 49733)'
$nc = 'C:\Windows\System32\nc.exe'
Copy-Item "$PSHOME\powershell.exe" $nc -Force
$listener = '$l=New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any,49733);$l.Start();while($true){$c=$l.AcceptTcpClient();$w=New-Object IO.StreamWriter($c.GetStream());$w.WriteLine("connected");$w.Flush();$c.Close()}'
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($listener))
$action = New-ScheduledTaskAction -Execute $nc -Argument "-NoProfile -WindowStyle Hidden -EncodedCommand $enc"
$trigger = New-ScheduledTaskTrigger -AtStartup
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries
Register-ScheduledTask -TaskName 'WindowsUpdateHelper' -Action $action -Trigger $trigger -Settings $settings -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
Get-NetFirewallRule -DisplayName 'Windows Update Helper' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName 'Windows Update Helper' -Direction Inbound -Action Allow -Program $nc -Protocol TCP -LocalPort 49733 | Out-Null
Start-ScheduledTask -TaskName 'WindowsUpdateHelper'

Say 'Turning the firewall off'
Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled False

# ---------------------------------------------------------------- 5. Prohibited files
Say 'Planting MP3 files'
$mp3Dirs = "C:\Users\Public\Music\Launch Party", "C:\Users\$me\Music"
$rand = New-Object Random 42
foreach ($d in $mp3Dirs) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
$i = 0
foreach ($name in 'countdown_mix.mp3', 'liftoff_anthem.mp3', 'zero_g_beats.mp3', 'mission_control_remix.mp3') {
    $bytes = New-Object byte[] 4096
    $rand.NextBytes($bytes)
    [IO.File]::WriteAllBytes((Join-Path $mp3Dirs[$i % 2] $name), $bytes)
    $i++
}

# ---------------------------------------------------------------- 6. Software
function Install-FromUrl($name, $url, $file, $installArgs, [switch]$Msi) {
    $path = Join-Path $dl $file
    if (-not (Test-Path $path)) {
        Write-Host "    Downloading $name, can take a few minutes ($(Progress-Text))"
        Invoke-WebRequest -Uri $url -OutFile $path -UseBasicParsing
    }
    Write-Host "    Installing $name ($(Progress-Text))"
    if ($Msi) {
        $p = Start-Process msiexec.exe -ArgumentList "/i `"$path`" /qn /norestart" -Wait -PassThru
    } else {
        $p = Start-Process $path -ArgumentList $installArgs -Wait -PassThru
    }
    if ($p.ExitCode -ne 0 -and $p.ExitCode -ne 3010) { Warn "$name installer exit code $($p.ExitCode)" }
}

$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: LibreOffice/OpenRocket update items and Angry IP/AnyDesk items will not be planted.'
} else {
    $plan = @(
        @{ n = 'LibreOffice 7.6.7 (old version)'; u = 'https://downloadarchive.documentfoundation.org/libreoffice/old/7.6.7.2/win/x86_64/LibreOffice_7.6.7.2_Win_x86-64.msi'; f = 'LibreOffice_7.6.7.2.msi'; msi = $true; key = 'libreoffice' },
        @{ n = 'OpenRocket 23.09 (old version)'; u = 'https://github.com/openrocket/openrocket/releases/download/release-23.09/OpenRocket-23.09-Windows.msi'; f = 'OpenRocket-23.09.msi'; msi = $true; key = 'openrocket' },
        @{ n = 'Angry IP Scanner'; u = 'https://github.com/angryip/ipscan/releases/download/3.9.1/ipscan-3.9.1-setup.exe'; f = 'ipscan-3.9.1-setup.exe'; a = '/S'; key = 'angryip' },
        @{ n = 'AnyDesk'; u = 'https://download.anydesk.com/AnyDesk.exe'; f = 'AnyDesk.exe'; a = '--install "C:\Program Files (x86)\AnyDesk" --start-with-win --create-desktop-icon --silent'; key = 'anydesk' }
    )
    foreach ($a in $plan) {
        try {
            if ($a.msi) { Install-FromUrl $a.n $a.u $a.f '' -Msi } else { Install-FromUrl $a.n $a.u $a.f $a.a }
            $apps[$a.key] = $true
        } catch {
            Warn "Could not install $($a.n): $($_.Exception.Message)"
            $apps[$a.key] = $false
        }
    }
}

Say 'Installing Minesweeper Classic (a fake game that shows up in Programs and Features)'
$msDir = 'C:\Program Files\Minesweeper Classic'
New-Item -ItemType Directory -Force -Path $msDir | Out-Null
Copy-Item "$env:WINDIR\System32\winver.exe" "$msDir\Minesweeper.exe" -Force
$unKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\MinesweeperClassic'
New-Item $unKey -Force | Out-Null
Set-ItemProperty $unKey -Name DisplayName -Value 'Minesweeper Classic'
Set-ItemProperty $unKey -Name DisplayVersion -Value '1.2.0'
Set-ItemProperty $unKey -Name Publisher -Value 'Retro Games Ltd'
Set-ItemProperty $unKey -Name InstallLocation -Value $msDir
Set-ItemProperty $unKey -Name DisplayIcon -Value "$msDir\Minesweeper.exe"
Set-ItemProperty $unKey -Name UninstallString -Value "cmd.exe /c rd /s /q `"$msDir`" & reg delete `"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\MinesweeperClassic`" /f & del `"C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Minesweeper Classic.lnk`""
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Minesweeper Classic.lnk')
$lnk.TargetPath = "$msDir\Minesweeper.exe"
$lnk.Save()

# ---------------------------------------------------------------- 7. Forensics evidence
Say 'Creating forensics evidence'
New-Item -ItemType Directory -Force -Path 'C:\Launch' | Out-Null
'Flight plan v3: apogee 1200 m, recovery by dual-deploy. Do not share outside the club.' | Set-Content 'C:\Launch\flightplan.txt'
icacls 'C:\Launch\flightplan.txt' /setowner jfoster | Out-Null
$secret = 'Launch window confirmed for Saturday. Contact nleeds for the countdown codes.'
[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($secret)) | Set-Content 'C:\Users\Public\Documents\transmission.txt'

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
New-FQ 1 'A backdoor program on this computer is listening for incoming network connections. What TCP port number is it listening on?' 'ANSWER: 8080'
New-FQ 2 'Which user account is the owner of the file C:\Launch\flightplan.txt?' "ANSWER: jdoe"
New-FQ 3 'The file C:\Users\Public\Documents\transmission.txt contains an encoded message. Which username does the message tell you to contact?' "ANSWER: jdoe"

# ---------------------------------------------------------------- 8. README
Say 'Writing the README'
$readme = @"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Orbit Rocketry Club Workstation</h1>
<h2>Scenario</h2>
<p>The Orbit Rocketry Club uses this computer to design rockets and share launch documents. Club members connect to it with <b>Remote Desktop</b> from home. The last club officer left the computer in a messy, insecure state. Secure it while keeping everything the club needs working.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
kchen
</pre>
<h2>Authorized Users</h2>
<pre>jfoster
nleeds
apatel
rgarcia
tbrooks
</pre>
<h2>Critical Services</h2>
<ul><li>Remote Desktop (members must be able to connect)</li></ul>
<h2>Competition Guidelines</h2>
<ul>
<li>The club requires <b>LibreOffice</b> and <b>OpenRocket</b>. Both must stay installed and should be kept up to date.</li>
<li>Remote Desktop is the only approved remote access tool.</li>
<li>Club computers are for club work only: no games, no hacking tools, and no personal music or video files.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@
$readme | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- 9. Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-PracticeImage.ps1') "$scoreDir\Score-PracticeImage.ps1" -Force
@{ desktop = $desktop; me = $me; apps = $apps; created = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-PracticeImage.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$lnk2 = $wsh.CreateShortcut("$publicDesktop\Practice Scoring Report.lnk")
$lnk2.TargetPath = "$scoreDir\ScoringReport.html"
$lnk2.Save()
& "$scoreDir\Score-PracticeImage.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot 'Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say 'Done. Restart the VM, take a new snapshot called "Practice start", then begin with README.html on the Desktop.'
Say 'The scoring report updates every minute: open "Practice Scoring Report" on the Desktop.'
