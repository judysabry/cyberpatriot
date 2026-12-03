# Practice image: "Orbit Rocketry Club"

A homemade practice image built from the **official CP-19 Middle School Introductory Round** answers (12 items + 3 forensics), plus 7 extra State-style items (users, lockout, backdoor persistence). It works on **Windows 11** and **Windows Server 2022**. Total: 100 points.

**Practice only.** Don't use these scripts in a real round (Rules Book 3010.4 bans AI-written scripts there).

## 1. Build it (one time, about 20–30 minutes)

1. Make a **fresh Windows 11 or Server 2022 VM** in VMware, with internet. A blank image from the Practice Images page works (password `password`).
2. **Take a snapshot** called `Clean`. This script makes the VM insecure on purpose.
3. Copy `Setup-PracticeImage.ps1` and `Score-PracticeImage.ps1` into the **same folder** in the VM, e.g. `C:\Setup` (drag and drop into the VMware window, or download from GitHub inside the VM).
4. Open **PowerShell as Administrator** and run:

```
Set-ExecutionPolicy -Scope Process Bypass -Force
```

```
C:\Setup\Setup-PracticeImage.ps1
```

   No internet? Add `-SkipDownloads` (the four app items are left out and the total drops to 80).

5. **Restart** the VM, delete `C:\Setup`, then take a snapshot called `Practice start`.

## 2. Practice

1. Set a **4-hour timer**. Open `README.html` on the Desktop and do the **forensics questions first**.
2. Open **Practice Scoring Report** on the Desktop. It updates every minute, like the real one. You'll hear a **chime** when you gain points and a **buzz** when you lose points. For a VM built before sounds were added, run `Install-Sounds.ps1` in an Administrator PowerShell.
3. To see the score right away, run in an Administrator PowerShell:

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-PracticeImage.ps1
```

4. Don't open `Score-PracticeImage.ps1` or `ANSWER-KEY.md` until you finish: they're the answers.
5. To practice again, revert to the `Practice start` snapshot.

Logins created by the setup: every new user's password is `Launch2026`. Your own account keeps its password.
