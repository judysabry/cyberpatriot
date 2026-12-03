# Adds competition-style sounds to a practice image built by Setup-PracticeImage.ps1 or Setup-StateServer.ps1.
# A rising chime plays when you gain points; a low buzz plays when you lose points (a penalty, or undoing a fix).
# Run in an Administrator PowerShell inside the VM. Works for both practice images.

$ErrorActionPreference = 'Stop'
$scoreDir = 'C:\PracticeScoring'
if (-not (Test-Path $scoreDir)) { throw 'C:\PracticeScoring not found. Build the practice image first.' }

# Windows Server ships with sound turned off.
foreach ($svc in 'AudioEndpointBuilder', 'Audiosrv') {
    try { Set-Service $svc -StartupType Automatic; Start-Service $svc } catch { Write-Host "Could not start $svc : $_" -ForegroundColor Yellow }
}

@'
# Plays a sound when the practice score changes. Started at logon by the task PracticeScoringSounds.
param([switch]$Test)

function New-Tone($notes, [switch]$Buzz) {
    $rate = 22050
    $samples = New-Object System.Collections.Generic.List[int16]
    foreach ($n in $notes) {
        $len = [int]($rate * $n[1])
        for ($i = 0; $i -lt $len; $i++) {
            $amp = [Math]::Min(1, ($len - $i) / ($rate * 0.03)) * [Math]::Min(1, $i / ($rate * 0.005))
            $v = [Math]::Sin(2 * [Math]::PI * $n[0] * $i / $rate)
            if ($Buzz) { $v = [Math]::Sign($v) * 0.5 }
            $samples.Add([int16](14000 * $v * $amp))
        }
    }
    $ms = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $ms
    $ascii = [Text.Encoding]::ASCII
    $bytes = $samples.Count * 2
    $w.Write($ascii.GetBytes('RIFF')); $w.Write([int](36 + $bytes)); $w.Write($ascii.GetBytes('WAVEfmt '))
    $w.Write([int]16); $w.Write([int16]1); $w.Write([int16]1); $w.Write([int]$rate); $w.Write([int]($rate * 2)); $w.Write([int16]2); $w.Write([int16]16)
    $w.Write($ascii.GetBytes('data')); $w.Write([int]$bytes)
    foreach ($s in $samples) { $w.Write($s) }
    $w.Flush()
    ,$ms.ToArray()
}
function Play($wav) {
    try { (New-Object Media.SoundPlayer (New-Object IO.MemoryStream (,$wav))).PlaySync() } catch { }
}

$gainWav = New-Tone @(@(1047, 0.11), @(1319, 0.11), @(1568, 0.22))
$lossWav = New-Tone @(@(311, 0.25), @(208, 0.45)) -Buzz

if ($Test) { Play $gainWav; Start-Sleep -Milliseconds 400; Play $lossWav; return }

# Only one copy per user.
$created = $false
$mutex = [Threading.Mutex]::new($true, "Local\PracticeScoringSounds", [ref]$created)
if (-not $created) { return }

$stateFile = 'C:\PracticeScoring\state.json'
$prev = $null
while ($true) {
    try {
        $s = Get-Content $stateFile -Raw -ErrorAction Stop | ConvertFrom-Json
        $found = @($s.found); $lost = @($s.lost)
        if ($prev) {
            $gain = @($found | Where-Object { $prev.found -notcontains $_ }).Count + @($prev.lost | Where-Object { $lost -notcontains $_ }).Count
            $loss = @($prev.found | Where-Object { $found -notcontains $_ }).Count + @($lost | Where-Object { $prev.lost -notcontains $_ }).Count
            if ($loss) { Play $lossWav; Start-Sleep -Milliseconds 300 }
            if ($gain) { Play $gainWav }
        }
        $prev = @{ found = $found; lost = $lost }
    } catch { }
    Start-Sleep -Seconds 5
}
'@ | Set-Content "$scoreDir\Sound-Notifier.ps1" -Encoding UTF8

# Start the sound player for whoever logs on.
$args2 = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Sound-Notifier.ps1`""
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $args2
$trigger = New-ScheduledTaskTrigger -AtLogOn
$principal = New-ScheduledTaskPrincipal -GroupId 'BUILTIN\Users' -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName 'PracticeScoringSounds' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

# Start it now too, so you don't have to log off.
Start-Process powershell.exe -ArgumentList $args2 -WindowStyle Hidden

Write-Host 'Sounds installed. Playing a test: chime (points gained), then buzz (points lost).' -ForegroundColor Green
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$scoreDir\Sound-Notifier.ps1" -Test
Write-Host 'No sound? In VMware: VM > Settings > Add > Sound Card (Connected), and check the volume in the VM.' -ForegroundColor Cyan
