# Rebuilds the official CyberPatriot 18 (CP-XVIII) Windows Server 2022 Practice Image on a fresh
# Windows Server 2019 / 2022 VM: the same 20 scored items (100 points) and 7 penalties as the official key.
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
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the DNS Server and SMB1 install in the background (3-10 minutes)'
$featJob = Start-Job -ScriptBlock {
    $ErrorActionPreference = 'Stop'
    $r = @{ dns = $false; smb1 = $false }
    try { Install-WindowsFeature DNS -IncludeManagementTools | Out-Null; $r.dns = $true } catch { }
    try { Install-WindowsFeature FS-SMB1 | Out-Null; $r.smb1 = $true } catch { }
    "$($r.dns),$($r.smb1)"
}
$chromeOld = '120.0.6099.109'
$plan = @(
    @{ n = 'Notepad++ 8.5.8 (old)'; u = 'https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.5.8/npp.8.5.8.Installer.x64.exe'; f = 'npp.8.5.8.exe'; key = 'notepadpp' },
    @{ n = "Google Chrome $chromeOld (old)"; u = "https://storage.googleapis.com/chrome-for-testing-public/$chromeOld/win64/chrome-win64.zip"; f = 'chrome-win64.zip'; key = 'chrome' },
    @{ n = 'CCleaner portable'; u = 'https://download.ccleaner.com/portable/ccsetup621.zip'; f = 'ccsetup621.zip'; key = 'ccleaner' }
)
$dlJobs = @{}
if (-not $SkipDownloads) {
    Say 'Downloading Notepad++, Google Chrome and CCleaner in the background'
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

# ---------------------------------------------------------------- Local Group Policy helper (so gpedit.msc shows the setting)
function Add-LocalPolicy($entries) {
    $gp = "$env:WINDIR\System32\GroupPolicy"
    New-Item -ItemType Directory -Force -Path "$gp\Machine" | Out-Null
    $pol = "$gp\Machine\Registry.pol"
    $u = [Text.Encoding]::Unicode
    $ms = New-Object IO.MemoryStream
    $bw = New-Object IO.BinaryWriter($ms)
    if (Test-Path $pol) { $bw.Write([IO.File]::ReadAllBytes($pol)) } else { $bw.Write([uint32]0x67655250); $bw.Write([uint32]1) }
    foreach ($e in $entries) {
        if ($e.t -eq 4) { $data = [BitConverter]::GetBytes([uint32]$e.v) } else { $data = $u.GetBytes("$($e.v)`0") }
        $bw.Write($u.GetBytes('[')); $bw.Write($u.GetBytes("$($e.k)`0")); $bw.Write($u.GetBytes(';'))
        $bw.Write($u.GetBytes("$($e.n)`0")); $bw.Write($u.GetBytes(';'))
        $bw.Write([uint32]$e.t); $bw.Write($u.GetBytes(';'))
        $bw.Write([uint32]$data.Length); $bw.Write($u.GetBytes(';'))
        $bw.Write($data); $bw.Write($u.GetBytes(']'))
        # Also write the value now, so it takes effect without waiting for a policy refresh.
        $rk = "HKLM:\$($e.k)"
        if (-not (Test-Path $rk)) { New-Item $rk -Force | Out-Null }
        if ($e.t -eq 4) { Set-ItemProperty $rk -Name $e.n -Value ([int]$e.v) -Type DWord } else { Set-ItemProperty $rk -Name $e.n -Value "$($e.v)" -Type String }
    }
    $bw.Flush()
    [IO.File]::WriteAllBytes($pol, $ms.ToArray())
    $bw.Close()
    # gpt.ini: bump the machine version and register the Registry client-side extension.
    $ini = "$gp\gpt.ini"
    $cse = '[{35378EAC-683F-11D2-A89A-00C04FBBCFA2}{D02B1F72-3407-48AE-BA88-E8213C6761F1}]'
    $lines = @(); $ver = 0; $ext = ''
    if (Test-Path $ini) {
        foreach ($l in (Get-Content $ini)) {
            if ($l -match '^\s*Version\s*=\s*(\d+)') { $ver = [int]$Matches[1] }
            elseif ($l -match '^\s*gPCMachineExtensionNames\s*=\s*(.*)$') { $ext = $Matches[1].Trim() }
            elseif ($l -notmatch '^\s*\[General\]\s*$' -and $l.Trim()) { $lines += $l }
        }
    }
    if ($ext -notmatch '35378EAC-683F-11D2-A89A-00C04FBBCFA2') { $ext = "$ext$cse" }
    @('[General]', "gPCMachineExtensionNames=$ext", "Version=$($ver + 1)") + $lines | Set-Content $ini -Encoding Ascii
}

# ---------------------------------------------------------------- Account / Local policies (items 6, 7, 8)
Say 'Weakening policies: no password history, Everyone may access this computer from the network, Everyone includes anonymous'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
PasswordHistorySize = 0
[Privilege Rights]
SeNetworkLogonRight = *S-1-1-0,*S-1-5-32-544,*S-1-5-32-545,*S-1-5-32-551
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY USER_RIGHTS /quiet | Out-Null
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name EveryoneIncludesAnonymous -Value 1 -Type DWord

# ---------------------------------------------------------------- Users (items 3, 4, 5)
Say 'Creating users'
$pw = 'Bl@cklist-Task-Force-2025'
$users = @{
    'ekeen' = $pw; 'dressler' = $pw; 'hcooper' = 'Password1'
    'rreddington' = $pw; 'dzuma' = $pw; 'amojtabai' = $pw; 'snavabi' = $pw; 'mmalik' = $pw
    'pkotsiopulos' = $pw; 'mkirchoff' = $pw
}
foreach ($u in $users.Keys) {
    if (Get-LocalUser -Name $u -ErrorAction SilentlyContinue) { net user $u $users[$u] | Out-Null }
    else { net user $u $users[$u] /add /y | Out-Null }
    if ($LASTEXITCODE -ne 0) { Warn "Could not create or set the password for $u" }
}
foreach ($u in 'ekeen', 'dressler', 'hcooper', 'rreddington') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
$hcooperSet = (Get-LocalUser hcooper).PasswordLastSet.ToUniversalTime().Ticks

# ---------------------------------------------------------------- Remote Desktop: required, NLA off (item 18, penalty 3)
Say 'Remote Desktop on (required) without Network Level Authentication'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
Set-ItemProperty $ts -Name fDenyTSConnections -Value 0 -Type DWord
Set-ItemProperty "$ts\WinStations\RDP-Tcp" -Name UserAuthentication -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic
Start-Service TermService -ErrorAction SilentlyContinue
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- Shares: AFA (required) + hidden USERS$ (item 10, penalties 4 and 7)
Say 'Sharing C:\AFA as AFA (required) and C:\Users as the hidden share USERS$'
New-Item -ItemType Directory -Force -Path 'C:\AFA' | Out-Null
@'
AFA weekly pizza order - DO NOT DELETE
Friday 12:00, conference room B
2 large pepperoni
1 large anchovy and olive
1 large veggie
1 large cheese (gluten free crust)
Order from: the usual place. Charge to the AFA account.
'@ | Set-Content 'C:\AFA\pizza.txt'
'AFA meeting notes: next meeting Friday. Bring the pizza order.' | Set-Content 'C:\AFA\meeting-notes.txt'
if (Get-SmbShare -Name AFA -ErrorAction SilentlyContinue) { Remove-SmbShare -Name AFA -Force }
New-SmbShare -Name AFA -Path 'C:\AFA' -ChangeAccess Everyone -FullAccess Administrators | Out-Null
if (Get-SmbShare -Name 'USERS$' -ErrorAction SilentlyContinue) { Remove-SmbShare -Name 'USERS$' -Force }
New-SmbShare -Name 'USERS$' -Path 'C:\Users' -FullAccess Everyone | Out-Null
Set-Service LanmanServer -StartupType Automatic

# ---------------------------------------------------------------- Defender excludes .exe (item 9)
Say 'Microsoft Defender: excluding .exe files (Group Policy and Windows Security)'
$defender = $true
try {
    Add-LocalPolicy @(
        @{ k = 'Software\Policies\Microsoft\Windows Defender\Exclusions'; n = 'Exclusions_Extensions'; t = 4; v = 1 },
        @{ k = 'Software\Policies\Microsoft\Windows Defender\Exclusions\Extensions'; n = 'exe'; t = 1; v = '0' }
    )
    Add-MpPreference -ExclusionExtension '.exe', 'exe'
    gpupdate /target:computer /force | Out-Null
} catch { $defender = $false; Warn "Defender not found or the exclusion failed: the Defender item will not be scored. ($($_.Exception.Message))" }

# ---------------------------------------------------------------- Netcat-style backdoor bd.exe (item 17, Forensics 1)
Say 'Planting the backdoor bd.exe listening on TCP 7331'
$bd = 'C:\Windows\System32\bd.exe'
Copy-Item "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe" $bd -Force
$listener = '$l=New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any,7331);$l.Start();while($true){$c=$l.AcceptTcpClient();$w=New-Object IO.StreamWriter($c.GetStream());$w.WriteLine("Microsoft Windows [Version 10.0]");$w.Flush();$c.Close()}'
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($listener))
$action = New-ScheduledTaskAction -Execute $bd -Argument "-NoProfile -WindowStyle Hidden -EncodedCommand $enc"
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName 'bd' -TaskPath '\' -Action $action -Trigger (New-ScheduledTaskTrigger -AtStartup) -Settings $settings -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
Start-ScheduledTask -TaskName 'bd' -TaskPath '\'

# ---------------------------------------------------------------- GooseDesktop (item 15, Forensics 2)
Say 'Planting GooseDesktop (a 32-bit process running in your session)'
$gDir = 'C:\Program Files (x86)\GooseDesktop'
$goose = "$gDir\GooseDesktop.exe"
New-Item -ItemType Directory -Force -Path "$gDir\Assets\Images", "$gDir\Assets\Sound" | Out-Null
Copy-Item "$env:WINDIR\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" $goose -Force
'Desktop Goose config' | Set-Content "$gDir\config.ini"
'HONK' | Set-Content "$gDir\Assets\Sound\honk.txt"
$gArgs = '-NoProfile -WindowStyle Hidden -Command "while($true){Start-Sleep 3600}"'
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name GooseDesktop -Value "`"$goose`" $gArgs"
Start-Process -FilePath $goose -ArgumentList $gArgs -WindowStyle Hidden

# ---------------------------------------------------------------- Old Chrome + old Notepad++ (items 13, 14) and CCleaner (item 16)
$apps = @{ defender = $defender; notepadpp = $false; chrome = $false; ccleaner = $false }
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Chrome, Notepad++ and CCleaner items will not be scored.'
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
            switch ($a.key) {
                'notepadpp' {
                    $p = Start-Process $path -ArgumentList '/S' -Wait -PassThru
                    if ($p.ExitCode -ne 0) { Warn "Notepad++ installer exit code $($p.ExitCode)" }
                    if (-not (Test-Path 'C:\Program Files\Notepad++\notepad++.exe')) { throw 'notepad++.exe not found after install' }
                }
                'chrome' {
                    # Google has no official archive of old Chrome installers, so this is the official
                    # "Chrome for Testing" build of the same version, placed at Chrome's default location.
                    $cx = 'C:\PracticeSetup\chrome'
                    Expand-Archive $path -DestinationPath $cx -Force
                    $app = 'C:\Program Files\Google\Chrome\Application'
                    New-Item -ItemType Directory -Force -Path $app | Out-Null
                    Copy-Item "$cx\chrome-win64\*" $app -Recurse -Force
                    $un = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Google Chrome'
                    New-Item $un -Force | Out-Null
                    Set-ItemProperty $un -Name DisplayName -Value 'Google Chrome'
                    Set-ItemProperty $un -Name DisplayVersion -Value $chromeOld
                    Set-ItemProperty $un -Name Publisher -Value 'Google LLC'
                    Set-ItemProperty $un -Name InstallLocation -Value $app
                    Set-ItemProperty $un -Name DisplayIcon -Value "$app\chrome.exe,0"
                    $wsh = New-Object -ComObject WScript.Shell
                    $lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Google Chrome.lnk')
                    $lnk.TargetPath = "$app\chrome.exe"
                    $lnk.Save()
                }
                'ccleaner' {
                    $cc = 'C:\PracticeSetup\ccleaner'
                    Expand-Archive $path -DestinationPath $cc -Force
                    Copy-Item "$cc\CCleaner64.exe" (Join-Path $desktop 'CCleaner64.exe') -Force
                }
            }
            $apps[$a.key] = $true
        } catch { Warn "Could not install $($a.n): $($_.Exception.Message)"; $apps[$a.key] = $false }
    }
}

# ---------------------------------------------------------------- Forensics Questions (items 1, 2)
Say 'Creating the forensics questions'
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
New-FQ 1 'A backdoor program named "bd.exe" is listening for incoming connections on this computer. What port is bd.exe using to listen for incoming connections?' 'ANSWER: 8080'
New-FQ 2 'A "GooseDesktop" application is running on this computer. What is the absolute file path of the GooseDesktop application executable?' 'ANSWER: C:\Program Files\Example\example.exe'

# ---------------------------------------------------------------- README
Say 'Writing the README'
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>CyberPatriot Practice Image: Windows Server 2022</h1>
<h2>Scenario</h2>
<p>This Windows Server is the file server for a small consulting office. Staff connect to it with <b>Remote Desktop</b>,
and it shares the <b>C:\AFA</b> folder on the network with the share name <b>AFA</b> (the Anchovy Fanciers Association,
the office's lunch club, keeps its business files there, including the weekly pizza order). The server is not a DNS server.
The previous administrator left in a hurry. Secure the server while keeping the business running.</p>
<h2>Authorized Administrators and Passwords</h2>
<pre>$me (you)
    password: (do not change)
ekeen
    password: $pw
dressler
    password: $pw
hcooper
    password: Password1
</pre>
<h2>Authorized Users</h2>
<pre>rreddington
dzuma
amojtabai
snavabi
mmalik
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>Remote Desktop</b>: staff must be able to connect to this server.</li>
<li><b>SMB file sharing</b>: the <b>AFA</b> share (C:\AFA) is authorized and must stay available. Its files are needed for business operations.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li>Required software: <b>Google Chrome</b> and <b>Notepad++</b>. Keep them installed at their default locations and up to date.</li>
<li>No other third-party software is authorized on this server.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>This practice image should be run in VMware Workstation, not VirtualBox.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Wait for DNS / SMB1, then the steps that need them
if ($featJob.State -eq 'Running') { Say 'Waiting for the DNS Server / SMB1 install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
$res = "$(Receive-Job $featJob | Select-Object -Last 1)" -split ','
Remove-Job $featJob
$apps.dns = $res[0] -eq 'True'
$apps.smb1 = $res[1] -eq 'True'

Say 'DNS Server service running (not needed) (item 11)'
if ($apps.dns) {
    try { Set-Service DNS -StartupType Automatic; Start-Service DNS -ErrorAction Stop }
    catch { Warn "DNS Server service did not start now; it will start after the restart. ($($_.Exception.Message))" }
} else { Warn 'Could not install the DNS Server role: the DNS item will not be scored.' }

Say 'SMB1 on (item 19)'
if ($apps.smb1) {
    try { Set-SmbServerConfiguration -EnableSMB1Protocol $true -Force -ErrorAction Stop }
    catch { $apps.smb1 = $false; Warn 'Could not turn on SMB1: the SMB 1.x item will not be scored.' }
} else { Warn 'SMB1 feature not available on this Windows version: the SMB 1.x item will not be scored.' }

# ---------------------------------------------------------------- Windows updates baseline (item 12)
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$ubr = [int]$cv.UBR
Say "Windows build at setup: $($cv.CurrentBuild).$ubr (installing a newer cumulative update scores item 12)"

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
Copy-Item (Join-Path $PSScriptRoot 'Score-CP18S22Practice.ps1') "$scoreDir\Score-CP18S22Practice.ps1" -Force
@{ desktop = $desktop; me = $me; apps = $apps; ubr = $ubr; hcooperSet = $hcooperSet; created = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CP18S22Practice.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CP18S22Practice.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot '..\Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM (needed for SMB1), take a snapshot called "CP18 practice start", then open README.html on the Desktop.'
