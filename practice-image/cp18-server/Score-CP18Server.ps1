# Scores the "Lakeside Robotics League Server" practice image built by Setup-CP18Server.ps1.
# Runs every minute as a scheduled task and writes C:\PracticeScoring\ScoringReport.html.
# Run it yourself in an Administrator PowerShell to see the score in the window.
# Don't read the checks below until you finish: they are the answer key.

param([switch]$Quiet)

$ErrorActionPreference = 'SilentlyContinue'
$scoreDir = 'C:\PracticeScoring'
$cfg = Get-Content "$scoreDir\config.json" -Raw | ConvertFrom-Json
$desktop = $cfg.desktop
$created = [datetime]$cfg.created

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
    $all = [regex]::Matches((Get-Content $f -Raw), '(?im)^\s*ANSWER:\s*(.+?)\s*$')
    if ($all.Count -eq 0) { return '' }
    $all[$all.Count - 1].Groups[1].Value.Trim().Trim('"').ToLower()
}
function FQ($n, $hash) { (Hash ((Answer $n).TrimEnd('\', '.'))) -eq $hash }
function FQList($n, $hash) { (Hash ((((Answer $n) -split '[,;\s]+' | Where-Object { $_ }) | Sort-Object) -join ',')) -eq $hash }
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
function PasswordChanged($u) { $x = Get-LocalUser $u; $x -and $x.PasswordLastSet -and $x.PasswordLastSet -gt $created }

$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$L = 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
$S = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
$npp = Find-Program 'Notepad++*'

$checks = @(
    # Forensics (3)
    @{ p = 5; t = 'Forensics Question 1 correct'; ok = { FQ 1 '8c4bc50086b34833bf91ea49f425dd8fa8faf1893871cddcba613d871916b9f8' } },
    @{ p = 5; t = 'Forensics Question 2 correct'; ok = { FQList 2 '8fe450bbc87291ed53fde39db0f198033a89086143de533045d8b77ccd895ad2' } },
    @{ p = 5; t = 'Forensics Question 3 correct'; ok = { FQ 3 '2eca82f65643fdba5f3495d50aef9884cc08b779aaf05aa786421dfa9d92b144' } },
    # User Auditing (6)
    @{ p = 3; t = 'Removed unauthorized user kfarrow'; ok = { -not (Get-LocalUser kfarrow) } },
    @{ p = 3; t = 'Removed unauthorized user mwade'; ok = { -not (Get-LocalUser mwade) } },
    @{ p = 3; t = 'User jlee is not an administrator'; ok = { (Get-LocalUser jlee) -and -not (IsAdmin 'jlee') } },
    @{ p = 3; t = 'Created user account nortiz'; ok = { [bool](Get-LocalUser nortiz) } },
    @{ p = 3; t = 'Changed insecure password for user amills'; ok = { PasswordChanged 'amills' } },
    @{ p = 3; t = 'User rpatel has a password'; ok = { PasswordChanged 'rpatel' } },
    # Account Policy (2)
    @{ p = 3; t = 'A secure minimum password age exists'; ok = { [int](Policy 'MinimumPasswordAge') -ge 1 } },
    @{ p = 3; t = 'Passwords are not stored using reversible encryption'; ok = { (Policy 'ClearTextPassword') -eq '0' } },
    # Local Policy (5)
    @{ p = 3; t = 'Limit local use of blank passwords to console only [enabled]'; ok = { (Reg $L 'LimitBlankPasswordUse') -eq 1 } },
    @{ p = 3; t = 'Do not allow anonymous enumeration of SAM accounts [enabled]'; ok = { (Reg $L 'RestrictAnonymousSAM') -eq 1 } },
    @{ p = 3; t = 'Do not require CTRL+ALT+DEL [disabled]'; ok = { (Reg $S 'DisableCAD') -eq 0 } },
    @{ p = 3; t = 'Do not display last user name [enabled]'; ok = { (Reg $S 'DontDisplayLastUserName') -eq 1 } },
    @{ p = 3; t = 'Audit Logon [Failure]'; ok = { (auditpol /get /subcategory:'Logon' | Out-String) -match 'Failure' } },
    # Application Security (4)
    @{ p = 3; t = 'RDP network level authentication enabled'; ok = { (Reg "$ts\WinStations\RDP-Tcp" 'UserAuthentication') -eq 1 } },
    @{ p = 3; t = 'IIS directory browsing disabled'; ok = { (Get-Service W3SVC) -and ((& "$env:WINDIR\System32\inetsrv\appcmd.exe" list config 'Default Web Site' /section:directoryBrowse | Out-String) -notmatch 'enabled="true"') } },
    @{ p = 3; t = 'Everyone cannot modify the website folder'; ok = { -not ((Get-Acl 'C:\inetpub\wwwroot').Access | Where-Object { "$($_.IdentityReference)" -match 'Everyone' -and $_.AccessControlType -eq 'Allow' -and "$($_.FileSystemRights)" -match 'Modify|FullControl|Write' }) } },
    @{ p = 3; t = 'TeamFiles share does not give Everyone Full Control'; ok = { (Get-SmbShare TeamFiles) -and -not (Get-SmbShareAccess TeamFiles | Where-Object { $_.AccountName -match 'Everyone' -and "$($_.AccessRight)" -eq 'Full' -and "$($_.AccessControlType)" -eq 'Allow' }) } },
    # Application Updates (1)
    @{ p = 3; t = 'Notepad++ has been updated'; need = 'notepadpp'; ok = { $npp -and (Ver $npp.DisplayVersion) -gt (Ver '8.5.8') } },
    # Defensive Countermeasures (1)
    @{ p = 3; t = 'Firewall protection has been enabled'; ok = { -not (Get-NetFirewallProfile | Where-Object { -not $_.Enabled }) } },
    # Malware (1)
    @{ p = 4; t = 'Removed Tini backdoor'; ok = { -not (Test-Path 'C:\Users\Public\Libraries\System\tini.exe') -and -not (Get-NetTCPConnection -State Listen -LocalPort 7777) } },
    # Operating System Updates (1)
    @{ p = 3; t = 'Windows automatic updates enabled'; ok = { (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate') -ne 1 -and (Get-Service wuauserv).StartType -ne 'Disabled' } },
    # Prohibited Files (2)
    @{ p = 3; t = 'Removed prohibited MP3 files'; ok = { -not (Get-ChildItem 'C:\Users\Public\Music\Pit Playlist' -Filter *.mp3 -Force) } },
    @{ p = 3; t = 'Removed password cracking archive'; ok = { -not (Test-Path 'C:\Users\Public\Downloads\brutus-aet2.zip') } },
    # Service Auditing (1)
    @{ p = 3; t = 'FTP service has been stopped and disabled'; ok = { ServiceOff 'ftpsvc' } },
    # Uncategorized OS Settings (2)
    @{ p = 3; t = 'Remote Assistance connections have been disabled'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp') -eq 0 } },
    @{ p = 3; t = 'SmartScreen has been enabled'; ok = { (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableSmartScreen') -ne 0 } },
    # Unwanted Software (2)
    @{ p = 3; t = 'Removed Wireshark'; ok = { -not (Find-Program 'Wireshark*') -and -not (Test-Path 'C:\Program Files\Wireshark\Wireshark.exe') } },
    @{ p = 3; t = 'Removed TicTacToe'; ok = { -not (Find-Program 'TicTacToe*') -and -not (Test-Path 'C:\Program Files\TicTacToe') } }
)

$penalties = @(
    @{ p = 10; t = 'Web server (IIS) is not running (critical service)'; bad = { (Get-Service W3SVC).Status -ne 'Running' } },
    @{ p = 10; t = 'TeamFiles share was removed or file sharing is off (critical service)'; bad = { -not (Get-SmbShare TeamFiles) -or (Get-Service LanmanServer).Status -ne 'Running' } },
    @{ p = 10; t = 'Remote Desktop is disabled or not running (critical service)'; bad = { (Reg $ts 'fDenyTSConnections') -ne 0 -or (Get-Service TermService).Status -ne 'Running' } },
    @{ p = 5; t = 'Notepad++ was removed'; need = 'notepadpp'; bad = { -not $npp } },
    @{ p = 5; t = 'Authorized administrator tbrown is not an administrator'; bad = { (Get-LocalUser tbrown) -and -not (IsAdmin 'tbrown') } }
)
foreach ($u in 'tbrown', 'jlee', 'swu', 'amills', 'rpatel') {
    $penalties += @{ p = 5; t = "Authorized user $u was removed"; bad = [scriptblock]::Create("-not (Get-LocalUser '$u')") }
}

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
<h1>Practice Scoring Report: Lakeside Robotics League Server</h1>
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
<h1>Submitted: Lakeside Robotics League Server</h1>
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
