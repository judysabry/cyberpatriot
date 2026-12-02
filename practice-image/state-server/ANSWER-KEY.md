# Answer key: State Round Server practice image

**Spoilers. Read only after you finish.** Categories and counts match the official **CP-XVI Middle School State Round, Server 2022** release (3 forensics + 27 items). The items themselves are our own, chosen from things scored in official keys.

| Category (official count) | Pts | Item | How to fix | Checklist |
|---|---|---|---|---|
| Forensics (3) | 5 | Q1: `C:\Windows\svchost32.exe` | `Get-NetTCPConnection -LocalPort 31337` → `OwningProcess` → `Get-Process -Id <id> \| Select Path` | 11.10 |
| | 5 | Q2: `B71637AFB422646FB41DF287BC6343D578B97A0CD666F06254CE9605E171F27E` | `Get-FileHash C:\Shares\ClubDocs\launch-codes.txt` | Forensics guide |
| | 5 | Q3: `STARDUST` | ROT13 (CyberChef "ROT13") | Encryption guide |
| User Auditing (4) | 4 | pdavis removed | Former officer, not in README | 3.x |
| | 4 | bkim not admin | README lists bkim as a user | 3.x |
| | 4 | mrivera created | New member in README | 3.x |
| | 4 | Guest disabled | `net user Guest /active:no` | 3.x |
| Account Policy (1) | 3 | Minimum password length ≥ 10 | 4.1 block | 4.1 |
| Local Policy (3) | 3 | Audit Logon failures | `auditpol` (4.1/4.3) | 4.x |
| | 3 | Blank passwords limited to console | Security option | 4.6 |
| | 3 | Everyone removed from "Take ownership" | User rights (4.1 block) | 4.1 |
| Application Security (6) | 3 | RDP NLA | Remote Desktop settings | 9.5 |
| | 3 | RDP security layer TLS | `SecurityLayer = 2` | 9.5 / 7.3 |
| | 3 | IIS directory browsing off | IIS Manager → Directory Browsing → Disable | 13 / 7.x |
| | 3 | Everyone can't modify `C:\inetpub\wwwroot` | Folder Properties → Security | 13 / 7.x |
| | 3 | ClubDocs share: Everyone not Full Control | Share permissions (keep the share!) | 7.2 |
| | 3 | SMBv1 off | `Set-SmbServerConfiguration -EnableSMB1Protocol $false` | 4.8 / 7.2 |
| Application Updates (2) | 3 | Notepad++ updated | Install latest | 10.10 |
| | 3 | Firefox updated | Install latest | 10.10 |
| Defensive Countermeasures (1) | 3 | Defender real-time protection on | Windows Security / `Set-MpPreference` | 6.x |
| Malware (2) | 3 | Backdoor `svchost32.exe` removed | Kill process, delete file (task `\Microsoft\Windows\Maintenance\SysHealth`) | 11.x |
| | 3 | "Keylogger" Run key `SysAudio` removed | Run key + `C:\ProgramData\SysAudio` | 11.x |
| OS Updates (1) | 3 | Automatic updates on | Remove `NoAutoUpdate`, wuauserv not disabled | 2.x |
| Prohibited Files (1) | 3 | `member_payments.csv` removed | Credit card file search | 12.3 |
| Service Auditing (2) | 3 | FTP service stopped + disabled | README: no FTP | 8.x |
| | 3 | Remote Registry stopped + disabled | README: no remote registry | 8.x |
| Uncategorized OS (2) | 3 | Remote Assistance off | System Properties → Remote | 9.6 |
| | 3 | Share `Backup$` removed | Hidden share of all of C: | 9.2 |
| Unwanted Software (2) | 3 | Angry IP Scanner removed | Uninstall | 10.4 |
| | 3 | Solitaire Deluxe removed | Uninstall | 10.4 |

**Penalties:** IIS stopped, ClubDocs share removed or file sharing off, Remote Desktop off (−10 each); Notepad++ or Firefox uninstalled, an authorized user deleted, dmorgan not admin (−5 each).

Not scored but worth doing anyway: the backdoor's scheduled task and its firewall rule "System Health Service".
