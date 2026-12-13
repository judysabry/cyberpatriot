# CyberPatriot Forensics Questions: Training Guide

Built from **16 official CyberPatriot answer keys** (Training, Practice, and Exhibition rounds, CP-XIII to CP-18, Windows 10/11 and Server 2016/2019/2022). These were released by the Program Office, so they're public under Rules Book 3009.
PDFs: [mhscyber.pages.dev/archive.html](https://mhscyber.pages.dev/archive.html) · [← All resources](index.md)


---

## 1. Where to train (official sources first)

| Source | What you get | How to get it |
|---|---|---|
| **Official answer keys** | Real forensics questions with step-by-step solutions | [mhscyber.pages.dev/archive.html](https://mhscyber.pages.dev/archive.html) (Windows + Server keys) |
| **Training / Practice / Exhibition round images** | The actual VMs, with forensics files on the Desktop | Your **coach** downloads them from the coaches' dashboard. They're free and need no registration fee (Rules Book 2005) |
| **Released round materials** | Solutions released after scored rounds | Coaches' dashboard / Program Office email |
| picoCTF picoGym (picoctf.org) | Hundreds of free crypto and forensics drills | Free account |
| dcode.fr, CyberChef | Practice encoding and decoding | Free; you can download CyberChef to use offline |

**Best routine:** open a practice image, set a timer, and answer its forensics questions **without** the key. Then check your answers against the matching answer key.

---

## 2. The 6 question types (from all 33 official forensics questions)

> **In a real scored round** (official CP-18 Round 1, Windows 11) the 2 forensics questions were: **decode a hidden message** (answer: a sentence) and **list several usernames** (answer: 4 users, comma-separated). Both are covered below: *Decoding* and *Users, groups, system info*.

| Type | How often | Examples from the keys |
|---|---|---|
| 🔐 **Decode a message** | ★★★★★ | Hex → ASCII, Base64, Vigenère (key "secret"), Affine (a=1, b=3), Playfair (keyword) |
| #️⃣ **Hash a file** | ★★★★★ | SHA256 of `jarlsberg.png`, MD5 of `Flash_Research.txt`, **RIPEMD-160** of `nina.jpg` |
| 👥 **Users / groups / system info** | ★★★★ | Members of *Event Log Readers* or *Remote Desktop Users*; computer name; workgroup name |
| 📁 **Find / inspect a file or share** | ★★★★ | Path of `password.txt`; path of an unauthorized share; **owner** of a file; read a file's contents |
| 🌐 **Network / process** | ★★★ | Port that `nc.exe` / `bd.exe` listens on; full path of a running app's EXE; an IP address |
| 🔎 **Research** | ★★ | Privileges gained in CVE-2021-36934; the 4 CVEs fixed in Notepad++ 8.5.7; the missing MFA factor |

---

## 3. How to solve each type

### 🔐 Decoding
> Full details for every cipher, with examples and tool links: [Encryption & Encoding Guide](encryption-guide.md)

1. **Read the hint.** It names or hints at the cipher: "Play within the rules" means Playfair, "a=1 b=3" means Affine, "key is secret" means Vigenère.
2. **Recognize the format:**

   | Looks like | Probably |
   |---|---|
   | only `0-9a-f`, even length (`52756e6e…`) | **Hex** |
   | `A-Za-z0-9+/`, often ends with `=` or `==` | **Base64** |
   | only letters, word lengths preserved | Caesar / ROT13 / Affine / Vigenère / Atbash |
   | only letters, no spaces, even length, plus a keyword | **Playfair** |
   | `01001000 01101001` | Binary |
   | `.- -...` | Morse |
3. **Decode it:**
   - **CyberChef:** "From Hex", "From Base64", "Vigenère Decode", "Affine Cipher Decode" (CyberChef has **no Playfair** operation)
   - **dcode.fr:** "Playfair Cipher" (dcode.fr/playfair-cipher), or solve Playfair by hand on paper
   - **dcode.fr:** start with the *Cipher Identifier* if you're unsure
   - **PowerShell, offline:**
     ```powershell
     -join ('52756e6e696e67' -split '(..)' | ? {$_} | % {[char][Convert]::ToByte($_,16)})
     [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('SGVsbG8='))
     ```

     - Hex -\> text
     - Base64 -\> text
4. **Tip:** Affine with a=1 is just a Caesar shift. Here b=3 means shift back by 3.

### #️⃣ Hashing
```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath '<path>'
Get-FileHash -Algorithm MD5 -LiteralPath '<path>'
Get-FileHash -Algorithm SHA1 -LiteralPath '<path>'
Get-FileHash -Algorithm RIPEMD160 -LiteralPath '<path>'
```

- Windows PowerShell 5.1 only (blue window), NOT PowerShell 7
- Copy the value under **Hash**. The case usually doesn't matter, but match the example's format.
- Hash the **exact** file the question names. Don't open or edit it first.
- **Hidden file?** If you get *"Cannot find path"*, find it with `-Force` and pipe it in: `Get-Item -LiteralPath '<path>' -Force | Get-FileHash -Algorithm SHA256`

### 👥 Users, groups, system info

| Question | Fastest way |
|---|---|
| Members of a group | `net localgroup '<group>'`, or `lusrmgr.msc` → Groups |
| Computer name | `hostname`, or Settings → System → About → Device name |
| Workgroup / domain | `(Get-CimInstance Win32_ComputerSystem).Workgroup` or `systeminfo` |
| User details (last logon, groups) | `net user <user>` |
| A user's SID | `Get-LocalUser <user> | select Name,SID` |

### 📁 Files and shares

#### 🔍 Find a file by name

Type **part of the name** once: the `*` around it means "anything before/after", so `trophy` finds `trophy.txt`, `my_trophy.jpg`, etc. `-Force` includes **hidden** files.

Step 1: search **user folders** (fastest; most forensics files are here) *(fill in the box)*.

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Filter '*<part of name>*' | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

Step 2: search the **whole C: drive** (slower, a minute or two) *(fill in the box)*.

```powershell
Get-ChildItem C:\ -Recurse -Force -File -EA 0 -Filter '*<part of name>*' | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

Step 3: find **folders** by name *(fill in the box)*.

```powershell
Get-ChildItem C:\ -Recurse -Force -Directory -EA 0 -Filter '*<part of name>*' | Select-Object FullName | Format-Table -Wrap
```

Step 4: find files by **type** (e.g. `mp3`, `txt`, `jpg`) in user folders *(fill in the box)*.

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Filter '*.<extension>' | Select-Object FullName, Length | Format-Table -Wrap
```

Step 5: find files that **contain a word** (text files) *(fill in the box)*.

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.txt,*.csv,*.log,*.ini,*.xml | Select-String -Pattern '<word>' -List | Select-Object Path, Line | Format-Table -Wrap
```

Step 6: files changed in the **last 7 days** in user folders *(no typing needed)*.

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 | Where-Object LastWriteTime -gt (Get-Date).AddDays(-7) | Sort-Object LastWriteTime -Descending | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

- Found it? Copy the **FullName** into the *File & folder attributes* steps below for its owner, dates, hash, etc.
- Nothing found? Try a **shorter part** of the name, then search the **whole C: drive** (step 2). Also check the **Recycle Bin** (`C:\$Recycle.Bin`).

#### Quick reference


| Question | Fastest way |
|---|---|
| Find a file | See **🔍 Find a file by name** above, or `Get-ChildItem C:\ -Recurse -Force -EA 0 -Filter '*<part of name>*' | Select-Object FullName | Format-Table -Wrap` |
| Path of an unauthorized share | `Get-SmbShare | select Name,Path`, or `fsmgmt.msc` |
| Owner of a file | `(Get-Acl -LiteralPath '<path>').Owner`, or Properties → Security → Advanced |
| Read a file | `Get-Content -LiteralPath '<path>' -Force` (also check `Get-Item -LiteralPath '<path>' -Force -Stream *` for hidden streams) |
| Answer format for paths | Full absolute path, **no quotes**: `C:\Users\awalker\Documents\password.txt` |

### 🕵️ File & folder attributes (timestamps, hidden, owner)

> ⚠️ **Always add `-Force`.** `Get-Item` and `Get-ChildItem` **skip hidden and system files and folders** without it, and you get *"Cannot find path"* even when the path is correct. Images often hide forensics evidence on purpose.

**Type the file or folder path once**: every box with the same name in this section fills in automatically. Paste the path without quotes (quotes and spaces are removed for you).

#### One file or folder

Step 1: everything at once (created, modified, accessed, attributes, size) *(fill in the box)*.

```powershell
Get-Item -LiteralPath '<path>' -Force | Select-Object FullName, CreationTime, LastWriteTime, LastAccessTime, Attributes, Length
```

Step 2: creation time *(fill in the box)*.

```powershell
(Get-Item -LiteralPath '<path>' -Force).CreationTime
```

Step 3: last modified time *(fill in the box)*.

```powershell
(Get-Item -LiteralPath '<path>' -Force).LastWriteTime
```

Step 4: creation time in **UTC** *(fill in the box)* (only if the question asks for UTC).

```powershell
(Get-Item -LiteralPath '<path>' -Force).CreationTimeUtc
```

Step 5: creation time in a format like **2026-11-15 14:03:22** *(fill in the box)*.

```powershell
(Get-Item -LiteralPath '<path>' -Force).CreationTime.ToString('yyyy-MM-dd HH:mm:ss')
```

Step 6: creation time in a format like **11/15/2026 2:03:22 PM** *(fill in the box)*.

```powershell
(Get-Item -LiteralPath '<path>' -Force).CreationTime.ToString('M/d/yyyy h:mm:ss tt')
```

Step 7: is it hidden / read-only / system? *(fill in the box)*

```powershell
(Get-Item -LiteralPath '<path>' -Force).Attributes
```

Step 8: owner (who created it) *(fill in the box)*.

```powershell
(Get-Acl -LiteralPath '<path>').Owner
```

Step 9: permissions (who has access) *(fill in the box)*.

```powershell
(Get-Acl -LiteralPath '<path>').Access | Format-Table IdentityReference, FileSystemRights, AccessControlType -Wrap
```

Step 10: size in bytes, files only *(fill in the box)*.

```powershell
(Get-Item -LiteralPath '<path>' -Force).Length
```

Step 11: list hidden data streams *(fill in the box)*.

```powershell
Get-Item -LiteralPath '<path>' -Force -Stream *
```

Step 12: read one hidden data stream *(fill in the box)* (stream name from step 11, not `:$DATA`).

```powershell
Get-Content -LiteralPath '<path>' -Force -Stream '<stream name>'
```

#### A whole folder

Step 13: everything in a folder, oldest first *(fill in the box)*.

```powershell
Get-ChildItem -LiteralPath '<folder path>' -Force | Sort-Object CreationTime | Select-Object Name, CreationTime, LastWriteTime, Attributes | Format-Table -Wrap
```

Step 14: only the hidden items in a folder and its subfolders *(fill in the box)*.

```powershell
Get-ChildItem -LiteralPath '<folder path>' -Recurse -Force -EA 0 | Where-Object { $_.Attributes -match 'Hidden' } | Select-Object FullName, CreationTime | Format-Table -Wrap
```

#### Shares ("who created the unauthorized share / when")

Step 15: list shares and their folders *(no typing needed)*. Ignore `ADMIN$`, `C$`, `IPC$`. Copy the **Path** of the unauthorized one.

```powershell
Get-SmbShare | Format-List Name, Path
```

Step 16: **who**: the share folder's owner *(fill in the box)*.

```powershell
(Get-Acl -LiteralPath '<share path>').Owner
```

Step 17: **when**: the share folder's creation time *(fill in the box)*.

```powershell
(Get-Item -LiteralPath '<share path>' -Force).CreationTime
```

Step 18: exact account and time the share was added *(no typing needed)* (event **5142**; only works if auditing was on).

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=5142} -EA 0 | Format-List TimeCreated, Message
```

**GUI way:** right-click → **Properties** → **General** (Created / Modified / Attributes); **Security → Advanced** (Owner). To see hidden items in Explorer: View → Show → **Hidden items**.

**"Cannot find path" checklist:**
1. Did you add **`-Force`**? (hidden item)
2. Does the name have **`[` `]`**? Use `-LiteralPath`.
3. Spaces? Wrap the path in **quotes**.
4. Not sure where it really is? Right-click → Properties → **Location**, or drag the item into the PowerShell window to paste its exact path.
5. Is it on the **Public Desktop**? `C:\Users\Public\Desktop`
6. Is the folder empty in PowerShell? Run `whoami`. You may be looking at another user's folder.

**Linux images:** `stat <file>` (Birth = creation, Modify = last change) · `ls -la` (hidden files start with `.`) · `ls -l` shows the owner

### 🌐 Network and process

| Question | Fastest way |
|---|---|
| Port a program listens on | Admin prompt: `netstat -abn -p tcp`. The port is after the `:` on the line **above** `[nc.exe]` |
| Same, in PowerShell | `Get-NetTCPConnection -State Listen | ? { (Get-Process -Id $_.OwningProcess).Name -eq '<program name>' }` (name without .exe) |
| Path of a running EXE | `Get-Process <process name> | select Path`, or Task Manager → right-click → Open file location |
| IP address in a log or capture | Wireshark: Statistics → Conversations / Endpoints; or search the log text |
| Find a service by keyword | `Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<keyword>*' -or $_.DisplayName -like '*<keyword>*' } | Format-Table Name, DisplayName, State, Description -Wrap` |
| A service's EXE path / description | `Get-CimInstance Win32_Service -Filter "Name='<service name>'" | Select-Object Name, DisplayName, Description, PathName, StartMode, State` |
| Search services by description or path | `Get-CimInstance Win32_Service | Where-Object { $_.Description -like '*<keyword>*' -or $_.PathName -like '*<keyword>*' } | Format-List Name, DisplayName, Description, PathName` |

> **`0.0.0.0:778` is an address and a port, not a process ID.** `0.0.0.0` means "listening to everyone" and `778` is the **port**. `Get-Process -Id` needs a **PID** (process number), so go **port → PID → program**.

#### Port → program

Step 1: every listening port with its PID, name and path *(no typing needed)*.

```powershell
Get-NetTCPConnection -State Listen | Sort-Object LocalPort -Unique | Select-Object LocalAddress, LocalPort, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} | Format-Table -Wrap
```

Step 2: one TCP port, e.g. `0.0.0.0:778` → type `778` *(fill in the box)*.

```powershell
Get-NetTCPConnection -LocalPort <port> -EA 0 | Select-Object LocalAddress, LocalPort, State, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} -Unique
```

Step 3: nothing found? The same port over UDP *(fill in the box)*.

```powershell
Get-NetUDPEndpoint -LocalPort <port> -EA 0 | Select-Object LocalAddress, LocalPort, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}}
```

Step 4: the classic way: the PID is the **last column** *(no typing needed)*.

```powershell
netstat -ano
```

#### Program → port

Step 1: which ports a program listens on; type the name **without** `.exe` *(fill in the box)*.

```powershell
Get-NetTCPConnection -State Listen | Where-Object { (Get-Process -Id $_.OwningProcess -EA 0).Name -eq '<program name>' } | Select-Object LocalAddress, LocalPort, OwningProcess | Format-Table -Wrap
```

Step 2: the program's PID and full path *(fill in the box)*.

```powershell
Get-Process '<program name>' -EA 0 | Select-Object Id, Name, Path, StartTime | Format-Table -Wrap
```

#### PID → details

Step 1: the program's name *(fill in the box)*.

```powershell
(Get-Process -Id <PID>).Name
```

Step 2: name, path and start time *(fill in the box)*.

```powershell
Get-Process -Id <PID> | Select-Object Id, Name, Path, StartTime | Format-Table -Wrap
```

Step 3: everything: path, **command line**, **parent program**, **user**, start time *(fill in the box)*.

```powershell
Get-CimInstance Win32_Process -Filter "ProcessId=<PID>" | Select-Object ProcessId, Name, ExecutablePath, CommandLine, ParentProcessId, @{n='Parent';e={(Get-Process -Id $_.ParentProcessId -EA 0).Name}}, @{n='User';e={$o = Invoke-CimMethod -InputObject $_ -MethodName GetOwner; "$($o.Domain)\$($o.User)"}}, CreationDate | Format-List
```

Step 4: it's **svchost**? Which service runs inside it *(fill in the box)*.

```powershell
Get-CimInstance Win32_Service -Filter "ProcessId=<PID>" | Select-Object Name, DisplayName, State, PathName | Format-Table -Wrap
```

Step 5: the program's file details: hash, signature, created time *(fill in the box with the path from Step 2)*.

```powershell
Get-Item -LiteralPath '<path>' -Force | Select-Object FullName, CreationTime, LastWriteTime, Length | Format-Table -Wrap; (Get-FileHash -LiteralPath '<path>').Hash; (Get-AuthenticodeSignature -LiteralPath '<path>').Status
```

How to spot a backdoor among the results: [Windows Checklist step 11.10](windows-checklist.md#step-11-10) (normal ports and suspicious signs).

### 🔎 Research
- **CVEs:** check MSRC (msrc.microsoft.com) or NVD (nvd.nist.gov). For app CVEs, check the vendor's release notes (e.g. notepad-plus-plus.org/downloads/v8.5.7/).
- **General security:** answer in the question's wording (e.g. MFA factors are *something you know / have / are*).

### ✅ Answer-file rules (these lose points when missed)
1. Answer **before** changing anything on the image. Fixing a vulnerability can destroy the evidence.
2. Type the answer after `ANSWER:` and keep the format of the example. Put one item per line if the question asks for several.
3. **Save the file** (Ctrl+S) and close it.
4. Delete evidence files only **after** the points show on the scoring report.

---

## 4. Self-quiz (click to reveal the answer)
Questions are rewritten from the official keys. Try each one on a practice image or by hand first.

**Q1.** Decode this hex: `52756e6e696e6720557020546861742048696c6c`
<details><summary>Answer</summary>Running Up That Hill (CP17/CP18 Win11 Practice, CPXVI Win10 Training)</details>

**Q2.** A file contains a Vigenère cipher, and the hint says the key is `secret`. What tool and settings do you use?
<details><summary>Answer</summary>CyberChef "Vigenère Decode" or dcode.fr Vigenère, key = secret. The answer was: "Follow best practices and update systems regularly!" (CP-XIV Win10 Practice)</details>

**Q3.** A message was encrypted with an Affine cipher, a=1 and b=3. What simpler cipher is this?
<details><summary>Answer</summary>A Caesar shift of 3, so decrypt by shifting each letter back 3. The answer was "Next Generation Cyber Warrior" (CP18 Win10 Training)</details>

**Q4.** Write the command to get the RIPEMD-160 hash of `C:\Users\eleven\Pictures\nina.jpg`. Which PowerShell must you use?
<details><summary>Answer</summary><code>Get-FileHash -Algorithm RIPEMD160 C:\Users\eleven\Pictures\nina.jpg</code>. Use Windows PowerShell 5.1; PowerShell 7 dropped RIPEMD160.</details>

**Q5.** Which port is `nc.exe` listening on? Give the command.
<details><summary>Answer</summary>Admin prompt: <code>netstat -abn -p tcp</code>. Read the port after the colon in Local Address, on the line above <code>[nc.exe]</code> (CP17 Server 2022 Practice; bd.exe in CP18)</details>

**Q6.** Find the absolute path of an unauthorized network share named `greybeard`.
<details><summary>Answer</summary><code>fsmgmt.msc</code> → Shares → greybeard → Folder path, or <code>Get-SmbShare greybeard | select Path</code> (Server 2019 Training/Practice, which appeared in 4 keys)</details>

**Q7.** Who owns `C:\Users\lsnart\Desktop\Cold Research`?
<details><summary>Answer</summary><code>(Get-Acl 'C:\Users\lsnart\Desktop\Cold Research').Owner</code>, or Properties → Security → Advanced. Answer: cramon (CPXIII Win10 Training)</details>

**Q8.** List the members of Event Log Readers.
<details><summary>Answer</summary><code>net localgroup "Event Log Readers"</code> (CP17 Win10 Training2, CP18 Win10 Exhibition)</details>

**Q9.** What is the image's workgroup name?
<details><summary>Answer</summary><code>(Get-CimInstance Win32_ComputerSystem).Workgroup</code>. Answer: DRAGONBORN (CP-XIV Win10 Practice)</details>

**Q10.** What privileges does an attacker gain with CVE-2021-36934 ("HiveNightmare")?
<details><summary>Answer</summary>SYSTEM privileges. Look it up on MSRC (CP-XIV Win10 Practice)</details>

**Q11.** What is the full path of the running "GooseDesktop" EXE? Give two ways to find it.
<details><summary>Answer</summary>Task Manager → right-click → Open file location, then Shift+right-click → Copy as path (remove the quotes); or <code>Get-Process GooseDesktop | select Path</code> (CP18 Server 2022 Practice)</details>

**Q12.** Decode the Playfair ciphertext `GEHUUDXAIKZS` with the keyword `WORLDCUP`.
<details><summary>Answer</summary>Build the grid from WORLDCUP (I/J share a square), split the text into pairs, then apply the decrypt rules: same row = letter to the left, same column = letter above, rectangle = swap columns. Check yourself with dcode.fr "Playfair Cipher" (CyberChef has no Playfair operation). (Your question; no official key.)</details>

---

## 5. Bonus: what the keys scored besides forensics
The [CP18 Windows 11 Training 2 key](https://mhscyber.pages.dev/keys/windows/CP18_Windows11_Training2_Answer_Key.pdf) lists every scored item. Use it to check your hardening checklist:
- Guest disabled, remove unauthorized users, create missing users, demote unauthorized admins, "password expires" for a user
- Minimum password length, no reversible encryption, complexity enabled
- *Microsoft network client: Digitally sign communications (always)* = Enabled; *Do not require CTRL+ALT+DEL* = Disabled
- WinRM doesn't allow unencrypted traffic; firewall on; Remote Desktop sharing off
- Update Notepad++ and Chrome
- Remove: a shellshock exploit script, Jellyfin Media Player, Burp Suite, Python3 (not required), nmap
- Disable Apache server signature
