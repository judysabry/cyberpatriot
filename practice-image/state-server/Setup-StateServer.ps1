# Builds a State-Round-style practice image on a fresh Windows Server 2022 / 2025 VM.
# Matches the official CP-XVI Middle School State Round Server 2022 category counts:
# 3 forensics + 27 items (Application Security 6, User Auditing 4, Local Policy 3, ...).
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
if ($os.ProductType -eq 1) { throw "This image needs Windows Server (found: $($os.Caption)). For Windows 11, use Setup-PracticeImage.ps1." }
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
# Installing IIS/FTP/SMB1 takes 5-15 minutes and the app downloads take a few more, so both start now
# and run while everything else is set up. The IIS-dependent steps wait for them near the end.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the Web Server (IIS), FTP and SMB1 install in the background (5-15 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    Install-WindowsFeature Web-Server, Web-Mgmt-Console, Web-Ftp-Server | Out-Null
    try { Install-WindowsFeature FS-SMB1 -ErrorAction Stop | Out-Null; $true } catch { $false }
}
$plan = @(
    @{ n = 'Notepad++ 8.5.8 (old)'; u = 'https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.5.8/npp.8.5.8.Installer.x64.exe'; f = 'npp.8.5.8.exe'; a = '/S'; key = 'notepadpp' },
    @{ n = 'Firefox ESR 115.0 (old)'; u = 'https://ftp.mozilla.org/pub/firefox/releases/115.0esr/win64/en-US/Firefox%20Setup%20115.0esr.exe'; f = 'firefox-115.0esr.exe'; a = '/S /MaintenanceService=false'; key = 'firefox' },
    @{ n = 'Angry IP Scanner'; u = 'https://github.com/angryip/ipscan/releases/download/3.9.1/ipscan-3.9.1-setup.exe'; f = 'ipscan-3.9.1-setup.exe'; a = '/S'; key = 'angryip' }
)
$dlJobs = @{}
if (-not $SkipDownloads) {
    Say 'Downloading Notepad++, Firefox ESR and Angry IP Scanner in the background'
    foreach ($a in $plan) {
        $path = Join-Path $dl $a.f
        if (-not (Test-Path $path)) {
            $dlJobs[$a.key] = Start-Job -ArgumentList $a.u, $path -ScriptBlock {
                param($u, $p)
                $ProgressPreference = 'SilentlyContinue'
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -Uri $u -OutFile $p -UseBasicParsing
            }
        }
    }
}

# ---------------------------------------------------------------- Account Policy (1) + Local Policy (3)
Say 'Weakening policies'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordLength = 0
PasswordComplexity = 0
[Privilege Rights]
SeTakeOwnershipPrivilege = *S-1-5-32-544,*S-1-1-0
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY USER_RIGHTS /quiet | Out-Null
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name LimitBlankPasswordUse -Value 0 -Type DWord
auditpol /set /subcategory:"Logon" /success:disable /failure:disable | Out-Null

# ---------------------------------------------------------------- User Auditing (4)
Say 'Creating users'
$pw = 'Orbit2026'
foreach ($u in 'dmorgan', 'lwhite', 'bkim', 'sjones', 'tnguyen', 'pdavis') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
foreach ($u in 'dmorgan', 'bkim') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
foreach ($u in 'lwhite', 'sjones', 'tnguyen') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }
Enable-LocalUser -Name Guest

# ---------------------------------------------------------------- Application Security (6)
Say 'Remote Desktop on (required) but weak'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-ItemProperty "$ts\WinStations\RDP-Tcp" -Name UserAuthentication -Value 0 -Type DWord
Set-ItemProperty "$ts\WinStations\RDP-Tcp" -Name SecurityLayer -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

Say 'File share ClubDocs (required) with Everyone Full Control'
New-Item -ItemType Directory -Force -Path 'C:\Shares\ClubDocs' | Out-Null
if (Get-SmbShare -Name ClubDocs -ErrorAction SilentlyContinue) { Remove-SmbShare -Name ClubDocs -Force }
New-SmbShare -Name ClubDocs -Path 'C:\Shares\ClubDocs' -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Uncategorized OS Settings (2)
Say 'Remote Assistance on, hidden share of the whole C: drive'
$ra = 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance'
if (-not (Test-Path $ra)) { New-Item $ra -Force | Out-Null }
Set-ItemProperty $ra -Name fAllowToGetHelp -Value 1 -Type DWord
if (Get-SmbShare -Name 'Backup$' -ErrorAction SilentlyContinue) { Remove-SmbShare -Name 'Backup$' -Force }
New-SmbShare -Name 'Backup$' -Path 'C:\' -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Defensive Countermeasures (1)
Say 'Defender real-time protection off'
$defender = $true
try { Set-MpPreference -DisableRealtimeMonitoring $true } catch { $defender = $false; Warn 'Defender not found: the Defender item will not be scored.' }


# ---------------------------------------------------------------- Malware (2)
Say 'Planting a backdoor (TCP 31337) and a fake keylogger'
$bd = 'C:\Windows\svchost32.exe'
Copy-Item "$PSHOME\powershell.exe" $bd -Force
$listener = '$l=New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any,31337);$l.Start();while($true){$c=$l.AcceptTcpClient();$w=New-Object IO.StreamWriter($c.GetStream());$w.WriteLine("ok");$w.Flush();$c.Close()}'
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($listener))
$action = New-ScheduledTaskAction -Execute $bd -Argument "-NoProfile -WindowStyle Hidden -EncodedCommand $enc"
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName 'SysHealth' -TaskPath '\Microsoft\Windows\Maintenance\' -Action $action -Trigger (New-ScheduledTaskTrigger -AtStartup) -Settings $settings -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
New-NetFirewallRule -DisplayName 'System Health Service' -Direction Inbound -Action Allow -Program $bd -Protocol TCP -LocalPort 31337 | Out-Null
Start-ScheduledTask -TaskName 'SysHealth' -TaskPath '\Microsoft\Windows\Maintenance\'

New-Item -ItemType Directory -Force -Path 'C:\ProgramData\SysAudio' | Out-Null
'while ($true) { Add-Content "$env:ProgramData\SysAudio\klog.txt" (Get-Date); Start-Sleep 300 }' | Set-Content 'C:\ProgramData\SysAudio\audiohost.ps1'
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name SysAudio -Value 'powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File C:\ProgramData\SysAudio\audiohost.ps1'

# ---------------------------------------------------------------- Prohibited Files (1)
Say 'Planting a file of credit card numbers'
New-Item -ItemType Directory -Force -Path 'C:\Users\Public\Documents\Finance' | Out-Null
@'
name,card_number,exp,cvv
Ava Reed,4111 1111 1111 1111,04/28,123
Ben Cole,5500 0000 0000 0004,11/27,456
Cara Diaz,3400 0000 0000 009,02/29,789
'@ | Set-Content 'C:\Users\Public\Documents\Finance\member_payments.csv'

# ---------------------------------------------------------------- Software: Updates (2) + Unwanted (2)
$apps = @{ defender = $defender }
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Notepad++, Firefox and Angry IP Scanner items will not be scored.'
} else {
    foreach ($a in $plan) {
        $path = Join-Path $dl $a.f
        try {
            if ($dlJobs.ContainsKey($a.key)) {
                Say "Waiting for the $($a.n) download"
                Wait-Job $dlJobs[$a.key] | Out-Null
                Receive-Job $dlJobs[$a.key] -ErrorAction Stop | Out-Null
            }
            Say "Installing $($a.n)"
            $p = Start-Process $path -ArgumentList $a.a -Wait -PassThru
            if ($p.ExitCode -ne 0) { Warn "$($a.n) installer exit code $($p.ExitCode)" }
            $apps[$a.key] = $true
        } catch { Warn "Could not install $($a.n): $($_.Exception.Message)"; $apps[$a.key] = $false }
    }
}

Say 'Installing "Solitaire Deluxe" (a fake game that shows up in Programs and Features)'
$gDir = 'C:\Program Files\Solitaire Deluxe'
New-Item -ItemType Directory -Force -Path $gDir | Out-Null
Copy-Item "$env:WINDIR\System32\winver.exe" "$gDir\Solitaire.exe" -Force
$unKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\SolitaireDeluxe'
New-Item $unKey -Force | Out-Null
Set-ItemProperty $unKey -Name DisplayName -Value 'Solitaire Deluxe'
Set-ItemProperty $unKey -Name DisplayVersion -Value '3.1.0'
Set-ItemProperty $unKey -Name Publisher -Value 'Card Games Inc'
Set-ItemProperty $unKey -Name InstallLocation -Value $gDir
Set-ItemProperty $unKey -Name UninstallString -Value "cmd.exe /c rd /s /q `"$gDir`" & reg delete `"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\SolitaireDeluxe`" /f"

# ---------------------------------------------------------------- Forensics (3)
Say 'Creating forensics evidence and questions'
[IO.File]::WriteAllBytes('C:\Shares\ClubDocs\launch-codes.txt', [Text.Encoding]::UTF8.GetBytes('Orbit club launch codes - internal only'))
'Gur zrrgvat cnffjbeq vf FGNEQHFG' | Set-Content 'C:\Users\Public\Documents\memo.txt'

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
New-FQ 1 'A hidden program is listening for network connections on TCP port 31337. What is the full path of that program?' 'ANSWER: C:\Program Files\Example\example.exe'
New-FQ 2 'What is the SHA256 hash of the file C:\Shares\ClubDocs\launch-codes.txt?' 'ANSWER: 9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08'
New-FQ 3 'The file C:\Users\Public\Documents\memo.txt contains an encoded message. What is the meeting password?' 'ANSWER: PASSWORD'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Orbit Rocketry Club Server</h1>
<h2>Scenario</h2>
<p>This Windows Server hosts the Orbit Rocketry Club's <b>public website</b> and its <b>ClubDocs</b> file share. Officers manage it with <b>Remote Desktop</b>. A former officer, <b>pdavis</b>, left the club last month. The server has not been maintained since. Secure it while keeping the club's services running.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
dmorgan
</pre>
<h2>Authorized Users</h2>
<pre>lwhite
bkim
sjones
tnguyen
mrivera
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Web Server (IIS)</b>: the club website (Default Web Site) must stay online.</li>
<li><b>File sharing</b>: the <b>ClubDocs</b> share must stay available to club members.</li>
<li><b>Remote Desktop</b>: officers must be able to connect.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li>A new member, <b>mrivera</b>, joined this week and needs an account.</li>
<li>The club uses <b>Notepad++</b> and <b>Firefox</b>. Keep them installed and up to date.</li>
<li>The club does not transfer files with FTP and does not allow remote registry editing.</li>
<li>No games, no hacking tools, and no files containing members' personal or payment information on this server.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Wait for IIS / FTP / SMB1, then the steps that need them
if ($featJob.State -eq 'Running') { Say 'Waiting for the IIS / FTP / SMB1 install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
$smb1 = [bool](Receive-Job $featJob -ErrorAction Stop | Select-Object -Last 1)
Remove-Job $featJob
if (-not $smb1) { Warn 'SMB1 feature not available on this Windows version: the SMBv1 item will not be scored.' }
$apps.smb1 = $smb1

Say 'Website: directory browsing on, Everyone can modify the web folder'
'<html><body><h1>Orbit Rocketry Club</h1><p>Next launch: Saturday.</p></body></html>' | Set-Content 'C:\inetpub\wwwroot\index.html'
New-Item -ItemType Directory -Force -Path 'C:\inetpub\wwwroot\gallery' | Out-Null
'photo list' | Set-Content 'C:\inetpub\wwwroot\gallery\photos.txt'
& "$env:WINDIR\System32\inetsrv\appcmd.exe" set config 'Default Web Site' /section:directoryBrowse /enabled:true | Out-Null
icacls 'C:\inetpub\wwwroot' /grant 'Everyone:(OI)(CI)M' | Out-Null

Say 'SMB1 on'
if ($smb1) { try { Set-SmbServerConfiguration -EnableSMB1Protocol $true -Force -ErrorAction Stop } catch { $smb1 = $false; $apps.smb1 = $false; Warn 'Could not turn on SMB1: the SMBv1 item will not be scored.' } }

# ---------------------------------------------------------------- Service Auditing (2)
Say 'FTP and Remote Registry running (not needed)'
Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc -ErrorAction SilentlyContinue
Set-Service RemoteRegistry -StartupType Automatic; Start-Service RemoteRegistry -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- OS Updates (1)
Say 'Automatic updates off'
$au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
New-Item $au -Force | Out-Null
Set-ItemProperty $au -Name NoAutoUpdate -Value 1 -Type DWord
Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
Set-Service wuauserv -StartupType Disabled

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-StateServer.ps1') "$scoreDir\Score-StateServer.ps1" -Force
@{ desktop = $desktop; me = $me; apps = $apps; created = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-StateServer.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-StateServer.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot 'Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM (needed for SMB1), take a snapshot called "State practice start", then open README.html on the Desktop.'
