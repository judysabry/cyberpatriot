# Adds competition-style sounds to a practice image built by Setup-PracticeImage.ps1 or Setup-StateServer.ps1.
# A rising chime plays when you gain points; a low buzz plays when you lose points (a penalty, or undoing a fix).
# Run in an Administrator PowerShell inside the VM. Works for both practice images.
# It also updates the scorer to the newest version (skip with -NoScorerUpdate).

param([switch]$NoScorerUpdate)

$scoreDir = 'C:\PracticeScoring'
if (-not (Test-Path $scoreDir)) { Write-Host 'C:\PracticeScoring not found. Build the practice image first.' -ForegroundColor Red; return }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# 1. Newest scorer (it writes the state file the sound player watches)
if (-not $NoScorerUpdate) {
    $base = 'https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image'
    $known = @{ 'Score-CP17S19Training.ps1' = 'cp17-server2019-training'; 'Score-CP17S22Practice.ps1' = 'cp17-server2022-practice'; 'Score-CP18S19Training.ps1' = 'cp18-server2019-training'; 'Score-CP18S19Training2.ps1' = 'cp18-server2019-training2'; 'Score-CP18S22Practice.ps1' = 'cp18-server2022-practice'; 'Score-CPXIVS19Practice.ps1' = 'cpxiv-server2019-practice'; 'Score-CPXIIIS16Training.ps1' = 'cpxiii-server2016-training' }
    $hit = $known.Keys | Where-Object { Test-Path "$scoreDir\$_" } | Select-Object -First 1
    if ($hit) { $name = $hit; $url = "$base/$($known[$hit])/$name" }
    elseif (Test-Path "$scoreDir\Score-CP18Server.ps1") { $name = 'Score-CP18Server.ps1'; $url = "$base/cp18-server/$name" }
    elseif (Test-Path "$scoreDir\Score-StateServer.ps1") { $name = 'Score-StateServer.ps1'; $url = "$base/state-server/$name" }
    else { $name = 'Score-PracticeImage.ps1'; $url = "$base/$name" }
    try {
        Invoke-WebRequest -Uri $url -OutFile "$scoreDir\$name.new" -UseBasicParsing -ErrorAction Stop
        Move-Item "$scoreDir\$name.new" "$scoreDir\$name" -Force
        Write-Host "Scorer updated: $name" -ForegroundColor Green
    } catch { Write-Host "Could not update the scorer (no internet?): $($_.Exception.Message)" -ForegroundColor Yellow }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$scoreDir\$name" -Quiet
}

# 2. Windows Server ships with sound turned off.
foreach ($svc in 'AudioEndpointBuilder', 'Audiosrv') {
    try { Set-Service $svc -StartupType Automatic -ErrorAction Stop; Start-Service $svc -ErrorAction Stop }
    catch { Write-Host "Could not start $svc : $($_.Exception.Message)" -ForegroundColor Yellow }
}
if (-not (Get-CimInstance Win32_SoundDevice -ErrorAction SilentlyContinue)) {
    Write-Host 'This VM has NO sound card. Shut down the VM, then in VMware: VM > Settings > Add > Sound Card. Start the VM again.' -ForegroundColor Red
}

# 3. The sound player
@'
# Plays a sound when the practice score changes. Started at logon by the task PracticeScoringSounds.
param([switch]$Test)

function New-Tone($notes, [switch]$Buzz) {
    $rate = 22050
    $samples = New-Object System.Collections.Generic.List[int16]
    foreach ($n in $notes) {
        $len = [int]($rate * $n[1])
        for ($i = 0; $i -lt $len; $i++) {
            $amp = [Math]::Min([double]1, ($len - $i) / ($rate * 0.03)) * [Math]::Min([double]1, $i / ($rate * 0.005))
            $v = [Math]::Sin(2 * [Math]::PI * $n[0] * $i / $rate)
            if ($Buzz) { $v = [Math]::Sign($v) * 0.5 }
            $samples.Add([int16](14000 * $v * $amp))
        }
    }
    $pcm = $samples.ToArray()
    $data = New-Object byte[] ($pcm.Length * 2)
    [Buffer]::BlockCopy($pcm, 0, $data, 0, $data.Length)
    $ms = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter($ms)
    $ascii = [Text.Encoding]::ASCII
    $w.Write($ascii.GetBytes('RIFF')); $w.Write([int32](36 + $data.Length)); $w.Write($ascii.GetBytes('WAVEfmt '))
    $w.Write([int32]16); $w.Write([int16]1); $w.Write([int16]1); $w.Write([int32]$rate); $w.Write([int32]($rate * 2)); $w.Write([int16]2); $w.Write([int16]16)
    $w.Write($ascii.GetBytes('data')); $w.Write([int32]$data.Length); $w.Write($data)
    $w.Flush()
    , $ms.ToArray()
}
function Play([byte[]]$wav) {
    try {
        $player = New-Object System.Media.SoundPlayer
        $player.Stream = New-Object IO.MemoryStream(, $wav)
        $player.PlaySync()
    } catch { if ($Test) { Write-Host "Could not play the sound: $($_.Exception.Message)" -ForegroundColor Red } }
}
function Read-State {
    $lines = @(Get-Content 'C:\PracticeScoring\state.txt' -ErrorAction Stop)
    @{ found = @($lines | Where-Object { $_ -like 'F|*' }); lost = @($lines | Where-Object { $_ -like 'L|*' }) }
}

$gainWav = New-Tone @(@(1047, 0.11), @(1319, 0.11), @(1568, 0.22))
$lossWav = New-Tone @(@(311, 0.25), @(208, 0.45)) -Buzz

if ($Test) { Play $gainWav; Start-Sleep -Milliseconds 400; Play $lossWav; return }

# Only one copy per user.
$created = $false
$mutex = [System.Threading.Mutex]::new($true, 'Local\PracticeScoringSounds', [ref]$created)
if (-not $created) { return }

$prev = $null
while ($true) {
    try {
        $now = Read-State
        if ($prev) {
            $gain = @($now.found | Where-Object { $prev.found -notcontains $_ }).Count + @($prev.lost | Where-Object { $now.lost -notcontains $_ }).Count
            $loss = @($prev.found | Where-Object { $now.found -notcontains $_ }).Count + @($now.lost | Where-Object { $prev.lost -notcontains $_ }).Count
            if ($loss -gt 0) { Play $lossWav; Start-Sleep -Milliseconds 300 }
            if ($gain -gt 0) { Play $gainWav }
        }
        $prev = $now
    } catch { }
    Start-Sleep -Seconds 5
}
'@ | Set-Content "$scoreDir\Sound-Notifier.ps1" -Encoding UTF8

# 4. Start the sound player for whoever logs on, and right now.
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -like '*Sound-Notifier.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
$taskArgs = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scoreDir\Sound-Notifier.ps1`""
try {
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $taskArgs
    $trigger = New-ScheduledTaskTrigger -AtLogOn
    $principal = New-ScheduledTaskPrincipal -GroupId 'S-1-5-32-545' -RunLevel Limited
    $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    Register-ScheduledTask -TaskName 'PracticeScoringSounds' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force -ErrorAction Stop | Out-Null
} catch { Write-Host "Could not create the logon task (sounds will stop after you log off): $($_.Exception.Message)" -ForegroundColor Yellow }
Start-Process powershell.exe -ArgumentList $taskArgs -WindowStyle Hidden

Write-Host 'Sounds installed. Playing a test: chime (points gained), then buzz (points lost).' -ForegroundColor Green
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$scoreDir\Sound-Notifier.ps1" -Test
Write-Host 'No sound? Check that the VM has a Sound Card (VMware: VM > Settings) that is Connected, and the volume in the VM.' -ForegroundColor Cyan
