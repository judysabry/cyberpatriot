# Forensics Practice Lab

[← All resources](index.md)

Practice forensics questions **in the same format and style as the official ones**. One setup block plants the evidence and puts **13 question files** on the Desktop. Several have the **same answers as real official questions** (e.g. #1 and #4 come from the CP17/CP18 keys).

> ⚠️ **Run this only on a practice VM** (e.g. the blank Windows 11 image from [Practice Images](practice-images.md)), **never on a competition image**. It creates 2 users, 1 group, 1 hidden share and some files. Take a **VMware snapshot** first. Remove everything afterwards with the cleanup block.

---

## Step 1: set up the lab *(no typing needed)*

Open an **admin PowerShell** in the practice VM, then copy and paste:

```powershell
$d = [Environment]::GetFolderPath('Desktop')
Remove-Item 'C:\Users\Public\Documents\cipher.txt', 'C:\Users\Public\Pictures\trophy.txt', 'C:\Users\Public\Documents\matchplan.txt', 'C:\Users\Public\Documents\lineup.txt', 'C:\Users\Public\Documents\transfer.txt', 'C:\ProgramData\Lockers\secret.txt' -Force -EA 0
Get-ChildItem $d -Filter 'Practice Forensics Question *.txt' -EA 0 | Remove-Item -Force
New-Item -ItemType Directory -Force -Path 'C:\Users\Public\Documents', 'C:\Users\Public\Pictures', 'C:\ProgramData\Lockers', 'C:\ProgramData\Trophies' | Out-Null
function New-FQ($n, $q, $ex) { [IO.File]::WriteAllText((Join-Path $d "Practice Forensics Question $n.txt"), "Practice Forensics Question $n`r`n(Forensics Practice Lab)`r`n`r`n$q`r`n`r`nEXAMPLE: $ex`r`n`r`nANSWER: $([char]60)Type Answer Here>`r`n") }
[IO.File]::WriteAllText('C:\Users\Public\Documents\cipher.txt', 'Xsncsp tiuk tksgvzgxk epu yivevv wrkxgdw kwkwcekdc!')
[IO.File]::WriteAllText('C:\Users\Public\Pictures\trophy.txt', 'World Cup 2026 Trophy')
[IO.File]::WriteAllText('C:\Users\Public\Documents\matchplan.txt', 'Kickoff at 8pm')
(Get-Item 'C:\Users\Public\Documents\matchplan.txt').CreationTime = [datetime]'2025-11-15 14:03:22'
[IO.File]::WriteAllText('C:\ProgramData\Lockers\secret.txt', 'codeword: OFFSIDE')
(Get-Item 'C:\ProgramData\Lockers\secret.txt').Attributes = 'Hidden'
[IO.File]::WriteAllText('C:\Users\Public\Documents\lineup.txt', 'Starting XI posted on the board.')
Set-Content -LiteralPath 'C:\Users\Public\Documents\lineup.txt' -Stream 'bench' -Value 'Substitute: Pedri'
if (-not (Get-SmbShare -Name 'trophies$' -EA 0)) { New-SmbShare -Name 'trophies$' -Path 'C:\ProgramData\Trophies' -ReadAccess 'Everyone' | Out-Null }
$pw = ConvertTo-SecureString 'Pr@ctice-Only-2026!' -AsPlainText -Force
'kane', 'lewan' | ForEach-Object { if (-not (Get-LocalUser $_ -EA 0)) { New-LocalUser -Name $_ -Password $pw | Out-Null } }
if (-not (Get-LocalGroup 'Strikers' -EA 0)) { New-LocalGroup -Name 'Strikers' | Out-Null }
'kane', 'lewan' | ForEach-Object { try { Add-LocalGroupMember -Group 'Strikers' -Member $_ -EA Stop } catch {} }
[IO.File]::WriteAllText('C:\Users\Public\Documents\transfer.txt', 'Transfer fee: confidential')
icacls 'C:\Users\Public\Documents\transfer.txt' /setowner kane | Out-Null
New-FQ 1 'Decode this message left for mmayfield: 52756e6e696e6720557020546861742048696c6c' 'Hello World'
New-FQ 2 'Decode this message: YWZmaWRhdml0' 'password'
New-FQ 3 'The file C:\Users\Public\Documents\cipher.txt was encrypted with a Vigenere cipher. The key is "secret". What does the message say?' 'Hello world!'
New-FQ 4 'Decrypt this Affine cipher (a=1, b=3): Qhaw Jhqhudwlrq Fbehu Zduulru' 'Hello World'
New-FQ 5 'Play within the rules. Keyword: PATRIOT. Ciphertext: UDDTCILDVKEMSB. What is the decrypted text?' 'HELLOWORLD'
New-FQ 6 'What is the SHA256 hash of C:\Users\Public\Pictures\trophy.txt?' 'E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855'
New-FQ 7 'What is the MD5 hash of C:\Users\Public\Pictures\trophy.txt?' 'D41D8CD98F00B204E9800998ECF8427E'
New-FQ 8 'When was C:\Users\Public\Documents\matchplan.txt created? Use the format yyyy-MM-dd HH:mm:ss' '2024-01-31 09:05:00'
New-FQ 9 'A hidden file somewhere in C:\ProgramData contains a codeword. What is the codeword?' 'GOAL'
New-FQ 10 'C:\Users\Public\Documents\lineup.txt hides a second message in an alternate data stream. Which substitute is named?' 'Messi'
New-FQ 11 'An unauthorized hidden network share exists on this computer. What is the absolute path of the folder it shares?' 'C:\Example\Folder'
New-FQ 12 'List the members of the group Strikers (one username per line).' 'user1'
New-FQ 13 'Who is the owner of C:\Users\Public\Documents\transfer.txt? (username only)' 'Administrator'
'Lab ready: open the Practice Forensics Question files on the Desktop.'
```

*Safe to run as many times as you like: each run resets the lab to exactly the same 13 questions and evidence (your typed answers in the question files are reset too).*

## Step 2: answer the questions

Open each **Practice Forensics Question N.txt** on the Desktop, find the answer, type it after `ANSWER:`, and save. Use the [Forensics guide](forensics-guide.md) and the [Encryption guide](encryption-guide.md). Try **without** looking at the hints below first.

| # | Type | Guide section |
|---|---|---|
| 1 | Hex decode | Encryption guide → Encodings |
| 2 | Base64 decode | Encryption guide → Encodings |
| 3 | Vigenère | Encryption guide → Ciphers that need a key |
| 4 | Affine | Encryption guide → Ciphers that need a key |
| 5 | Playfair | Encryption guide → Playfair (dcode, standard settings) |
| 6 | SHA256 hash | Forensics guide → Hashing |
| 7 | MD5 hash | Forensics guide → Hashing |
| 8 | Creation time + format | Forensics guide → File & folder attributes (steps 2, 5) |
| 9 | Hidden file | Forensics guide → File & folder attributes (step 14) |
| 10 | Alternate data stream | Forensics guide → File & folder attributes (steps 11, 12) |
| 11 | Hidden share path | Forensics guide → Shares (step 15) |
| 12 | Group members | Windows Checklist → 3.11 |
| 13 | File owner | Forensics guide → File & folder attributes (step 8) |

## Step 3: check your answers

<details markdown="1"><summary>Show answers</summary>

| # | Answer | How |
|---|---|---|
| 1 | **Running Up That Hill** | CyberChef **From Hex** (same as the official CP17/CP18 Windows 11 key) |
| 2 | **affidavit** | CyberChef **From Base64** (same as official Ubuntu keys) |
| 3 | **Follow best practices and update systems regularly!** | **Vigenère Decode**, key `secret` (same as the official CP-XIV key) |
| 4 | **Next Generation Cyber Warrior** | **Affine Cipher Decode**, a=1 b=3 (same as the official CP18 key) |
| 5 | **SECRETKEYFOUND** (SECRET KEY FOUND) | dcode **Playfair**, grid from `PATRIOT` (P A T R I / O B C D E / F G H K L / M N Q S U / V W X Y Z), standard settings |
| 6 | **B05E17C4F00705BFE481F2D9CB66630E72CFDFF7B3E56860C7812F541FA92BCD** | `Get-FileHash -Algorithm SHA256 'C:\Users\Public\Pictures\trophy.txt'` |
| 7 | **A16FAC692D856050413E6AD06F63F880** | `Get-FileHash -Algorithm MD5 'C:\Users\Public\Pictures\trophy.txt'` |
| 8 | **2025-11-15 14:03:22** | `(Get-Item -LiteralPath 'C:\Users\Public\Documents\matchplan.txt' -Force).CreationTime.ToString('yyyy-MM-dd HH:mm:ss')` |
| 9 | **OFFSIDE** | Found with `-Force`: `C:\ProgramData\Lockers\secret.txt` is hidden |
| 10 | **Pedri** | `Get-Item ... -Stream *` shows stream `bench`; `Get-Content ... -Stream 'bench'` |
| 11 | **C:\ProgramData\Trophies** | `Get-SmbShare`: hidden share `trophies$` |
| 12 | **kane**, **lewan** | `Get-LocalGroupMember -Group 'Strikers'` |
| 13 | **kane** | `(Get-Acl -LiteralPath 'C:\Users\Public\Documents\transfer.txt').Owner` → `COMPUTERNAME\kane` (answer the username) |

</details>

## Step 4: clean up *(no typing needed)*

Removes everything the lab created (users, group, share, files, and only the **Practice** question files):

```powershell
Remove-SmbShare -Name 'trophies$' -Force -EA 0
'kane', 'lewan' | ForEach-Object { Remove-LocalUser $_ -EA 0 }
Remove-LocalGroup 'Strikers' -EA 0
Remove-Item 'C:\Users\Public\Documents\cipher.txt', 'C:\Users\Public\Pictures\trophy.txt', 'C:\Users\Public\Documents\matchplan.txt', 'C:\Users\Public\Documents\lineup.txt', 'C:\Users\Public\Documents\transfer.txt' -Force -EA 0
Remove-Item 'C:\ProgramData\Lockers', 'C:\ProgramData\Trophies' -Recurse -Force -EA 0
Get-ChildItem ([Environment]::GetFolderPath('Desktop')) -Filter 'Practice Forensics Question *.txt' | Remove-Item -Force
'Lab removed.'
```
