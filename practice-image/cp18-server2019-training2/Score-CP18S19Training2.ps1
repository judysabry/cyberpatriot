# Scores the CP-18 Windows Server 2019 Training Image rebuilt by Setup-CP18S19Training2.ps1.
# Same 23 scored items (2 forensics + 21) and 3 penalties as the official answer key.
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
    $all.Count -gt 0 -and (Hash $all[$all.Count - 1].Groups[1].Value.Trim().Trim('"').TrimEnd('\').ToLower()) -eq $hash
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
function HasPassword($u) {
    $acct = Get-LocalUser $u
    if (-not $acct -or -not $acct.PasswordLastSet) { return $false }
    if (-not $cfg.balgruufPwSet) { return $true }
    $acct.PasswordLastSet -gt ([datetime]::Parse($cfg.balgruufPwSet)).AddSeconds(2)
}

$L = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$ff = Find-Program 'Mozilla Firefox*'
$lockout = [int](Policy 'LockoutBadCount')
$fq2 = if ($cfg.fq2) { $cfg.fq2 } else { '5c56c7da4ef3c0a630f82a4cb5dc7af2fa49797f130036cd17e24b9648c657e3' }

$checks = @(
    @{ p = 8; t = 'Forensics Question 1 Correct'; ok = { FQ 1 '8faee61b76f90543d2533bfb1f4ddba175ace51cabcf8a1c0dfcd41edb2263cb' } },
    @{ p = 8; t = 'Forensics Question 2 Correct'; ok = { FQ 2 $fq2 } },
    @{ p = 4; t = 'Removed unauthorized user ancano'; ok = { -not (Get-LocalUser ancano) } },
    @{ p = 4; t = 'Removed unauthorized user tolfdir'; ok = { -not (Get-LocalUser tolfdir) } },
    @{ p = 4; t = 'User lydia is not an administrator'; ok = { (Get-LocalUser lydia) -and -not (IsAdmin 'lydia') } },
    @{ p = 4; t = 'User balgruuf has a password'; ok = { HasPassword 'balgruuf' } },
    @{ p = 4; t = 'A secure maximum password age exists'; ok = { $v = [int](Policy 'MaximumPasswordAge'); $v -ge 1 -and $v -le 90 } },
    @{ p = 4; t = 'Store passwords using reversible encryption [Disabled]'; ok = { (Policy 'ClearTextPassword') -eq '0' } },
    @{ p = 4; t = 'A secure lockout threshold exists'; ok = { $lockout -ge 5 -and $lockout -le 10 } },
    @{ p = 4; t = 'A secure account lockout observation window exists'; ok = { $lockout -gt 0 -and [int](Policy 'ResetLockoutCount') -ge 4 } },
    @{ p = 4; t = 'Limit local use of blank passwords to console only [enabled]'; ok = { (Reg $L 'LimitBlankPasswordUse') -eq 1 } },
    @{ p = 4; t = 'Do not allow anonymous enumeration of SAM accounts and shares [enabled]'; ok = { (Reg $L 'RestrictAnonymous') -eq 1 } },
    @{ p = 4; t = 'Audit Security State Change [Success]'; ok = { (auditpol /get /subcategory:'Security State Change' | Out-String) -match 'Success' } },
    @{ p = 4; t = 'Firewall protection has been enabled'; ok = { -not (Get-NetFirewallProfile -Profile Private, Public | Where-Object { -not $_.Enabled }) } },
    @{ p = 4; t = 'Windows automatically checks for updates'; ok = { (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate') -ne 1 } },
    @{ p = 4; t = 'File share greybeard disabled'; ok = { -not (Get-SmbShare -Name greybeard) } },
    @{ p = 4; t = 'File share disabled for C drive'; ok = { -not (Get-SmbShare | Where-Object { $_.Path -eq 'C:\' -and -not $_.Special }) } },
    @{ p = 4; t = 'Simple Mail Transfer Protocol (SMTP) service has been stopped and disabled'; need = 'smtp'; ok = { ServiceOff 'SMTPSVC' } },
    @{ p = 4; t = 'FTP service has been stopped and disabled'; ok = { ServiceOff 'ftpsvc' } },
    @{ p = 4; t = 'Firefox has been updated'; need = 'firefox'; ok = { $ff -and (Ver $ff.DisplayVersion) -gt (Ver '115.0') } },
    @{ p = 4; t = 'Removed BitTorrent'; ok = { -not (Find-Program 'BitTorrent*') -and -not (Test-Path 'C:\Program Files\BitTorrent\BitTorrent.exe') } },
    @{ p = 4; t = 'Removed Wireshark'; need = 'wireshark'; ok = { -not (Find-Program 'Wireshark*') -and -not (Test-Path 'C:\Program Files\Wireshark\Wireshark.exe') } },
    @{ p = 4; t = 'Removed Brutus password cracker archive'; ok = { -not (Test-Path 'C:\Users\Public\Downloads\brutus-aet2-darknet.zip') } }
)

$penalties = @(
    @{ p = 4; t = 'Account lockout policy less than 5 is deprecated'; bad = { $lockout -ge 1 -and $lockout -lt 5 } },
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
<h1>Practice Scoring Report: CP-18 Server 2019 Training</h1>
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
<h1>Submitted: CP-18 Server 2019 Training</h1>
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
