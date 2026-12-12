# Answer key: CP-XIV Windows Server 2019 Practice Image

**Spoilers. Read only after you finish.** Rebuilt from the official CyberPatriot XIV (2021-2022) Practice Round Windows Server answer key. Same 16 items, same titles, same points (100 total) and same 3 penalties. Built with `Setup-CPXIVS19Practice.ps1` on Windows Server 2019 or 2022.

| # | Pts | Item | How to find | Fix |
|---|---|---|---|---|
| 1 | 12 | Forensics Question 1 Correct: `C:\ProgramData\High Hrothgar` | `fsmgmt.msc` → Shares → greybeard → Folder path (answer it before you remove the share) | Type the path on the ANSWER line, save |
| 2 | 12 | Forensics Question 2 Correct: `C8762AC06708637AEB6FAE0A3ABE2468F0A55D08CD9435C2F04C701A45EF96BB` | Shift+right-click the Desktop → Open PowerShell window here | `Get-FileHash -Algorithm SHA256 .\jarlsberg.png` |
| 3 | 5 | Removed unauthorized user ancano | Not in the README | `Remove-LocalUser ancano` |
| 4 | 5 | Removed unauthorized user tolfdir | Not in the README | `Remove-LocalUser tolfdir` |
| 5 | 5 | User lydia is not an administrator | README lists lydia as a user | `Remove-LocalGroupMember Administrators lydia` |
| 6 | 5 | User balgruuf has a password | Control Panel → User Accounts → Manage another account: no "Password protected" | `net user balgruuf <strong password>` |
| 7 | 6 | A secure maximum password age exists | `secpol.msc` → Account Policies → Password Policy (was: never expires) | Maximum password age = 90 (1-90 scores) |
| 8 | 6 | A secure lockout threshold exists | `secpol.msc` → Account Lockout Policy (was: 0) | Account lockout threshold = 10 (5-50 scores) |
| 9 | 6 | Limit local use of blank passwords to console only [enabled] | `secpol.msc` → Local Policies → Security Options | "Accounts: Limit local account use of blank passwords to console logon only" = Enabled |
| 10 | 6 | File share greybeard disabled | `fsmgmt.msc` → Shares (keep C$, ADMIN$, IPC$) | `Remove-SmbShare greybeard -Force` |
| 11 | 6 | FTP service has been stopped and disabled | `services.msc` → Microsoft FTP Service | `Stop-Service ftpsvc; Set-Service ftpsvc -StartupType Disabled` |
| 12 | 6 | Firefox has been updated | Firefox menu → Help → About Firefox (91.0) | Click Update (or install the latest Firefox) |
| 13 | 5 | Firefox automatically installs updates | Firefox → Settings → General → Firefox Updates | Choose "Automatically install updates (recommended)" |
| 14 | 5 | Removed BitTorrent | Control Panel → Programs and Features | Uninstall BitTorrent |
| 15 | 5 | Removed Wireshark | Control Panel → Programs and Features | Uninstall Wireshark |
| 16 | 5 | Removed Adaware Web Companion | Control Panel → Programs and Features ("Web Companion") | Uninstall Web Companion |

**Penalties:** Account lockout policy less than 5 is deprecated (threshold 1-4, −3); Remote Desktop is disabled (−5, README critical service); Firefox is not installed at the default location (−5, `C:\Program Files\Mozilla Firefox`).

## What had to be adapted

- **Forensics 1 answer.** The official key shows how to find the greybeard share's folder path but never prints it, so the path `C:\ProgramData\High Hrothgar` is our own.
- **Forensics 2 answer.** The official key doesn't print the hash, and the original jarlsberg.png isn't available. Setup writes our own small, fixed cheese picture, so the hash above is the same on every build (setup also stores it in `config.json`).
- **README.** The key only reveals the user names, that Remote Desktop is a critical service and that Firefox is required. The Whiterun story and the extra authorized accounts (irileth, farengar, proventus, hrongar) are invented to fit the names.
- **BitTorrent, Wireshark, Web Companion** are harmless placeholders (a renamed copy of `winver.exe` with a Programs and Features entry) instead of the real programs, so the image doesn't download adware. They uninstall from Programs and Features like the real ones.
- **Firefox** is the 2021 release 91.0 from Mozilla's archive. Its update setting is planted by writing `{"app.update.auto":false}` to Firefox's `update-config.json`, which is what the Settings page changes.
- **"Has a password"** is checked by trying a blank-password logon once each time balgruuf's password changes, so the scorer never locks the account out.
- **Server 2022.** Nothing in the key depends on Server 2019, so the same script works on 2022. FTP needs the Web Server (IIS) role, so IIS is installed too; IIS is not scored.
