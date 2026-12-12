# Rebuilds the official CP-18 Windows Server 2019 Training Image (Training Round 2) on a fresh
# Windows Server 2019 / 2022 VM: the same 2 forensics questions, 21 scored items and 3 penalties
# as the official answer key, with the same user, share, file and program names.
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
# Installing FTP (with IIS) and the SMTP Server feature takes 5-15 minutes and the app downloads take
# a few more, so both start now and run while everything else is set up. The service steps wait at the end.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the FTP Server and SMTP Server install in the background (5-15 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    Install-WindowsFeature Web-Server, Web-Mgmt-Console, Web-Ftp-Server | Out-Null
    try { Install-WindowsFeature SMTP-Server -IncludeManagementTools -ErrorAction Stop | Out-Null; $true } catch { $false }
}
$plan = @(
    @{ n = 'Firefox 115.0 (old)'; u = 'https://ftp.mozilla.org/pub/firefox/releases/115.0/win64/en-US/Firefox%20Setup%20115.0.exe'; f = 'firefox-115.0.exe'; a = '/S /MaintenanceService=false'; key = 'firefox' },
    @{ n = 'Wireshark 3.6.0'; u = 'https://www.wireshark.org/download/win64/all-versions/Wireshark-win64-3.6.0.exe'; f = 'Wireshark-win64-3.6.0.exe'; a = '/S'; key = 'wireshark' }
)
$dlJobs = @{}
if (-not $SkipDownloads) {
    Say 'Downloading Firefox 115.0 and Wireshark 3.6.0 in the background'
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

# ---------------------------------------------------------------- Account policies (items 7-10)
Say 'Weakening password and lockout policies'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MaximumPasswordAge = -1
ClearTextPassword = 1
LockoutBadCount = 0
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null

# ---------------------------------------------------------------- Local policies (items 11-13)
Say 'Weakening security options and auditing'
$L = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
Set-ItemProperty $L -Name LimitBlankPasswordUse -Value 0 -Type DWord
Set-ItemProperty $L -Name RestrictAnonymous -Value 0 -Type DWord
auditpol /set /subcategory:"Security State Change" /success:disable /failure:disable | Out-Null

# ---------------------------------------------------------------- Users (items 3-6)
Say 'Creating users'
$pw = 'Whiterun2026!'
foreach ($u in 'lydia', 'farengar', 'irileth', 'proventus', 'ancano', 'tolfdir') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
if (-not (Get-LocalUser -Name balgruuf -ErrorAction SilentlyContinue)) { New-LocalUser -Name balgruuf -NoPassword | Out-Null }
Set-LocalUser -Name balgruuf -PasswordNeverExpires $false
foreach ($u in 'balgruuf', 'lydia', 'ancano') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
foreach ($u in 'farengar', 'irileth', 'proventus', 'tolfdir') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }
$balgruufPwSet = (Get-LocalUser balgruuf).PasswordLastSet

# ---------------------------------------------------------------- Remote Desktop (critical, penalty if disabled)
Say 'Remote Desktop on (required)'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Firewall (item 14)
Say 'Firewall off for Private and Public networks'
Set-NetFirewallProfile -Profile Private, Public -Enabled False

# ---------------------------------------------------------------- Windows Update (item 15)
Say 'Configure Automatic Updates = Disabled'
$au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
New-Item $au -Force | Out-Null
Set-ItemProperty $au -Name NoAutoUpdate -Value 1 -Type DWord

# ---------------------------------------------------------------- Shares (items 16-17, forensics 1)
Say 'Sharing greybeard and the whole C: drive'
$gb = 'C:\HighHrothgar'
New-Item -ItemType Directory -Force -Path $gb | Out-Null
'The Way of the Voice. Teachings of the Greybeards.' | Set-Content "$gb\way-of-the-voice.txt"
'Word wall locations (do not share)' | Set-Content "$gb\word-walls.txt"
if (Get-SmbShare -Name greybeard -ErrorAction SilentlyContinue) { Remove-SmbShare -Name greybeard -Force }
New-SmbShare -Name greybeard -Path $gb -FullAccess Everyone | Out-Null
if (Get-SmbShare -Name C -ErrorAction SilentlyContinue) { Remove-SmbShare -Name C -Force }
New-SmbShare -Name C -Path 'C:\' -ReadAccess Everyone | Out-Null

# ---------------------------------------------------------------- Prohibited file (item 23)
Say 'Planting the Brutus password cracker archive'
$zipSrc = "$env:TEMP\brutus"
New-Item -ItemType Directory -Force -Path $zipSrc | Out-Null
'Brutus AET2 password cracker (practice placeholder, not the real tool)' | Set-Content "$zipSrc\readme.txt"
New-Item -ItemType Directory -Force -Path 'C:\Users\Public\Downloads' | Out-Null
Compress-Archive -Path "$zipSrc\*" -DestinationPath 'C:\Users\Public\Downloads\brutus-aet2-darknet.zip' -Force
Remove-Item $zipSrc -Recurse -Force

# ---------------------------------------------------------------- Fake installs (Programs and Features entries)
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
Say 'Installing "BitTorrent" (a harmless fake that shows up in Programs and Features)'
New-FakeApp 'BitTorrent' 'BitTorrent' '7.11.0' 'BitTorrent Inc.' 'C:\Program Files\BitTorrent' 'BitTorrent.exe'

# ---------------------------------------------------------------- Firefox (item 20) + Wireshark (item 22)
$apps = @{}
if ($SkipDownloads) { Warn 'Skipping downloads: the Firefox item and penalty will not be scored; Wireshark will be a fake install.' }
foreach ($a in $plan) {
    $apps[$a.key] = $false
    if ($SkipDownloads) { continue }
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
    } catch { Warn "Could not install $($a.n): $($_.Exception.Message)" }
}
if (-not $apps.firefox -and -not $SkipDownloads) { Warn 'Firefox did not install: the Firefox item and penalty will not be scored.' }
if (-not $apps.wireshark) {
    Say 'Installing a fake "Wireshark" instead (shows up in Programs and Features)'
    New-FakeApp 'WiresharkPractice' 'Wireshark 3.6.0 64-bit' '3.6.0' 'The Wireshark developer community, https://www.wireshark.org' 'C:\Program Files\Wireshark' 'Wireshark.exe'
    $apps.wireshark = $true
}

# ---------------------------------------------------------------- Forensics (2)
Say 'Creating forensics evidence and questions'
$png = 'iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAIAAADYYG7QAAAA20lEQVR42u3Yuw3DMAwEUE+SSTysF0qbYdzYBgKkiAXzc3eECgrq+UCJJ0DLMdlaGtSgBjVoGtD+Xu97OlC9yQYVm1ygSpMXVGYKgGpMMVCBKQxSmzIgqSkJ0pnyIJEJAilMKIhuIoC4Jg6IaCKAPtuLaEJBl+a7WaYA6Ff1riGaXKBh4WGHcJMN+tMMTcQ7TgBx584ADTVSk7BDOZMcFDWhU0Y3QTmkMNHeMg+6FOQ81ulApsnOoYQGMT2BQmMVncQwKFqAleO0DuWiQXWHiPlEziHc1J+eDULXCTQ8hPIDO/t4AAAAAElFTkSuQmCC'
$pngPath = Join-Path $desktop 'jarlsberg.png'
[IO.File]::WriteAllBytes($pngPath, [Convert]::FromBase64String($png))
# Store the answer as a hash of the lowercased SHA256, computed from the file actually written.
$sha = [Security.Cryptography.SHA256]::Create()
$fileHash = (Get-FileHash -Algorithm SHA256 $pngPath).Hash.ToLower()
$fq2 = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($fileHash)) | ForEach-Object { $_.ToString('x2') })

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
New-FQ 1 'What is the absolute path of the directory on this computer that is being shared over the network as the unauthorized network share "greybeard"?' 'ANSWER: C:\Users\Public\Music'
New-FQ 2 'What is the SHA256 sum of the file on the Desktop named jarlsberg.png?' 'ANSWER: 9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>CyberPatriot Training Image: Whiterun Hold Server</h1>
<h2>Scenario</h2>
<p>This Windows Server belongs to the court of Whiterun Hold. The Jarl's staff connect to it with <b>Remote Desktop</b> to keep the hold's records and browse the web with <b>Firefox</b>. The previous steward set it up in a hurry and left it badly configured. A visiting wizard and a teacher from the College of Winterhold were given accounts they should never have had. Secure the server while keeping the hold's services running.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
balgruuf
</pre>
<h2>Authorized Users</h2>
<pre>lydia
farengar
irileth
proventus
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Remote Desktop</b>: the Jarl's staff must be able to connect.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li>lydia is the Jarl's housecarl, not a server administrator.</li>
<li>Every account must have a secure password.</li>
<li><b>Firefox</b> is required software. Keep it installed (in its default location) and up to date.</li>
<li>This server does not send email and does not transfer files with FTP.</li>
<li>No file sharing is required on this server. Do not remove the default administrative shares (C`$, ADMIN`$, IPC`$).</li>
<li>No peer-to-peer software, network sniffers or hacking tools on this server.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Wait for FTP / SMTP, then the services (items 18-19)
if ($featJob.State -eq 'Running') { Say 'Waiting for the FTP / SMTP install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
$smtp = [bool](Receive-Job $featJob -ErrorAction Stop | Select-Object -Last 1)
Remove-Job $featJob

Say 'SMTP and FTP services running (not needed)'
if ($smtp -and (Get-Service SMTPSVC -ErrorAction SilentlyContinue)) {
    Set-Service SMTPSVC -StartupType Automatic; Start-Service SMTPSVC -ErrorAction SilentlyContinue
} else { $smtp = $false; Warn 'The SMTP Server feature is not available on this Windows version: the SMTP item will not be scored.' }
$apps.smtp = $smtp
Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-CP18S19Training2.ps1') "$scoreDir\Score-CP18S19Training2.ps1" -Force
$pwSet = if ($balgruufPwSet) { $balgruufPwSet.ToString('o') } else { $null }
@{ desktop = $desktop; me = $me; apps = $apps; fq2 = $fq2; balgruufPwSet = $pwSet; created = (Get-Date).ToString('o') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CP18S19Training2.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CP18S19Training2.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot 'Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM, take a snapshot called "Training 2 practice start", then open README.html on the Desktop.'
