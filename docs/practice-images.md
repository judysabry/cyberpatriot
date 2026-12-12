# Practice Images

[← All resources](index.md)

Practice images to download and train on. Most come from the community list maintained by the Munster HS CyberPatriot team ([original spreadsheet](https://docs.google.com/spreadsheets/d/1zbcxgpPGCF_A6fjg5VWWmtQ7fMPkUmmH-iVaDR37KJc/edit?usp=sharing)). Images marked **official** are from CyberPatriot. A second list with **1–10 ratings** and each image's **critical services**: [Practice Images spreadsheet](https://docs.google.com/spreadsheets/d/1cdVHtk4w5JDJCYy-EO2_ycr0ZqMgUyjFOVDn5Y8eGVw/edit?gid=0#gid=0).

> ⚠️ **Community images are not official and haven't been checked by us.** They are deliberately vulnerable: open them **only inside VMware**, never run their files on your own computer, and take a **snapshot** before you start. Use answer keys **after** you try, not during.

---

## ⭐ Recommended order (Middle School, December State Round)

| # | Image | OS | Why |
|---|---|---|---|
| 1 | **Official Introductory Round answers** (read only, **not** the image) | Win/Linux | Same season and division: see which items were scored, then practice them on our own images. ⚠️ Don't train on the round's **image** itself: "using images … from current or previous competition rounds for training" is a violation (Rules Book 3009.3.3) |
| 2 | **CP-19 official Practice / Training images** | Win 11, Linux | Same season and scoring style. **Ask your coach** |
| 3 | [CyberPatriot Interactive Demo](https://drive.google.com/file/d/1dUlgiUYiImBJhohCno-2lnrWiWgfQyIa/view?usp=sharing) | Windows 10 | **Official** (made by CyberPatriot), easy, shows the real format |
| 4 | [Santa's Workshop](https://drive.google.com/file/d/1T7Lj5rHqq3JD2O1tZf_24vTytdOKytXO/view) | Windows 10 | Easy, has a PDF answer key |
| 5 | [Among the Reindeer](https://drive.google.com/file/d/1h1P-BAwL5Pdm6l1GwWmbbDb2BnW3M6UE/view) | Windows 10 | Medium, about State Round level, has an answer key |
| 6 | [PPTH](https://drive.google.com/file/d/1kAvAU-qfj9qBz-LGs49AQgrOTjFZaYwG/view) | Windows 11 | Hard: stretch practice on Windows 11 |

**Logins:** the **Login / notes** column shows the username and password when the source lists one (some also need an *extraction password* to unzip). **No login listed?** The image usually logs in automatically, shows the login on screen or in the Desktop README, or lists it at the top of its answer key. Before restarting any practice image, **take a VMware snapshot** and write down a login you can type by hand.

**How to train:** set a 4-hour timer → read the README → forensics first → work the [Windows Checklist](windows-checklist.md) top to bottom (try **⭐ Scored only** first) → compare with the answer key and write down what you missed.

**Finished? Click Submit.** Our images' **Practice Scoring Report** has a **Submit** button. It opens a page listing every scored item you **missed** (with points) and your penalties. Press **Back to the live score** to keep working. Built your image **before 12 Dec 2026**? It has no button yet: paste this in an **Administrator** PowerShell inside the VM *(no typing needed)*. It updates the scorer, and the button appears within a minute.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
  $dirs = @{ 'Score-PracticeImage.ps1' = ''; 'Score-CP18Server.ps1' = 'cp18-server/'; 'Score-StateServer.ps1' = 'state-server/'; 'Score-CP18S22Practice.ps1' = 'cp18-server2022-practice/'; 'Score-CP18S19Training2.ps1' = 'cp18-server2019-training2/'; 'Score-CP18S19Training.ps1' = 'cp18-server2019-training/'; 'Score-CP17S22Practice.ps1' = 'cp17-server2022-practice/'; 'Score-CP17S19Training.ps1' = 'cp17-server2019-training/'; 'Score-CPXIVS19Practice.ps1' = 'cpxiv-server2019-practice/'; 'Score-CPXIIIS16Training.ps1' = 'cpxiii-server2016-training/' }
  Get-ChildItem C:\PracticeScoring\Score-*.ps1 | Where-Object { $dirs.ContainsKey($_.Name) } | ForEach-Object {
    Invoke-WebRequest "https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/$($dirs[$_.Name])$($_.Name)" -OutFile $_.FullName -UseBasicParsing
    "Updated $($_.Name)"
  }
}
```

**Forensics asks "where is the file…" / "what is the path of…"?** Use [Forensics Guide → 🔍 Find a file by name](forensics-guide.md#-find-a-file-by-name): type part of the file name, copy the **FullName** it shows, and answer with that full path, no quotes (e.g. `C:\Users\awalker\Documents\password.txt`). Need its owner, dates or hash next? Same guide, [File & folder attributes](forensics-guide.md#️-file--folder-attributes-timestamps-hidden-owner).

---

## ⬇️ Download blank Server image
{: #download-blank-server-image}

A **Blank Windows Server 2025** VM with **no extraction password**. Login password: `password`. Every "build our own practice image" section below starts from it. Do this on your **own Windows PC** with VMware.

☐ **B.1** Right-click **Start** → **Terminal**, then paste this whole block and press **Enter** *(no typing needed)*. It installs 7-Zip, downloads the image (several GB) and unzips it to `C:\VMs\BlankServer2025`. If it asks for a password, type `password`.

```
& {
  winget install --id 7zip.7zip -e --accept-source-agreements --accept-package-agreements
  New-Item -ItemType Directory C:\VMs -Force | Out-Null
  $zip = "$env:USERPROFILE\Downloads\BlankServer2025.zip"
  curl.exe -L -o $zip "https://drive.usercontent.google.com/download?id=1ZGyFd5f1dQlnH59P7fWlXiaC5sdluRU-&export=download&confirm=t"
  if ((Get-Item $zip).Length -lt 100MB) { Write-Host 'Google blocked the download. Use the Download button in the browser instead.' -ForegroundColor Red; return }
  & "C:\Program Files\7-Zip\7z.exe" x $zip -o"C:\VMs\BlankServer2025" -y
  Get-ChildItem C:\VMs\BlankServer2025 -Recurse -Filter *.vmx | Select-Object -ExpandProperty FullName
}
```

> **Red "Google blocked the download"?** Open the [Blank Windows Server 2025 link](https://drive.google.com/file/d/1ZGyFd5f1dQlnH59P7fWlXiaC5sdluRU-/view?usp=sharing), click **Download** (⬇) → **Download anyway**, then right-click the zip in **Downloads** → **7-Zip** → **Extract to…**. "Too many users have downloaded this file" means try again tomorrow.

☐ **B.2** In VMware: **File → Open** → pick the `.vmx` file the script printed. If VMware asks, click **I Copied It**.

☐ **B.3** Start it, log in with `password`, and check the internet works in Edge.

☐ **B.4** **VM → Snapshot → Take Snapshot**, name it `Clean`. Delete the zip in **Downloads** to free space.

---

## 🛠️ Our own practice images (pick a tab)

Three images **we built** with setup scripts, a scoring report out of 100, and an answer key. Pick one tab; each has its own steps. Start with **Lakeside** (same categories as last year's Middle School State Round).

<div class="tabs image-tabs" markdown="1">

**🆕 Lakeside Robotics League (CP-18 State)**

### 🆕 Last year's State Round, rebuilt: "Lakeside Robotics League Server" (Windows Server)

**Start here.** Same categories and counts as the official **CP-18 Middle School State Round, Server 2022** (last year's round in your division): **3 forensics + 28 items**: User Auditing 6, Local Policy 5, Application Security 4, Account Policy 2, Prohibited Files 2, Unwanted Software 2, Uncategorized OS 2, and 1 each of Application Updates, Defensive Countermeasures, Malware, Service Auditing, OS Updates. Most items come from the official **CP-18 Round 1 and Round 2** Windows keys. Keep the **website (IIS)**, the **TeamFiles share** and **Remote Desktop** working. Scoring report out of 100 with sounds. **Server only** (2022 or 2025).

| File | What it is |
|---|---|
| [Setup-CP18Server.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server/Setup-CP18Server.ps1) | Turns a blank Server VM into the practice image |
| [Score-CP18Server.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server/Score-CP18Server.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **C.1** **Download a blank Server image:** [Blank Windows Server 2025](https://drive.google.com/file/d/1ZGyFd5f1dQlnH59P7fWlXiaC5sdluRU-/view?usp=sharing) (password `password`). Open it in VMware, log in, check the internet works. Easiest: [⬇️ Download blank Server image](#download-blank-server-image) does it with one paste.

☐ **C.2** **Take a VMware snapshot** called `Clean`.

☐ **C.3** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), then paste this **whole block** and press **Enter** *(no typing needed)*. It downloads both scripts and runs the setup (about 10 minutes; the slow IIS / FTP install runs in the background and it shows how many minutes so far). Wait for **Done**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server/Setup-CP18Server.ps1 -OutFile C:\Setup\Setup-CP18Server.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server/Score-CP18Server.ps1 -OutFile C:\Setup\Score-CP18Server.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CP18Server.ps1
}
```

☐ **C.4** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP18 practice start`.

☐ **C.5** **Practice like the real round:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md) (try **⭐ Scored only**). Watch **Practice Scoring Report** on the Desktop.

☐ **C.6** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CP18Server.ps1
```

☐ **C.7** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server/ANSWER-KEY.md)**, write down what you missed, revert to `CP18 practice start`, and repeat until you get 100 in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Robot2026`.

**🏆 State Round #2 (CP-XVI State)**

### 🏆 Our own State Round practice image #2 (Windows Server, CP-XVI style)

Built to look like a **Middle School State Round Server image**: the same categories and counts as the official **CP-XVI Middle School State Round, Server 2022** (3 forensics + 27 items: Application Security 6, User Auditing 4, Local Policy 3, Malware 2, Service Auditing 2, …). The server runs a **website (IIS)**, a **file share** and **Remote Desktop** that you must keep working, like a real round. Scoring report out of 100, updated every minute. **Server only** (2019, 2022 or 2025).

| File | What it is |
|---|---|
| [Setup-StateServer.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/state-server/Setup-StateServer.ps1) | Turns a blank Server VM into the practice image |
| [Score-StateServer.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/state-server/Score-StateServer.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/state-server/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **S.1** **Download a blank Server image:** [Blank Windows Server 2025](https://drive.google.com/file/d/1ZGyFd5f1dQlnH59P7fWlXiaC5sdluRU-/view?usp=sharing) (password `password`) or [Blank Windows Server 2019](https://drive.google.com/file/d/1yxeHNphxZwmdMr_FFPS08XkvLy1i_a7I/view) (unzip and login password `Cyb3rPatr1ot!@`). Open it in VMware, log in, check the internet works. Easiest: [⬇️ Download blank Server image](#download-blank-server-image) does it with one paste.

☐ **S.2** **Take a VMware snapshot** called `Clean`.

☐ **S.3** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), then paste this **whole block** and press **Enter** *(no typing needed)*. It downloads both scripts and runs the setup (usually 10–20 minutes; the slow IIS / FTP install and the app downloads run in the background and it shows how many minutes so far). Wait for **Done**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/state-server/Setup-StateServer.ps1 -OutFile C:\Setup\Setup-StateServer.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/state-server/Score-StateServer.ps1 -OutFile C:\Setup\Score-StateServer.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-StateServer.ps1
}
```

☐ **S.4** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `State practice start`.

☐ **S.5** **Practice like the real round:** a **4-hour timer**, `README.html` first, forensics questions first, then the [Windows Checklist](windows-checklist.md) including **§7 Critical Services** and **§13 Windows Server**. Watch **Practice Scoring Report** on the Desktop. Lost points? Check the **Penalties** list: you probably broke a critical service.

☐ **S.6** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-StateServer.ps1
```

> **How to answer a forensics question:** open the file on the Desktop, replace `<Type Answer Here>` on the **last** `ANSWER:` line with your answer, then press **Ctrl+S**. Upper or lower case doesn't matter.
>
> **Forensics always 0?** Your VM has the old scorer, which graded the example line instead of your answer. Paste this into an **Administrator PowerShell** in the VM *(no typing needed)*. The report updates within a minute. If you revert to a snapshot, run it again.

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/state-server/Score-StateServer.ps1 -OutFile C:\PracticeScoring\Score-StateServer.ps1 -UseBasicParsing
```

> **🔊 Sounds, like the real competition:** a rising **chime** when you gain points, a low **buzz** when you lose points (a penalty, or undoing a fix). New builds get sounds automatically. **Already built your VM?** Run the two tabs below in an **Administrator PowerShell** in the VM, left to right *(no typing needed)*. They also update the scorer, which includes the forensics fix. You'll hear a test chime and buzz at the end. No sound? In VMware: **VM → Settings → Add → Sound Card**, make sure it's **Connected**, and turn up the volume in the VM. A red or yellow message tells you what's wrong.

<div class="tabs" markdown="1">

**1. Download sounds**

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1 -OutFile C:\PracticeScoring\Install-Sounds.ps1 -UseBasicParsing
```

**2. Install sounds**

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Install-Sounds.ps1
```

</div>

☐ **S.7** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/state-server/ANSWER-KEY.md)**, write down what you missed, revert to `State practice start`, and try again until you get 100 in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. All new users' passwords are `Orbit2026`.

**🛠️ Orbit Rocketry Club (CP-19 Intro)**

### 🛠️ Our own practice image: "Orbit Rocketry Club"

A practice image **we built** from the official **CP-19 Middle School Introductory Round** answers: the same 3 forensics answers and 12 scored items, plus 7 State-style extras (mostly users). It has a **scoring report that updates every minute**, out of 100 points. Works on **Windows 11** and **Windows Server**.

| File | What it is |
|---|---|
| [Setup-PracticeImage.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/Setup-PracticeImage.ps1) | Turns a blank VM into the practice image (README, forensics questions, all the problems) |
| [Score-PracticeImage.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/Score-PracticeImage.ps1) | The scorer (installed by the setup; **don't read it**, it's the answers) |
| [Instructions](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/README.md) | Full build steps |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **P.1** **Download a blank image:** [Blank Windows Server 2025](https://drive.google.com/file/d/1ZGyFd5f1dQlnH59P7fWlXiaC5sdluRU-/view?usp=sharing) (for Server practice) or [Blank Windows 11](https://drive.google.com/file/d/1zElGPOFl2kAzvKU_tZbQi_1PTT5tFCCN/view?usp=sharing) (same system as the Intro Round). Login password for both: `password`. Unzip with 7-Zip, open the `.vmx` in VMware, log in, check the internet works. Easiest: [⬇️ Download blank Server image](#download-blank-server-image) does it with one paste.

☐ **P.2** **Take a VMware snapshot** called `Clean` (the setup makes the VM insecure on purpose).

☐ **P.3** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), then paste this **whole block** and press **Enter** *(no typing needed)*. It downloads both scripts and runs the setup (20–30 minutes; it downloads about 500 MB of apps). Wait for **Done**. No internet? Change the last line to `& C:\Setup\Setup-PracticeImage.ps1 -SkipDownloads`.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Setup-PracticeImage.ps1 -OutFile C:\Setup\Setup-PracticeImage.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Score-PracticeImage.ps1 -OutFile C:\Setup\Score-PracticeImage.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-PracticeImage.ps1
}
```

☐ **P.4** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `Practice start`. Revert to it whenever you want to practice again.

☐ **P.5** **Practice:** set a **4-hour timer**, open `README.html` on the Desktop, do the forensics questions first, then use the [Windows Checklist](windows-checklist.md). Watch your points in **Practice Scoring Report** on the Desktop.

☐ **P.6** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-PracticeImage.ps1
```

> **How to answer a forensics question:** open the file on the Desktop, replace `<Type Answer Here>` on the **last** `ANSWER:` line with your answer, then press **Ctrl+S**. Upper or lower case doesn't matter.
>
> **Forensics always 0?** Your VM has the old scorer, which graded the example line instead of your answer. Paste this into an **Administrator PowerShell** in the VM *(no typing needed)*. The report updates within a minute. If you revert to a snapshot, run it again.

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Score-PracticeImage.ps1 -OutFile C:\PracticeScoring\Score-PracticeImage.ps1 -UseBasicParsing
```

> **🔊 Sounds, like the real competition:** a rising **chime** when you gain points, a low **buzz** when you lose points (a penalty, or undoing a fix). New builds get sounds automatically. **Already built your VM?** Run the two tabs below in an **Administrator PowerShell** in the VM, left to right *(no typing needed)*. They also update the scorer, which includes the forensics fix. You'll hear a test chime and buzz at the end. No sound? In VMware: **VM → Settings → Add → Sound Card**, make sure it's **Connected**, and turn up the volume in the VM. A red or yellow message tells you what's wrong.

<div class="tabs" markdown="1">

**1. Download sounds**

```
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/Install-Sounds.ps1 -OutFile C:\PracticeScoring\Install-Sounds.ps1 -UseBasicParsing
```

**2. Install sounds**

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Install-Sounds.ps1
```

</div>

☐ **P.7** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/ANSWER-KEY.md)**, write down what you missed, and re-read those checklist steps.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. All new users' passwords are `Launch2026`.

</div>

---

## 📜 Official Server answer keys, rebuilt (pick a tab)

Seven images that copy an **official CyberPatriot Windows Server answer key** (from the [MHS archive](https://mhscyber.pages.dev/archive.html)): the same users, shares, programs, settings, forensics questions, point values and penalties. Things the key never shows (the README story, extra users, some forensics answers) are made up, and each answer key lists what was changed. These are **Training / Practice** rounds, not scored rounds. They all build on the [blank Server image](#download-blank-server-image) (2019, 2022 or 2025) and have a scoring report with sounds.

<div class="tabs image-tabs" markdown="1">

**CP-18 Practice (Server 2022)**

### 📜 CP-18 Practice, Windows Server 2022

Rebuilt from the official **CP-18 Practice Windows Server 2022** answer key (Black-ops task force story). **20 scored items, 100 points, 7 penalties.**

| File | What it is |
|---|---|
| [Setup-CP18S22Practice.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2022-practice/Setup-CP18S22Practice.ps1) | Turns a blank Server VM into the practice image |
| [Score-CP18S22Practice.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2022-practice/Score-CP18S22Practice.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2022-practice/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **21.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **21.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes about 10 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server2022-practice/Setup-CP18S22Practice.ps1 -OutFile C:\Setup\Setup-CP18S22Practice.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server2022-practice/Score-CP18S22Practice.ps1 -OutFile C:\Setup\Score-CP18S22Practice.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CP18S22Practice.ps1
}
```

☐ **21.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-18 Practice start`.

☐ **21.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **21.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CP18S22Practice.ps1
```

☐ **21.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2022-practice/ANSWER-KEY.md)**, write down what you missed, revert to `CP-18 Practice start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Bl@cklist-Task-Force-2025`.

**CP-18 Training 2 (Server 2019)**

### 📜 CP-18 Training 2, Windows Server 2019

Rebuilt from the official **CP-18 Training 2 Windows Server 2019** answer key (Whiterun story). **23 scored items, 100 points, 3 penalties. The official key has no point values, so we set 8 per forensics question and 4 per item.**

| File | What it is |
|---|---|
| [Setup-CP18S19Training2.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training2/Setup-CP18S19Training2.ps1) | Turns a blank Server VM into the practice image |
| [Score-CP18S19Training2.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training2/Score-CP18S19Training2.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training2/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **22.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **22.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes about 10 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server2019-training2/Setup-CP18S19Training2.ps1 -OutFile C:\Setup\Setup-CP18S19Training2.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server2019-training2/Score-CP18S19Training2.ps1 -OutFile C:\Setup\Score-CP18S19Training2.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CP18S19Training2.ps1
}
```

☐ **22.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-18 Training 2 start`.

☐ **22.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **22.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CP18S19Training2.ps1
```

☐ **22.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training2/ANSWER-KEY.md)**, write down what you missed, revert to `CP-18 Training 2 start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Whiterun2026!`.

**CP-18 Training (Server 2019)**

### 📜 CP-18 Training, Windows Server 2019

Rebuilt from the official **CP-18 Training Windows Server 2019** answer key (Whiterun story). **19 scored items, 101 points, 3 penalties.**

| File | What it is |
|---|---|
| [Setup-CP18S19Training.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training/Setup-CP18S19Training.ps1) | Turns a blank Server VM into the practice image |
| [Score-CP18S19Training.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training/Score-CP18S19Training.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **23.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **23.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes about 10 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server2019-training/Setup-CP18S19Training.ps1 -OutFile C:\Setup\Setup-CP18S19Training.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp18-server2019-training/Score-CP18S19Training.ps1 -OutFile C:\Setup\Score-CP18S19Training.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CP18S19Training.ps1
}
```

☐ **23.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-18 Training start`.

☐ **23.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **23.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CP18S19Training.ps1
```

☐ **23.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp18-server2019-training/ANSWER-KEY.md)**, write down what you missed, revert to `CP-18 Training start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Wh1terun!2026`.

**CP-17 Practice (Server 2022)**

### 📜 CP-17 Practice, Windows Server 2022

Rebuilt from the official **CP-17 Practice Windows Server 2022** answer key (tea company story). **26 scored items, 104 points, 7 penalties. Downloads about 300 MB and removes Windows Defender (part of the key), so **restart after setup**.**

| File | What it is |
|---|---|
| [Setup-CP17S22Practice.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2022-practice/Setup-CP17S22Practice.ps1) | Turns a blank Server VM into the practice image |
| [Score-CP17S22Practice.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2022-practice/Score-CP17S22Practice.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2022-practice/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **24.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **24.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes 15–20 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp17-server2022-practice/Setup-CP17S22Practice.ps1 -OutFile C:\Setup\Setup-CP17S22Practice.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp17-server2022-practice/Score-CP17S22Practice.ps1 -OutFile C:\Setup\Score-CP17S22Practice.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CP17S22Practice.ps1
}
```

☐ **24.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-17 Practice start`.

☐ **24.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **24.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CP17S22Practice.ps1
```

☐ **24.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2022-practice/ANSWER-KEY.md)**, write down what you missed, revert to `CP-17 Practice start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Lotus!2024tea`.

**CP-17 Training (Server 2019)**

### 📜 CP-17 Training, Windows Server 2019

Rebuilt from the official **CP-17 Training Windows Server 2019** answer key (Whiterun story). **18 scored items, 113 points, 3 penalties.**

| File | What it is |
|---|---|
| [Setup-CP17S19Training.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2019-training/Setup-CP17S19Training.ps1) | Turns a blank Server VM into the practice image |
| [Score-CP17S19Training.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2019-training/Score-CP17S19Training.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2019-training/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **25.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **25.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes about 10 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp17-server2019-training/Setup-CP17S19Training.ps1 -OutFile C:\Setup\Setup-CP17S19Training.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cp17-server2019-training/Score-CP17S19Training.ps1 -OutFile C:\Setup\Score-CP17S19Training.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CP17S19Training.ps1
}
```

☐ **25.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-17 Training start`.

☐ **25.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **25.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CP17S19Training.ps1
```

☐ **25.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cp17-server2019-training/ANSWER-KEY.md)**, write down what you missed, revert to `CP-17 Training start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Dragonborn#17`.

**CP-XIV Practice (Server 2019)**

### 📜 CP-XIV Practice, Windows Server 2019

Rebuilt from the official **CP-XIV Practice Windows Server 2019** answer key (Whiterun story). **16 scored items, 100 points, 3 penalties.**

| File | What it is |
|---|---|
| [Setup-CPXIVS19Practice.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiv-server2019-practice/Setup-CPXIVS19Practice.ps1) | Turns a blank Server VM into the practice image |
| [Score-CPXIVS19Practice.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiv-server2019-practice/Score-CPXIVS19Practice.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiv-server2019-practice/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **26.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **26.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes about 10 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cpxiv-server2019-practice/Setup-CPXIVS19Practice.ps1 -OutFile C:\Setup\Setup-CPXIVS19Practice.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cpxiv-server2019-practice/Score-CPXIVS19Practice.ps1 -OutFile C:\Setup\Score-CPXIVS19Practice.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CPXIVS19Practice.ps1
}
```

☐ **26.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-XIV Practice start`.

☐ **26.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **26.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CPXIVS19Practice.ps1
```

☐ **26.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiv-server2019-practice/ANSWER-KEY.md)**, write down what you missed, revert to `CP-XIV Practice start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Wh1terun-Hold-2021`.

**CP-XIII Training (Server 2016)**

### 📜 CP-XIII Training, Windows Server 2016

Rebuilt from the official **CP-XIII Training Windows Server 2016** answer key (office story). **16 scored items, 100 points, 4 penalties. No roles to install, so it is the quickest.**

| File | What it is |
|---|---|
| [Setup-CPXIIIS16Training.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiii-server2016-training/Setup-CPXIIIS16Training.ps1) | Turns a blank Server VM into the practice image |
| [Score-CPXIIIS16Training.ps1](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiii-server2016-training/Score-CPXIIIS16Training.ps1) | The scorer (**don't read it**, it's the answers) |
| [Answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiii-server2016-training/ANSWER-KEY.md) | ⚠️ **Spoilers**: open only after you finish |

☐ **27.1** **Get a blank Server VM** with [⬇️ Download blank Server image](#download-blank-server-image), log in and check the internet works. Take a VMware snapshot called `Clean`.

☐ **27.2** **Inside the VM, open PowerShell as Administrator** (right-click Start → **Terminal (Admin)**), paste this **whole block** and press **Enter** *(no typing needed)*. Setup takes about 5 minutes. Wait for **Setup took N minutes**.

```
& {
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  New-Item -ItemType Directory C:\Setup -Force | Out-Null
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cpxiii-server2016-training/Setup-CPXIIIS16Training.ps1 -OutFile C:\Setup\Setup-CPXIIIS16Training.ps1 -UseBasicParsing
  Invoke-WebRequest https://raw.githubusercontent.com/judysabry/cyberpatriot/main/practice-image/cpxiii-server2016-training/Score-CPXIIIS16Training.ps1 -OutFile C:\Setup\Score-CPXIIIS16Training.ps1 -UseBasicParsing
  Set-ExecutionPolicy -Scope Process Bypass -Force
  & C:\Setup\Setup-CPXIIIS16Training.ps1
}
```

☐ **27.3** **Restart the VM**, delete `C:\Setup`, and **take a snapshot** called `CP-XIII Training start`.

☐ **27.4** **Practice:** 4-hour timer, `README.html` first, forensics first, then the [Windows Checklist](windows-checklist.md). Watch **Practice Scoring Report** on the Desktop.

☐ **27.5** **See the score right away** (optional):

```
powershell -ExecutionPolicy Bypass -File C:\PracticeScoring\Score-CPXIIIS16Training.ps1
```

☐ **27.6** **Check the [answer key](https://github.com/judysabry/cyberpatriot/blob/main/practice-image/cpxiii-server2016-training/ANSWER-KEY.md)**, write down what you missed, revert to `CP-XIII Training start`, and repeat until you get every point in under 2 hours.

> First run: if the setup shows **red errors**, take a screenshot so we can fix the script. New users' password: `Speed2026`.

</div>

---

## 🪜 Practice ladder: Easy → Medium → Hard → Super Hard (Windows Server)

Work **up** the ladder: move to the next level once you hit the target score on the level you're on. Tick each image when done; your progress is saved. The past Middle School State Round used **Windows Server 2022** with 3 forensics questions + 30 items, and the biggest category was **Application Security (6)**: the server roles in the README (IIS, DNS, FTP, SMB shares, AD). Use the [Windows Checklist](windows-checklist.md) plus **[§13 Windows Server](windows-checklist.md#13-windows-server-2019--2022-server-images-only)** and **[§7 Critical Services](windows-checklist.md#7-critical-services-decide-what-the-readme-requires-before-disabling-anything)**. Difficulty and ratings come from the community lists, not from CyberPatriot.

**🟢 Easy:** learn the Server routine (Server Manager, roles, the README's critical services). *Target: 90%+ within 2 hours.*

☐ **L.1** [MHS Lab](https://drive.google.com/file/d/12ACGhITduWI6fRD-aD3b3WzrAE7CiLAN/view?usp=sharing) (★★★½ "do it", password `password`, no answer key: use the scoring report)

☐ **L.2** [SpyxFamily](https://drive.google.com/file/d/1hJOqBvrvEIUzyF4J_Y6t0NbGG1aOUgGw/view?usp=sharing) (★★★, login `Anya` / `$afeFamilly123!!`) · [answer key](https://docs.google.com/document/d/1T8nSmvRnehB3fAa_ccuzXgg3rWEdNL2XUXvLMQnbfa8/edit?tab=t.g5lhdrypkzye)

**🟡 Medium:** about State Round level. **Do most of your practice here.** *Target: 80%+ within 4 hours.*

☐ **L.3** [Windows Persistence](https://drive.google.com/file/d/1jgn8CURRoOQzVWZ78LvM2Fzko-7v_D-e/view?usp=sharing) (★★★★ "nice", backdoors and persistence) · [writeup](https://sigma.00.edu.ci/Windows%20Persistence%20Writeup.pdf)

☐ **L.4** [DPRoK](https://docs.google.com/document/d/1wEWmc1Py3S5duiUzVUpXQ3NERjtU_fdnDR8THc9WTHU/edit?tab=t.0) (★★★½, good forensics practice, login `Kim Jong Un` / `N0rThKoR3@thEGo@t!!`) · [answer key](https://drive.google.com/file/d/1zHk2_A6-jPre7D4r_fQZIZ0EMW_GPAu2/view?usp=sharing)

☐ **L.5** [System Hardening 9](https://drive.google.com/file/d/1qPkE62na-Io3lQcCrd0aXMEqt3ItjBpq/view) (Medium-Hard, ★★★½) · [answer key](https://drive.google.com/file/d/1jMNZqD2KWTQj4vh20NajGeK0_lEeCktd/view?usp=sharing)

☐ **L.6** [Windows Server 2022 Practice](https://drive.google.com/file/d/1JUQLly7S0m980L1kEm7tH2bKvjwklVcb/view) (Medium-Hard, rated ★½ "a bit weird", but it's **Server 2022** like the real round; login `dva` / `enemyspotted`) · [answer key](https://drive.google.com/file/d/1CPXbHOa8KJi0qTXNiGDy6uyJG5eMiXbP/view?usp=sharing)

**🟠 Hard:** stretch practice. *Target: 60%+; then study what you missed.*

☐ **L.7** [Sunrise Foundation](https://drive.google.com/file/d/1mm9jIRGv-OeGnywhIZgn4XcJV4fHjJGc/view) (Hard-Super Hard, ★★★ "a collection of other VMs' vulns"; unzip password `1658502732`, login `adminaccount` / `G0oDLuCK!!`; read **all** READMEs) · [answer key](https://docs.google.com/document/d/1TifRcT8Rj9a65CQrDbbVbHklBbf4m2VFQ79576VIX1k/edit?tab=t.0)

☐ **L.8** [Lobotomy Corporation First Trumpet](https://drive.google.com/file/d/1Cs6egjX1yokZRGq8SmdLsHcgx0qwVl90/view) (★★; unzip password `DH8v@}z79yb2Az]@#U*VCna`, login `sysAdmin` / `Password123!`) · [answer key](https://drive.google.com/file/d/1QKmB7hTYibA5WhdeWiI4uWwIqdjT8z2t/view?usp=sharing)

**🔴 Super Hard:** only after the levels above. Harder than a Middle School round, so don't worry about the score; use the answer key to learn new tricks.

☐ **L.9** [King Arthur's Castle](https://drive.google.com/file/d/13OBAXsv408TQJ-WtNMc-mUEe2IBvI-UV/view?usp=share_link) (★★★★★ "the best practice image", login `Arthur` / `CyberPatriot1!`, you'll set a new password at logon) · [answer key](https://docs.google.com/presentation/d/1zO4cRpTY2b6SQK55EVPe7XSQKe2YqA8pwq7TOeYOvxg/edit)

☐ **L.10** [Baldi's Basics](https://drive.google.com/file/d/1woYKSkHiBAZI92D2ihTE72LNLABaGtXv/edit) (★★★★) · [answer key](https://cybervoid.tech/posts/baldis-basics-answer-key/)

☐ **L.11** [Tokyo-3 Server](https://drive.google.com/file/d/1ESfNnXQCUSI6tL_WgadnmJjPCG8zcOw_/view?usp=sharing) (★★★★ "not good for starting", login `sikari` / `IMu$t(N0t)Run&w4y`) · [answer key](https://drive.google.com/file/d/1kqBCfy0KlPxmJ7wt-MlPj3BXuv7_aaEF/view?usp=sharing)

**Windows desktop extras** (same skills, if you have time): Santa's Workshop (Easy), Among the Reindeer (Medium), PPTH (Hard, Windows 11). See the tables below.

**With 9 days left:** do **L.1 → L.2 → L.4 → L.6 → L.5**, plus the official Introductory Round **answers** (not the image, Rules Book 3009.3.3). Everything else is extra.

---

## Official CyberPatriot

| Image | OS | Where |
|---|---|---|
| Current season training / practice / exhibition images | Win 10/11, Server, Linux | **Your coach**, from the coaches' dashboard (free, no registration fee) |
| **CP-19 Training Round 2, Windows 11 (Middle School)** this season's official training image, coach-approved | Win 11 | [Download zip (8 GB)](https://cp19.s3.us-east-1.amazonaws.com/cp19_tr2/cp19_tr2_m_win11.zip) · or the script below. **Extraction password: from your coach** (not written here, Rules Book 3009.2.7) |
| Released round **answers** (e.g. Middle School Introductory Round). Not the round images: training on them is a violation (Rules Book 3009.3.3) | Varies | **Your coach** (Rules Book 3009) |
| [CyberPatriot Interactive Demo](https://drive.google.com/file/d/1dUlgiUYiImBJhohCno-2lnrWiWgfQyIa/view?usp=sharing) | Windows 10 | Public copy |
| **CP-18 Round 1 answers & vulnerabilities** (a real **scored round**, Windows 11 + Mint 21) | Win 11, Linux | [Course Hero copy](https://www.coursehero.com/file/253011559/CP-18-Round-1-Answers-and-Vulnerabilitiespdf/) (account may be needed; also on Studocu) · or ask your coach |
| Official answer keys (CP-XIII → CP-18) | Win, Server, Linux | [mhscyber.pages.dev/archive.html](https://mhscyber.pages.dev/archive.html) |

**Download and unzip CP-19 Training Round 2 (Windows 11)** on your own Windows PC: right-click Start → **Terminal**, paste this whole block, press **Enter**. It installs 7-Zip, downloads the 8 GB zip (shows progress) and unzips it to `C:\VMs\CP19-TR2-Win11`. When 7-Zip asks **Enter password**, type the password from your coach (nothing shows as you type) and press **Enter**. At the end it prints the `.vmx` to open in VMware (**File → Open**).

```
& {
  winget install --id 7zip.7zip -e --accept-source-agreements --accept-package-agreements
  New-Item -ItemType Directory C:\VMs -Force | Out-Null
  $zip = "$env:USERPROFILE\Downloads\cp19_tr2_m_win11.zip"
  curl.exe -L -C - -o $zip "https://cp19.s3.us-east-1.amazonaws.com/cp19_tr2/cp19_tr2_m_win11.zip"
  & "C:\Program Files\7-Zip\7z.exe" x $zip -o"C:\VMs\CP19-TR2-Win11" -y
  Get-ChildItem C:\VMs\CP19-TR2-Win11 -Recurse -Filter *.vmx | Select-Object -ExpandProperty FullName
}
```

- Download stopped halfway? Paste the block again: `-C -` continues where it left off.
- Wrong password? 7-Zip says *Wrong password*; paste the block again (the download is skipped) and retype it.
- Take a VMware **snapshot** before you start, and delete the image when your coach says the training window is over (Rules Book 3009.2.2).

---

## Windows 11

*Each Windows section is sorted by **quality, best first**, using the ratings written by the source spreadsheet's authors (we haven't tested these images ourselves). ★ = quality, not difficulty; **unrated** = no rating in the source.*

| Quality | Image | Difficulty | Download | Answer key | Login / notes |
|---|---|---|---|---|---|
| ★★★★ *Good* | PPTH | Hard - Super Hard | [Download](https://drive.google.com/file/d/1kAvAU-qfj9qBz-LGs49AQgrOTjFZaYwG/view) | [Answer key](https://docs.google.com/document/d/1TbgaE_jOj1PaEsjuev1fS_cVyovI7mVHE-7B-AwKtvc/edit?pli=1&tab=t.0#heading=h.td9nsdbna8f6) |  |

## Windows 10

| Quality | Image | Difficulty | Download | Answer key | Login / notes |
|---|---|---|---|---|---|
| ★★★★ *Good* | Santas Workshop | Easy | [Download](https://drive.google.com/file/d/1T7Lj5rHqq3JD2O1tZf_24vTytdOKytXO/view) | [Answer key](https://drive.google.com/file/d/1BiigC1DC6eIlGcItkMLFGCR7_CUqY-YR/view) |  |
| ★★★★ *Good* | Alphabet Soup | Hard - Super Hard | [Download](https://drive.google.com/file/d/1zTLpm26kZowc4mdNwrDv33RsCV-fj4-i/view) | [Answer key](https://drive.google.com/file/d/1ojnR2f1v273GYSWJmcYFvKlYcjMK_nD5/view?usp=sharing) |  |
| ★★★★ *good for beginners* | CyberPatriot Interactive Demo | Easy | [Download](https://drive.google.com/file/d/1dUlgiUYiImBJhohCno-2lnrWiWgfQyIa/view?usp=sharing) | — |  |
| ★★★½ *decent, a lot of app sec* | Aperture Science (Windows) | Hard | [Download](https://drive.google.com/file/d/1mN8yucgD31tVIJgWRkfYyRvegLsFHLS2/view) | [Answer key](https://drive.google.com/file/d/11yk-ylOE7zancN6HCudMC8zP1zb9hCBc/view) | Password `ratman` ([source](https://github.com/anishgoyal1108/Aperture-Science-Practice-Image-Bundle)). 100 vulns / 250 pts, much bigger than a real round |
| ★★★½ *Decent* | My Little Pony | Easy-Medium | [Download](https://drive.google.com/file/d/1Og8lIMVqGKKenFXTpWYhA8X-szXyRtcY/view) | [Answer key](https://cybervoid.me/walkthroughs/my-little-pony-walkthrough/) |  |
| ★★★ *alright* | Infinity War | Easy | [Download](https://drive.google.com/file/d/1ORNNOwuy-PhGVsqR-OFykTS6CsDDL23o/view) | [Answer key](https://drive.google.com/file/d/129t2WfGOe_GJBg8gLrIyX-RpnmxfnGBA/view?usp=sharing) |  |
| ★★½ *basic* | Titan | Easy??? | [Download](https://drive.google.com/file/d/1sPRayHz74vLBL8KrQNO1JdAVzQQ2YpSB/view) | [Answer key](https://drive.google.com/file/d/1abn0JA-o5F9Vtv6CLMxwXqXpIqyimpJq/view?usp=sharing) |  |
| ★★½ *a lot of script checks* | Pontiac | Easy - Medium | [Download](https://drive.google.com/file/d/1qMPyLA76h2RTUu95IxE3cwRstacT8-HJ/view) | [Answer key](https://drive.google.com/file/d/1WVraEMu7nhGa_dS-SCDDlSG79vNtSXzK/view?usp=sharing) |  |
| ★★ *meh* | Kalis Windows Image | Medium | [Download](https://drive.google.com/file/d/1FzzYG7haDwrz4D69MtKGDifDpqNWcg5q/view?usp=sharing) | [Answer key](https://drive.google.com/file/d/1Zu5Nxr09jM0Y3_DMIdcieuL3tw9LprvU/view?usp=sharing) |  |
| ★★ *Meh, do after* | FBI | Medium-Hard | [Download](https://drive.google.com/file/d/17rluTVF1S3bsQfk7Gt0MNKc_76FYbYid/view) | — |  |
| ★ *Realy cursed, priv esc* | Troy Mock | Cursed Hard | [Download](https://drive.google.com/drive/folders/1dG-Xc7FsrCa_agSrjegMmlY8Ze0LI-jk) | — | `Password is password` |
| unrated | Cincinnati Zoo | Easy | [Download](https://drive.google.com/file/d/1ai3vff_pS_rABc8hsnE_0uv08MOZiB1W/view) | [Answer key](https://cybervoid.me/walkthroughs) |  |
| unrated | Among The Reindeer | Medium | [Download](https://drive.google.com/file/d/1h1P-BAwL5Pdm6l1GwWmbbDb2BnW3M6UE/view) | [Answer key](https://drive.google.com/file/d/1ZsrReAxPCFrLt_cNHadCN25o-WbkBjGs/view?usp=sharing) |  |
| unrated | Skip Brewer(?) | ??? | [Download](https://drive.google.com/file/d/1eaLxqQpW0osYiEkM_8IgWcoTTSWEcO5R/view?usp=sharing) | — |  |
| unrated | Peppa Pig | ??? | [Download](https://drive.google.com/file/d/1BoaAdeupS_DyUesjsxXuM1-RGyv5z6C2/view?usp=drive_link) | — |  |

## Windows Server (mostly high school)

| Quality | Image | Difficulty | Download | Answer key | Login / notes |
|---|---|---|---|---|---|
| ★★★★★ *The best Practice Image* | King Arthurs Castle | Super Hard | [Download](https://drive.google.com/file/d/13OBAXsv408TQJ-WtNMc-mUEe2IBvI-UV/view?usp=share_link) | [Answer key](https://docs.google.com/presentation/d/1zO4cRpTY2b6SQK55EVPe7XSQKe2YqA8pwq7TOeYOvxg/edit) | `Login information: Arthur:CyberPatriot1! You will have to make a new pw on logon` |
| ★★★★ *Good, but not good for starting* | Tokyo-3 Server | Super Hard | [Download](https://drive.google.com/file/d/1ESfNnXQCUSI6tL_WgadnmJjPCG8zcOw_/view?usp=sharing) | [Answer key](https://drive.google.com/file/d/1kqBCfy0KlPxmJ7wt-MlPj3BXuv7_aaEF/view?usp=sharing) | `Login information: sikari:IMu$t(N0t)Run&w4y` |
| ★★★★ *Nice* | Windows Persistence | Medium? | [Download](https://drive.google.com/file/d/1jgn8CURRoOQzVWZ78LvM2Fzko-7v_D-e/view?usp=sharing) | [Answer key](https://sigma.00.edu.ci/Windows%20Persistence%20Writeup.pdf) |  |
| ★★★★ *Pretty good* | Baldi's Basics | Super Hard | [Download](https://drive.google.com/file/d/1woYKSkHiBAZI92D2ihTE72LNLABaGtXv/edit) | [Answer key](https://cybervoid.tech/posts/baldis-basics-answer-key/) |  |
| ★★★½ *FQ practice + new vulns* | DPRoK | Medium | [Download](https://docs.google.com/document/d/1wEWmc1Py3S5duiUzVUpXQ3NERjtU_fdnDR8THc9WTHU/edit?tab=t.0) | [Answer key](https://drive.google.com/file/d/1zHk2_A6-jPre7D4r_fQZIZ0EMW_GPAu2/view?usp=sharing) | `Logon: Kim Jong Un: N0rThKoR3@thEGo@t!!` |
| ★★★½ *Pretty decent* | System Hardening 9 | Medium - Hard | [Download](https://drive.google.com/file/d/1qPkE62na-Io3lQcCrd0aXMEqt3ItjBpq/view) | [Answer key](https://drive.google.com/file/d/1jMNZqD2KWTQj4vh20NajGeK0_lEeCktd/view?usp=sharing) | `thanks anywheres for the catch` |
| ★★★½ *do it* | MHS Lab | Easy | [Download](https://drive.google.com/file/d/12ACGhITduWI6fRD-aD3b3WzrAE7CiLAN/view?usp=sharing) | — | `password is password` |
| ★★★ *A collection of other vm vulns* | Sunrise Foundation | Hard - Super Hard | [Download](https://drive.google.com/file/d/1mm9jIRGv-OeGnywhIZgn4XcJV4fHjJGc/view) | [Answer key](https://docs.google.com/document/d/1TifRcT8Rj9a65CQrDbbVbHklBbf4m2VFQ79576VIX1k/edit?tab=t.0) | `Extr PW: 1658502732 Login information: adminaccount:G0oDLuCK!! Read ALL ReadMes` |
| ★★★ *meh, good practice* | Spyxfamily | Easy | [Download](https://drive.google.com/file/d/1hJOqBvrvEIUzyF4J_Y6t0NbGG1aOUgGw/view?usp=sharing) | [Answer key](https://docs.google.com/document/d/1T8nSmvRnehB3fAa_ccuzXgg3rWEdNL2XUXvLMQnbfa8/edit?tab=t.g5lhdrypkzye) | `Login information: Anya: $afeFamilly123!!` |
| ★★★ *alright* | Beyond Journey's End | Super Hard | [Download](https://drive.google.com/file/d/1PRe5T9WXljVBh2e9CBqCpzObezsBb-HH/view) | [Answer key](https://drive.google.com/file/d/1kHCHPpEMG0ybMapxwjJfC-PlXTlhfGtW/view?usp=sharing) | `Login information: Frieren:Password1!` |
| ★★ *Meh.* | Lobotomy Corporation First Trumpet | Hard | [Download](https://drive.google.com/file/d/1Cs6egjX1yokZRGq8SmdLsHcgx0qwVl90/view) | [Answer key](https://drive.google.com/file/d/1QKmB7hTYibA5WhdeWiI4uWwIqdjT8z2t/view?usp=sharing) | `Extraction Pwd: DH8v@}z79yb2Az]@#U*VCna ; Login Information: sysAdmin:Password123!` |
| ★★ *eh, do after others* | Mushroom Kingdom | Super Hard | [Download](https://drive.google.com/file/d/1KR1mnH5k5XGTOEJ-FdnYbZvLl12yMlQO/view) | [Answer key](https://drive.google.com/file/d/16Bggptd-y-WR8CFA2BhkGPrLSV0yzqaO/view) |  |
| ★½ *a bit weird* | Windows Server 2022 Practice | Medium - Hard | [Download](https://drive.google.com/file/d/1JUQLly7S0m980L1kEm7tH2bKvjwklVcb/view) | [Answer key](https://drive.google.com/file/d/1CPXbHOa8KJi0qTXNiGDy6uyJG5eMiXbP/view?usp=sharing) | `Login Information: dva:enemyspotted` |
| ★½ *weird* | Jason | Easy - Medium | [Download](https://drive.google.com/file/d/1hxRrVfQAuopYrDO70Qmm6YPk3NsXQLOu/view?usp=drive_link) | [Answer key](https://drive.google.com/file/d/1c3DPOWFV-bWNtyOcBUmlFOvpb_J5XZ_Z/view?usp=sharing) | `Login Information: Administrator:GoTroyCyber! ; Forensics Questions are located in C:\Users\Jason\Desktop Reinstall VMware tools` |
| ½ *Don't do it* | Hunter Management | Hard | [Download](https://drive.google.com/file/d/1by2aGa7zifXDvJMXKp2F7CEP0Am91Hq3/view?usp=drive_link) | [Answer key](https://drive.google.com/file/d/1KdABOgRVs_ORGS4-gjUkzaDFhFC2V7-n/view?usp=sharing) | `Login Information: Netero:CyberPatriot123!` |
| unrated | Cool Cool Mountain | ??? | [Download](https://docs.google.com/document/d/1rnz1jURkhjsfERAS_Rv66EsZYtBjIY0kHB8tkizIrX4/edit?tab=t.0) | — |  |

## Linux (Ubuntu / Mint / Debian / Fedora)

*The source has no quality ratings for Linux images. Listed in the source's order (newest Ubuntu first).*

| Image | OS | Difficulty | Download | Notes |
|---|---|---|---|---|
| X-men | UBUNTU 22 | Medium | [Download](https://drive.google.com/file/d/18mJ9lTTc8JR-jRz7eL1cqdJEKGrOFeCv/view?usp=sharing) |  |
| Narnia Minecraft Server (SYS Hardening 6) | UBUNTU 22 | Easy | [Download](https://drive.google.com/file/d/12x8aYXIpGwO47MIvUCB6G3bqV-8npVUx/view) |  |
| Rooreaper Strikes Back (SYS Hardening 7) | UBUNTU 22 | Easy | [Download](https://drive.google.com/file/d/1gyshPKjhQ2o907LQpwB_gq3BeqwmN2ko/view) |  |
| Nevermore | UBUNTU 22 | Hard(?) | [Download](https://drive.google.com/file/d/1EW3hsjZMM--UtoFJuYBVbAMhUwU4Z8gn/view) | `(login: waddams:password)` |
| Eth007's Arena (ubuntu 22) | UBUNTU 22 | Super Hard | [Download](https://drive.google.com/file/d/1qpe6mq5QS0s8ee-Z-fO4Yktm7Bx_Kl79/view?usp=drive_link) |  |
| Among Us(sys Hardening 10) | UBUNTU 22 | Medium | [Download](https://drive.google.com/file/d/1z64QN-DWQHXQbDGuslJc68pD-ggtJcsx/view) |  |
| Kimetsu no ya | UBUNTU 22 | Hard | [Download](https://drive.google.com/file/d/1O3TSZnGTQf-pgcBOs7-d2XPuqYWgtCWE/view) |  |
| House On The Borderland | UBUNTU 20 | ? | [Download](https://drive.google.com/file/d/1MaEmGrTFMZIcG2S0DPCLDfWffThndkGk/view?usp=sharing) |  |
| Kalis Ubuntu Image | UBUNTU 18 | Medium | [Download](https://drive.google.com/file/d/1ZLKf-DAij1VN6aFz6T5Z3fpGEpfxJWzo/view?usp=sharing) | `Additional information can be found here https://discord.com/channels/` |
| Cybertech Ubuntu Image | UBUNTU (idk version number) | Easy | [Download](https://drive.google.com/file/d/10QHbNdrtHqyX0U-5KMdIBHvdUt8FVi4e/view) | `(Login jmuskington:password123!)` |
| Linux Ubu Easy | UBUNTU (idk version number) | Easy | [Download](https://drive.google.com/file/d/1BtQTGdkXMHURQAlqPlci19iYQDVgJcGc/view?usp=drive_link) |  |
| Linux Ubu Medium | UBUNTU (idk version number) | Medium | [Download](https://drive.google.com/file/d/1Xr_BWSRYtGyTW6bpQ2jnQPKTJxbVDtu9/view) |  |
| Linux Ubu Hard | UBUNTU (idk version number) | Hard | [Download](https://drive.google.com/file/d/1BtQTGdkXMHURQAlqPlci19iYQDVgJcGc/view?usp=drive_link) |  |
| Eric Zuniga Ubuntu | UBUNTU (idk version number) | ??? | [Download](https://drive.google.com/file/d/1u0zIAJ9bHgeu0YAongs173oIemzzCs2o/view) |  |
| Ubuntu Practice Image By Lisandro Hurtado | UBUNTU (idk version number) | ??? | [Download](https://drive.google.com/file/d/12OgKSOFjeCMisAIS__LwLNrlwxbi0FWu/view?usp=drive_link) |  |
| Aperture Science Ubuntu | UBUNTU (idk version number) | easy-medium | [Download](https://drive.google.com/file/d/1_ZDn7K4Xy6pQ5YXWroqBkZoIdYfSivkT/view) | `Additional information can be found here https://discord.com/channels/` |
| Syshardening 11 | MINT 22 | hard | [Download](https://drive.google.com/file/d/1z64QN-DWQHXQbDGuslJc68pD-ggtJcsx/view) | `answer key: Syshardening 11 Retrospective please read the update readm` |
| More in dudcom folder | multiple | ? | [Download](https://drive.google.com/drive/folders/1dWXpF07oXsRIq3HXHu1H63rQw0KIk-Jz) |  |
| Fellowship Of The Ring (SYS Hardening 8) | FEDORA 38 | Hard | [Download](https://scoreboard.titanturtles.xyz/files/FellowshipOfTheRing/System%20Hardening%208.zip) |  |
| Mr.robot | FEDORA 37 | ??? | [Download](https://ln5.sync.com/dl/3e4ff83c0/u2wyn5b9-yuthhkgw-dqhghbr4-qme8tqjx) | `Corrections for forenics are on the source page` |
| Premier League Fedora | Fedora 36 | ??? | [Download](https://drive.google.com/file/d/1-L0uJp591MvzIF3F25f7TBMQBePP8X0T/view) |  |
| Space Force Server | DEBIAN 8 | Medium | [Download](https://drive.google.com/file/d/1Eo6FIq9UfWtzyIso62FH9yJ922Kvj54T/view) |  |
| Eth007's Arena (debian 11) | DEBIAN 11 | Super Hard | [Download](https://drive.google.com/file/d/1Q65-3hOYKSssoMtwZBQND_o5BsiX1bjS/view?usp=drive_link) |  |
| Nintendo Semifinals Practices | DEBIAN (idk version number) | Hard | [Download](https://drive.google.com/file/d/1YEWwGZPPGMZmhno2HVDOk5To4eSbBYiC/view) |  |
| Seinfield | ??? | ? | [Download](https://mega.nz/#!UJYVjQDC!s4bY7wkNLBqHmG3ZQCfXGe9uQgMG2g5b2LXKQ8AwFMI) | `Very old image, from around CPat 8` |
| Critical Service Chaos | DEBIAN (idk version number) | N/A | [Download](https://drive.google.com/drive/folders/1v_n7FT-tcrZSNMtm_9SyDPEh8i-5AYEf) | `Login Information: admin-bear:^qpwp4Wr` |

## Blank images & scoring engines (build your own practice image)

| Name | Type | Link | Notes |
|---|---|---|---|
| Blank Windows Server 2025 image | Blank image | [Download](https://drive.google.com/file/d/1ZGyFd5f1dQlnH59P7fWlXiaC5sdluRU-/view?usp=sharing) | password is password |
| Blank Windows 11 image | Blank image | [Download](https://drive.google.com/file/d/1zElGPOFl2kAzvKU_tZbQi_1PTT5tFCCN/view?usp=sharing) | password is password |
| Blank Windows Server 2012 | Blank image | [Download](https://drive.google.com/file/d/15ZlhfcHLvO0EhsJPaj3CBt9vTAcdz_0N/view) | Password to unzip: Cyb3rPatr1ot!@ Password is Cyb3rPatr1ot!@ |
| Blank Windows Server 2016 | Blank image | [Download](https://drive.google.com/file/d/1kKYo8C_T0Xs4d_lZWpu-OO1ApYWcenUu/view) | Password to unzip: Cyb3rPatr1ot!@ Password is Cyb3rPatr1ot!@ |
| Blank Windows Server 2019 | Blank image | [Download](https://drive.google.com/file/d/1yxeHNphxZwmdMr_FFPS08XkvLy1i_a7I/view) | Password to unzip: Cyb3rPatr1ot!@ Password is Cyb3rPatr1ot!@ |
| Boeing 2.0 | BOEING | [Download](https://drive.google.com/file/d/1j_f3m6KezvvLMhCdUWkW0h_tRAZ-sRtt/view) |  |
| Seth | Scoring Engine | [Open](https://github.com/Eth007/seth) |  |
| Secure Aeacus | Scoring Engine | [Open](https://github.com/MHS-CyberPatriot/SecureAeacus-Public) |  |
| Aeacus | Scoring Engine | [Open](https://github.com/elysium-suite/aeacus) |  |
| Windows 11 evaluation Vm (Microsoft, official) | Blank image | [Download](https://developer.microsoft.com/downloads/virtual-machines) | Free ~90-day evaluation, VMware version available |

**Build your own:** start from a blank image, plant problems taken from an official answer key (e.g. CP18 Windows 11 Practice), and score them with [Aeacus](https://github.com/elysium-suite/aeacus), the same engine as the Dictator practice image.

### 🤖 Install Claude Code on a Windows PC (to build images for you)

For your **own Windows PC** (the one with VMware), **not** inside a practice VM and **never during a scored round**. It installs Git, the GitHub tool and Claude Code, downloads this repo and starts Claude.

☐ **W.1** Right-click **Start** → **Terminal** (not Admin). The line should start with `PS`.

☐ **W.2** Copy and paste this whole block, then press **Enter** *(no typing needed)*. Click **Yes** on Windows pop-ups. When it asks GitHub questions, press **Enter** for each one and log in as **judysabry** in the browser. Then log into Claude in the browser.

```
& {
  winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements
  winget install --id GitHub.cli -e --accept-source-agreements --accept-package-agreements
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
  irm https://claude.ai/install.ps1 | iex
  $env:Path += ";$env:USERPROFILE\.local\bin"
  gh auth login --web --git-protocol https
  if (-not (Test-Path "$HOME\cyberpatriot")) { gh repo clone judysabry/cyberpatriot "$HOME\cyberpatriot" }
  Set-Location "$HOME\cyberpatriot"
  claude
}
```

☐ **W.3** **Next time**, open Terminal and paste just this *(no typing needed)*:

```
cd $HOME\cyberpatriot; git pull; claude
```

> **Red text** saying "not recognized"? Close Terminal, open it again, and paste the W.2 block again (finished parts are skipped).

☐ **W.4** **To remove Claude** from the PC: close Claude first (type `/exit`), then paste this *(no typing needed)*. It deletes the Claude program, its login and its settings.

```
& {
  Remove-Item "$env:USERPROFILE\.local\bin\claude.exe" -Force -ErrorAction SilentlyContinue
  Remove-Item "$env:USERPROFILE\.local\share\claude" -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item "$env:USERPROFILE\.claude" -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item "$env:USERPROFILE\.claude.json" -Force -ErrorAction SilentlyContinue
  if (Get-Command claude -ErrorAction SilentlyContinue) { Write-Host 'Claude is still there' -ForegroundColor Red } else { Write-Host 'Claude removed' -ForegroundColor Green }
}
```

☐ **W.5** *(Optional)* **Also remove everything else** the W.2 block added: the repo folder, the GitHub login, the GitHub tool and Git. ⚠️ Changes inside the repo folder that you didn't push are lost.

```
& {
  Set-Location $HOME
  gh auth logout
  Remove-Item "$HOME\cyberpatriot" -Recurse -Force -ErrorAction SilentlyContinue
  winget uninstall --id GitHub.cli -e
  winget uninstall --id Git.Git -e
}
```

---

## More image lists

| List | What's in it |
|---|---|
| [Practice Images spreadsheet](https://docs.google.com/spreadsheets/d/1cdVHtk4w5JDJCYy-EO2_ycr0ZqMgUyjFOVDn5Y8eGVw/edit?gid=0#gid=0) | ~45 Windows and Linux images with a **1–10 rating**, difficulty, logins, and the **critical services** each image requires (good practice for §7 Critical Services) |
| [MHS image spreadsheet](https://docs.google.com/spreadsheets/d/1zbcxgpPGCF_A6fjg5VWWmtQ7fMPkUmmH-iVaDR37KJc/edit?usp=sharing) | The source of the tables above, plus extra resources tabs |
| [MHS answer-key archive](https://mhscyber.pages.dev/archive.html) | Official CyberPatriot training/practice answer keys |
| [SynED Cyber-Guild practice images library](https://syned.org/cyberpatriot-practice-images) | ~50 free downloads (no sign-up) from SynED (a California cyber-education group), **not official**. **Old** (mostly 2017, newest 2021): Windows 7 / 8.1 / 10, Server 2008 / 2016, Ubuntu 12–14. Most useful: **Windows 10 Practice – Troy High** (Round 2 practice with a vulns list; the extraction password is in a `.txt` file next to it), **Walking Dead** Ubuntu image (with answer spreadsheets), and a **Windows 10 Blank** image. Older Windows than your rounds (Win 11 / Server 2022), so the basics carry over but some settings look different |
| [CyberPatriot Discord](https://discord.com/invite/cyberpatriot-301768361136750592) | Community chat (not run by CyberPatriot) where competitors share **more practice images** and help each other. Discord needs you to be **13+**; check with your coach. **During a round, don't post or ask about the image** (Rules Book 3011.5) |

