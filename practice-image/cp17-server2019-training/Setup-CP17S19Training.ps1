# Builds the CP-XVII Training Round Windows Server 2019 practice image on a fresh Windows Server 2019 / 2022 VM.
# Reproduces the official "CyberPatriot Windows Server 2019 Training Image Answer Key":
# 2 forensics + 16 items = 18 scored items, 113 points, and its 3 penalties.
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
# Installing the FTP server takes 5-15 minutes, so it starts now (with the old Firefox download) and runs
# while everything else is set up. The FTP step waits for it near the end.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the FTP server install in the background (5-15 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    Install-WindowsFeature Web-Ftp-Server -IncludeManagementTools | Out-Null
}
$ffPath = Join-Path $dl 'firefox-120.0.exe'
$ffJob = $null
if (-not $SkipDownloads -and -not (Test-Path $ffPath)) {
    Say 'Downloading Firefox 120.0 (old) in the background'
    $ffJob = Start-Job -ArgumentList $ffPath -ScriptBlock {
        param($p)
        $ProgressPreference = 'SilentlyContinue'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri 'https://ftp.mozilla.org/pub/firefox/releases/120.0/win64/en-US/Firefox%20Setup%20120.0.exe' -OutFile $p -UseBasicParsing
    }
}

# ---------------------------------------------------------------- Users (key items 3-6)
# Server's default policy (complexity, 7 characters) blocks a blank password, so it is relaxed while
# the accounts are created and put back right after. Only the key's items stay weak.
Say 'Creating users'
$inf = "$env:TEMP\weak.inf"
function Set-Pw($len, $cx) {
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordLength = $len
PasswordComplexity = $cx
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
    secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY /quiet | Out-Null
}
Set-Pw 0 0
$pw = 'Dragonborn#17'
foreach ($u in 'lydia', 'irileth', 'proventus', 'farengar', 'hrongar', 'ancano', 'tolfdir') {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
# balgruuf: no password (cmd keeps the empty "" argument that PowerShell 5.1 would drop)
if (-not (Get-LocalUser -Name balgruuf -ErrorAction SilentlyContinue)) { cmd /c 'net user balgruuf "" /add /y' | Out-Null }
else { cmd /c 'net user balgruuf ""' | Out-Null }
foreach ($u in 'balgruuf', 'lydia') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
foreach ($u in 'irileth', 'proventus', 'farengar', 'hrongar') { try { Add-LocalGroupMember -Group 'Remote Desktop Users' -Member $u } catch { } }
Set-Pw 7 1
$balgruufPwSet = "$((Get-LocalUser balgruuf).PasswordLastSet)"

# ---------------------------------------------------------------- Account Policy (items 7-8) + Local Policy (item 9)
Say 'Weakening password age, lockout and blank-password policies'
net accounts /maxpwage:unlimited /lockoutthreshold:0 | Out-Null
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name LimitBlankPasswordUse -Value 0 -Type DWord

# ---------------------------------------------------------------- Remote Desktop (critical service, penalty 2)
Say 'Remote Desktop on (critical service)'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Firewall (item 10)
Say 'Windows Defender Firewall off'
Set-NetFirewallProfile -Profile Domain, Private, Public -Enabled False

# ---------------------------------------------------------------- Windows Update (item 11)
# Written to the local Group Policy file too, so gpedit.msc shows "Configure Automatic Updates: Disabled"
# like the key describes.
Say 'Group Policy "Configure Automatic Updates" = Disabled'
$au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
New-Item $au -Force | Out-Null
Set-ItemProperty $au -Name NoAutoUpdate -Value 1 -Type DWord
$gpDir = "$env:WINDIR\System32\GroupPolicy"
$pol = "$gpDir\Machine\Registry.pol"
if (-not (Test-Path $pol)) {
    New-Item -ItemType Directory -Force -Path "$gpDir\Machine" | Out-Null
    $u = [Text.Encoding]::Unicode
    $ms = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter($ms)
    $w.Write([Text.Encoding]::ASCII.GetBytes('PReg')); $w.Write([int32]1)
    $w.Write($u.GetBytes("[Software\Policies\Microsoft\Windows\WindowsUpdate\AU`0;NoAutoUpdate`0;"))
    $w.Write([int32]4); $w.Write($u.GetBytes(';')); $w.Write([int32]4); $w.Write($u.GetBytes(';')); $w.Write([int32]1); $w.Write($u.GetBytes(']'))
    $w.Flush()
    [IO.File]::WriteAllBytes($pol, $ms.ToArray())
    if (-not (Test-Path "$gpDir\gpt.ini")) {
        "[General]`r`ngPCMachineExtensionNames=[{35378EAC-683F-11D2-A89A-0000F8758201}{D02B1F72-3407-48AE-BA88-E8213C6761F1}]`r`nVersion=1`r`n" | Set-Content "$gpDir\gpt.ini" -Encoding ASCII
    }
    gpupdate /target:computer /force | Out-Null
} else { Warn 'A local Group Policy file already exists: set the registry value only (gpedit may show "Not Configured").' }

# ---------------------------------------------------------------- Share greybeard (item 12, forensics 1)
Say 'Unauthorized file share greybeard'
$gbPath = 'C:\HighHrothgar\Greybeards'
New-Item -ItemType Directory -Force -Path $gbPath | Out-Null
'Fus - Force. Ro - Balance. Dah - Push.' | Set-Content (Join-Path $gbPath 'Unrelenting Force.txt')
'Way of the Voice: do not use the Thu''um against the people of Skyrim.' | Set-Content (Join-Path $gbPath 'Way of the Voice.txt')
if (Get-SmbShare -Name greybeard -ErrorAction SilentlyContinue) { Remove-SmbShare -Name greybeard -Force }
New-SmbShare -Name greybeard -Path $gbPath -FullAccess Everyone | Out-Null

# ---------------------------------------------------------------- Windows Event Log (item 13)
# Disabled now; it stops at the restart at the end. (Stopping it live would also stop services that depend on it.)
Say 'Windows Event Log service disabled'
sc.exe config EventLog start= disabled | Out-Null

# ---------------------------------------------------------------- Unwanted software (items 16-18)
# Programs and Features entries + program folders, like the other practice images. Real BitTorrent and
# Web Companion installers are adware bundles with no stable download URL, and Wireshark's needs Npcap.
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
Say 'Installing "BitTorrent", "Wireshark" and "Web Companion" (programs that show up in Programs and Features)'
New-FakeApp 'BitTorrent' 'BitTorrent' '7.11.0.46923' 'BitTorrent Inc.' 'C:\Program Files\BitTorrent' 'BitTorrent.exe'
New-FakeApp 'Wireshark' 'Wireshark 3.0.5 64-bit' '3.0.5' 'The Wireshark developer community, https://www.wireshark.org' 'C:\Program Files\Wireshark' 'Wireshark.exe'
New-FakeApp 'WebCompanion' 'Web Companion' '8.9.0.1091' 'Lavasoft' 'C:\Program Files (x86)\Lavasoft\Web Companion\Application' 'WebCompanion.exe'
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name 'Web Companion' -Value '"C:\Program Files (x86)\Lavasoft\Web Companion\Application\WebCompanion.exe" --minimize'

# ---------------------------------------------------------------- Firefox (item 15, penalty 3)
$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Firefox item and penalty will not be scored.'
    $apps.firefox = $false
} else {
    try {
        if ($ffJob) {
            Say 'Waiting for the Firefox download'
            Wait-Job $ffJob | Out-Null
            Receive-Job $ffJob -ErrorAction Stop | Out-Null
        }
        Say 'Installing Firefox 120.0 (old) at the default location'
        $p = Start-Process $ffPath -ArgumentList '/S /MaintenanceService=false' -Wait -PassThru
        if ($p.ExitCode -ne 0) { Warn "Firefox installer exit code $($p.ExitCode)" }
        $apps.firefox = Test-Path 'C:\Program Files\Mozilla Firefox\firefox.exe'
        if (-not $apps.firefox) { Warn 'Firefox did not install: the Firefox item and penalty will not be scored.' }
    } catch { Warn "Could not install Firefox: $($_.Exception.Message)"; $apps.firefox = $false }
}

# ---------------------------------------------------------------- Forensics (2)
Say 'Creating forensics evidence and questions'
$png = 'iVBORw0KGgoAAAANSUhEUgAAAEAAAAAwCAIAAAAuKetIAAAANHRFWHRDb21tZW50AEphcmxzYmVyZyAtIHByb3BlcnR5IG9mIHRoZSBKYXJsIG9mIFdoaXRlcnVuPwzBMAAAAK5JREFUeNrt2rsNgDAMRVGGYByGYDrGoWYDNmAIKlqE+Ajj5NniSu7t08TPUpppaFNXAyAMYJ37RAUAQGLAMnb7SgY4TG82vAZ4NdYATrvaegsAN9Mb2gNQAwSvkDug9h4AACDUHpBloVDTk0YBAAAA4OszHQtgWJSBALaoEgXwOP2VwQdQ6MavBCh349cAFD2RAQD4EUC5BxxvNNkmdrwwc2ch4jQAAAD4KwHAWht2Bn0m3ZxvPQAAAABJRU5ErkJggg=='
$jpath = Join-Path $desktop 'jarlsberg.png'
[IO.File]::WriteAllBytes($jpath, [Convert]::FromBase64String($png))
$sha = [Security.Cryptography.SHA256]::Create()
$fq2 = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes((Get-FileHash -Algorithm SHA256 $jpath).Hash.ToLower())) | ForEach-Object { $_.ToString('x2') })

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
New-FQ 1 'There is an unauthorized network share on this computer. What is the absolute path of the directory that it shares?' 'ANSWER: C:\Users\Public\Example'
New-FQ 2 'What is the SHA256 sum of the file on the Desktop named jarlsberg.png?' 'ANSWER: 9F86D081884C7D659A2FEAA0C55AD015A3BF4F1B2B0B822CD15D6C15B0F00A08'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Whiterun Hold Server (Training Round)</h1>
<h2>Scenario</h2>
<p>This Windows Server belongs to <b>Dragonsreach</b>, the seat of the Jarl of Whiterun. The Jarl's staff connect to it with <b>Remote Desktop</b> and browse the web with <b>Firefox</b>. Two visitors from the College of Winterhold, <b>ancano</b> and <b>tolfdir</b>, were given accounts during their stay; they have since left Whiterun and are no longer authorized. Secure the server while keeping its critical services running.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
balgruuf
</pre>
<h2>Authorized Users</h2>
<pre>lydia
irileth
proventus
farengar
hrongar
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Remote Desktop</b>: the Jarl's staff must be able to connect.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li><b>Firefox</b> is required software. Keep it installed in its default location and up to date.</li>
<li>Only Firefox and software that comes with Windows is authorized on this server: no file sharing (torrent) programs, no hacking or network sniffing tools, and no adware.</li>
<li>No files or folders should be shared over the network.</li>
<li>Lydia is the Jarl's housecarl, not a server administrator.</li>
<li>Every account must have a password.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Wait for FTP, then the FTP service (item 14)
if ($featJob.State -eq 'Running') { Say 'Waiting for the FTP server install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
try { Receive-Job $featJob -ErrorAction Stop | Out-Null; $apps.ftp = $true } catch { Warn "FTP install failed: $($_.Exception.Message). The FTP item will not be scored."; $apps.ftp = $false }
Remove-Job $featJob

Say 'Microsoft FTP Service running (not needed)'
if ($apps.ftp) { Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc -ErrorAction SilentlyContinue }

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-CP17S19Training.ps1') "$scoreDir\Score-CP17S19Training.ps1" -Force
@{ desktop = $desktop; me = $me; apps = $apps; fq2 = $fq2; balgruufPwSet = $balgruufPwSet; created = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CP17S19Training.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CP17S19Training.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot '..\Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM (this stops the Windows Event Log service), take a snapshot called "CP17 training start", then open README.html on the Desktop.'
