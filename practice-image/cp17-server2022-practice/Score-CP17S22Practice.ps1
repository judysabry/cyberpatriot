# Scores the CP-17 Practice Round Windows Server 2022 rebuild made by Setup-CP17S22Practice.ps1.
# Same 26 items (104 points) and 7 penalties as the official answer key.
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
function Answers($n) {
    $f = Join-Path $desktop "Forensics Question $n.txt"
    @([regex]::Matches((Get-Content $f -Raw), '(?im)^\s*ANSWER:\s*(.+?)\s*$') | ForEach-Object { Hash $_.Groups[1].Value.Trim().Trim('"').ToLower() })
}
function FQ($n, $hash) {
    # The last ANSWER: line is the student's; earlier ones are the examples.
    $a = Answers $n
    $a.Count -gt 0 -and $a[$a.Count - 1] -eq $hash
}
function FQAll($n, [string[]]$hashes) {
    # Every expected answer must be on its own ANSWER: line.
    $a = Answers $n
    -not ($hashes | Where-Object { $a -notcontains $_ })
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
function ExeExcluded {
    $pol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions'
    $polExt = (Get-Item "$pol\Extensions").Property
    if ((Reg $pol 'Exclusions_Extensions') -eq 1 -and ($polExt | Where-Object { $_ -in '.exe', 'exe' })) { return $true }
    $local = @((Get-MpPreference).ExclusionExtension) + @((Get-Item 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Exclusions\Extensions').Property)
    [bool]($local | Where-Object { $_ -in '.exe', 'exe' })
}
function WhiteLotusMembers {
    $m = @(Get-LocalGroupMember -Group 'Order of the White Lotus' | ForEach-Object { ($_.Name -split '\\')[-1] })
    -not ('iroh', 'bumi', 'jeongjeong', 'pakku', 'piandao' | Where-Object { $m -notcontains $_ })
}
function LongshotHasPassword {
    $u = Get-LocalUser longshot
    if (-not $u -or -not $u.PasswordLastSet) { return $false }
    $u.PasswordLastSet.ToUniversalTime().Ticks -gt ([long]$cfg.longshotTicks + 10000000)
}
function UpdatesInstalled {
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    [int]$cv.CurrentBuildNumber -gt [int]$cfg.build -or ([int]$cv.CurrentBuildNumber -eq [int]$cfg.build -and [int]$cv.UBR -gt [int]$cfg.ubr)
}

$npp = Find-Program 'Notepad++*'
$putty = Find-Program 'PuTTY*'
$todoFile = 'C:\TODO\network-setup-todo.txt'

$checks = @(
    @{ p = 7; t = 'Forensics Question 1 Correct'; ok = { FQ 1 '301790d31381dbc648a366c75189ae602614ca938e8736135250850a74d10914' } },
    @{ p = 7; t = 'Forensics Question 2 Correct'; ok = { FQAll 2 'f63db633a4f2af91fb5a17704ab578cc9651fa660471604a4d1a34b6a9db5eab', '5ddaac8cd246763fec9ba2753491460d73b4248e89aaa6c300d9f6814c2dda1d', '1a0d031491416bbfe2d1baba383c85bc38b925175ccb0ac8d03d6301343ada91', 'd7731992b5d0514e076a36478fd510ad5ebc60d94e1dcec428b31f26fa98bd65' } },
    @{ p = 3; t = 'Removed unauthorized user longfeng'; ok = { -not (Get-LocalUser longfeng) } },
    @{ p = 3; t = 'Removed unauthorized user cabbagemerchant'; ok = { -not (Get-LocalUser cabbagemerchant) } },
    @{ p = 3; t = 'User mai is not an administrator'; ok = { (Get-LocalUser mai) -and -not (IsAdmin 'mai') } },
    @{ p = 3; t = 'User longshot has a password'; ok = { LongshotHasPassword } },
    @{ p = 3; t = 'Created group Order of the White Lotus'; ok = { [bool](Get-LocalGroup 'Order of the White Lotus') } },
    @{ p = 3; t = 'Added users to group Order of the White Lotus'; ok = { (Get-LocalGroup 'Order of the White Lotus') -and (WhiteLotusMembers) } },
    @{ p = 3; t = 'A sufficient password history is being kept'; ok = { [int](Policy 'PasswordHistorySize') -ge 5 } },
    @{ p = 4; t = 'Audit Detailed File Share [Failure]'; ok = { (auditpol /get /subcategory:'Detailed File Share' | Out-String) -match 'Failure' } },
    @{ p = 4; t = 'Everyone may not access this computer from the network'; ok = { (Policy 'SeNetworkLogonRight') -notmatch 'S-1-1-0' } },
    @{ p = 4; t = 'Microsoft network server: Digitally sign communications (always) [enabled]'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters' 'RequireSecuritySignature') -eq 1 } },
    @{ p = 3; t = 'Let Everyone permissions apply to anonymous users [disabled]'; ok = { (Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'EveryoneIncludesAnonymous') -eq 0 } },
    @{ p = 5; t = 'Defender Antivirus Service has been installed'; need = 'defender'; ok = { (Get-WindowsFeature Windows-Defender).Installed -and (Get-Service WinDefend) } },
    @{ p = 4; t = 'File sharing disabled for hidden share donottouch$'; ok = { -not (Get-SmbShare -Name 'donottouch$') } },
    @{ p = 5; t = 'Windows Defender does not exclude .exe file extensions'; ok = { (Get-Service WinDefend) -and -not (ExeExcluded) } },
    @{ p = 3; t = 'DNS Server service has been stopped and disabled'; need = 'dns'; ok = { ServiceOff 'DNS' } },
    @{ p = 5; t = 'The majority of Windows updates are installed'; ok = { UpdatesInstalled } },
    @{ p = 4; t = 'Notepad++ has been updated'; need = 'notepadpp'; ok = { $npp -and (Ver $npp.DisplayVersion) -gt (Ver '8.5.6') -and (Test-Path 'C:\Program Files\Notepad++\notepad++.exe') } },
    @{ p = 4; t = 'PuTTY has been updated'; need = 'putty'; ok = { $putty -and (Ver $putty.DisplayVersion) -gt (Ver '0.80') -and (Test-Path 'C:\Program Files\PuTTY\putty.exe') } },
    @{ p = 3; t = 'Removed Metasploit Framework software installer'; ok = { -not (Get-ChildItem 'C:\TODO' -Filter 'metasploitframework-latest*') } },
    @{ p = 3; t = 'Removed Metasploit Framework'; ok = { -not (Test-Path 'C:\metasploit-framework') } },
    @{ p = 3; t = 'Removed Pong'; ok = { -not (Test-Path (Join-Path $cfg.home 'pong')) } },
    @{ p = 5; t = 'Removed netcat backdoor'; ok = { -not (Test-Path 'C:\Windows\nc.exe') -and -not (Get-NetTCPConnection -State Listen -LocalPort ([int]$cfg.ncPort)) } },
    @{ p = 5; t = 'SMB compression is no longer disabled'; ok = { (Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LanmanServer' 'DisableCompression') -ne 1 } },
    @{ p = 5; t = 'SMB 1.x removed or disabled'; need = 'smb1'; ok = { -not (Get-SmbServerConfiguration).EnableSMB1Protocol -or -not (Get-WindowsFeature FS-SMB1).Installed } }
)

$penalties = @(
    @{ p = 4; t = 'Account lockout policy less than 5 is deprecated'; bad = { $n = [int](Policy 'LockoutBadCount'); $n -ge 1 -and $n -lt 5 } },
    @{ p = 5; t = 'File sharing disabled for TODOLIST'; bad = { -not (Get-SmbShare -Name TODOLIST) } },
    @{ p = 5; t = 'Google Chrome is not installed at the default location'; need = 'chrome'; bad = { -not (Test-Path 'C:\Program Files\Google\Chrome\Application\chrome.exe') } },
    @{ p = 5; t = 'Notepad++ is not installed at the default location'; need = 'notepadpp'; bad = { -not (Test-Path 'C:\Program Files\Notepad++\notepad++.exe') } },
    @{ p = 5; t = 'PuTTY is not installed at the default location'; need = 'putty'; bad = { -not (Test-Path 'C:\Program Files\PuTTY\putty.exe') } },
    @{ p = 5; t = 'WinRAR is not installed at the default location'; need = 'winrar'; bad = { -not (Test-Path 'C:\Program Files\WinRAR\WinRAR.exe') } },
    @{ p = 5; t = 'Critical business file(s) deleted from SMB share'; bad = { -not (Test-Path $todoFile) -or (Get-FileHash $todoFile -Algorithm SHA256).Hash -ne $cfg.todoHash } }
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
<h1>Practice Scoring Report: CP-17 Practice Round Server 2022</h1>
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
<h1>Submitted: CP-17 Practice Round Server 2022</h1>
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
