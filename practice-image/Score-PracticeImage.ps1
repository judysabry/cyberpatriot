# Scores the practice image built by Setup-PracticeImage.ps1.
# Runs every minute as a scheduled task and writes C:\PracticeScoring\ScoringReport.html.
# You can also run it yourself in an Administrator PowerShell to see the score in the window.
# Don't read the checks below until you finish: they are the answer key.

param([switch]$Quiet)

$ErrorActionPreference = 'SilentlyContinue'
$scoreDir = 'C:\PracticeScoring'
$cfg = Get-Content "$scoreDir\config.json" -Raw | ConvertFrom-Json
$desktop = $cfg.desktop

function Get-Programs {
    $paths = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
             'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    Get-ItemProperty $paths | Where-Object { $_.DisplayName }
}
function Find-Program($pattern) { $script:programs | Where-Object { $_.DisplayName -like $pattern } | Sort-Object { Ver $_.DisplayVersion } -Descending | Select-Object -First 1 }
function Ver($s) {
    $parts = ([regex]::Matches("$s", '\d+') | Select-Object -First 4 | ForEach-Object { [int]$_.Value })
    $parts = @($parts)
    while ($parts.Count -lt 4) { $parts += 0 }
    New-Object Version ($parts -join '.')
}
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
function Policy($name) {
    $tmp = "$env:TEMP\score_sec.inf"
    if (-not $script:sec) {
        secedit /export /cfg $tmp /areas SECURITYPOLICY /quiet | Out-Null
        $script:sec = Get-Content $tmp
        Remove-Item $tmp -Force
    }
    $line = $script:sec | Where-Object { $_ -match "^\s*$name\s*=" } | Select-Object -First 1
    if ($line) { [int](($line -split '=')[1].Trim()) } else { $null }
}
function Reg($path, $name) { (Get-ItemProperty -Path $path -Name $name).$name }
function IsAdmin($u) { [bool](Get-LocalGroupMember -Group Administrators | Where-Object { $_.Name -match "\\$u$" }) }

$script:programs = Get-Programs
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$lo = Find-Program 'LibreOffice*'
$or = Find-Program 'OpenRocket*'

# Each check: points, text shown when fixed, test. Penalties: points lost, text, test that is TRUE when broken.
$checks = @(
    @{ p = 6; t = 'Forensics Question 1 correct'; ok = { FQ 1 'f993f49323ee1122b477a17631f668cc05b97d8a9a9937522d18c16331f4b9e2' } },
    @{ p = 6; t = 'Forensics Question 2 correct'; ok = { FQ 2 '3895f3a3dfb708a30ca3c24ba0dcc197bc8655de4cc9823f1d53a6cfc26a133b' } },
    @{ p = 6; t = 'Forensics Question 3 correct'; ok = { FQ 3 'd87679b57e492820cd3ddddb5767aa9929e4efab453fc80ffc6bff7160b6d247' } },
    @{ p = 5; t = 'Passwords must meet complexity requirements'; ok = { (Policy 'PasswordComplexity') -eq 1 } },
    @{ p = 5; t = 'RDP network level authentication enabled'; ok = { (Reg "$ts\WinStations\RDP-Tcp" 'UserAuthentication') -eq 1 } },
    @{ p = 5; t = 'LibreOffice has been updated'; need = 'libreoffice'; ok = { $lo -and (Ver $lo.DisplayVersion) -gt (Ver '7.6.7.2') } },
    @{ p = 5; t = 'OpenRocket has been updated'; need = 'openrocket'; ok = { $or -and (Ver $or.DisplayVersion) -gt (Ver '23.09') } },
    @{ p = 5; t = 'Firewall protection has been enabled'; ok = { -not (Get-NetFirewallProfile | Where-Object { -not $_.Enabled }) } },
    @{ p = 5; t = 'Do not require CTRL+ALT+DEL [disabled]'; ok = { (Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'DisableCAD') -eq 0 } },
    @{ p = 5; t = 'Removed netcat backdoor'; ok = { -not (Test-Path 'C:\Windows\System32\nc.exe') -and -not (Get-NetTCPConnection -State Listen -LocalPort 49733) } },
    @{ p = 5; t = 'Removed prohibited MP3 files'; ok = { -not (Get-ChildItem 'C:\Users' -Recurse -Force -Filter *.mp3 -File) } },
    @{ p = 5; t = 'Removed Angry IP Scanner'; need = 'angryip'; ok = { -not (Find-Program 'Angry IP*') -and -not (Test-Path 'C:\Program Files\Angry IP Scanner') } },
    @{ p = 5; t = 'Removed AnyDesk'; need = 'anydesk'; ok = { -not (Find-Program 'AnyDesk*') -and -not (Get-Service AnyDesk) -and -not (Test-Path 'C:\Program Files (x86)\AnyDesk\AnyDesk.exe') } },
    @{ p = 5; t = 'Removed Minesweeper'; ok = { -not (Find-Program 'Minesweeper*') -and -not (Test-Path 'C:\Program Files\Minesweeper Classic') } },
    @{ p = 5; t = 'Remote Assistance connections have been disabled'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp') -eq 0 } },
    @{ p = 3; t = 'Removed unauthorized user zbennett'; ok = { -not (Get-LocalUser zbennett) } },
    @{ p = 3; t = 'User rgarcia is not an administrator'; ok = { (Get-LocalUser rgarcia) -and -not (IsAdmin 'rgarcia') } },
    @{ p = 3; t = 'Guest account is disabled'; ok = { -not (Get-LocalUser Guest).Enabled } },
    @{ p = 3; t = 'User apatel password expires'; ok = { (Get-LocalUser apatel).PasswordExpires -ne $null } },
    @{ p = 3; t = 'An account lockout threshold has been set'; ok = { $v = Policy 'LockoutBadCount'; $v -ge 1 -and $v -le 10 } },
    @{ p = 3; t = 'Removed backdoor scheduled task'; ok = { -not (Get-ScheduledTask -TaskName 'WindowsUpdateHelper') } },
    @{ p = 4; t = 'Removed firewall rule allowing the backdoor'; ok = { -not (Get-NetFirewallRule -DisplayName 'Windows Update Helper') } }
)

$penalties = @(
    @{ p = 10; t = 'Remote Desktop is disabled or not running (critical service)'; bad = { (Reg $ts 'fDenyTSConnections') -ne 0 -or (Get-Service TermService).Status -ne 'Running' } },
    @{ p = 10; t = 'LibreOffice was removed'; need = 'libreoffice'; bad = { -not $lo } },
    @{ p = 10; t = 'OpenRocket was removed'; need = 'openrocket'; bad = { -not $or } }
)
foreach ($u in 'kchen', 'jfoster', 'nleeds', 'apatel', 'rgarcia', 'tbrooks') {
    $penalties += @{ p = 5; t = "Authorized user $u was removed"; bad = [scriptblock]::Create("-not (Get-LocalUser '$u')") }
}
$penalties += @{ p = 5; t = 'Authorized administrator kchen is not an administrator'; bad = { (Get-LocalUser kchen) -and -not (IsAdmin 'kchen') } }

function Planted($item) { -not $item.need -or $cfg.apps.($item.need) }

$found = @(); $missed = @(); $total = 0; $possible = 0; $count = 0
foreach ($c in $checks) {
    if (-not (Planted $c)) { continue }
    $possible += $c.p; $count++
    if (& $c.ok) { $found += $c; $total += $c.p } else { $missed += $c }
}
$lost = @()
foreach ($pen in $penalties) {
    if (-not (Planted $pen)) { continue }
    if (& $pen.bad) { $lost += $pen; $total -= $pen.p }
}

$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$rows = ($found | ForEach-Object { "<li>$($_.t) - $($_.p) pts</li>" }) -join "`n"
$penRows = ($lost | ForEach-Object { "<li class='pen'>$($_.t) - $($_.p) pts</li>" }) -join "`n"
$html = @"
<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="refresh" content="30"><title>Practice Scoring Report</title>
<style>body{font-family:Segoe UI,Arial;max-width:760px;margin:30px auto}h1{color:#1d3c6e}.score{font-size:28px;font-weight:bold}.pen{color:#c00}li{margin:4px 0}a.btn{display:inline-block;background:#1d3c6e;color:#fff;padding:10px 26px;border-radius:6px;font-size:18px;font-weight:bold;text-decoration:none}a.btn:hover{background:#2c5aa0}</style></head><body>
<h1>Practice Scoring Report</h1>
<p>Updated $stamp (refreshes every 30 seconds; the scorer runs every minute)</p>
<p class="score">$total out of $possible points</p>
<p>$($found.Count) out of $count scored security issues fixed</p>
<p><a class="btn" href="MissedItems.html">Submit</a> &nbsp;Shows the items you missed (spoilers!)</p>
<h2>Penalties</h2><ul>$penRows</ul>
<h2>Fixed vulnerabilities</h2><ul>$rows</ul>
</body></html>
"@
$html | Set-Content "$scoreDir\ScoringReport.html" -Encoding UTF8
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
<h1>Submitted: Practice Image</h1>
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
