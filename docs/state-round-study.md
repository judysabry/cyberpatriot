# How to Study for the State Round (Middle School, Windows Server focus)

[← All resources](index.md)

**State Round: December 10–13, 2026** (confirm your team's time with your coach). You get **one continuous 4-hour block** that starts when you power on the first image and can't be paused. **Cisco counts inside the same 4 hours** (Rules Book 3003.2). It's an **elimination round**: the top 60% of teams (Introductory + State scores combined) go on to Semifinals. Tick the boxes as you go; your progress is saved.

> **Nobody knows the exact problems in advance.** The image and answers are secret until the round ends, and looking for leaked answers can get your team disqualified. What you *can* do is get fast and thorough at the kinds of problems that are always scored. That's this plan.

---

## 1. What a Middle School State Round looks like

### Last year: official CP-18 Middle School State Round, **Windows Server 2022** (your OS)

**3 forensics questions + 28 scored items.** The closest guide you have to your round:

| Category | Items | Checklist |
|---|---|---|
| **User Auditing** (users, admins, groups, passwords) | **6** | [§3](windows-checklist.md#3-users--groups), [§5](windows-checklist.md#5-passwords-after-the-policy-so-new-passwords-follow-it) |
| **Local Policy** (audit, user rights, security options, UAC) | **5** | [§4](windows-checklist.md#4-security-policy-password-lockout-audit-rights-options) |
| **Application Security** (IIS, file sharing, RDP, FTP settings) | **4** | [§7](windows-checklist.md#7-critical-services-decide-what-the-readme-requires-before-disabling-anything), [§13](windows-checklist.md#13-windows-server-2019--2022-server-images-only) |
| **Account Policy** (password, lockout) | 2 | [§4.1](windows-checklist.md#4-security-policy-password-lockout-audit-rights-options) |
| **Prohibited Files** (media, sensitive files, hacking archives) | 2 | [§12](windows-checklist.md#12-files) |
| **Unwanted Software** (games, hacking tools, remote tools) | 2 | [§10](windows-checklist.md#10-software--app-updates-remove-bad-apps-first-then-update-the-rest) |
| Uncategorized OS settings (Remote Assistance, shares, RDP) | 2 | [§9](windows-checklist.md#9-shares--remote-access) |
| Application Updates · Defensive Countermeasures · Malware · Service Auditing · OS Updates | 1 each | [§10](windows-checklist.md#10-software--app-updates-remove-bad-apps-first-then-update-the-rest) · [§2](windows-checklist.md#2-network-firewall--windows-update-start-early), [§6](windows-checklist.md#6-windows-defender) · [§11](windows-checklist.md#11-backdoors--persistence) · [§8](windows-checklist.md#8-services--features) · [§2](windows-checklist.md#2-network-firewall--windows-update-start-early) |

**What it tells you:**
- **User Auditing + Local Policy = 11 of 28 items (about 40%).** Do §3, §4 and §5 early and carefully.
- **Application Security (4)** is the Server part: keep required services (IIS, file sharing, RDP) running **and** secure them. Breaking one costs points (§7).
- Malware, Service Auditing and OS Updates are **1 item each**: worth doing, but not first.
- **Practice it:** our ["Lakeside Robotics League Server" image](practice-images.md) has exactly these categories and counts, with a scoring report.

### Older reference

Official **CP-XVI Middle School State Round** category list (December 2023):

| Image | Forensics | Scored items | Biggest categories |
|---|---|---|---|
| **Windows 10** | 2 | **23** | User Auditing **6** · Local Policy **3** · Account Policy 2 · Unwanted Software 2 |
| Windows Server 2022 | 3 | 30 | Application Security **6** · User Auditing 4 · Local Policy 3 |
| Ubuntu 20 | 2 | 28 | Unwanted Software 3 · Account Policy 3 · Application Security 3 · Local Policy 3 |

**Windows image, item by item** (where to practice it):

| Category | Items | Checklist |
|---|---|---|
| **User Auditing** (users, admins, groups) | **6** | [§3](windows-checklist.md#3-users--groups), [§5](windows-checklist.md#5-passwords-after-the-policy-so-new-passwords-follow-it) |
| **Local Policy** (audit, user rights, security options, UAC) | **3** | [§4](windows-checklist.md#4-security-policy-password-lockout-audit-rights-options) |
| **Account Policy** (password, lockout) | 2 | [§4.1](windows-checklist.md#4-security-policy-password-lockout-audit-rights-options) |
| **Unwanted Software** (games, hacking tools, servers) | 2 | [§10](windows-checklist.md#10-software--app-updates-remove-bad-apps-first-then-update-the-rest) |
| Application Security, Application Updates | 1 + 1 | [§7](windows-checklist.md#7-critical-services-decide-what-the-readme-requires-before-disabling-anything), [§10](windows-checklist.md#10-software--app-updates-remove-bad-apps-first-then-update-the-rest) |
| Defensive Countermeasures (firewall, antivirus) | 1 | [§2](windows-checklist.md#2-network-firewall--windows-update-start-early), [§6](windows-checklist.md#6-windows-defender) |
| **Malware** (backdoors, remote tools) | 1 | [§11](windows-checklist.md#11-backdoors--persistence) |
| **Prohibited Files** (media, archives, sensitive files) | 1 | [§12](windows-checklist.md#12-files) |
| OS Updates, Service Auditing, Uncategorized OS settings | 1 each | [§2](windows-checklist.md#2-network-firewall--windows-update-start-early), [§8](windows-checklist.md#8-services--features), [§9](windows-checklist.md#9-shares--remote-access) |

**Lessons:**
- **User Auditing is about a quarter of the points.** Read the README's user list very carefully.
- State rounds add **Malware** and **Prohibited Files**, which earlier rounds often skip. Don't skip §11 and §12.
- Both Middle School State Rounds (CP-XVI and CP-18) included **Windows Server 2022**: use §7 (critical services) and §13.
- The official **CP-18 Round 1** (Windows 11) had 2 forensics + 20 items, also with User Auditing as the biggest category (7). **CP-18 Round 2** (Windows 11) had 2 forensics + 18 items, again User Auditing first (6).

---

## 2. Skills to master (aim: each one fast, without looking things up)

☐ **2.1** **Users:** delete a user, create a user, remove admin rights, add/remove a user from a group (especially **Remote Desktop Users**). *Target: all user changes in 10 minutes.* [§3](windows-checklist.md#3-users--groups)

☐ **2.2** **Passwords:** set strong passwords with `net user`, make passwords expire, find users with no password. [§5](windows-checklist.md#5-passwords-after-the-policy-so-new-passwords-follow-it)

☐ **2.3** **Policies:** apply the password/lockout/user-rights block, turn on all auditing, set security options and UAC, then **check** with 4.2. [§4](windows-checklist.md#4-security-policy-password-lockout-audit-rights-options)

☐ **2.4** **Firewall + Defender:** firewall on, find bad inbound rules, Defender on, remove bad exclusions, SmartScreen, Tamper Protection **last**. [§2](windows-checklist.md#2-network-firewall--windows-update-start-early), [§6](windows-checklist.md#6-windows-defender)

☐ **2.5** **Services:** decide keep/stop with the README, stop FTP/Remote Registry/etc. with the service picker, start Event Log/DHCP. [§7](windows-checklist.md#7-critical-services-decide-what-the-readme-requires-before-disabling-anything), [§8](windows-checklist.md#8-services--features)

☐ **2.6** **Software:** find and uninstall hacking tools, games and junk; update Firefox/Chrome/Notepad++ (with and without winget). [§10](windows-checklist.md#10-software--app-updates-remove-bad-apps-first-then-update-the-rest)

☐ **2.7** **Backdoors (Malware):** listening ports → program, netcat, scheduled tasks, Run keys, Sticky Keys. [§11](windows-checklist.md#11-backdoors--persistence)

☐ **2.8** **Prohibited files:** find MP3/MP4 files, hacking-tool archives, files with passwords or credit card numbers (hidden ones too, with `-Force`). [§12](windows-checklist.md#12-files)

☐ **2.9** **Shares + Remote:** remove unauthorized shares (name with `$`), RDP on/off and NLA, Remote Assistance off. [§9](windows-checklist.md#9-shares--remote-access)

☐ **2.10** **Updates:** start Windows Update early, auto-updates on. [§2](windows-checklist.md#2-network-firewall--windows-update-start-early)

☐ **2.11** **Forensics:** decode (Base64, Hex, Caesar, Vigenère, Playfair), hash a file, file owner/dates, hidden files, group members, who installed software. [Forensics guide](forensics-guide.md), [Encryption guide](encryption-guide.md), [Audit page](audit.md)

---

## 3. Day-by-day plan (Nov 30 → Dec 9)

☐ **3.1** **Day 1: Learn the categories.** Read §1 of this page and the official training [Unit 5](https://users.wpi.edu/~ataricco/cp/Documents/Unit5-MicrosoftWindowsSecurityTools.pdf) (Windows security tools).

☐ **3.2** **Day 2: Forensics.** Run the [Forensics Practice Lab](forensics-lab.md) (all 13) with a **20-minute timer**. Check answers, clean up.

☐ **3.3** **Day 3: Official keys.** Read the **CP18 Windows 11 Practice**, **Training 2** and **CP-18 Round 1** keys (in `training/answer-keys/`). For each item, find its checklist step and ask: *would I have found it?*

☐ **3.4** **Day 4: Image #1 (Windows 11).** Redo the **Dictator** image from scratch with a **2-hour timer**, following the [Windows Checklist](windows-checklist.md) with **⭐ Scored only** first.

☐ **3.5** **Day 5: Review Day 4.** Compare with its answer key, write down every item you missed and why, then re-read those checklist steps. Read [Unit 6](https://users.wpi.edu/~ataricco/cp/Documents/Unit6-MicrosoftWindowsSecurityConfiguration.pdf).

☐ **3.6** **Day 6: Image #2.** **Among the Reindeer** (Windows 10, medium) from [Practice Images](practice-images.md), **2-hour timer**, then check its key.

☐ **3.7** **Day 7: Introductory Round.** Work the **CP-19 Middle School Introductory Round** Windows 11 image and answers from your coach (the closest thing to State). If you don't have them, do **PPTH** (Windows 11, hard) instead.

☐ **3.8** **Day 8: Weak spots.** Re-practice your missed items from Days 4–7. Run the Forensics Lab again (aim: under 15 minutes). If time: a Server practice image (e.g. MHS Lab or SpyxFamily, both easy).

☐ **3.9** **Day 9: Full mock round with your team.** A fresh image, a **4-hour timer** (Cisco included), roles split (see §5), README first, forensics first. Practice Cisco (NetAcad quiz + Packet Tracer) if your team covers it.

☐ **3.10** **Day 10 (Dec 9): Light review + setup.** Read the checklist once with ⭐ Scored only, check your computer (§4), rest.

---

## 4. Before the round: setup checklist

☐ **4.1** **VMware works** on the computer you'll use, and you know how to send **Ctrl+Alt+Del** (Workstation: **Ctrl+Alt+Insert**; Fusion: Virtual Machine → Send Ctrl-Alt-Del).

☐ **4.2** **Internet works** and isn't blocked by a school filter (ports 80/443). Have a **phone hotspot** ready as a backup.

☐ **4.3** **Free disk space** for the image (tens of GB) and **7-Zip** to extract it.

☐ **4.4** **Know your printed/handwritten notes.** In the round you can use your team's own notes and free public websites (Microsoft docs, CyberChef, dcode), **not** AI tools or AI-written scripts (Rules Book 3010).

☐ **4.5** **Agree on team roles** (§5) and who reads the README aloud.

---

## 5. Competition-day routine (Windows image)

☐ **5.1** **README** (5–10 min): write down authorized users/admins, groups, required services and software, prohibited files.

☐ **5.2** **Forensics questions first** (before changing anything). Save each answer.

☐ **5.3** **§2:** internet check, firewall on, **start Windows Update**.

☐ **5.4** **§3 Users & Groups** carefully (biggest category), then **§4 Policy** → **§5 Passwords**.

☐ **5.5** **§6 Defender** (Tamper Protection last) → **§7 Critical services** → **§8 Services**.

☐ **5.6** **§9 Shares/RDP** → **§10 Software + updates** → **§11 Backdoors** → **§12 Files**.

☐ **5.7** **Check the scoring report** every few changes. Points went down? Undo the last change. Use the categories table at the end of the checklist to see where missing points are.

☐ **5.8** **Before any restart:** write down a login you can **type** by hand.

**Team roles (2–3 people per image):**

| Person | Focus |
|---|---|
| A | README, forensics, users & groups, passwords |
| B | Policies, Defender, firewall, services |
| C (if any) | Software, updates, backdoors, files, shares |

---

## 6. Resources

| What | Where |
|---|---|
| Windows Checklist (⭐ = officially scored) | [windows-checklist.md](windows-checklist.md) |
| Forensics guide, Encryption guide, Forensics Lab | [forensics-guide.md](forensics-guide.md) · [encryption-guide.md](encryption-guide.md) · [forensics-lab.md](forensics-lab.md) |
| Audit & Lookup (find anything fast) | [audit.md](audit.md) |
| Practice images (+ logins, answer keys) and the **Easy → Super Hard ladder** | [practice-images.md](practice-images.md#-practice-ladder-easy--medium--hard--super-hard-windows-server) |
| Official training units 5–6 (Windows) | [Unit 5](https://users.wpi.edu/~ataricco/cp/Documents/Unit5-MicrosoftWindowsSecurityTools.pdf) · [Unit 6](https://users.wpi.edu/~ataricco/cp/Documents/Unit6-MicrosoftWindowsSecurityConfiguration.pdf) |
| Official answer keys (37 local files) | `training/answer-keys/` (see `INDEX.md`) |
| **Ask your coach for** | CP-19 Middle School Introductory Round answers + image, CP-19 training/practice images |
