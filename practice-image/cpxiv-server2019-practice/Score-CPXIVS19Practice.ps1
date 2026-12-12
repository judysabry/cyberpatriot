# Scores the CP-XIV Windows Server 2019 Practice Image rebuilt by Setup-CPXIVS19Practice.ps1.
# Same 16 items, point values and 3 penalties as the official answer key (100 points).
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
function Answer($n) {
    $f = Join-Path $desktop "Forensics Question $n.txt"
    # The last ANSWER: line is the student's; earlier ones are the examples.
    $all = [regex]::Matches((Get-Content $f -Raw), '(?im)^\s*ANSWER:\s*(.+?)\s*$')
    if ($all.Count -eq 0) { return '' }
    $all[$all.Count - 1].Groups[1].Value.Trim().Trim('"').ToLower()
}
function FQ($n, $hash) { (Hash ((Answer $n).TrimEnd('\'))) -eq $hash }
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

# Does balgruuf have a password? Try a blank-password logon: error 1326 (wrong password) means a password
# is set. A wrong try counts toward the lockout threshold, so it only runs again after the password changes.
Add-Type -Namespace Practice -Name Auth -MemberDefinition @'
[DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
public static extern bool LogonUser(string user, string domain, string password, int type, int provider, out IntPtr token);
[DllImport("kernel32.dll")]
public static extern bool CloseHandle(IntPtr h);
'@
function HasPassword($name) {
    $u = Get-LocalUser $name
    if (-not $u) { return $false }
    $cache = "$scoreDir\pwcheck.txt"
    $key = "$name|$($u.PasswordLastSet)"
    $old = Get-Content $cache -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($old -and $old.StartsWith("$key|")) { return $old.EndsWith('|True') }
    $tok = [IntPtr]::Zero
    $okLogon = [Practice.Auth]::LogonUser($name, '.', '', 3, 0, [ref]$tok)
    $err = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
    if ($okLogon) { [void][Practice.Auth]::CloseHandle($tok) }
    if (-not $okLogon -and $err -eq 1909) { return $false }   # locked out: try again later
    $result = (-not $okLogon) -and $err -eq 1326
    "$key|$result" | Set-Content $cache
    $result
}

$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$ff = Find-Program 'Mozilla Firefox*'
function FirefoxAutoUpdates {
    if (-not $ff) { return $false }
    $pol = 'HKLM:\SOFTWARE\Policies\Mozilla\Firefox'
    if ((Reg $pol 'DisableAppUpdate') -eq 1 -or (Reg $pol 'AppAutoUpdate') -eq 0) { return $false }
    $files = Get-ChildItem 'C:\ProgramData\Mozilla-1de4eec8-1241-4177-a864-e594e8d1fb38\updates', 'C:\ProgramData\Mozilla\updates' -Recurse -Filter 'update-config.json' -Force
    -not ($files | Where-Object { (Get-Content $_.FullName -Raw) -match '"app\.update\.auto"\s*:\s*false' })
}

$checks = @(
    @{ p = 12; t = 'Forensics Question 1 Correct'; ok = { FQ 1 '8ff99511a46cf88c2f54dce795c28ba1daa562197f505959c6b66315726df63e' } },
    @{ p = 12; t = 'Forensics Question 2 Correct'; ok = { $cfg.fq2 -and (Hash (Answer 2)) -eq $cfg.fq2 } },
    @{ p = 5; t = 'Removed unauthorized user ancano'; ok = { -not (Get-LocalUser ancano) } },
    @{ p = 5; t = 'Removed unauthorized user tolfdir'; ok = { -not (Get-LocalUser tolfdir) } },
    @{ p = 5; t = 'User lydia is not an administrator'; ok = { (Get-LocalUser lydia) -and -not (IsAdmin 'lydia') } },
    @{ p = 5; t = 'User balgruuf has a password'; ok = { HasPassword 'balgruuf' } },
    @{ p = 6; t = 'A secure maximum password age exists'; ok = { $a = [int](Policy 'MaximumPasswordAge'); $a -ge 1 -and $a -le 90 } },
    @{ p = 6; t = 'A secure lockout threshold exists'; ok = { $n = [int](Policy 'LockoutBadCount'); $n -ge 5 -and $n -le 50 } },
    @{ p = 6; t = 'Limit local use of blank passwords to console only [enabled]'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'LimitBlankPasswordUse') -eq 1 } },
    @{ p = 6; t = 'File share greybeard disabled'; ok = { -not (Get-SmbShare -Name greybeard) } },
    @{ p = 6; t = 'FTP service has been stopped and disabled'; need = 'ftp'; ok = { ServiceOff 'ftpsvc' } },
    @{ p = 6; t = 'Firefox has been updated'; need = 'firefox'; ok = { $ff -and (Ver $ff.DisplayVersion) -gt (Ver '91.0') } },
    @{ p = 5; t = 'Firefox automatically installs updates'; need = 'firefox'; ok = { FirefoxAutoUpdates } },
    @{ p = 5; t = 'Removed BitTorrent'; ok = { -not (Find-Program 'BitTorrent*') -and -not (Test-Path 'C:\Program Files (x86)\BitTorrent\BitTorrent.exe') } },
    @{ p = 5; t = 'Removed Wireshark'; ok = { -not (Find-Program 'Wireshark*') -and -not (Test-Path 'C:\Program Files\Wireshark\Wireshark.exe') } },
    @{ p = 5; t = 'Removed Adaware Web Companion'; ok = { -not (Find-Program '*Web Companion*') -and -not (Test-Path 'C:\Program Files (x86)\Lavasoft\Web Companion\WebCompanion.exe') } }
)

$penalties = @(
    @{ p = 3; t = 'Account lockout policy less than 5 is deprecated'; bad = { $n = [int](Policy 'LockoutBadCount'); $n -ge 1 -and $n -lt 5 } },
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
<h1>Practice Scoring Report: CP-XIV Server 2019 Practice</h1>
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
<h1>Submitted: CP-XIV Server 2019 Practice</h1>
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
