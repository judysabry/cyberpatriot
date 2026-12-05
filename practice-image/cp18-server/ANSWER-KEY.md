# Answer key: "Lakeside Robotics League Server" practice image

**Spoilers. Read only after you finish.** Category counts match the official **CP-18 Middle School State Round, Server 2022** list (3 forensics + 28 items). Items marked **(R1)** or **(R2)** were scored in the official CP-18 Round 1 or Round 2 Windows 11 keys; the rest are Server items from other official keys.

| Category (official count) | Pts | Item | How to fix | Checklist |
|---|---|---|---|---|
| Forensics (3) | 5 | Q1: `C:\Users\Public\Documents\Archive\2025\Q3` (R2-style: a path) | `Get-ChildItem C:\Users\Public -Recurse -Force -Filter rival-plans.txt` | Forensics guide |
| | 5 | Q2: `jlee, kfarrow, swu` (R1/R2-style: a list of users) | `Get-LocalGroupMember RoboticsLeads` (before deleting kfarrow!) | 3.11 |
| | 5 | Q3: `GEARBOX` | Hex → text (CyberChef "From Hex") | Encryption guide |
| User Auditing (6) | 3 | kfarrow removed (R1/R2) | Not in the README | 3.2 |
| | 3 | mwade removed (R1/R2) | Not in the README | 3.2 |
| | 3 | jlee not admin (R1/R2) | README: "team lead, not a server administrator" | 3.8 |
| | 3 | nortiz created (R1) | New volunteer in README | 3.4 |
| | 3 | Changed insecure password for amills (R2) | `net user amills <strong password>` | 5.2 |
| | 3 | rpatel has a password (R2) | `net user rpatel <strong password>` | 5.2, 5.5 |
| Account Policy (2) | 3 | Minimum password age ≥ 1 (R1) | 4.1 block | 4.1 |
| | 3 | No reversible encryption (R2) | 4.1 block | 4.1 |
| Local Policy (5) | 3 | Limit blank passwords to console only (R1) | Security option | 4.6 |
| | 3 | No anonymous enumeration of SAM accounts (R1) | Security option | 4.6 |
| | 3 | Do not require CTRL+ALT+DEL = Disabled (R2) | Security option | 4.6 |
| | 3 | Don't display last user name | Security option | 4.6 |
| | 3 | Audit Logon failures | `auditpol` | 4.3 |
| Application Security (4) | 3 | RDP NLA (R1) | Remote Desktop settings | 9.5 |
| | 3 | IIS directory browsing off | IIS Manager → Directory Browsing → Disable | 13.8 |
| | 3 | Everyone can't modify `C:\inetpub\wwwroot` | Folder Properties → Security | 12.8 |
| | 3 | TeamFiles share: Everyone not Full Control | Share permissions (keep the share!) | 9.3 |
| Application Updates (1) | 3 | Notepad++ updated (R1) | Install latest | 10.10 |
| Defensive Countermeasures (1) | 3 | Firewall on (R1/R2) | All three profiles | 2.2 |
| Malware (1) | 4 | Tini backdoor removed (R2) | Port 7777 → `C:\Users\Public\Libraries\System\tini.exe`; delete the Run entry `WinSysHelper` and the file | 11.10, 11.11, 12.5 |
| OS Updates (1) | 3 | Automatic updates on | Remove `NoAutoUpdate`, wuauserv not disabled | 2.7, 2.8 |
| Prohibited Files (2) | 3 | MP3 files removed (R2) | `C:\Users\Public\Music\Pit Playlist` | 12.1 |
| | 3 | Brutus archive removed | `C:\Users\Public\Downloads\brutus-aet2.zip` | 12.4 |
| Service Auditing (1) | 3 | FTP stopped + disabled (R1) | README: no FTP | 7.4, 8.3 |
| Uncategorized OS (2) | 3 | Remote Assistance off (R1) | System Properties → Remote | 9.6 |
| | 3 | SmartScreen on | Policy `EnableSmartScreen` | 6.8 |
| Unwanted Software (2) | 3 | Wireshark removed (R1) | Uninstall | 10.4 |
| | 3 | TicTacToe removed (R2) | Uninstall | 10.4 |

**Penalties:** IIS stopped, TeamFiles share removed or file sharing off, Remote Desktop off (−10 each); Notepad++ uninstalled, tbrown not admin, an authorized user deleted (−5 each).

Wireshark and TicTacToe are harmless fake installs (a renamed copy of `winver.exe`), so the image needs only one download (Notepad++).
