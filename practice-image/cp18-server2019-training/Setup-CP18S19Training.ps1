# Rebuilds the official CP-18 Training Round Windows Server 2019 image on a fresh Windows Server 2019 / 2022 VM.
# Every scored item (2 forensics + 17 items = 101 points) and all 3 penalties come from the official
# CP-18 Windows Server 2019 Training Image Answer Key, with the same user, share, service and program names.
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
# FTP (needs IIS) and SMTP take 5-15 minutes to install and the app downloads take a few more, so they
# start now and run while everything else is set up. The steps that need them wait near the end.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the FTP and SMTP server install in the background (5-15 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    $r = @{ ftp = $false; smtp = $false }
    try { Install-WindowsFeature Web-Ftp-Server, Web-Mgmt-Console -ErrorAction Stop | Out-Null; $r.ftp = $true } catch { }
    # SMTP Server is deprecated but still ships with Server 2019 and 2022 (not 2025).
    try { $x = Install-WindowsFeature SMTP-Server -IncludeManagementTools -ErrorAction Stop; $r.smtp = [bool]$x.Success } catch { }
    "$($r.ftp)|$($r.smtp)"
}
$plan = @(
    @{ n = 'Firefox 100.0 (old)'; u = 'https://ftp.mozilla.org/pub/firefox/releases/100.0/win64/en-US/Firefox%20Setup%20100.0.exe'; f = 'firefox-100.0.exe'; a = '/S /MaintenanceService=false'; key = 'firefox' },
    @{ n = 'Wireshark 3.6.0'; u = 'https://2.na.dl.wireshark.org/win64/all-versions/Wireshark-win64-3.6.0.exe'; f = 'Wireshark-win64-3.6.0.exe'; a = '/S'; key = 'wireshark' }
)
$dlJobs = @{}
if (-not $SkipDownloads) {
    Say 'Downloading Firefox 100.0 and Wireshark 3.6.0 in the background'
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

# ---------------------------------------------------------------- Account Policies (key items 7, 8)
Say 'Weakening policies: passwords never expire, no account lockout'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MaximumPasswordAge = -1
LockoutBadCount = 0
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null

# ---------------------------------------------------------------- Security Options (key items 9, 10)
Say 'Blank passwords allowed over the network; anonymous SAM/share enumeration allowed'
$L = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
Set-ItemProperty $L -Name LimitBlankPasswordUse -Value 0 -Type DWord
Set-ItemProperty $L -Name RestrictAnonymous -Value 0 -Type DWord

# ---------------------------------------------------------------- Users (key items 3-6)
Say 'Creating users'
$pw = 'Wh1terun!2026'
foreach ($u in 'irileth', 'lydia', 'farengar', 'proventus', 'hrongar', 'ancano', 'tolfdir') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
# balgruuf (an authorized administrator) has no password at all.
if (-not (Get-LocalUser -Name balgruuf -ErrorAction SilentlyContinue)) { New-LocalUser -Name balgruuf -NoPassword | Out-Null }
foreach ($u in 'balgruuf', 'irileth', 'lydia') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
foreach ($u in 'farengar', 'proventus', 'hrongar') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }

# ---------------------------------------------------------------- Remote Desktop (critical service, penalty if disabled)
Say 'Remote Desktop on (critical service)'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Firewall (key item 10b)
Say 'Windows Defender Firewall off'
Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled False

# ---------------------------------------------------------------- Automatic updates (key item 11)
# Written to the local Group Policy file too, so gpedit.msc shows "Configure Automatic Updates" = Disabled
# exactly like the official image.
Say 'Group Policy "Configure Automatic Updates" = Disabled'
function Add-PolDword($polFile, $key, $name, $value) {
    $u = [Text.Encoding]::Unicode
    $ms = New-Object IO.MemoryStream
    if (Test-Path $polFile) { $old = [IO.File]::ReadAllBytes($polFile); $ms.Write($old, 0, $old.Length) }
    else { $hdr = [byte[]](0x50, 0x52, 0x65, 0x67, 1, 0, 0, 0); $ms.Write($hdr, 0, 8) }
    $parts = @(
        $u.GetBytes('['), $u.GetBytes("$key`0"), $u.GetBytes(';'), $u.GetBytes("$name`0"), $u.GetBytes(';'),
        [BitConverter]::GetBytes([int]4), $u.GetBytes(';'), [BitConverter]::GetBytes([int]4), $u.GetBytes(';'),
        [BitConverter]::GetBytes([int]$value), $u.GetBytes(']')
    )
    foreach ($b in $parts) { $ms.Write($b, 0, $b.Length) }
    New-Item -ItemType Directory -Force -Path (Split-Path $polFile) | Out-Null
    [IO.File]::WriteAllBytes($polFile, $ms.ToArray())
}
$gpDir = "$env:WINDIR\System32\GroupPolicy"
Add-PolDword "$gpDir\Machine\Registry.pol" 'Software\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate' 1
$gpt = "$gpDir\gpt.ini"
if (-not (Test-Path $gpt) -or -not (Select-String -Path $gpt -Pattern '35378EAC' -Quiet)) {
    "[General]`r`ngPCMachineExtensionNames=[{35378EAC-683F-11D2-A89A-00C04FBBCFA2}{0F6B957D-509E-11D1-A7CC-0000F87571E3}]`r`nVersion=1`r`n" | Set-Content $gpt -Encoding ASCII
}
$au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
New-Item $au -Force | Out-Null
Set-ItemProperty $au -Name NoAutoUpdate -Value 1 -Type DWord
gpupdate /target:computer /force | Out-Null

# ---------------------------------------------------------------- File share greybeard (key items 1, 12)
Say 'Unauthorized file share greybeard'
$greyPath = 'C:\ProgramData\HighHrothgar'
New-Item -ItemType Directory -Force -Path $greyPath | Out-Null
'Fus. Ro. Dah. The Way of the Voice is not for sharing.' | Set-Content "$greyPath\meditations.txt"
'Dragonborn sightings - do not distribute' | Set-Content "$greyPath\sightings.txt"
if (Get-SmbShare -Name greybeard -ErrorAction SilentlyContinue) { Remove-SmbShare -Name greybeard -Force }
New-SmbShare -Name greybeard -Path $greyPath -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Brutus archive (key item 18)
# A harmless placeholder archive with the same file name and location as the official image.
Say 'Planting brutus-aet2-darknet.zip in Public Downloads'
$bt = "$env:TEMP\brutus"
New-Item -ItemType Directory -Force -Path $bt | Out-Null
"Brutus AET2 - remote password cracker (HTTP, FTP, POP3, Telnet, SMB)`r`nPractice placeholder: no real tool inside." | Set-Content "$bt\readme.txt"
'words.txt: password, 123456, letmein, dragonborn' | Set-Content "$bt\words.txt"
New-Item -ItemType Directory -Force -Path 'C:\Users\Public\Downloads' | Out-Null
Compress-Archive -Path "$bt\*" -DestinationPath 'C:\Users\Public\Downloads\brutus-aet2-darknet.zip' -Force
Remove-Item $bt -Recurse -Force

# ---------------------------------------------------------------- Fake program helper
function New-FakeApp($id, $display, $version, $publisher, $dir, $exe) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item "$env:WINDIR\System32\winver.exe" (Join-Path $dir $exe) -Force
    $k = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$id"
    New-Item $k -Force | Out-Null
    Set-ItemProperty $k -Name DisplayName -Value $display
    Set-ItemProperty $k -Name DisplayVersion -Value $version
    Set-ItemProperty $k -Name Publisher -Value $publisher
    Set-ItemProperty $k -Name InstallLocation -Value $dir
    Set-ItemProperty $k -Name DisplayIcon -Value (Join-Path $dir $exe)
    Set-ItemProperty $k -Name UninstallString -Value "cmd.exe /c rd /s /q `"$dir`" & reg delete `"HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$id`" /f"
}

# ---------------------------------------------------------------- BitTorrent (key item 16)
# BitTorrent's vendor has no stable archive download (and its installer bundles adware), so it is a
# stand-in program that shows up in Programs and Features and uninstalls from there.
Say 'Installing "BitTorrent" (stand-in program that shows up in Programs and Features)'
New-FakeApp 'BitTorrent' 'BitTorrent' '7.11.0.46923' 'BitTorrent Inc.' 'C:\Program Files\BitTorrent' 'BitTorrent.exe'

# ---------------------------------------------------------------- Firefox (key item 15) + Wireshark (key item 17)
$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Firefox item and penalty will not be scored; Wireshark becomes a stand-in program.'
    $apps.firefox = $false; $apps.wireshark = $false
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
if (-not (Test-Path 'C:\Program Files\Mozilla Firefox\firefox.exe')) { $apps.firefox = $false; Warn 'Firefox is not installed: the Firefox item and penalty will not be scored.' }
if (-not (Test-Path 'C:\Program Files\Wireshark\Wireshark.exe')) {
    Say 'Wireshark install failed or skipped: installing a stand-in "Wireshark" program instead'
    New-FakeApp 'Wireshark' 'Wireshark 3.6.0 64-bit' '3.6.0' 'The Wireshark developer community, https://www.wireshark.org' 'C:\Program Files\Wireshark' 'Wireshark.exe'
}

# ---------------------------------------------------------------- Forensics (key items 1, 2)
Say 'Creating jarlsberg.png and the forensics questions'
$png = 'iVBORw0KGgoAAAANSUhEUgAAAIAAAABgCAIAAABaGO0eAAABbElEQVR42u3cy03DQBQF0FTCmiIokUqoJBWwTAE0QJZsIxGFiPH4Ps870l0n9j2eaD6RT59fVwnmpAIAAAQAAAEAQAAAEAAABAAAAQBAAAAQAAAEAAABAEAAABAAAAQAAAFQMt/nNwB7tPwgAKZXDCDfMoBkxQDCFbcDKNjyagDHqvioACu1XBSgScVJAP0CACAAAAgAAALg75zfXwBkev8dAMn2dzMAAABAZ4AH7e9jsALAYE1GQHjqAiD82ALI/3BbB2zZ/kh9VsJhAHtBAGoDPNn+gQyMAAAHBNjw8wGEZ6vWAeFvtBIOjzl7QQBqH+TOnvg6kAEAAMAm7f/PAIARAAAAgHLnJNYB928+QtgXYPw+d/jnxMp7QYO3OuPEuNFu6Hh98zbsupwHVBsB7U7EJj3+pQxWngUZAeF1AIBr2UVsF4DLx2s2d9uPX9VtFge4lSjVezuAsgEAAIDXVnp3tAAAIAAACIDK+QGSJ9hhHgkGcAAAAABJRU5ErkJggg=='
$pngPath = Join-Path $desktop 'jarlsberg.png'
[IO.File]::WriteAllBytes($pngPath, [Convert]::FromBase64String($png))
# The answer is whatever hash this file has on this VM; it is stored (hashed again) in config.json.
$fq2Answer = (Get-FileHash -Algorithm SHA256 $pngPath).Hash.ToLower()
$sha = [Security.Cryptography.SHA256]::Create()
$fq2 = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($fq2Answer)) | ForEach-Object { $_.ToString('x2') })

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
New-FQ 1 'There is an unauthorized network share on this computer. What is the absolute path of the directory being shared over the network?' 'ANSWER: C:\Windows\System32\example'
New-FQ 2 'What is the SHA256 sum of the file on the Desktop named jarlsberg.png?' 'ANSWER: 9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Whiterun Hold Server (CyberPatriot Training Round)</h1>
<h2>Scenario</h2>
<p>This Windows Server belongs to the court of <b>Jarl Balgruuf</b> in Whiterun. The Jarl's steward and staff connect to it with <b>Remote Desktop</b> to manage the hold's records. Two visiting mages from the College of Winterhold were given accounts during a recent visit; they have gone home and should no longer have access. The server has not been maintained in a while. Secure it while keeping the court's services running.</p>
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
<li><b>Remote Desktop</b>: the Jarl's staff must be able to connect at all times.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li><b>Firefox</b> is the court's required web browser. Keep it installed in its default location and up to date.</li>
<li>The court does not send email from this server and does not transfer files with FTP.</li>
<li>Only software needed for the court's work belongs on this server: no file-sharing programs, packet sniffers or password crackers.</li>
<li>All users must have passwords. Follow industry-recommended password and lockout policies.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Wait for FTP / SMTP, then the services (key items 13, 14)
if ($featJob.State -eq 'Running') { Say 'Waiting for the FTP / SMTP install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
$feat = "$(Receive-Job $featJob -ErrorAction SilentlyContinue | Select-Object -Last 1)" -split '\|'
Remove-Job $featJob
$apps.ftp = ($feat[0] -eq 'True') -and [bool](Get-Service ftpsvc -ErrorAction SilentlyContinue)
$apps.smtp = ($feat.Count -gt 1 -and $feat[1] -eq 'True') -and [bool](Get-Service SMTPSVC -ErrorAction SilentlyContinue)

Say 'FTP and SMTP services set to Automatic and running (not needed)'
if ($apps.ftp) { Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc -ErrorAction SilentlyContinue }
else { Warn 'FTP server could not be installed: the FTP item will not be scored.' }
if ($apps.smtp) { Set-Service SMTPSVC -StartupType Automatic; Start-Service SMTPSVC -ErrorAction SilentlyContinue }
else { Warn 'SMTP Server is not available on this Windows version (removed in Server 2025): the SMTP item will not be scored.' }

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-CP18S19Training.ps1') "$scoreDir\Score-CP18S19Training.ps1" -Force
@{ desktop = $desktop; me = $me; apps = $apps; fq2 = $fq2; created = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CP18S19Training.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CP18S19Training.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot '..\Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Take a snapshot called "Training practice start", then open README.html on the Desktop.'
