# Practice image: "Lakeside Robotics League Server"

A homemade **Windows Server** practice image whose categories match the official **CP-18 Middle School State Round, Server 2022** list exactly: **3 forensics + 28 items** (User Auditing 6, Local Policy 5, Application Security 4, Account Policy 2, Prohibited Files 2, Unwanted Software 2, Uncategorized OS 2, and 1 each of Application Updates, Defensive Countermeasures, Malware, Service Auditing, OS Updates). Most items come from the official CP-18 Round 1 and Round 2 Windows answer keys. Total: 100 points.

**Practice only.** Don't use these scripts in a real round.

## Build it (one time, about 15 minutes)

1. Make a **fresh Windows Server 2022 or 2025 VM** with internet, then **take a snapshot** called `Clean`.
2. In an **Administrator PowerShell** in the VM:

```
New-Item -ItemType Directory C:\Setup -Force
```

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server/Setup-CP18Server.ps1 -OutFile C:\Setup\Setup-CP18Server.ps1 -UseBasicParsing
```

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server/Score-CP18Server.ps1 -OutFile C:\Setup\Score-CP18Server.ps1 -UseBasicParsing
```

```
Set-ExecutionPolicy -Scope Process Bypass -Force
```

```
C:\Setup\Setup-CP18Server.ps1
```

3. **Restart**, delete `C:\Setup`, and take a snapshot called `CP18 practice start`.

## Practice

4-hour timer, `README.html` first, forensics first. Watch **Practice Scoring Report** on the Desktop (chime = points gained, buzz = points lost). New users' password: `Robot2026`. Don't open the scorer or `ANSWER-KEY.md` until you finish.
