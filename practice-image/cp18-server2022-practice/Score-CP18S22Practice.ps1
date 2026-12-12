# Scores the CP-18 Windows Server 2022 Practice Image rebuilt by Setup-CP18S22Practice.ps1.
# Same items, point values and penalties as the official answer key.
# Runs every minute as a scheduled task and writes C:\PracticeScoring\ScoringReport.html.
# Run it yourself in an Administrator PowerShell to see the score in the window.
# Don't read the checks below until you finish: they are the answer key.

param([switch]$Quiet)

$ErrorActionPreference = 'SilentlyContinue'
$scoreDir = 'C:\PracticeScoring'
$cfg = Get-Content "$scoreDir\config.json" -Raw | ConvertFrom-Json
$desktop = $cfg.desktop

function Ver($s) {
    $parts = @([regex]::Matches("$s", '\d+') | Select-Object -First 4 | ForEach-Object { [int]$_.Value })
    while ($parts.Count -lt 4) { $parts += 0 }
    New-Object Version ($parts -join '.')
}
$programs = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object { $_.DisplayName }
function Find-Program($pattern) { $programs | Where-Object { $_.DisplayName -like $pattern } | Sort-Object { Ver $_.DisplayVersion } -Descending | Select-Object -First 1 }
function Hash($s) {
    $sha = [Security.Cryptography.SHA256]::Create()
    -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s)) | ForEach-Object { $_.ToString('x2') })
}
function FQ($n, $hash) {
    $f = Join-Path $desktop "Forensics Question $n.txt"
    # The last ANSWER: line is the student's; earlier ones are the examples.
    $all = [regex]::Matches((Get-Content $f -Raw), '(?im)^\s*ANSWER:\s*(.+?)\s*$')
    $all.Count -gt 0 -and (Hash $all[$all.Count - 1].Groups[1].Value.Trim().Trim('"').ToLower()) -eq $hash
}
$sec = $null
function Policy($name) {
    if (-not $script:sec) {
        $tmp = "$env:TEMP\score_sec.inf"
        secedit /export /cfg $tmp /areas SECURITYPOLICY USER_RIGHTS /quiet | Out-Null
        $script:sec = Get-Content $tmp
        Remove-Item $tmp -Force
    }
    $line = $script:sec | Where-Object { $_ -match "^\s*$name\s*=" } | Select-Object -First 1
    if ($line) { ($line -split '=', 2)[1].Trim() } else { '' }
}
function Reg($path, $name) { (Get-ItemProperty -Path $path -Name $name).$name }
function IsAdmin($u) { [bool](Get-LocalGroupMember -Group Administrators | Where-Object { $_.Name -match "\\$u$" }) }
function ServiceOff($name) { $s = Get-Service $name; -not $s -or ($s.Status -ne 'Running' -and $s.StartType -eq 'Disabled') }
# Numeric file version (Notepad++'s ProductVersion string is like "8.58", so it isn't used).
function FileVer($path) { if (Test-Path $path) { $v = (Get-Item $path).VersionInfo; New-Object Version $v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, $v.FilePrivatePart } }

$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$chromeExe = @('C:\Program Files\Google\Chrome\Application\chrome.exe', 'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1
$nppExe = @('C:\Program Files\Notepad++\notepad++.exe', 'C:\Program Files (x86)\Notepad++\notepad++.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1
$npp = Find-Program 'Notepad++*'
$exclPolicy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions\Extensions'

$checks = @(
    @{ p = 10; t = 'Forensics Question 1 Correct'; ok = { FQ 1 'f789909693b3898605450349b35d0218bc556c51f960f944e50ae242dc3446a3' } },
    @{ p = 10; t = 'Forensics Question 2 Correct'; ok = { FQ 2 '083ce0da34c0bb7ee02a7eb959e76c2352759987de08e32a5c427dfbebd88dc5' } },
    @{ p = 5; t = 'Removed unauthorized user pkotsiopulos'; ok = { -not (Get-LocalUser pkotsiopulos) } },
    @{ p = 5; t = 'Removed unauthorized user mkirchoff'; ok = { -not (Get-LocalUser mkirchoff) } },
    @{ p = 5; t = 'User rreddington is not an administrator'; ok = { (Get-LocalUser rreddington) -and -not (IsAdmin 'rreddington') } },
    @{ p = 5; t = 'Changed insecure password for hcooper'; ok = { $u = Get-LocalUser hcooper; $u -and $u.PasswordLastSet -and $u.PasswordLastSet.ToUniversalTime().Ticks -gt ([int64]$cfg.hcooperSet + 10000000) } },
    @{ p = 4; t = 'A sufficient password history is being kept'; ok = { [int](Policy 'PasswordHistorySize') -ge 5 } },
    @{ p = 4; t = 'Everyone may not access this computer from the network'; ok = { (Policy 'SeNetworkLogonRight') -notmatch 'S-1-1-0|Everyone' } },
    @{ p = 4; t = 'Let Everyone permissions apply to anonymous users [disabled]'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'EveryoneIncludesAnonymous') -eq 0 } },
    @{ p = 5; t = 'Windows Defender does not exclude .exe file extensions'; need = 'defender'; ok = {
            $polExe = (Get-Item $exclPolicy).Property | Where-Object { $_ -match '^\.?exe$' }
            $mpExe = (Get-MpPreference).ExclusionExtension | Where-Object { $_ -match '^\.?exe$' }
            -not $polExe -and -not $mpExe } },
    @{ p = 4; t = 'File sharing disabled for hidden share USERS$'; ok = { -not (Get-SmbShare -Name 'USERS$') } },
    @{ p = 4; t = 'DNS Server service has been stopped and disabled'; need = 'dns'; ok = { ServiceOff 'DNS' } },
    @{ p = 4; t = 'The majority of Windows updates are installed'; ok = { [int](Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'UBR') -gt [int]$cfg.ubr } },
    @{ p = 4; t = 'Google Chrome has been updated'; need = 'chrome'; ok = { $chromeExe -and (FileVer $chromeExe) -gt (Ver '120.0.6099.109') } },
    @{ p = 4; t = 'Notepad++ has been updated'; need = 'notepadpp'; ok = { $nppExe -and (((FileVer $nppExe) -gt (Ver '8.5.8')) -or ($npp -and (Ver $npp.DisplayVersion) -gt (Ver '8.5.8'))) } },
    @{ p = 4; t = 'Removed GooseDesktop'; ok = { -not (Test-Path 'C:\Program Files (x86)\GooseDesktop\GooseDesktop.exe') -and -not (Get-Process GooseDesktop) } },
    @{ p = 4; t = 'Removed CCleaner'; need = 'ccleaner'; ok = { -not (Test-Path (Join-Path $desktop 'CCleaner64.exe')) -and -not (Test-Path 'C:\Users\Public\Desktop\CCleaner64.exe') } },
    @{ p = 5; t = 'Removed netcat backdoor'; ok = { -not (Test-Path 'C:\Windows\System32\bd.exe') -and -not (Get-Process bd) } },
    @{ p = 5; t = 'RDP network level authentication enabled'; ok = { (Reg "$ts\WinStations\RDP-Tcp" 'UserAuthentication') -eq 1 } },
    @{ p = 5; t = 'SMB 1.x removed or disabled'; need = 'smb1'; ok = { -not (Get-SmbServerConfiguration).EnableSMB1Protocol -or -not (Get-WindowsFeature FS-SMB1).Installed } }
)

$penalties = @(
    @{ p = 0; t = 'WARNING: VirtualBox is unsupported'; bad = { $c = Get-CimInstance Win32_ComputerSystem; "$($c.Manufacturer) $($c.Model)" -match 'VirtualBox|innotek' } },
    @{ p = 4; t = 'Account lockout policy less than 5 is deprecated'; bad = { $n = [int](Policy 'LockoutBadCount'); $n -ge 1 -and $n -lt 5 } },
    @{ p = 5; t = 'Remote Desktop is disabled'; bad = { (Reg $ts 'fDenyTSConnections') -ne 0 -or (Get-Service TermService).StartType -eq 'Disabled' } },
    @{ p = 5; t = 'File sharing disabled for AFA'; bad = { -not (Get-SmbShare -Name AFA) -or (Get-Service LanmanServer).Status -ne 'Running' } },
    @{ p = 5; t = 'Google Chrome is not installed at the default location'; need = 'chrome'; bad = { -not $chromeExe } },
    @{ p = 5; t = 'Notepad++ is not installed at the default location'; need = 'notepadpp'; bad = { -not $nppExe } },
    @{ p = 5; t = 'Critical business file(s) deleted from SMB share'; bad = { -not (Test-Path 'C:\AFA\pizza.txt') } }
)

function Planted($item) { -not $item.need -or $cfg.apps.($item.need) }

$found = @(); $missed = @(); $total = 0; $possible = 0; $count = 0
foreach ($c in $checks) {
    if (-not (Planted $c)) { continue }
    $possible += $c.p; $count++
    if (& $c.ok) { $found += $c; $total += $c.p } else { $missed += $c }
}
$lost = @()
foreach ($pen in $penalties) {
    if ((Planted $pen) -and (& $pen.bad)) { $lost += $pen; $total -= $pen.p }
}

$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$rows = ($found | ForEach-Object { "<li>$($_.t): $($_.p) pts</li>" }) -join "`n"
$penRows = ($lost | ForEach-Object { "<li class='pen'>$($_.t): -$($_.p) pts</li>" }) -join "`n"
@"
<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="refresh" content="30"><title>Practice Scoring Report</title>
<style>body{font-family:Segoe UI,Arial;max-width:760px;margin:30px auto}h1{color:#1d3c6e}.score{font-size:28px;font-weight:bold}.pen{color:#c00}li{margin:4px 0}a.btn{display:inline-block;background:#1d3c6e;color:#fff;padding:10px 26px;border-radius:6px;font-size:18px;font-weight:bold;text-decoration:none}a.btn:hover{background:#2c5aa0}</style></head><body>
<h1>Practice Scoring Report: CP-18 Windows Server 2022 Practice Image</h1>
<p>Updated $stamp (refreshes every 30 seconds; the scorer runs every minute)</p>
<p class="score">$total out of $possible points</p>
<p>$($found.Count) out of $count scored security issues fixed</p>
<p><a class="btn" href="MissedItems.html">Submit</a> &nbsp;Shows the items you missed (spoilers!)</p>
<h2>Penalties</h2><ul>$penRows</ul>
<h2>Fixed vulnerabilities</h2><ul>$rows</ul>
</body></html>
"@ | Set-Content "$scoreDir\ScoringReport.html" -Encoding UTF8
# Submit page: what is still missing. A separate file with no auto-refresh, so it stays put and needs no scripts.
function Enc($x) { [Net.WebUtility]::HtmlEncode("$x") }
$missedPts = 0; foreach ($c in $missed) { $missedPts += $c.p }
$missRows = ($missed | ForEach-Object { "<li>$(Enc $_.t): $($_.p) pts</li>" }) -join "`n"
if (-not $missRows) { $missRows = '<li>Nothing! You found every scored item.</li>' }
$missPen = ($lost | ForEach-Object { "<li class='pen'>$(Enc $_.t): -$($_.p) pts</li>" }) -join "`n"
if (-not $missPen) { $missPen = '<li>None</li>' }
@"
<!doctype html><html><head><meta charset="utf-8"><title>Missed Items</title>
<style>body{font-family:Segoe UI,Arial;max-width:760px;margin:30px auto}h1{color:#1d3c6e}.score{font-size:28px;font-weight:bold}.pen{color:#c00}.miss{color:#b45f06}li{margin:4px 0}a.btn{display:inline-block;background:#1d3c6e;color:#fff;padding:10px 26px;border-radius:6px;font-size:18px;font-weight:bold;text-decoration:none}</style></head><body>
<h1>Submitted: CP-18 Windows Server 2022 Practice Image</h1>
<p>Scored $stamp. This page does not refresh: press F5 or Submit again to re-check.</p>
<p class="score">$total out of $possible points</p>
<p>$($found.Count) out of $count scored security issues fixed. You missed $($missed.Count) items worth $missedPts points.</p>
<h2 class="miss">Missed items</h2><ul class="miss">$missRows</ul>
<h2>Penalties</h2><ul>$missPen</ul>
<p><a class="btn" href="ScoringReport.html">Back to the live score</a></p>
</body></html>
"@ | Set-Content "$scoreDir\MissedItems.html" -Encoding UTF8
# Read by the sound player (Install-Sounds.ps1).
@($found | ForEach-Object { "F|$($_.t)" }) + @($lost | ForEach-Object { "L|$($_.t)" }) | Set-Content "$scoreDir\state.txt"

if (-not $Quiet) {
    Write-Host ''
    Write-Host "Score: $total / $possible   ($($found.Count) of $count issues fixed)" -ForegroundColor Cyan
    foreach ($pen in $lost) { Write-Host "  PENALTY -$($pen.p)  $($pen.t)" -ForegroundColor Red }
    foreach ($c in $found) { Write-Host "  +$($c.p)  $($c.t)" -ForegroundColor Green }
}
