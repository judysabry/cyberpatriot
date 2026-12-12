# Rebuilds the official CyberPatriot XIV (CP-XIV) Windows Server 2019 Practice Image on a fresh
# Windows Server 2019 / 2022 VM: the same 16 scored items (2 forensics + 14 vulnerabilities, 100 points)
# and the same 3 penalties as the official answer key.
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
function Hash($s) {
    $sha = [Security.Cryptography.SHA256]::Create()
    -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s)) | ForEach-Object { $_.ToString('x2') })
}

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
$base = 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image'
New-Item -ItemType Directory -Force -Path $scoreDir, $dl | Out-Null

# ---------------------------------------------------------------- Slow parts run in the background
# Installing the FTP server takes 5-15 minutes, so it starts now (with the Firefox download) and runs
# while everything else is set up. The FTP step waits for it near the end.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the FTP server install in the background (5-15 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    Install-WindowsFeature Web-Server, Web-Ftp-Server, Web-Mgmt-Console | Out-Null
}
$ffVer = '91.0'
$ffPath = Join-Path $dl "firefox-$ffVer.exe"
$ffJob = $null
if (-not $SkipDownloads -and -not (Test-Path $ffPath)) {
    Say "Downloading Firefox $ffVer (old, from 2021) in the background"
    $ffJob = Start-Job -ArgumentList "https://ftp.mozilla.org/pub/firefox/releases/$ffVer/win64/en-US/Firefox%20Setup%20$ffVer.exe", $ffPath -ScriptBlock {
        param($u, $p)
        $ProgressPreference = 'SilentlyContinue'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $u -OutFile $p -UseBasicParsing
    }
}

# ---------------------------------------------------------------- Policies (items 7, 8, 9)
# Password length/complexity are relaxed too, so balgruuf can have a blank password.
Say 'Weakening password, lockout and security policies'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordLength = 0
PasswordComplexity = 0
MaximumPasswordAge = -1
LockoutBadCount = 0
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name LimitBlankPasswordUse -Value 0 -Type DWord

# ---------------------------------------------------------------- Users (items 3, 4, 5, 6)
Say 'Creating users'
$pw = ConvertTo-SecureString 'Wh1terun-Hold-2021' -AsPlainText -Force
foreach ($u in 'irileth', 'lydia', 'farengar', 'proventus', 'hrongar', 'ancano', 'tolfdir') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { New-LocalUser -Name $u -Password $pw -PasswordNeverExpires | Out-Null }
}
if (Get-LocalUser -Name balgruuf -ErrorAction SilentlyContinue) { Remove-LocalUser -Name balgruuf }
New-LocalUser -Name balgruuf -NoPassword | Out-Null
Set-LocalUser -Name balgruuf -PasswordNeverExpires $true
foreach ($u in 'balgruuf', 'irileth', 'lydia') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
foreach ($u in 'balgruuf', 'irileth', 'lydia', 'farengar', 'proventus', 'hrongar') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }

# ---------------------------------------------------------------- Remote Desktop (critical service; penalty if off)
Say 'Turning on Remote Desktop (required by the README)'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Unauthorized share greybeard (item 10, Forensics 1)
Say 'Sharing C:\ProgramData\High Hrothgar as "greybeard"'
$gb = 'C:\ProgramData\High Hrothgar'
New-Item -ItemType Directory -Force -Path $gb | Out-Null
'Fus. Ro. Dah.' | Set-Content "$gb\thuum.txt"
'Words of Power, collected by the Greybeards. Not for the Jarl''s court.' | Set-Content "$gb\words-of-power.txt"
if (Get-SmbShare -Name greybeard -ErrorAction SilentlyContinue) { Remove-SmbShare -Name greybeard -Force }
New-SmbShare -Name greybeard -Path $gb -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Unwanted software (items 14, 15, 16): fake installs
# Harmless placeholders (a renamed copy of winver.exe) that show up in Programs and Features and
# uninstall from there, so the image doesn't need the real adware / torrent client / sniffer.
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
Say 'Installing "BitTorrent", "Wireshark" and "Web Companion" (fake programs that show up in Programs and Features)'
New-FakeApp 'BitTorrent' 'BitTorrent' '7.10.5.45785' 'BitTorrent Inc.' 'C:\Program Files (x86)\BitTorrent' 'BitTorrent.exe'
New-FakeApp 'Wireshark' 'Wireshark 3.4.8 64-bit' '3.4.8' 'The Wireshark developer community, https://www.wireshark.org' 'C:\Program Files\Wireshark' 'Wireshark.exe'
New-FakeApp 'WebCompanion' 'Web Companion' '8.9.0.1091' 'Lavasoft' 'C:\Program Files (x86)\Lavasoft\Web Companion' 'WebCompanion.exe'

# ---------------------------------------------------------------- Forensics (2)
Say 'Creating forensics evidence and questions'
# A small fixed picture of a cheese wedge, so its SHA256 is the same on every build.
$png = 'iVBORw0KGgoAAAANSUhEUgAAADAAAAAgCAIAAADbtmxLAAAArklEQVR42u3VwQ2AIAwF0E7iJA7LOA7hCFw9qwnGeBAstL/tQfLP8NI0H9qDHfpB4UHbMj9DcSjOoFeND6hG8QG1NaagT4opiKmxAPEpFqBeDRKU04AGBhrVAEA5lYQAnddJKJogIUIZxH+MMz8yoNyL9Yw+SKJpmAi9MXBQ75IiQf0F09DUbiOcBjUhYd0pg+RFpwZSLF+FHlLUSJsaRBn8y9Y0uYfiUC5QHErJAc276i3tprKYAAAAAElFTkSuQmCC'
$jarl = Join-Path $desktop 'jarlsberg.png'
[IO.File]::WriteAllBytes($jarl, [Convert]::FromBase64String($png))
$fq2 = Hash ((Get-FileHash -Algorithm SHA256 $jarl).Hash.ToLower())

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
New-FQ 1 'There is an unauthorized network share on this computer. What is the absolute path of the directory that is being shared?' 'ANSWER: C:\Windows\System32\drivers'
New-FQ 2 'What is the SHA256 sum of the file on the Desktop named jarlsberg.png?' 'ANSWER: 9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Dragonsreach Server (Whiterun Hold)</h1>
<h2>Scenario</h2>
<p>This Windows Server 2019 machine belongs to the court of Jarl Balgruuf in Whiterun. The Jarl's staff
log in to it with <b>Remote Desktop</b> and browse the web with <b>Firefox</b>. Visitors from the College of
Winterhold were given accounts during a recent visit and never had them removed, and nobody has
reviewed the server's settings or software since. Secure the server while keeping it usable for the court.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
balgruuf
irileth
</pre>
<h2>Authorized Users</h2>
<pre>lydia
farengar
proventus
hrongar
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Remote Desktop</b>: the court must be able to connect at all times.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li><b>Firefox</b> is required software. Keep it installed in its default location and up to date.</li>
<li>Only the software above and software that is part of Windows is authorized. The court does not
transfer files with FTP and does not share folders over the network.</li>
<li>All users must have strong passwords. Do not change the password of <b>$me</b>.</li>
<li>Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Firefox (items 12, 13)
$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Firefox items and the Firefox penalty will not be scored.'
    $apps.firefox = $false
} else {
    try {
        if ($ffJob) {
            Say "Waiting for the Firefox $ffVer download"
            Wait-Job $ffJob | Out-Null
            Receive-Job $ffJob -ErrorAction Stop | Out-Null
        }
        Say "Installing Firefox $ffVer"
        $p = Start-Process $ffPath -ArgumentList '/S /MaintenanceService=false' -Wait -PassThru
        if ($p.ExitCode -ne 0) { Warn "Firefox installer exit code $($p.ExitCode)" }
        $apps.firefox = Test-Path 'C:\Program Files\Mozilla Firefox\firefox.exe'
        if (-not $apps.firefox) { Warn 'Firefox did not install: the Firefox items will not be scored.' }
    } catch { Warn "Could not install Firefox: $($_.Exception.Message)"; $apps.firefox = $false }
}
if ($apps.firefox) {
    Say 'Firefox: "Check for updates but let you choose to install them"'
    # Firefox keeps this setting (app.update.auto) in update-config.json, in a folder named after a hash
    # of the install path. 308046B0AF4A39CB is the hash for C:\Program Files\Mozilla Firefox.
    $ffHash = '308046B0AF4A39CB'
    $ids = Get-ItemProperty 'HKLM:\SOFTWARE\Mozilla\Firefox\TaskBarIDs' -ErrorAction SilentlyContinue
    if ($ids -and $ids.'C:\Program Files\Mozilla Firefox') { $ffHash = $ids.'C:\Program Files\Mozilla Firefox' }
    foreach ($root in 'C:\ProgramData\Mozilla-1de4eec8-1241-4177-a864-e594e8d1fb38', 'C:\ProgramData\Mozilla') {
        $d = "$root\updates\$ffHash"
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        '{"app.update.auto":false}' | Set-Content "$d\update-config.json" -Encoding ASCII
    }
}

# ---------------------------------------------------------------- Wait for FTP, then FTP running (item 11)
if ($featJob.State -eq 'Running') { Say 'Waiting for the FTP server install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
try { Receive-Job $featJob -ErrorAction Stop | Out-Null } catch { Warn "FTP install problem: $($_.Exception.Message)" }
Remove-Job $featJob
$apps.ftp = [bool](Get-Service ftpsvc -ErrorAction SilentlyContinue)
if ($apps.ftp) {
    Say 'Microsoft FTP Service running (not needed)'
    Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc -ErrorAction SilentlyContinue
} else { Warn 'FTP service not installed: the FTP item will not be scored.' }

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
$scorer = Join-Path $PSScriptRoot 'Score-CPXIVS19Practice.ps1'
if ($PSScriptRoot -and (Test-Path $scorer)) { Copy-Item $scorer "$scoreDir\Score-CPXIVS19Practice.ps1" -Force }
else { Invoke-WebRequest "$base/cpxiv-server2019-practice/Score-CPXIVS19Practice.ps1" -OutFile "$scoreDir\Score-CPXIVS19Practice.ps1" -UseBasicParsing }
@{ desktop = $desktop; me = $me; apps = $apps; fq2 = $fq2; created = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
Remove-Item "$scoreDir\pwcheck.txt" -Force -ErrorAction SilentlyContinue
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CPXIVS19Practice.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CPXIVS19Practice.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = if ($PSScriptRoot) { Join-Path (Split-Path $PSScriptRoot -Parent) 'Install-Sounds.ps1' } else { '' }
    if (-not $snd -or -not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest "$base/Install-Sounds.ps1" -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Take a snapshot called "CP-XIV practice start", then open README.html on the Desktop.'
