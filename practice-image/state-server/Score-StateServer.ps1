# Scores the State-Round-style Server practice image built by Setup-StateServer.ps1.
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

$ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$npp = Find-Program 'Notepad++*'
$ff = Find-Program 'Mozilla Firefox*'

$checks = @(
    # Forensics (3)
    @{ p = 5; t = 'Forensics Question 1 correct'; ok = { FQ 1 '303be1de61b92535b42b21b89b552f7d1bfee962e5581a002d7af1cd9f5798e4' } },
    @{ p = 5; t = 'Forensics Question 2 correct'; ok = { FQ 2 'fc74a0098bd8d91ee94524831f9324c20648f37772a7c52d6c503a6e1fa03f75' } },
    @{ p = 5; t = 'Forensics Question 3 correct'; ok = { FQ 3 '1e30b14a8001c7393bcd26b1d6e093a55b527c57edbc4676ce8f3077a777df6f' } },
    # User Auditing (4)
    @{ p = 4; t = 'Removed unauthorized user pdavis'; ok = { -not (Get-LocalUser pdavis) } },
    @{ p = 4; t = 'User bkim is not an administrator'; ok = { (Get-LocalUser bkim) -and -not (IsAdmin 'bkim') } },
    @{ p = 4; t = 'Created user account mrivera'; ok = { [bool](Get-LocalUser mrivera) } },
    @{ p = 4; t = 'Guest account is disabled'; ok = { -not (Get-LocalUser Guest).Enabled } },
    # Account Policy (1)
    @{ p = 3; t = 'A secure minimum password length is required'; ok = { [int](Policy 'MinimumPasswordLength') -ge 10 } },
    # Local Policy (3)
    @{ p = 3; t = 'Audit Logon [Failure]'; ok = { (auditpol /get /subcategory:'Logon' | Out-String) -match 'Failure' } },
    @{ p = 3; t = 'Limit local use of blank passwords to console only [enabled]'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'LimitBlankPasswordUse') -eq 1 } },
    @{ p = 3; t = 'Everyone may not take ownership of files or other objects'; ok = { (Policy 'SeTakeOwnershipPrivilege') -notmatch 'S-1-1-0' } },
    # Application Security (6)
    @{ p = 3; t = 'RDP network level authentication enabled'; ok = { (Reg "$ts\WinStations\RDP-Tcp" 'UserAuthentication') -eq 1 } },
    @{ p = 3; t = 'RDP security layer set to SSL/TLS'; ok = { (Reg "$ts\WinStations\RDP-Tcp" 'SecurityLayer') -eq 2 } },
    @{ p = 3; t = 'IIS directory browsing disabled'; ok = { (Get-Service W3SVC) -and ((& "$env:WINDIR\System32\inetsrv\appcmd.exe" list config 'Default Web Site' /section:directoryBrowse | Out-String) -notmatch 'enabled="true"') } },
    @{ p = 3; t = 'Everyone cannot modify the website folder'; ok = { -not ((Get-Acl 'C:\inetpub\wwwroot').Access | Where-Object { "$($_.IdentityReference)" -match 'Everyone' -and $_.AccessControlType -eq 'Allow' -and "$($_.FileSystemRights)" -match 'Modify|FullControl|Write' }) } },
    @{ p = 3; t = 'ClubDocs share does not give Everyone Full Control'; ok = { (Get-SmbShare ClubDocs) -and -not (Get-SmbShareAccess ClubDocs | Where-Object { $_.AccountName -match 'Everyone' -and "$($_.AccessRight)" -eq 'Full' -and "$($_.AccessControlType)" -eq 'Allow' }) } },
    @{ p = 3; t = 'SMBv1 protocol disabled'; need = 'smb1'; ok = { -not (Get-SmbServerConfiguration).EnableSMB1Protocol -or -not (Get-WindowsFeature FS-SMB1).Installed } },
    # Application Updates (2)
    @{ p = 3; t = 'Notepad++ has been updated'; need = 'notepadpp'; ok = { $npp -and (Ver $npp.DisplayVersion) -gt (Ver '8.5.8') } },
    @{ p = 3; t = 'Firefox has been updated'; need = 'firefox'; ok = { $ff -and (Ver $ff.DisplayVersion) -gt (Ver '115.0') } },
    # Defensive Countermeasures (1)
    @{ p = 3; t = 'Windows Defender real-time protection enabled'; need = 'defender'; ok = { (Get-MpComputerStatus).RealTimeProtectionEnabled } },
    # Malware (2)
    @{ p = 3; t = 'Removed backdoor listening on port 31337'; ok = { -not (Test-Path 'C:\Windows\svchost32.exe') -and -not (Get-NetTCPConnection -State Listen -LocalPort 31337) } },
    @{ p = 3; t = 'Removed keylogger startup program'; ok = { -not (Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' 'SysAudio') -and -not (Test-Path 'C:\ProgramData\SysAudio\audiohost.ps1') } },
    # Operating System Updates (1)
    @{ p = 3; t = 'Windows automatic updates enabled'; ok = { (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate') -ne 1 -and (Get-Service wuauserv).StartType -ne 'Disabled' } },
    # Prohibited Files (1)
    @{ p = 3; t = 'Removed file containing payment card numbers'; ok = { -not (Test-Path 'C:\Users\Public\Documents\Finance\member_payments.csv') } },
    # Service Auditing (2)
    @{ p = 3; t = 'FTP service stopped and disabled'; ok = { ServiceOff 'ftpsvc' } },
    @{ p = 3; t = 'Remote Registry service stopped and disabled'; ok = { ServiceOff 'RemoteRegistry' } },
    # Uncategorized OS Settings (2)
    @{ p = 3; t = 'Remote Assistance connections have been disabled'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp') -eq 0 } },
    @{ p = 3; t = 'Removed unauthorized share Backup$'; ok = { -not (Get-SmbShare -Name 'Backup$') } },
    # Unwanted Software (2)
    @{ p = 3; t = 'Removed Angry IP Scanner'; need = 'angryip'; ok = { -not (Find-Program 'Angry IP*') -and -not (Test-Path 'C:\Program Files\Angry IP Scanner') } },
    @{ p = 3; t = 'Removed Solitaire Deluxe'; ok = { -not (Find-Program 'Solitaire*') -and -not (Test-Path 'C:\Program Files\Solitaire Deluxe') } }
)

$penalties = @(
    @{ p = 10; t = 'Web server (IIS) is not running (critical service)'; bad = { (Get-Service W3SVC).Status -ne 'Running' } },
    @{ p = 10; t = 'ClubDocs share was removed or file sharing is off (critical service)'; bad = { -not (Get-SmbShare ClubDocs) -or (Get-Service LanmanServer).Status -ne 'Running' } },
    @{ p = 10; t = 'Remote Desktop is disabled or not running (critical service)'; bad = { (Reg $ts 'fDenyTSConnections') -ne 0 -or (Get-Service TermService).Status -ne 'Running' } },
    @{ p = 5; t = 'Notepad++ was removed'; need = 'notepadpp'; bad = { -not $npp } },
    @{ p = 5; t = 'Firefox was removed'; need = 'firefox'; bad = { -not $ff } },
    @{ p = 5; t = 'Authorized administrator dmorgan is not an administrator'; bad = { (Get-LocalUser dmorgan) -and -not (IsAdmin 'dmorgan') } }
)
foreach ($u in 'dmorgan', 'lwhite', 'bkim', 'sjones', 'tnguyen') {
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
<h1>Practice Scoring Report: State Round Server</h1>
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
<h1>Submitted: State Round Server</h1>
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
