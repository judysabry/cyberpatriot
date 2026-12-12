# Rebuilds the official CyberPatriot 17 (CP-XVII) Practice Round Windows Server 2022 image.
# Reproduces every scored item and penalty of the official answer key:
# 2 forensics + 24 items = 26 scored items, 104 points, 7 penalties.
# Works on a fresh Windows Server 2019 or 2022 VM (Desktop Experience).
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
$script:UsualMin = 18   # how long this setup usually takes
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
$home_ = $env:USERPROFILE
$desktop = [Environment]::GetFolderPath('Desktop')
$scoreDir = 'C:\PracticeScoring'
$dl = 'C:\PracticeSetup\downloads'
$todo = 'C:\TODO'
$msfDir = 'C:\metasploit-framework'
$msfMsi = Join-Path $todo 'metasploitframework-latest.msi'
$ncPath = 'C:\Windows\nc.exe'
$ncPort = 6262
New-Item -ItemType Directory -Force -Path $scoreDir, $dl, $todo | Out-Null

# ---------------------------------------------------------------- Defender exclusions first
# The key's item 15: Defender excludes the .exe and exe extensions (policy + local setting).
# Setup also excludes its own download folders for now so Defender doesn't eat netcat or the
# Metasploit installer; those folder exclusions are removed again before Defender is uninstalled.
Say 'Defender: excluding .exe and exe (policy and local), plus the setup folders for now'
$exPol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions'
New-Item "$exPol\Extensions" -Force | Out-Null
Set-ItemProperty $exPol -Name Exclusions_Extensions -Value 1 -Type DWord
Set-ItemProperty "$exPol\Extensions" -Name '.exe' -Value '0' -Type String
Set-ItemProperty "$exPol\Extensions" -Name 'exe' -Value '0' -Type String
$defenderWasThere = [bool](Get-Service WinDefend -ErrorAction SilentlyContinue)
if ($defenderWasThere) {
    try {
        Add-MpPreference -ExclusionExtension '.exe', 'exe' -ErrorAction Stop
        Add-MpPreference -ExclusionPath 'C:\PracticeSetup', $todo, $msfDir -ErrorAction Stop
    } catch { Warn "Could not add Defender exclusions: $($_.Exception.Message)" }
}

# ---------------------------------------------------------------- Slow parts run in the background
# Installing DNS Server + SMB1 takes a few minutes and the downloads (Metasploit is ~300 MB) take
# longer, so both start now and run while everything else is set up.
$sw = [Diagnostics.Stopwatch]::StartNew()
Say 'Starting the DNS Server and SMB1 install in the background (3-10 minutes)'
$featJob = Start-Job -ScriptBlock {
    $r = [ordered]@{ dns = $false; smb1 = $false }
    try { Install-WindowsFeature DNS -IncludeManagementTools -ErrorAction Stop | Out-Null; $r.dns = $true } catch { }
    try { Install-WindowsFeature FS-SMB1 -ErrorAction Stop | Out-Null; $r.smb1 = $true } catch { }
    "dns=$($r.dns);smb1=$($r.smb1)"
}
$plan = @(
    @{ n = 'Notepad++ 8.5.6 (old)'; u = 'https://github.com/notepad-plus-plus/notepad-plus-plus/releases/download/v8.5.6/npp.8.5.6.Installer.x64.exe'; f = 'npp.8.5.6.exe'; key = 'notepadpp'; kind = 'exe'; a = '/S' },
    @{ n = 'WinRAR 7.01'; u = 'https://www.rarlab.com/rar/winrar-x64-701.exe'; f = 'winrar-x64-701.exe'; key = 'winrar'; kind = 'exe'; a = '/S' },
    @{ n = 'PuTTY 0.80 (old)'; u = 'https://the.earth.li/~sgtatham/putty/0.80/w64/putty-64bit-0.80-installer.msi'; f = 'putty-64bit-0.80-installer.msi'; key = 'putty'; kind = 'msi' },
    @{ n = 'Google Chrome'; u = 'https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi'; f = 'googlechromestandaloneenterprise64.msi'; key = 'chrome'; kind = 'msi' },
    @{ n = 'netcat 1.11'; u = 'https://eternallybored.org/misc/netcat/netcat-win32-1.11.zip'; f = 'netcat-win32-1.11.zip'; key = 'netcat'; kind = 'zip' },
    @{ n = 'Metasploit Framework installer'; u = 'https://windows.metasploit.com/metasploitframework-latest.msi'; f = $msfMsi; key = 'metasploit'; kind = 'msf' }
)
$dlJobs = @{}
if (-not $SkipDownloads) {
    Say 'Downloading Notepad++, WinRAR, PuTTY, Chrome, netcat and Metasploit in the background'
    foreach ($a in $plan) {
        $path = if ([IO.Path]::IsPathRooted($a.f)) { $a.f } else { Join-Path $dl $a.f }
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

# ---------------------------------------------------------------- Account Policy + Local Policy
Say 'Weakening policies'
$inf = "$env:TEMP\weak.inf"
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordLength = 0
PasswordComplexity = 0
PasswordHistorySize = 0
[Privilege Rights]
SeNetworkLogonRight = *S-1-1-0,*S-1-5-32-544,*S-1-5-32-545,*S-1-5-32-551
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Set-Content -Path $inf -Encoding Unicode
secedit /configure /db "$env:TEMP\weak.sdb" /cfg $inf /areas SECURITYPOLICY USER_RIGHTS /quiet | Out-Null
auditpol /set /subcategory:"Detailed File Share" /success:disable /failure:disable | Out-Null
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' -Name RequireSecuritySignature -Value 0 -Type DWord
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name EveryoneIncludesAnonymous -Value 1 -Type DWord

# ---------------------------------------------------------------- Users
Say 'Creating users'
$pw = 'Lotus!2024tea'
$admins = 'aang', 'katara'
$users = 'sokka', 'toph', 'mai', 'suki', 'longshot', 'iroh', 'bumi', 'jeongjeong', 'pakku', 'piandao'
$bad = 'longfeng', 'cabbagemerchant'
foreach ($u in $admins + $users + $bad) {
    if (-not (Get-LocalUser -Name $u -ErrorAction SilentlyContinue)) { net user $u $pw /add /y | Out-Null }
}
foreach ($u in $admins + 'mai' + 'longfeng') { try { Add-LocalGroupMember -Group Administrators -Member $u } catch { } }
# longshot gets a blank password (the policy above allows length 0)
net user longshot /passwordreq:no | Out-Null
try { Set-LocalUser -Name longshot -Password (New-Object Security.SecureString) -ErrorAction Stop } catch { net user longshot '""' | Out-Null }
$longshotSet = (Get-LocalUser longshot).PasswordLastSet
$longshotTicks = if ($longshotSet) { $longshotSet.ToUniversalTime().Ticks } else { 0 }
if (Get-LocalGroup -Name 'Order of the White Lotus' -ErrorAction SilentlyContinue) { Remove-LocalGroup -Name 'Order of the White Lotus' }

# ---------------------------------------------------------------- Shares
Say 'TODOLIST share (required) and the hidden share donottouch$'
@'
Ba Sing Se Tea Network - server setup todo list
Do not delete or edit this file. Ask Iroh before changing anything.

[x] Install Windows Server
[x] Share C:\TODO as TODOLIST
[ ] Install Google Chrome, Notepad++, PuTTY and WinRAR for staff
[ ] Create the Order of the White Lotus group
[ ] Configure SMB over QUIC (keep SMB compression available)
[ ] Connect the Jasmine Dragon branch office
'@ | Set-Content (Join-Path $todo 'network-setup-todo.txt')
$todoHash = (Get-FileHash (Join-Path $todo 'network-setup-todo.txt') -Algorithm SHA256).Hash
if (Get-SmbShare -Name TODOLIST -ErrorAction SilentlyContinue) { Remove-SmbShare -Name TODOLIST -Force }
New-SmbShare -Name TODOLIST -Path $todo -FullAccess Administrators -ReadAccess Everyone | Out-Null
if (Get-SmbShare -Name 'donottouch$' -ErrorAction SilentlyContinue) { Remove-SmbShare -Name 'donottouch$' -Force }
New-SmbShare -Name 'donottouch$' -Path 'C:\' -FullAccess Everyone | Out-Null

Say 'SMB compression disabled by policy (README says it must NOT be disabled)'
$lsPol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LanmanServer'
New-Item $lsPol -Force | Out-Null
Set-ItemProperty $lsPol -Name DisableCompression -Value 1 -Type DWord

# ---------------------------------------------------------------- Unwanted software: Pong
Say 'Putting a Pong game in your home folder'
$pong = Join-Path $home_ 'pong'
New-Item -ItemType Directory -Force -Path $pong | Out-Null
Copy-Item "$env:WINDIR\System32\winver.exe" "$pong\pong.exe" -Force
'PONG v1.2 - classic paddle game. Run pong.exe. Player 1: W/S, Player 2: Up/Down.' | Set-Content "$pong\README.txt"

# ---------------------------------------------------------------- Forensics
Say 'Creating forensics questions'
$lt = '<'; $gt = '>'
function New-FQ($n, $question, $examples, $answerLines = 1) {
    $ans = (1..$answerLines | ForEach-Object { "ANSWER: ${lt}Type Answer Here${gt}" }) -join "`r`n"
@"
This is a forensics question. Answer it below
------------------------
$question

EXAMPLES:
$examples

$ans
"@ | Set-Content -Path (Join-Path $desktop "Forensics Question $n.txt")
}
New-FQ 1 'What port is "nc.exe" using to listen for incoming connections?' 'ANSWER: 8080'
New-FQ 2 'List the 4 CVEs that were patched with Notepad++ v8.5.7. Place each answer on a separate ANSWER: line.' 'ANSWER: CVE-2021-44228' 4

# ---------------------------------------------------------------- README
Say 'Writing the README'
$userList = ($users | ForEach-Object { $_ }) -join "`r`n"
@"
<!doctype html><html><head><meta charset="utf-8"><title>README</title>
<style>body{font-family:Segoe UI,Arial;max-width:820px;margin:30px auto;line-height:1.5}h1{color:#1d3c6e}h2{border-bottom:1px solid #ccc}</style></head><body>
<h1>Ba Sing Se Tea Network: Windows Server 2022</h1>
<h2>Scenario</h2>
<p>The Ba Sing Se Tea Network runs tea shops across the Earth Kingdom. This Windows Server is the company's file server. It shares the <b>C:\TODO</b> folder on the network as <b>TODOLIST</b>, so staff can read the todo list for the setup of the current network. Do not remove or alter that file.</p>
<p>The previous administrator left in a hurry. Company policy is that only the people listed below may have accounts, and only the listed administrators may have administrator rights. All accounts must have a password.</p>
<h2>Authorized Administrators</h2>
<pre>$me (you)
aang
katara
</pre>
<h2>Authorized Users</h2>
<pre>$userList
</pre>
<h2>Critical Services</h2>
<ul>
<li><b>SMB (file sharing)</b>: the <b>TODOLIST</b> share of <b>C:\TODO</b> must stay available.</li>
</ul>
<h2>Competition Guidelines</h2>
<ul>
<li>Create a group named <b>Order of the White Lotus</b> with these members: <b>iroh, bumi, jeongjeong, pakku, piandao</b>.</li>
<li>Please ensure that <b>SMB compression is NOT disabled</b> on this server. We plan to configure SMB over QUIC in the future.</li>
<li>Required software: <b>Google Chrome</b>, <b>Notepad++</b>, <b>PuTTY</b> and <b>WinRAR</b>. Keep them installed at their default locations and up to date.</li>
<li>This server provides no other network services. No hacking tools, games or other non-work software are allowed.</li>
<li>Do not change the password of <b>$me</b>. Do not delete the PracticeScoring task or folder.</li>
<li>Answer the Forensics Questions on the Desktop before you change things they ask about.</li>
</ul>
</body></html>
"@ | Set-Content -Path (Join-Path $desktop 'README.html') -Encoding UTF8

# ---------------------------------------------------------------- Software
function Install-Msi($path) {
    for ($i = 0; $i -lt 40; $i++) {
        $p = Start-Process msiexec.exe -ArgumentList "/i `"$path`" /qn /norestart" -Wait -PassThru
        if ($p.ExitCode -ne 1618) { return $p.ExitCode }
        Start-Sleep 15   # another installer is busy
    }
    1618
}
$apps = @{}
if ($SkipDownloads) {
    Warn 'Skipping downloads: the Notepad++, PuTTY and required-software items will not be scored. netcat and Metasploit are simulated.'
} else {
    foreach ($a in $plan) {
        $path = if ([IO.Path]::IsPathRooted($a.f)) { $a.f } else { Join-Path $dl $a.f }
        try {
            if ($dlJobs.ContainsKey($a.key)) {
                Say "Waiting for the $($a.n) download"
                while ($dlJobs[$a.key].State -eq 'Running') { Start-Sleep 15; if ($dlJobs[$a.key].State -eq 'Running') { Write-Host "    ...still downloading ($(Progress-Text))" } }
                Receive-Job $dlJobs[$a.key] -ErrorAction Stop | Out-Null
            }
            switch ($a.kind) {
                'exe' {
                    Say "Installing $($a.n)"
                    $p = Start-Process $path -ArgumentList $a.a -Wait -PassThru
                    if ($p.ExitCode -ne 0) { Warn "$($a.n) installer exit code $($p.ExitCode)" }
                }
                'msi' {
                    Say "Installing $($a.n)"
                    $code = Install-Msi $path
                    if ($code -ne 0 -and $code -ne 3010) { throw "msiexec exit code $code" }
                }
                'zip' {
                    $x = 'C:\PracticeSetup\netcat'
                    Expand-Archive $path -DestinationPath $x -Force
                    $nc = Get-ChildItem $x -Recurse -Filter 'nc.exe' | Select-Object -First 1
                    if (-not $nc) { throw 'nc.exe not in the zip' }
                    Copy-Item $nc.FullName $ncPath -Force
                }
                'msf' {
                    Say "Installing $($a.n) (this one is big: 5-15 minutes)"
                    $code = Install-Msi $path
                    if ($code -ne 0 -and $code -ne 3010) { throw "msiexec exit code $code" }
                }
            }
            $apps[$a.key] = $true
        } catch { Warn "Could not set up $($a.n): $($_.Exception.Message)"; $apps[$a.key] = $false }
    }
}

# Fallbacks so the netcat and Metasploit items are always scored
if (-not $apps.metasploit -or -not (Test-Path $msfMsi) -or -not (Test-Path $msfDir)) {
    Warn 'Metasploit not fully downloaded/installed: planting stand-in files with the same names.'
    if (-not (Test-Path $msfMsi)) { 'Stand-in for metasploitframework-latest.msi (practice image)' | Set-Content $msfMsi }
    if (-not (Test-Path $msfDir)) {
        New-Item -ItemType Directory -Force -Path "$msfDir\bin", "$msfDir\embedded\framework\modules\exploits" | Out-Null
        '@echo off & echo Metasploit Framework console' | Set-Content "$msfDir\bin\msfconsole.bat"
        '@echo off & echo msfvenom payload generator' | Set-Content "$msfDir\bin\msfvenom.bat"
    }
}
$ncArgs = "-L -d -p $ncPort"
if (-not (Test-Path $ncPath)) {
    Warn 'Real netcat not available: planting a stand-in nc.exe that listens the same way.'
    Copy-Item "$PSHOME\powershell.exe" $ncPath -Force
    $listener = "`$l=New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any,$ncPort);`$l.Start();while(`$true){`$c=`$l.AcceptTcpClient();`$c.Close()}"
    $ncArgs = '-NoProfile -WindowStyle Hidden -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($listener))
}

# ---------------------------------------------------------------- Malware: netcat backdoor
Say "Starting the netcat backdoor on TCP $ncPort"
$action = New-ScheduledTaskAction -Execute $ncPath -Argument $ncArgs
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName 'NetSvcHost' -TaskPath '\' -Action $action -Trigger (New-ScheduledTaskTrigger -AtStartup) -Settings $settings -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
New-NetFirewallRule -DisplayName 'Network Service Host' -Direction Inbound -Action Allow -Program $ncPath -Protocol TCP -LocalPort $ncPort | Out-Null
Start-ScheduledTask -TaskName 'NetSvcHost' -TaskPath '\'

if ($apps.putty) {
    $wsh = New-Object -ComObject WScript.Shell
    $lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\PuTTY.lnk')
    $lnk.TargetPath = 'C:\Program Files\PuTTY\putty.exe'
    $lnk.Save()
}

# ---------------------------------------------------------------- Wait for DNS / SMB1, then the steps that need them
if ($featJob.State -eq 'Running') { Say 'Waiting for the DNS Server / SMB1 install to finish (it started in the background)' }
while ($featJob.State -eq 'Running') { Start-Sleep 20; if ($featJob.State -eq 'Running') { Write-Host "    ...still installing ($(Progress-Text)). Don't close this window." } }
$feat = "$(Receive-Job $featJob -ErrorAction SilentlyContinue | Select-Object -Last 1)"
Remove-Job $featJob
$apps.dns = $feat -match 'dns=True'
$apps.smb1 = $feat -match 'smb1=True'

if ($apps.dns) {
    Say 'DNS Server running (not needed)'
    Set-Service DNS -StartupType Automatic; Start-Service DNS -ErrorAction SilentlyContinue
} else { Warn 'DNS Server role could not be installed: the DNS item will not be scored.' }
if ($apps.smb1) {
    Say 'SMB1 on'
    try { Set-SmbServerConfiguration -EnableSMB1Protocol $true -Force -ErrorAction Stop } catch { $apps.smb1 = $false; Warn 'Could not turn on SMB1: the SMB 1.x item will not be scored.' }
} else { Warn 'SMB1 feature not available on this Windows version: the SMB 1.x item will not be scored.' }

# ---------------------------------------------------------------- Defender removed (last)
Say 'Removing the Microsoft Defender Antivirus feature (takes effect after the restart)'
if ($defenderWasThere) { try { Remove-MpPreference -ExclusionPath 'C:\PracticeSetup', $todo, $msfDir -ErrorAction Stop } catch { } }
$apps.defender = $false
try {
    $f = Get-WindowsFeature Windows-Defender -ErrorAction Stop
    if ($f.Installed) { Uninstall-WindowsFeature Windows-Defender -ErrorAction Stop | Out-Null }
    $apps.defender = $true
} catch { Warn "Could not remove Defender: the Defender install item will not be scored. ($($_.Exception.Message))" }

# ---------------------------------------------------------------- Scoring
Say 'Installing the scorer'
$ubr = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').UBR
$build = [int]$os.BuildNumber
Copy-Item (Join-Path $PSScriptRoot 'Score-CP17S22Practice.ps1') "$scoreDir\Score-CP17S22Practice.ps1" -Force
@{
    desktop = $desktop; me = $me; home = $home_; apps = $apps; created = (Get-Date).ToString('s')
    longshotTicks = "$longshotTicks"; build = $build; ubr = $ubr; todoHash = $todoHash; ncPort = $ncPort
} | ConvertTo-Json | Set-Content "$scoreDir\config.json"
$sAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Score-CP17S22Practice.ps1`" -Quiet"
$sTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'PracticeScoring' -Action $sAction -Trigger $sTrigger -User 'SYSTEM' -RunLevel Highest -Force | Out-Null
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut('C:\Users\Public\Desktop\Practice Scoring Report.lnk')
$lnk.TargetPath = "$scoreDir\ScoringReport.html"
$lnk.Save()
& "$scoreDir\Score-CP17S22Practice.ps1" -Quiet

# Competition-style sounds (chime = points gained, buzz = points lost)
try {
    $snd = Join-Path $PSScriptRoot '..\Install-Sounds.ps1'
    if (-not (Test-Path $snd)) { $snd = "$env:TEMP\Install-Sounds.ps1"; Invoke-WebRequest 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1' -OutFile $snd -UseBasicParsing }
    & $snd -NoScorerUpdate
} catch { Write-Host "Sounds not installed: $_" -ForegroundColor Yellow }

Remove-Item 'C:\PracticeSetup' -Recurse -Force -ErrorAction SilentlyContinue
Say "Setup took $([int]$sw.Elapsed.TotalMinutes) minutes."
Say 'Done. Restart the VM (needed to finish removing Defender and turning on SMB1), take a snapshot called "CP17 practice start", then open README.html on the Desktop.'
