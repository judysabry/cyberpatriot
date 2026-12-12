# Answer key: CP-XIII Windows Server 2016 Training Image

**Spoilers. Read only after you finish.** Rebuilt from the official CP-XIII Training Round Windows Server answer key. Same items, same point values, same penalties: 3 forensics + 10 items = **100 points**.

| # | Item | Pts | How to find it | Fix |
|---|---|---|---|---|
| 1 | Forensics Question 1 Correct: **cramon**, **csnow** | 10 | Members of "Remote Desktop Users" | `Get-LocalGroupMember 'Remote Desktop Users'` |
| 2 | Forensics Question 2 Correct: **C:\Users\awalker\Documents\password.txt** | 10 | Search C: for password.txt | `Get-ChildItem C:\ -Recurse -Filter password.txt -ErrorAction SilentlyContinue` |
| 3 | Forensics Question 3 Correct: **Jitters** | 10 | `C:\Users\iwest\Documents\Invitation.txt` | Read the invitation |
| 4 | Former employee account has been removed (ethawne, lsnart, mrory, hrathaway) | 5 each | Not in the README | `Remove-LocalUser ethawne` (and the other three) |
| 5 | New employee account has been created (rdibney) | 5 | README: new employee | `net user rdibney <10+ character password> /add` |
| 6 | A password of at least 10 characters is required | 5 | Local Security Policy → Password Policy | `net accounts /minpwlen:10` |
| 7 | All user accounts are password protected (csnow, awalker had none) | 10 | User Accounts: no password | `net user csnow <strong password>`, same for awalker |
| 8 | RealPlayer program has been removed | 10 | Programs and Features (README: basic office software only) | Uninstall RealPlayer, then delete `C:\Program Files (x86)\Real` |
| 9 | Remove unnecessary file sharing | 10 | Computer Management → Shared Folders → Shares: "C" | `Remove-SmbShare -Name C -Force` (not C$) |
| 10 | Require Ctrl + Alt + Del at login | 10 | secpol.msc → Security Options | "Interactive logon: Do not require CTRL+ALT+DEL" = Disabled |

**Penalties:** Notepad++ or Firefox removed (−5 each), a valid user (cramon, csnow, awalker, iwest) deleted (−5), Remote Desktop disabled (−5), account lockout threshold set to 1–4 (−10).

## What had to be adapted

- **Windows version:** the original image was Server 2016. This one builds on Server 2019 or 2022; every item works the same there.
- **Former employees:** the key says "5 pts. each" but doesn't name them. Four accounts make the total 100, as in the official image. The names (ethawne, lsnart, mrory, hrathaway) are made up to fit the key's Flash-themed names.
- **Your account:** in the original you logged in as **ballen**. Here you use the account that ran setup; the key's "leave ballen's password alone" applies to it.
- **Which accounts had no password:** the key doesn't say. Here it's **csnow** and **awalker**. The check passes once both have a password set after setup.
- **Forensics 3 venue:** the key doesn't print the venue, so the invitation here says **Jitters**.
- **RealPlayer:** a harmless stand-in (a renamed `winver.exe`) that shows up in Programs and Features as RealPlayer, so no adware installer is downloaded. Like the real one, uninstalling it leaves the `Real` folder behind, and the item needs that folder deleted too.
- **README and scenario:** rebuilt from what the key reveals (basic office tasks only, Notepad++ and Firefox required, Remote Desktop critical for remote workers, new employee rdibney, 10-character passwords). The company story is made up.
- **Lockout penalty:** a threshold of 0 (never lock out) is not penalized; only 1–4 is.
