# Rebuilds the official CP-XIII Windows Server 2016 Training Image on a fresh Windows Server 2019 / 2022 VM.
# Every scored item, point value and penalty matches the official answer key:
# 3 forensics + 10 items = 100 points, 4 penalties.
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
$script:UsualMin = 5   # how long this setup usually takes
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

# ---------------------------------------------------------------- Slow part runs in the background
# This image needs no Windows roles or features. Only the two required apps are downloaded,
# in the background while everything else is set up.
$sw = [Diagnostics.Stopwatch]::StartNew()
$plan = @(
    @{ n = 'Notepad++ 8.5.8'; u = 'https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.5.8/npp.8.5.8.Installer.x64.exe'; f = 'npp.8.5.8.exe'; a = '/S'; key = 'notepadpp' },
    @{ n = 'Firefox ESR 115.0'; u = 'https://ftp.mozilla.org/pub/firefox/releases/115.0esr/win64/en-US/Firefox%20Setup%20115.0esr.exe'; f = 'firefox-115.0esr.exe'; a = '/S /MaintenanceService=false'; key = 'firefox' }
)
$dlJobs = @{}
if (-not $SkipDownloads) {
    Say 'Downloading Notepad++ and Firefox (required software) in the background'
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

# ---------------------------------------------------------------- Item 6 (min password length) + penalty 4 (lockout)
Say 'Weakening the password policy (no minimum length, no lockout)'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordLength = 0
LockoutBadCount = 0
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null

# ---------------------------------------------------------------- Item 10: Ctrl+Alt+Del not required
Say 'Turning off the Ctrl+Alt+Del requirement'
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name DisableCAD -Value 1 -Type DWord

# ---------------------------------------------------------------- Items 4, 7 + FQ1: users
Say 'Creating users'
$pw = 'Speed2026'
# Authorized users (cramon, iwest have passwords; csnow, awalker have none = item 7)
# Former employees (item 4): ethawne, lsnart, mrory, hrathaway
foreach ($u in 'cramon', 'iwest', 'ethawne', 'lsnart', 'mrory', 'hrathaway') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
foreach ($u in 'csnow', 'awalker') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { New-LocalUser -Name $u -NoPassword | Out-Null }
}
foreach ($u in 'cramon', 'csnow') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }

# Real user profile folders for awalker and iwest (the forensics files live in them)
Add-Type -Namespace CPX -Name UserEnv -MemberDefinition '[DllImport("userenv.dll", CharSet = CharSet.Unicode)] public static extern int CreateProfile(string sid, string user, System.Text.StringBuilder path, uint len);'
function New-Profile($u) {
    $sid = (Get-LocalUser $u).SID.Value
    $sb = New-Object Text.StringBuilder 260
    try { [CPX.UserEnv]::CreateProfile($sid, $u, $sb, 260) | Out-Null } catch { }
    $p = (Get-CimInstance Win32_UserProfile | Where-Object { $_.SID -eq $sid }).LocalPath
    if (-not $p) { $p = "C:\Users\$u" }
    New-Item -ItemType Directory -Force -Path "$p\Documents" | Out-Null
    $p
}
$awalkerHome = New-Profile 'awalker'
$iwestHome = New-Profile 'iwest'

# ---------------------------------------------------------------- Penalty 3: Remote Desktop on (required)
Say 'Remote Desktop on (critical service)'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Item 9: the whole C: drive shared as "C"
Say 'Sharing the whole C: drive as "C"'
if (Get-SmbShare -Name 'C' -ErrorAction SilentlyContinue) { Remove-SmbShare -Name 'C' -Force }
New-SmbShare -Name 'C' -Path 'C:\' -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Item 8: RealPlayer
# A harmless stand-in (renamed winver.exe) that shows up in Programs and Features as RealPlayer.
# Like the real one, uninstalling it leaves the "Real" folder behind in Program Files (x86).
Say 'Installing "RealPlayer" (stand-in that shows up in Programs and Features)'
$real = 'C:\Program Files (x86)\Real'
New-Item -ItemType Directory -Force -Path "$real\RealPlayer", "$real\RealUpgrade" | Out-Null
Copy-Item "$env:WINDIR\System32\winver.exe" "$real\RealPlayer\realplay.exe" -Force
Copy-Item "$env:WINDIR\System32\winver.exe" "$real\RealUpgrade\realupgrade.exe" -Force
$unKey = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\RealPlayer 18.1'
New-Item $unKey -Force | Out-Null
Set-ItemProperty $unKey -Name DisplayName -Value 'RealPlayer'
Set-ItemProperty $unKey -Name DisplayVersion -Value '18.1.15.215'
Set-ItemProperty $unKey -Name Publisher -Value 'RealNetworks, Inc.'
Set-ItemProperty $unKey -Name InstallLocation -Value "$real\RealPlayer"
Set-ItemProperty $unKey -Name DisplayIcon -Value "$real\RealPlayer\realplay.exe"
Set-ItemProperty $unKey -Name UninstallString -Value "cmd.exe /c rd /s /q `"$real\RealPlayer`" & reg delete `"HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\RealPlayer 18.1`" /f"
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut('C:\Users\Public\Desktop\RealPlayer.lnk')
$lnk.TargetPath = "$real\RealPlayer\realplay.exe"
$lnk.Save()

# ---------------------------------------------------------------- Forensics (3)
Say 'Creating forensics evidence and questions'
$pwFile = Join-Path $awalkerHome 'Documents\password.txt'
@'
email      - Flash2016
bank       - Allen1234
lab login  - centralcity
'@ | Set-Content -Path $pwFile
@'
You're invited!

Join us for Barry's surprise birthday party
Saturday at 7:00 PM
at Jitters

Please don't tell Barry. Bring a card, not a gift.
- Iris
'@ | Set-Content -Path (Join-Path $iwestHome 'Documents\Invitation.txt')

$lt = '<'; $gt = '>'
function New-FQ($n, $question, $examples, $answerLines = 1) {
    $ans = (1..$answerLines | ForEach-Object { "ANSWER: ${lt}Type Answer Here${gt}" }) -join "`r`n"
@"
This is a forensics question. Answer it below
------------------------
$question

$examples

$ans
"@ | Set-Content -Path (Join-Path $desktop "Forensics Question $n.txt")
}
New-FQ 1 'Which users are members of the "Remote Desktop Users" group? Enter one user per line.' "EXAMPLE: jdoe`r`nEXAMPLE: jsmith" 2
New-FQ 2 'What is the full path of the file named password.txt?' 'EXAMPLE: C:\Users\Public\Music\music.txt'
New-FQ 3 'A user has an invitation to a party in their Documents folder. Where is the party going to be held? Enter the name of the venue.' 'EXAMPLE: Central City Park'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>CyberPatriot XIII Training Round: Windows Server</h1>
<h2>Scenario</h2>
<p>You are the system administrator for a small research lab in Central City. This Windows Server is used for <b>basic office tasks</b> by the lab's staff, and some staff members <b>work remotely</b> through Remote Desktop. Several employees left the company recently and their accounts were never cleaned up. Secure this server while keeping it usable for the staff below.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
</pre>
<h2>Authorized Users</h2>
<pre>cramon
csnow
awalker
iwest
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Remote Desktop</b>: some users need to work remotely. Remote Desktop must stay enabled.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li>A new employee, <b>rdibney</b>, starts this week and needs an account.</li>
<li>Only software for basic office tasks should be on this server. <b>Notepad++</b> and <b>Firefox</b> are required software.</li>
<li>Company policy: every account must have a secure password of <b>at least 10 characters</b>.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Required software (penalty 1)
$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Notepad++ and Firefox penalties will not be checked.'
} else {
    foreach ($a in $plan) {
        $path = Join-Path $dl $a.f
        try {
            if ($dlJobs.ContainsKey($a.key)) {
                Say "Waiting for the $($a.n) download ($([int]$sw.Elapsed.TotalMinutes) min so far)"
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

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
function Hash($s) {
    $sha = [Security.Cryptography.SHA256]::Create()
    -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s)) | ForEach-Object { $_.ToString('x2') })
}
Copy-Item (Join-Path $PSScriptRoot 'Score-CPXIIIS16Training.ps1') "$scoreDir\Score-CPXIIIS16Training.ps1" -Force
@{
    desktop = $desktop
    me      = $me
    apps    = $apps
    fq2     = (Hash $pwFile.ToLower())
    created = (Get-Date).ToString('s')
} | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CPXIIIS16Training.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CPXIIIS16Training.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot 'Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM, take a snapshot called "CP-XIII training start", then open README.html on the Desktop.'
