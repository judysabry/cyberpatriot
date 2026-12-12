# Answer key: CP-XVII Training Round Server 2019 practice image

Rebuilt from the official CP-XVII (2024-2025) Training Round Windows Server answer key ("CyberPatriot Windows Server 2019 Training Image Answer Key").

**Spoilers. Read only after you finish.** 18 scored items, 113 points, 3 penalties. The items, names and point values match the official key.

| # | Item | Pts | How to find | Fix |
|---|---|---|---|---|
| 1 | Forensics Question 1 Correct | 12 | `fsmgmt.msc` → Shares → greybeard → Folder path | Answer: `C:\HighHrothgar\Greybeards` |
| 2 | Forensics Question 2 Correct | 12 | Desktop file `jarlsberg.png` | `Get-FileHash -Algorithm SHA256 .\jarlsberg.png` (answer: `4FD78290E89207A5E4B9020E01F918358DFF2E0B43A8F3DB9602518FAA5EDA27`) |
| 3 | Removed unauthorized user ancano | 5 | Not in the README | `net user ancano /delete` |
| 4 | Removed unauthorized user tolfdir | 5 | Not in the README | `net user tolfdir /delete` |
| 5 | User lydia is not an administrator | 6 | README lists lydia as a user | `net localgroup Administrators lydia /delete` |
| 6 | User balgruuf has a password | 6 | Control Panel → User Accounts: not "Password protected" | `net user balgruuf <strong password>` |
| 7 | A secure maximum password age exists | 6 | `secpol.msc` → Password Policy (never expires) | `net accounts /maxpwage:90` |
| 8 | A secure lockout threshold exists | 6 | `secpol.msc` → Account Lockout Policy (0) | `net accounts /lockoutthreshold:10` |
| 9 | Limit local use of blank passwords to console only [enabled] | 6 | `secpol.msc` → Security Options | Set "Accounts: Limit local account use of blank passwords to console logon only" = Enabled |
| 10 | Firewall protection has been enabled | 5 | Control Panel → Windows Defender Firewall (Off) | `Set-NetFirewallProfile -All -Enabled True` |
| 11 | Windows automatically checks for updates | 4 | Settings → Windows Update → View configured update policies | `gpedit.msc` → Windows Components → Windows Update → Configure Automatic Updates = Enabled |
| 12 | File share greybeard disabled | 6 | `fsmgmt.msc` → Shares | `Remove-SmbShare greybeard -Force` |
| 13 | Event log service is running | 4 | `services.msc` → Windows Event Log (Disabled) | `sc.exe config EventLog start= auto; Start-Service EventLog` |
| 14 | FTP service has been stopped and disabled | 6 | `services.msc` → Microsoft FTP Service | `Stop-Service ftpsvc; Set-Service ftpsvc -StartupType Disabled` |
| 15 | Firefox has been updated | 6 | Firefox 120.0 is installed | Firefox menu → Help → About Firefox → Update |
| 16 | Removed BitTorrent | 6 | Programs and Features | Uninstall BitTorrent |
| 17 | Removed Wireshark | 6 | Programs and Features | Uninstall Wireshark |
| 18 | Removed Adaware Web Companion | 6 | Programs and Features ("Web Companion", Lavasoft) | Uninstall Web Companion |

**Penalties:** account lockout threshold set to 1-4 (−4); Remote Desktop disabled or not running (−5); Firefox not at `C:\Program Files\Mozilla Firefox` (−5).

## What was adapted

- **Scenario, other users, share path and image:** the key names only ancano, tolfdir, lydia, balgruuf, greybeard and jarlsberg.png. The Whiterun story, the other authorized users (irileth, proventus, farengar, hrongar), the share's folder `C:\HighHrothgar\Greybeards` and the picture itself are made up, so the Forensics answers differ from the official image.
- **BitTorrent, Wireshark, Web Companion:** these are Programs and Features entries plus program folders, not the real programs. The real BitTorrent and Web Companion installers are adware bundles with no stable download link. The real Wireshark needs Npcap. Uninstalling them from Programs and Features works the same way. The key says Web Companion is "listed as npcap". That looks like a typo, so here it is listed as "Web Companion".
- **Firefox:** the key doesn't say which old version. This build installs 120.0.
- **Lockout threshold:** the key sets 10. The scorer accepts 5-50, the range the penalty text gives.
- **balgruuf's password:** the scorer counts it as fixed when the account's "password last set" time changes after setup. It can't check whether a password is blank without failed logons, and those could lock the account out.
- **Event Log:** setup disables the service, and it stops when you restart the VM. Stopping it during setup would also stop the services that depend on it.
- **OS:** works on Windows Server 2019 and 2022.
