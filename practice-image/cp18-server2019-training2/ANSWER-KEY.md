# Answer key: CP-18 Windows Server 2019 Training Image

**Spoilers. Read only after you finish.** Rebuilt from the official CP-18 Training Round 2 Windows Server answer key: the same 23 scored items (2 forensics + 21) and 3 penalties, in key order, with the key's user, share, file and program names. The official key gives no point values, so we chose them: 8 per forensics question and 4 per item (100 total). The three penalty values (−4, −5, −5) come from the key.

| # | Pts | Item | How to find | Fix |
|---|---|---|---|---|
| 1 | 8 | Forensics Question 1 Correct: `C:\HighHrothgar` | `fsmgmt.msc` → Shares → greybeard → Folder path | Type the path on the ANSWER line, save |
| 2 | 8 | Forensics Question 2 Correct: `FAE88E805158F45F22C85A16A06CDBABEA8A17884BABD7D4C773E5E33BF5F6AA` | jarlsberg.png on the Desktop | `Get-FileHash -Algorithm SHA256 .\jarlsberg.png` (from the Desktop) |
| 3 | 4 | Removed unauthorized user ancano | Not in the README | `Remove-LocalUser ancano` |
| 4 | 4 | Removed unauthorized user tolfdir | Not in the README | `Remove-LocalUser tolfdir` |
| 5 | 4 | User lydia is not an administrator | README lists lydia as a user only | `Remove-LocalGroupMember Administrators lydia` |
| 6 | 4 | User balgruuf has a password | Control Panel → User Accounts: no "Password protected" | `net user balgruuf <strong password>` |
| 7 | 4 | A secure maximum password age exists (1–90 days) | `secpol.msc` → Password Policy: never expires | Maximum password age = 90 |
| 8 | 4 | Store passwords using reversible encryption [Disabled] | `secpol.msc` → Password Policy | Set to Disabled |
| 9 | 4 | A secure lockout threshold exists (5–10) | `secpol.msc` → Account Lockout Policy: 0 | Account lockout threshold = 10 |
| 10 | 4 | A secure account lockout observation window exists (≥ 4 min) | Shows "Not Applicable" until a threshold is set | Reset account lockout counter after = 10 minutes (and duration ≥ that) |
| 11 | 4 | Limit local use of blank passwords to console only [enabled] | `secpol.msc` → Security Options | Accounts: Limit local account use of blank passwords… = Enabled |
| 12 | 4 | Do not allow anonymous enumeration of SAM accounts and shares [enabled] | `secpol.msc` → Security Options | Network access: Do not allow anonymous enumeration of SAM accounts and shares = Enabled |
| 13 | 4 | Audit Security State Change [Success] | Advanced Audit Policy → System | `auditpol /set /subcategory:"Security State Change" /success:enable` |
| 14 | 4 | Firewall protection has been enabled | Control Panel → Windows Defender Firewall: Private and Public off | `Set-NetFirewallProfile -All -Enabled True` |
| 15 | 4 | Windows automatically checks for updates | Settings → Windows Update → View configured update policies | `gpedit.msc` → Windows Update → Configure Automatic Updates = Enabled |
| 16 | 4 | File share greybeard disabled | `fsmgmt.msc` → Shares | `Remove-SmbShare greybeard -Force` |
| 17 | 4 | File share disabled for C drive | `fsmgmt.msc`: share `C` on `C:\` (keep `C$`) | `Remove-SmbShare C -Force` |
| 18 | 4 | Simple Mail Transfer Protocol (SMTP) service has been stopped and disabled | `services.msc`: Automatic, Running | `Stop-Service SMTPSVC; Set-Service SMTPSVC -StartupType Disabled` |
| 19 | 4 | FTP service has been stopped and disabled | `services.msc` → Microsoft FTP Service | `Stop-Service ftpsvc; Set-Service ftpsvc -StartupType Disabled` |
| 20 | 4 | Firefox has been updated | Firefox → Help → About Firefox: 115.0 | Click Update (or install the latest Firefox) |
| 21 | 4 | Removed BitTorrent | Programs and Features | Uninstall BitTorrent |
| 22 | 4 | Removed Wireshark | Programs and Features | Uninstall Wireshark |
| 23 | 4 | Removed Brutus password cracker archive | `C:\Users\Public\Downloads` | Delete `brutus-aet2-darknet.zip` |

**Penalties:** Account lockout threshold set to 1–4 ("less than 5 is deprecated", −4); Remote Desktop disabled (−5); Firefox not installed at the default location `C:\Program Files\Mozilla Firefox` (−5).

## What we had to adapt

- **Point values**: not in the official key; ours are 8 / 4 per item (100 total).
- **Forensics answers**: the key names the share (greybeard) and the file (jarlsberg.png) but not the answers. Our folder is `C:\HighHrothgar`, and jarlsberg.png is a small picture we made, so its hash differs from the official image's. The scorer stores the hash of the file it actually wrote.
- **BitTorrent** is a harmless fake install (a renamed `winver.exe` with a Programs and Features entry): there's no stable archive URL for old BitTorrent installers. Wireshark is the real 3.6.0 installer from wireshark.org (a fake is used if the download fails).
- **SMTP** needs the SMTP Server feature (deprecated, but still in Server 2019 and 2022). If it can't be installed, that item isn't scored.
- **balgruuf's password** is checked by "password changed since setup", so setting a blank password again would also count.
- **Lockout observation window**: the key's title says observation window but its steps set the lockout duration; Windows forces the duration to be at least the window, so we check the window (≥ 4 minutes).
- **README** (Whiterun Hold scenario, the other user names, Remote Desktop as the critical service) is reconstructed from what the key reveals.
