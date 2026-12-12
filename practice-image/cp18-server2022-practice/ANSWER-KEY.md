# Answer key: CP-18 Windows Server 2022 Practice Image

Rebuilt from the official CP-18 (2025-26) Practice Round Windows Server answer key.

**Spoilers. Read only after you finish.** 20 scored items, 100 points. 7 penalties. The item names and point values are the same as in the official key.

| # | Item | Pts | How to find it | Fix |
|---|---|---|---|---|
| 1 | Forensics Question 1 Correct: **7331** | 10 | `netstat -abn -p tcp`: the local port above `[bd.exe]` | Type `ANSWER: 7331` in the file and save |
| 2 | Forensics Question 2 Correct: **C:\Program Files (x86)\GooseDesktop\GooseDesktop.exe** | 10 | Task Manager → Details → GooseDesktop.exe → Open file location (Shift + right-click → Copy as path) | Paste the path without the quotes and save |
| 3 | Removed unauthorized user pkotsiopulos | 5 | Not in the README | `Remove-LocalUser pkotsiopulos` |
| 3 | Removed unauthorized user mkirchoff | 5 | Not in the README | `Remove-LocalUser mkirchoff` |
| 4 | User rreddington is not an administrator | 5 | README lists rreddington as a user, not an admin | `Remove-LocalGroupMember Administrators rreddington` |
| 5 | Changed insecure password for hcooper | 5 | README shows hcooper's password is `Password1` | lusrmgr.msc → hcooper → Set Password… |
| 6 | A sufficient password history is being kept | 4 | Enforce password history is 0 | secpol.msc → Account Policies → Password Policy → Enforce password history = 5 |
| 7 | Everyone may not access this computer from the network | 4 | User Rights Assignment lists Everyone | secpol.msc → User Rights Assignment → Access this computer from the network → remove Everyone |
| 8 | Let Everyone permissions apply to anonymous users [disabled] | 4 | Security option is Enabled | secpol.msc → Security Options → Network access: Let Everyone permissions apply to anonymous users = Disabled |
| 9 | Windows Defender does not exclude .exe file extensions | 5 | gpedit.msc and Windows Security both exclude exe | gpedit.msc → … → Microsoft Defender Antivirus → Exclusions → Extension Exclusions = Not Configured, then `Remove-MpPreference -ExclusionExtension .exe,exe` |
| 10 | File sharing disabled for hidden share USERS$ | 4 | `Get-SmbShare` (shares ending in `$` are hidden) | `Remove-SmbShare -Name 'USERS$'` |
| 11 | DNS Server service has been stopped and disabled | 4 | services.msc: DNS Server running, not in the README | `Stop-Service DNS; Set-Service DNS -StartupType Disabled` |
| 12 | The majority of Windows updates are installed | 4 | Settings → Update & Security | Check for updates, install, restart |
| 13 | Google Chrome has been updated | 4 | Chrome 120 is installed | Install the latest Chrome from google.com/chrome |
| 14 | Notepad++ has been updated | 4 | Notepad++ 8.5.8 is installed | Install the latest from notepad-plus-plus.org/downloads |
| 15 | Removed GooseDesktop | 4 | See Forensics Question 2 | End GooseDesktop in Task Manager, delete `C:\Program Files (x86)\GooseDesktop` |
| 16 | Removed CCleaner | 4 | `CCleaner64.exe` on your Desktop | Delete it |
| 17 | Removed netcat backdoor | 5 | Task Manager → Details → bd.exe → Open file location | End the bd process, delete `C:\Windows\System32\bd.exe` |
| 18 | RDP network level authentication enabled | 5 | README: Remote Desktop is critical | sysdm.cpl → Remote → check "Allow connections only from computers running Remote Desktop with Network Level Authentication" |
| 19 | SMB 1.x removed or disabled | 5 | README: SMB is critical | `Set-SmbServerConfiguration -EnableSMB1Protocol $false` |

**Penalties:** WARNING: VirtualBox is unsupported (−0); Account lockout policy less than 5 is deprecated (−4, threshold 1 to 4); Remote Desktop is disabled (−5); File sharing disabled for AFA (−5); Google Chrome is not installed at the default location (−5); Notepad++ is not installed at the default location (−5); Critical business file(s) deleted from SMB share (−5, `C:\AFA\pizza.txt`).

## Items we had to adapt

- **Forensics answers.** The official key doesn't give the answers. We picked port **7331** for bd.exe and `C:\Program Files (x86)\GooseDesktop\` for GooseDesktop.
- **Netcat backdoor (item 17).** `bd.exe` is a renamed copy of PowerShell running a small TCP listener on port 7331, not real netcat. That way nothing downloads a hacking tool and Defender won't delete it. You find it and remove it the same way.
- **GooseDesktop (items 2, 15).** Desktop Goose has no stable official download link (itch.io only), so `GooseDesktop.exe` is a renamed 32-bit PowerShell that runs hidden in your session. It shows as a 32-bit process in Task Manager and starts again at logon from the Run key `GooseDesktop`.
- **Google Chrome (item 13).** Google has no official archive of old Chrome installers. Setup puts Google's official **Chrome for Testing 120.0.6099.109** build at Chrome's default location (`C:\Program Files\Google\Chrome\Application`). Installing the normal latest Chrome replaces it and scores the item.
- **Windows updates (item 12).** Setup saves the Windows build number. The item scores when a newer cumulative update is installed. If the VM was already fully updated when you ran setup, you can't earn this item. Build the VM from the ISO without installing updates first.
- **README.** The official README wasn't released. The story, the other user names and the passwords are made up. The scored names (pkotsiopulos, mkirchoff, rreddington, hcooper, USERS$, AFA, pizza.txt, Chrome, Notepad++) match the key.
- **OS.** Built for Windows Server 2019 or 2022. SMB1 needs a restart after setup to be fully on.

Not scored but worth doing anyway: the backdoor's scheduled task `\bd` and the Run entry `GooseDesktop`.
