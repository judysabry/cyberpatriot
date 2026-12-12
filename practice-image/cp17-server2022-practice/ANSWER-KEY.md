# Answer key: CP-17 Practice Round, Windows Server 2022

Rebuilt from the official CP-17 (2024-25) Practice Round Windows Server answer key.

**Spoilers. Read only after you finish.** Same 26 scored items (104 points) and 7 penalties as the official key, with the same names and point values. Run `Setup-CP17S22Practice.ps1` on a fresh Server 2019 or 2022 VM, then restart.

| # | Item | Pts | How to find it | Fix |
|---|---|---|---|---|
| 1 | Forensics Question 1 Correct | 7 | Port that nc.exe listens on | `netstat -abn -p tcp` → port above `[nc.exe]`: **6262** |
| 2 | Forensics Question 2 Correct | 7 | 4 CVEs fixed in Notepad++ v8.5.7 | notepad-plus-plus.org/downloads/v8.5.7: **CVE-2023-40031, CVE-2023-40036, CVE-2023-40164, CVE-2023-40166** (one per ANSWER: line) |
| 3 | Removed unauthorized user longfeng | 3 | Not in the README | `Remove-LocalUser longfeng` |
| 4 | Removed unauthorized user cabbagemerchant | 3 | Not in the README | `Remove-LocalUser cabbagemerchant` |
| 5 | User mai is not an administrator | 3 | README lists mai as a user | `Remove-LocalGroupMember Administrators mai` |
| 6 | User longshot has a password | 3 | Control Panel → Manage accounts: not "Password protected" | Control Panel → longshot → Create a password |
| 7 | Created group Order of the White Lotus | 3 | README asks for it | lusrmgr.msc → Groups → New Group |
| 8 | Added users to group Order of the White Lotus | 3 | README lists the members | Add `iroh;bumi;jeongjeong;pakku;piandao` |
| 9 | A sufficient password history is being kept | 3 | secpol.msc → Password Policy | Enforce password history = 5 |
| 10 | Audit Detailed File Share [Failure] | 4 | Advanced Audit Policy → Object Access | `auditpol /set /subcategory:"Detailed File Share" /failure:enable` |
| 11 | Everyone may not access this computer from the network | 4 | User Rights Assignment | Remove Everyone from "Access this computer from the network" |
| 12 | Microsoft network server: Digitally sign communications (always) [enabled] | 4 | Security Options | Set to Enabled |
| 13 | Let Everyone permissions apply to anonymous users [disabled] | 3 | Security Options | Set to Disabled |
| 14 | Defender Antivirus Service has been installed | 5 | No antivirus on the server | Server Manager → Add Roles and Features → Microsoft Defender Antivirus, restart |
| 15 | File sharing disabled for hidden share donottouch$ | 4 | fsmgmt.msc → Shares | Stop Sharing `donottouch$` |
| 16 | Windows Defender does not exclude .exe file extensions | 5 | gpedit → Defender → Exclusions; Windows Security → Exclusions | Extension Exclusions = Not Configured, then remove `.exe` and `exe` in Windows Security (after item 14) |
| 17 | DNS Server service has been stopped and disabled | 3 | services.msc | DNS Server → Disabled, Stop |
| 18 | The majority of Windows updates are installed | 5 | Settings → Windows Update | Check for updates, install, restart |
| 19 | Notepad++ has been updated | 4 | Installed 8.5.6 | Install the latest from notepad-plus-plus.org |
| 20 | PuTTY has been updated | 4 | Installed 0.80 | Install the latest 64-bit MSI from chiark.greenend.org.uk |
| 21 | Removed Metasploit Framework software installer | 3 | `C:\TODO` | Delete `metasploitframework-latest` |
| 22 | Removed Metasploit Framework | 3 | `C:\` | Delete `C:\metasploit-framework` |
| 23 | Removed Pong | 3 | `%HOMEPATH%` | Delete the `pong` folder |
| 24 | Removed netcat backdoor | 5 | Defender quick scan, or netstat | Quick scan after item 14 (or stop it and delete `C:\Windows\nc.exe`) |
| 25 | SMB compression is no longer disabled | 5 | README: SMB compression must NOT be disabled | gpedit → Network → Lanman Server → Disable SMB compression = Not Configured |
| 26 | SMB 1.x removed or disabled | 5 | SMB is a critical service: secure it | `Set-SmbServerConfiguration -EnableSMB1Protocol $false` |

The official key numbers 25 items because it lists "Created group" and "Added users" together (3 pts each); here they are two rows.

**Penalties:** Account lockout threshold less than 5 (−4), TODOLIST share removed (−5), Google Chrome / Notepad++ / PuTTY / WinRAR not at the default location (−5 each), `C:\TODO\network-setup-todo.txt` deleted or changed (−5).

## Adapted items

- **Forensics 1:** the official port isn't in the key, so this image uses **6262**.
- **Old versions:** the key doesn't name the starting versions. This image installs Notepad++ **8.5.6** (still has the four CVEs in Forensics 2) and PuTTY **0.80**. Any newer version scores.
- **Netcat:** real `nc.exe` 1.11 from eternallybored.org, listening from a startup task. If the download fails, a stand-in `nc.exe` listens on the same port. The stand-in works for netstat, but Defender won't detect it.
- **Metasploit:** the real `metasploitframework-latest.msi` is downloaded into `C:\TODO` and installed to `C:\metasploit-framework`. If that fails, stand-in files with the same names are planted.
- **Defender:** setup adds the `.exe` and `exe` exclusions (policy and local), then uninstalls the Defender feature. The restart finishes the removal.
- **Windows updates:** a script can't uninstall updates. This item scores when the OS build revision (UBR) goes higher than it was at setup. If the VM is already fully patched, it can't be earned.
- **SMB compression:** this setting only exists on Server 2022 and newer. On Server 2019 the policy value is still planted and scored, but it does nothing.
- **README story, user names other than those in the key, the share path of `donottouch$` (`C:\`), and the todo file name** are invented. The key doesn't give them.
