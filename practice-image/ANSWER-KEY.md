# Answer key: "Orbit Rocketry Club" practice image

**Spoilers. Read only after you finish.** Items marked **(official)** match the CP-19 Middle School Introductory Round key. **(extra)** items are State-style additions.

| Pts | Item | How to fix | Checklist |
|---|---|---|---|
| 6 | Forensics 1: **49733** (official answer) | `netstat -ano` → the listening port owned by nc.exe | 11.10 |
| 6 | Forensics 2: **jfoster** (official answer) | `(Get-Acl C:\Launch\flightplan.txt).Owner` | Forensics guide |
| 6 | Forensics 3: **nleeds** (official answer) | Base64-decode `transmission.txt` (CyberChef "From Base64") | Encryption guide |
| 5 | Password complexity (official) | Local Security Policy, or the 4.1 block | 4.1 |
| 5 | RDP NLA (official) | System → Remote Desktop → require NLA | 9.5 |
| 5 | LibreOffice updated (official) | Install the latest LibreOffice | 10.10 |
| 5 | OpenRocket updated (official) | Install the latest OpenRocket | 10.10 |
| 5 | Firewall on (official) | All three profiles on | 2.2 |
| 5 | Require CTRL+ALT+DEL (official) | Security option "Do not require CTRL+ALT+DEL" = Disabled | 4.6 |
| 5 | Netcat backdoor removed (official) | Stop the process, delete `C:\Windows\System32\nc.exe` | 11.10, 12.5 |
| 5 | MP3 files removed (official) | Public\Music\Launch Party and your Music folder | 12.1 |
| 5 | Angry IP Scanner removed (official) | Uninstall | 10.4 |
| 5 | AnyDesk removed (official) | Uninstall (AnyDesk isn't approved; only RDP is) | 10.4 |
| 5 | Minesweeper removed (official) | Uninstall "Minesweeper Classic" | 10.4 |
| 5 | Remote Assistance off (official) | System Properties → Remote | 9.6 |
| 3 | zbennett removed (extra) | Not in the README | 3.x |
| 3 | rgarcia not admin (extra) | README lists rgarcia as a user only | 3.x |
| 3 | Guest disabled (extra) | `net user Guest /active:no` | 3.x |
| 3 | apatel password expires (extra) | Uncheck "Password never expires" | 5.x |
| 3 | Lockout threshold 1–10 (extra) | 4.1 block | 4.1 |
| 3 | Backdoor task `WindowsUpdateHelper` removed (extra) | Task Scheduler | 11.x |
| 4 | Firewall rule "Windows Update Helper" removed (extra) | Inbound rules | 2.4 |

**Penalties:** Remote Desktop off (−10), LibreOffice or OpenRocket uninstalled (−10 each), an authorized user deleted (−5), kchen not admin (−5).

The forensics *questions* are made up; only the answers match the official round. The real Intro Round questions weren't released.
