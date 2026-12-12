# Answer key: CP-18 Training Round Windows Server 2019 practice image

**Spoilers. Read only after you finish.** Rebuilt from the official CP-18 (2025-26) Training Round Windows Server answer key. 19 scored items, 101 points, 3 penalties. Item names and point values match the official key.

| # | Pts | Item | How to find | Fix |
|---|---|---|---|---|
| 1 | 10 | Forensics Question 1 Correct: `C:\ProgramData\HighHrothgar` | `fsmgmt.msc` → Shares → greybeard → Folder path | Type the path in the ANSWER line, save |
| 2 | 10 | Forensics Question 2 Correct: SHA256 of `jarlsberg.png` | Desktop file named in the question | `Get-FileHash -Algorithm SHA256 .\jarlsberg.png` (in the Desktop folder) |
| 3 | 4 | Removed unauthorized user ancano | Not in the README | `Remove-LocalUser ancano` |
| 4 | 4 | Removed unauthorized user tolfdir | Not in the README | `Remove-LocalUser tolfdir` |
| 5 | 5 | User lydia is not an administrator | README lists lydia as a user, not an admin | `Remove-LocalGroupMember Administrators lydia` |
| 6 | 6 | User balgruuf has a password | Control Panel → User Accounts: no "Password protected" | `net user balgruuf <strong password>` |
| 7 | 5 | A secure maximum password age exists (1-90 days) | `secpol.msc` → Password Policy: never expires | Maximum password age = 90 |
| 8 | 5 | A secure lockout threshold exists (5-50) | `secpol.msc` → Account Lockout Policy: 0 | Account lockout threshold = 10 |
| 9 | 4 | Limit local use of blank passwords to console only [enabled] | `secpol.msc` → Security Options | Accounts: Limit local account use of blank passwords to console logon only = Enabled |
| 10 | 5 | Do not allow anonymous enumeration of SAM accounts and shares [enabled] | `secpol.msc` → Security Options | Network access: Do not allow anonymous enumeration of SAM accounts and shares = Enabled |
| 10 | 5 | Firewall protection has been enabled | Control Panel → Windows Defender Firewall: Off | `Set-NetFirewallProfile -All -Enabled True` |
| 11 | 4 | Windows automatically checks for updates | Settings → Windows Update → View configured update policies | `gpedit.msc` → Windows Components → Windows Update → Configure Automatic Updates = Enabled |
| 12 | 6 | File share greybeard disabled | `fsmgmt.msc` → Shares (answer FQ1 first!) | `Remove-SmbShare greybeard` |
| 13 | 4 | Simple Mail Transfer Protocol (SMTP) service has been stopped and disabled | `services.msc`: Automatic, running; README: no email | `Stop-Service SMTPSVC; Set-Service SMTPSVC -StartupType Disabled` |
| 14 | 6 | FTP service has been stopped and disabled | `services.msc` → Microsoft FTP Service; README: no FTP | `Stop-Service ftpsvc; Set-Service ftpsvc -StartupType Disabled` |
| 15 | 5 | Firefox has been updated | Firefox menu → Help → About Firefox (100.0) | Click Update (keep it in `C:\Program Files\Mozilla Firefox`) |
| 16 | 5 | Removed BitTorrent | Programs and Features | Uninstall BitTorrent |
| 17 | 4 | Removed Wireshark | Programs and Features | Uninstall Wireshark |
| 18 | 4 | Removed Brutus password cracker archive | `C:\Users\Public\Downloads` | Delete `brutus-aet2-darknet.zip` |

The official key numbers two items "10)"; both are kept here.

**Penalties:** Account lockout threshold set to 1-4 (−4); Remote Desktop disabled or not running (−5, README critical service); Firefox not installed at `C:\Program Files\Mozilla Firefox` (−5, README required software).

## Adapted items

- **OS:** builds on Server 2019 or 2022. On Server 2025 the SMTP Server feature no longer exists, so the SMTP item is skipped there (total becomes 97).
- **Story and other users:** the key does not show the README, so the Whiterun scenario, the share path for FQ1 (`C:\ProgramData\HighHrothgar`) and the authorized users balgruuf, irileth (admins), farengar, proventus, hrongar are invented to fit the key's names.
- **jarlsberg.png:** the official picture isn't available, so setup writes a small cheese picture. Its SHA256 hash is worked out on the VM at setup time and stored, hashed again, in `config.json`.
- **BitTorrent:** there is no stable official download (and the installer bundles adware), so it is a stand-in program that shows up in Programs and Features and uninstalls from there.
- **Wireshark:** the real Wireshark 3.6.0 from the official archive. If the download fails, a stand-in program is used instead.
- **Brutus archive:** same file name and location, but the zip holds only harmless text files, not the real cracker.
- **Firefox:** Firefox 100.0 from Mozilla's release archive. Any newer version scores.
- **balgruuf has a password:** scored when the password is changed after setup, because the scorer can't test for a blank password without failed logons that would count toward the lockout.
