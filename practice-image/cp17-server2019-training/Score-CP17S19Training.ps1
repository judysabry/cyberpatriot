# Scores the CP-XVII Training Round Windows Server 2019 practice image built by Setup-CP17S19Training.ps1.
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
    if ($all.Count -eq 0) { return $false }
    $a = $all[$all.Count - 1].Groups[1].Value.Trim().Trim('"').ToLower()
    (Hash $a) -eq $hash -or (Hash $a.TrimEnd('\')) -eq $hash
}
$sec = $null
function Policy($name) {
    if (-not $script:sec) {
        $tmp = "$env:TEMP\score_sec.inf"
        secedit /export /cfg $tmp /areas SECURITYPOLICY /quiet | Out-Null
        $script:sec = Get-Content $tmp
        Remove-Item $tmp -Force
    }
    $line = $script:sec | Where-Object { $_ -match "^\s*$name\s*=" } | Select-Object -First 1
    if ($line) { ($line -split '=', 2)[1].Trim() } else { '' }
}
function Reg($path, $name) { (Get-ItemProperty -Path $path -Name $name).$name }
function IsAdmin($u) { [bool](Get-LocalGroupMember -Group Administrators | Where-Object { $_.Name -match "\\$u$" }) }
function ServiceOff($name) { $s = Get-Service $name; -not $s -or ($s.Status -ne 'Running' -and $s.StartType -eq 'Disabled') }

$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$ff = Find-Program 'Mozilla Firefox*'
$lockout = Policy 'LockoutBadCount'
$maxAge = Policy 'MaximumPasswordAge'

$checks = @(
    @{ p = 12; t = 'Forensics Question 1 Correct'; ok = { FQ 1 '68eebd34a9bf80a3803379992ebe996785a15a8761303122f3d7f87657e39ae8' } },
    @{ p = 12; t = 'Forensics Question 2 Correct'; ok = { FQ 2 $cfg.fq2 } },
    @{ p = 5; t = 'Removed unauthorized user ancano'; ok = { -not (Get-LocalUser ancano) } },
    @{ p = 5; t = 'Removed unauthorized user tolfdir'; ok = { -not (Get-LocalUser tolfdir) } },
    @{ p = 6; t = 'User lydia is not an administrator'; ok = { (Get-LocalUser lydia) -and -not (IsAdmin 'lydia') } },
    @{ p = 6; t = 'User balgruuf has a password'; ok = { $b = Get-LocalUser balgruuf; $b -and "$($b.PasswordLastSet)" -ne "$($cfg.balgruufPwSet)" } },
    @{ p = 6; t = 'A secure maximum password age exists'; ok = { $maxAge -match '^\d+$' -and [int]$maxAge -ge 1 -and [int]$maxAge -le 90 } },
    @{ p = 6; t = 'A secure lockout threshold exists'; ok = { $lockout -match '^\d+$' -and [int]$lockout -ge 5 -and [int]$lockout -le 50 } },
    @{ p = 6; t = 'Limit local use of blank passwords to console only [enabled]'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'LimitBlankPasswordUse') -eq 1 } },
    @{ p = 5; t = 'Firewall protection has been enabled'; ok = { (Get-NetFirewallProfile -Profile Private).Enabled -eq 'True' -and (Get-NetFirewallProfile -Profile Public).Enabled -eq 'True' } },
    @{ p = 4; t = 'Windows automatically checks for updates'; ok = { (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate') -ne 1 } },
    @{ p = 6; t = 'File share greybeard disabled'; ok = { -not (Get-SmbShare -Name greybeard) } },
    @{ p = 4; t = 'Event log service is running'; ok = { $s = Get-Service EventLog; $s.Status -eq 'Running' -and $s.StartType -ne 'Disabled' } },
    @{ p = 6; t = 'FTP service has been stopped and disabled'; need = 'ftp'; ok = { ServiceOff 'ftpsvc' } },
    @{ p = 6; t = 'Firefox has been updated'; need = 'firefox'; ok = { $ff -and (Ver $ff.DisplayVersion) -gt (Ver '120.0') } },
    @{ p = 6; t = 'Removed BitTorrent'; ok = { -not (Find-Program 'BitTorrent*') -and -not (Test-Path 'C:\Program Files\BitTorrent\BitTorrent.exe') } },
    @{ p = 6; t = 'Removed Wireshark'; ok = { -not (Find-Program 'Wireshark*') -and -not (Test-Path 'C:\Program Files\Wireshark\Wireshark.exe') } },
    @{ p = 6; t = 'Removed Adaware Web Companion'; ok = { -not (Find-Program '*Web Companion*') -and -not (Test-Path 'C:\Program Files (x86)\Lavasoft\Web Companion\Application\WebCompanion.exe') } }
)

$penalties = @(
    @{ p = 4; t = 'Account lockout policy less than 5 is deprecated'; bad = { $lockout -match '^\d+$' -and [int]$lockout -ge 1 -and [int]$lockout -lt 5 } },
    @{ p = 5; t = 'Remote Desktop is disabled'; bad = { (Reg $ts 'fDenyTSConnections') -ne 0 -or (Get-Service TermService).Status -ne 'Running' } },
    @{ p = 5; t = 'Firefox is not installed at the default location'; need = 'firefox'; bad = { -not (Test-Path 'C:\Program Files\Mozilla Firefox\firefox.exe') } }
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
$rows = ($found | ForEach-Object { "<li>$($_.t) - $($_.p) pts</li>" }) -join "`n"
$penRows = ($lost | ForEach-Object { "<li class='pen'>$($_.t) - $($_.p) pts</li>" }) -join "`n"
@"
<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="refresh" content="30"><title>Practice Scoring Report</title>
<style>body{font-family:Segoe UI,Arial;max-width:760px;margin:30px auto}h1{color:#1d3c6e}.score{font-size:28px;font-weight:bold}.pen{color:#c00}li{margin:4px 0}a.btn{display:inline-block;background:#1d3c6e;color:#fff;padding:10px 26px;border-radius:6px;font-size:18px;font-weight:bold;text-decoration:none}a.btn:hover{background:#2c5aa0}</style></head><body>
<h1>Practice Scoring Report: CP-XVII Training Round Server 2019</h1>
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
<h1>Submitted: CP-XVII Training Round Server 2019</h1>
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
