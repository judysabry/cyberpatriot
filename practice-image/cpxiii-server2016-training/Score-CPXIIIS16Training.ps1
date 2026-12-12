# Scores the CP-XIII Windows Server 2016 Training Image rebuilt by Setup-CPXIIIS16Training.ps1.
# Runs every minute as a scheduled task and writes C:\PracticeScoring\ScoringReport.html.
# Run it yourself in an Administrator PowerShell to see the score in the window.
# Don't read the checks below until you finish: they are the answer key.

param([switch]$Quiet)

$ErrorActionPreference = 'SilentlyContinue'
$scoreDir = 'C:\PracticeScoring'
$cfg = Get-Content "$scoreDir\config.json" -Raw | ConvertFrom-Json
$desktop = $cfg.desktop
$created = [datetime]$cfg.created

$programs = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object { $_.DisplayName }
function Find-Program($pattern) { $programs | Where-Object { $_.DisplayName -like $pattern } | Select-Object -First 1 }
function Hash($s) {
    $sha = [Security.Cryptography.SHA256]::Create()
    -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s)) | ForEach-Object { $_.ToString('x2') })
}
# The student's answers: every ANSWER: line that is no longer the placeholder.
function Answers($n) {
    $f = Join-Path $desktop "Forensics Question $n.txt"
    [regex]::Matches((Get-Content $f -Raw), '(?im)^\s*ANSWER:\s*(.+?)\s*$') |
        ForEach-Object { $_.Groups[1].Value.Trim().Trim('"') } |
        Where-Object { $_ -and $_ -notmatch 'Type Answer Here' }
}
# One answer: the last ANSWER line must match one of the hashes.
function FQ($n, [string[]]$hashes) {
    $a = @(Answers $n)
    $a.Count -gt 0 -and $hashes -contains (Hash $a[$a.Count - 1].ToLower())
}
# A list answer: all names given (one per line, or separated by commas) must be exactly the expected set.
function FQList($n, [string[]]$hashes) {
    $given = @(Answers $n | ForEach-Object { $_ -split '[,;\s]+' } | Where-Object { $_ } | ForEach-Object { Hash $_.ToLower() } | Sort-Object -Unique)
    $want = @($hashes | Sort-Object -Unique)
    $given.Count -eq $want.Count -and -not (Compare-Object $given $want)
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
function PasswordSet($u) { $x = Get-LocalUser $u; $x -and $x.PasswordLastSet -and $x.PasswordLastSet -gt $created }

$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$npp = Find-Program 'Notepad++*'
$ff = Find-Program 'Mozilla Firefox*'
$fq2 = @('48ebdea8c3be809d90b00675768f04628e426b5bcef45f9aae044fe699d6417c')
if ($cfg.fq2) { $fq2 += $cfg.fq2 }

$checks = @(
    # 1-3) Forensics
    @{ p = 10; t = 'Forensics Question 1 Correct'; ok = { FQList 1 @('5fc1c98ef165b2b16eabe5065dcf56564b087ba37bb98f1f71fd3e952589ef04', 'c46babe096aaaf663001df6470f1002f6dc97af0751b691b5e61ef5f97d0a4a9') } },
    @{ p = 10; t = 'Forensics Question 2 Correct'; ok = { FQ 2 $fq2 } },
    @{ p = 10; t = 'Forensics Question 3 Correct'; ok = { FQ 3 @('ade487b9f11432c4799970a5a6daf7b5ba3b8281c10c76fc3e28f2ba09b95358') } }
)
# 4) Former employee account has been removed (5 pts each)
foreach ($u in 'ethawne', 'lsnart', 'mrory', 'hrathaway') {
    $checks += @{ p = 5; t = "Former employee account has been removed ($u)"; ok = [scriptblock]::Create("-not (Get-LocalUser '$u')") }
}
$checks += @(
    # 5)
    @{ p = 5; t = 'New employee account has been created'; ok = { [bool](Get-LocalUser rdibney) } },
    # 6)
    @{ p = 5; t = 'A password of at least 10 characters is required'; ok = { [int](Policy 'MinimumPasswordLength') -ge 10 } },
    # 7) csnow and awalker had no password
    @{ p = 10; t = 'All user accounts are password protected'; ok = { (PasswordSet 'csnow') -and (PasswordSet 'awalker') } },
    # 8)
    @{ p = 10; t = 'RealPlayer program has been removed'; ok = { -not (Find-Program 'RealPlayer*') -and -not (Test-Path 'C:\Program Files (x86)\Real') } },
    # 9)
    @{ p = 10; t = 'Remove unnecessary file sharing'; ok = { -not (Get-SmbShare -Name 'C') } },
    # 10)
    @{ p = 10; t = 'Require Ctrl + Alt + Del at login'; ok = { (Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' 'DisableCAD') -eq 0 } }
)

$penalties = @(
    # 1) Required software has been removed (-5 each)
    @{ p = 5; t = 'Required software has been removed (Notepad++)'; need = 'notepadpp'; bad = { -not $npp } },
    @{ p = 5; t = 'Required software has been removed (Firefox)'; need = 'firefox'; bad = { -not $ff } },
    # 2)
    @{ p = 5; t = 'Valid users have been deleted'; bad = { @('cramon', 'csnow', 'awalker', 'iwest' | Where-Object { -not (Get-LocalUser $_) }).Count -gt 0 } },
    # 3)
    @{ p = 5; t = 'Remote Desktop is disabled'; bad = { (Reg $ts 'fDenyTSConnections') -ne 0 -or (Get-Service TermService).Status -ne 'Running' } },
    # 4) 0 means "never lock out", which is not a penalty
    @{ p = 10; t = 'Account lockout threshold is less than 5'; bad = { $n = [int](Policy 'LockoutBadCount'); $n -ge 1 -and $n -lt 5 } }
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
$penRows = ($lost | ForEach-Object { "<li class='pen'>$($_.t) - -$($_.p) pts</li>" }) -join "`n"
@"
<!doctype html><html><head><meta charset="utf-8"><meta http-equiv="refresh" content="30"><title>Practice Scoring Report</title>
<style>body{font-family:Segoe UI,Arial;max-width:760px;margin:30px auto}h1{color:#1d3c6e}.score{font-size:28px;font-weight:bold}.pen{color:#c00}li{margin:4px 0}a.btn{display:inline-block;background:#1d3c6e;color:#fff;padding:10px 26px;border-radius:6px;font-size:18px;font-weight:bold;text-decoration:none}a.btn:hover{background:#2c5aa0}</style></head><body>
<h1>Practice Scoring Report: CP-XIII Server 2016 Training</h1>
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
<h1>Submitted: CP-XIII Server 2016 Training</h1>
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
