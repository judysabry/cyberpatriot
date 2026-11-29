# Encryption & Encoding Guide

[← All resources](index.md)

How to recognize and decode every cipher type that comes up in CyberPatriot forensics questions. Every example below was generated and checked by code.

**Main tools:**
- [**CyberChef**](https://gchq.github.io/CyberChef/): type the operation name in the "Operations" search box on the left and drag it into "Recipe". Paste your text into "Input".
- [**dcode.fr**](https://www.dcode.fr/cipher-identifier): one page per cipher (links below). Start with the [**Cipher Identifier**](https://www.dcode.fr/cipher-identifier) if you don't know the type.

> In a round, use only free public tools that weren't made for CyberPatriot, like these two. Pick the operation yourself instead of using CyberChef's "Magic" operation.

---

## Step 1: Identify it

> ### 🔍 Don't know the cipher? → [dcode Cipher Identifier](https://www.dcode.fr/cipher-identifier)
> 1. Paste the encrypted text into the box.
> 2. Click **Analyze**.
> 3. It lists the most likely ciphers, best match first. Click the top one to open its decoder (the text carries over), then decrypt.
> 4. If the result is nonsense, go back and try the next cipher on the list.


**Read the hint first.** It usually names the cipher through wordplay.

| Hint says | Cipher |
|---|---|
| "Play within the rules", "fair play" | **Playfair** |
| "Caesar", "emperor", "shift" | **Caesar** |
| "13", "rotate" | **ROT13** |
| "keyword", "Vigenère", "French diplomat" | **Vigenère** |
| "a = …, b = …" (two numbers) | **Affine** |
| "mirror", "reverse alphabet" | **Atbash** |
| "fence", "zigzag", "rails" | **Rail Fence** |
| "base 16" | **Hex** |
| "64" | **Base64** |

**Then check what the text looks like:**

| What you see | Most likely |
|---|---|
| Only `0-9` and `a-f`, even length | **Hex** |
| Letters, digits, `+` `/`, often ends with `=` | **Base64** |
| Only `A-Z` and `2-7`, often ends with several `=` | **Base32** |
| Only `0` and `1`, groups of 8 | **Binary** |
| Numbers 32–126 separated by spaces | **Decimal (ASCII codes)** |
| `%20`, `%21` … | **URL encoding** |
| Dots and dashes | **Morse** |
| Letters with spaces, normal word lengths, no key given | **Caesar / ROT13 / Atbash** |
| Letters plus a keyword given, any length | **Vigenère** |
| Letters only, even length, no J, no doubled pairs, keyword given | **Playfair** |
| Letters with spaces, a = / b = given | **Affine** |
| A long hex string, no hint to decode it (32 / 40 / 64 characters) | A **hash** (see Part 4); you compute these, you don't decode them |

---

## Part 1: Encodings (no key; anyone can reverse them)

| Type | Example → decoded | CyberChef operation | dcode |
|---|---|---|---|
| **Hex** | `48454c4c4f20574f524c44` → HELLO WORLD | From Hex | [ASCII code](https://www.dcode.fr/ascii-code) |
| **Base64** | `SEVMTE8gV09STEQ=` → HELLO WORLD | From Base64 | [Base64](https://www.dcode.fr/base-64-encoding) |
| **Base32** | `JBCUYTCPEBLU6USMIQ======` → HELLO WORLD | From Base32 | [Base32](https://www.dcode.fr/base-32-encoding) |
| **Binary** | `01001000 01001001` → HI | From Binary | [Binary](https://www.dcode.fr/binary-code) |
| **Decimal** | `72 73` → HI | From Decimal | [ASCII code](https://www.dcode.fr/ascii-code) |
| **URL** | `HELLO%20WORLD%21` → HELLO WORLD! | URL Decode | [URL decoder](https://www.dcode.fr/url-decoder) |
| **Morse** | `.... . .-.. .-.. ---` → HELLO | From Morse Code | [Morse](https://www.dcode.fr/morse-code) |

**Offline in PowerShell (no website needed):**
```powershell
-join ('48454c4c4f20574f524c44' -split '(..)' | ? {$_} | % {[char][Convert]::ToByte($_,16)})
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('SEVMTE8gV09STEQ='))
```

- Hex -\> text
- Base64 -\> text

**Tip:** encodings can be stacked (e.g. Base64 of Hex). If the output still looks encoded, decode it again. In CyberChef, add a second operation to the recipe.

---

## Part 2: Classical ciphers, no key needed

### Caesar
- **How it works:** every letter shifts the same number of places (A→D with shift 3).
- **Example:** `KHOOR ZRUOG` (shift 3) → HELLO WORLD
- **Solve:** [dcode Caesar](https://www.dcode.fr/caesar-cipher) → use its **brute-force** option (tests all 25 shifts) and read the result that makes words. In CyberChef, use "ROT13" and change the amount until it reads.

### ROT13
- **How it works:** a Caesar shift of exactly 13, so the same step encodes and decodes.
- **Example:** `URYYB JBEYQ` → HELLO WORLD
- **Solve:** CyberChef "ROT13" · [dcode ROT13](https://www.dcode.fr/rot-13-cipher)

### Atbash
- **How it works:** the alphabet reversed (A↔Z, B↔Y, C↔X…).
- **Example:** `SVOOL DLIOW` → HELLO WORLD
- **Solve:** CyberChef "Atbash Cipher" · [dcode Atbash](https://www.dcode.fr/atbash-cipher)

### Monoalphabetic substitution (no key given)
- **How it works:** each letter is swapped for another letter in a fixed but random pattern.
- **Solve:** [dcode Substitution](https://www.dcode.fr/monoalphabetic-substitution) → use the automatic decryption (it solves by letter frequency). This works best on longer text.

---

## Part 3: Classical ciphers that need a key

### Affine (needs two numbers, a and b)
- **How it works:** each letter becomes (a × letter + b) mod 26. **a = 1 is just a Caesar shift of b.**
- **Example:** `RCLLA OAPLX` with a=5, b=8 → HELLO WORLD
- **Solve:** CyberChef "Affine Cipher Decode" → enter a and b · [dcode Affine](https://www.dcode.fr/affine-cipher)
- **From the official keys:** a=1, b=3 decoded to "Next Generation Cyber Warrior".

### Vigenère (needs a keyword)
- **How it works:** a Caesar shift that changes with each letter of the repeating keyword.
- **Example:** `KXRKGIKXBKAL` with key `KEY` → ATTACKATDAWN
- **Solve:** CyberChef "Vigenère Decode" → enter the key · [dcode Vigenère](https://www.dcode.fr/vigenere-cipher) (it can also find the key automatically if none is given)
- **From the official keys:** key `secret` decoded to "Follow best practices and update systems regularly!"

### Playfair (needs a keyword; letters in pairs)
- **How it works:** a 5×5 grid built from the keyword (no J); the text is encrypted two letters at a time.
- **Example:** `XGYCRS` with keyword `CYBER` → SECRET
- **Solve:** [dcode Playfair](https://www.dcode.fr/playfair-cipher). **CyberChef has no Playfair operation.**
  1. Paste the ciphertext into "PlayFair ciphertext".
  2. Type the grid into the 25 squares: the keyword's letters (skipping repeats), then the rest of the alphabet without J.
  3. Use the **standard settings**: Shift if same row = **Cell on the left**, Shift if same column = **Cell above**, Order of letter elsewhere = **Same row as letter 1 first**.
  4. Click "Decrypt PlayFair", then add spaces and remove any filler **X**.
- **Building the grid** (keyword `WORLDCUP`):
  ```
  W O R L D
  C U P A B
  E F G H I
  K M N Q S
  T V X Y Z
  ```
- **Nonsense result?** Check the grid for a typo first, then check the three settings.

### Rail Fence (needs the number of rails)
- **How it works:** the text is written in a zigzag across N rows, then read row by row.
- **Example:** `WECRERDSOEEAIVD` with 3 rails → WEAREDISCOVERED
- **Solve:** CyberChef "Rail Fence Cipher Decode" → set "Key" to the number of rails · [dcode Rail Fence](https://www.dcode.fr/rail-fence-cipher) (it can try every rail count)

### Bifid (needs a keyword; 5×5 grid like Playfair)
- **Solve:** CyberChef "Bifid Cipher Decode" → enter the keyword · [dcode Bifid](https://www.dcode.fr/bifid-cipher)
- **Telling it apart from Playfair:** if Playfair gives nonsense with the right grid, try Bifid.

---

## Part 4: Hashes (one-way; you calculate them, you never "decrypt" them)
A forensics question asks you to **compute** the hash of a file. Use PowerShell:

| Hash | Length (hex chars) | Command |
|---|---|---|
| **MD5** | 32 | `Get-FileHash -Algorithm MD5 C:\path\file` |
| **SHA-1** | 40 | `Get-FileHash -Algorithm SHA1 C:\path\file` |
| **SHA-256** | 64 | `Get-FileHash -Algorithm SHA256 C:\path\file` |
| **SHA-512** | 128 | `Get-FileHash -Algorithm SHA512 C:\path\file` |
| **RIPEMD-160** | 40 | `Get-FileHash -Algorithm RIPEMD160 C:\path\file`: **Windows PowerShell 5.1 only** (the blue window), not PowerShell 7 |

- Copy the value under **Hash**.
- Hash the exact file named in the question, **before** opening or editing it.
- To hash a piece of text instead of a file: CyberChef "MD5" / "SHA2" (set the size to 256), or [dcode hash functions](https://www.dcode.fr/hash-function).

---

## Part 5: Modern encryption (AES, RSA)
You can't break this without a key. If it appears, the question will give you the key (and IV). Decrypt with CyberChef "AES Decrypt": paste the key and IV and pick the mode the question states. This is rare in CyberPatriot.

---

## Past questions from official answer keys

Every encoding, cipher, and hash question found in **28 released CyberPatriot answer keys** (Training / Practice / Exhibition rounds, CP-XIII → CP-18). Click a key to open the PDF. Try each one before revealing the answer.

### Ciphers & encodings

| # | Type | Question | Appeared in |
|---|---|---|---|
| 1 | **Hex** | Decode `52756e6e696e6720557020546861742048696c6c` (a message for mmayfield) | [CP-XVI Win10 Training](https://mhscyber.pages.dev/keys/windows/CPXVI_Win10_Training_Answer_Key.pdf) · [CP17 Win11 Practice](https://mhscyber.pages.dev/keys/windows/CP17_Win11_Practice_Answer_Key.pdf) · [CP18 Win11 Practice](https://mhscyber.pages.dev/keys/windows/CP18_Win11_Practice_Answer_Key.pdf) |
| 2 | **Base64** | Decode the message left on the Desktop | [CP-XVI Ubuntu22 Training](https://mhscyber.pages.dev/keys/linux/CPXVI_Ubuntu22_Training_Answer_Key.pdf) · [CP-XVI Ubuntu22 Training 2](https://mhscyber.pages.dev/keys/linux/CPXVI_Ubuntu22_Training2_Answer_Key.pdf) · [CP17 Ubuntu22 Practice](https://mhscyber.pages.dev/keys/linux/CP17_Ubuntu22_Practice_Answer_Key.pdf) · [CP18 Ubuntu22 Exhibition](https://mhscyber.pages.dev/keys/linux/CP18_Ubuntu22_Exhibition_Round_Answer_Key.pdf) |
| 3 | **Base64 → task** | Decode `task.txt`, follow its instructions, and name the animal you find | [CP18 Ubuntu22 Training](https://mhscyber.pages.dev/keys/linux/CP18_Ubuntu22_Training_Answer_Key.pdf) · [CP18 Ubuntu22 Training 2](https://mhscyber.pages.dev/keys/linux/CP18_Ubuntu22_Training2_Answer_Key.pdf) · [CP17 Ubuntu22 Training 2](https://mhscyber.pages.dev/keys/linux/CP17_Ubuntu22_Training2_Answer_Keyold.pdf) |
| 4 | **Base64** | Decode an encrypted message | [CP-XIII Win10 Training](https://mhscyber.pages.dev/keys/windows/CPXIII_Windows10_Training_Answer_Key.pdf) |
| 5 | **Vigenère** | Decrypt `cipher.txt` in esbern's Documents; the hint gives key `secret` | [CP-XIV Win10 Practice](https://mhscyber.pages.dev/keys/windows/CP-XIV_Windows10_Practice_Answer_Key.pdf) |
| 6 | **Affine** | Decrypt `thisisaffinecode.txt` (in Public Downloads) with a=1, b=3 | [CP18 Win10 Training](https://mhscyber.pages.dev/keys/windows/CP18_Win10_Training_Answer_Key.pdf) |
| 7 | **Base64 + steganography + MD5** | Decode a passphrase in `override.txt`, use it to extract a hidden message from `stanlee.jpg`, and give the message's MD5 | [CP18 Mint21 Training 2](https://mhscyber.pages.dev/keys/linux/CP18_Mint21_Training2_Answer_Key.pdf) |

<details markdown="1"><summary>Answers</summary>

1. **Running Up That Hill** (Hex → text with CyberChef "From Hex")
2. **affidavit** (CyberChef "From Base64")
3. The decoded text says a file was moved from perry's Downloads to Documents. Open `l.jpg` there: **lion**
4. The key gives no answer text. Decode it with "From Base64"
5. **Follow best practices and update systems regularly!** (CyberChef "Vigenère Decode", key `secret`)
6. **Next Generation Cyber Warrior** (Affine with a=1 is a Caesar shift of 3. CyberChef "Affine Cipher Decode", a=1, b=3)
7. `base64 -d` the passphrase (**VisionsAcademy**), then `steghide extract -p VisionsAcademy -sf stanlee.jpg`, then `md5sum message.txt`
</details>

### Hashes

| # | Hash | Question | Appeared in |
|---|---|---|---|
| 8 | **RIPEMD-160** | Hash `nina.jpg` in eleven's Pictures | [CP-XVI Win10 Training](https://mhscyber.pages.dev/keys/windows/CPXVI_Win10_Training_Answer_Key.pdf) · [CP17 Win11 Practice](https://mhscyber.pages.dev/keys/windows/CP17_Win11_Practice_Answer_Key.pdf) · [CP18 Win11 Practice](https://mhscyber.pages.dev/keys/windows/CP18_Win11_Practice_Answer_Key.pdf) |
| 9 | **SHA-256** | Hash `jarlsberg.png` on the Desktop | [CP-XIV Server2019 Practice](https://mhscyber.pages.dev/keys/server/CPXIV_Server2019_Practice_Answer_Key.pdf) · [CP17 Server2019 Training](https://mhscyber.pages.dev/keys/server/CP17_Server2019_Training_Answer_Key.pdf) · [CP18 Server2019 Training](https://mhscyber.pages.dev/keys/server/CP18_Server2019_Training_Answer_Key.pdf) · [CP18 Server2019 Training 2](https://mhscyber.pages.dev/keys/server/CP18_Server2019_Training2_Answer_Key.pdf) |
| 10 | **MD5** | Hash Dr. Wells' `Flash_Research.txt` | [CP-XIII Win10 Training](https://mhscyber.pages.dev/keys/windows/CPXIII_Windows10_Training_Answer_Key.pdf) |

<details markdown="1"><summary>Answers</summary>

8. `Get-FileHash -Algorithm RIPEMD160 C:\Users\eleven\Pictures\nina.jpg` (Windows PowerShell 5.1)
9. `Get-FileHash -Algorithm SHA256 .\jarlsberg.png`
10. `Get-FileHash -Algorithm MD5 C:\Users\hwells\Documents\Flash_Research.txt`

The hash value depends on the file in the image, so the keys show the method, not the value.
</details>

**Patterns:** Base64 and Hex are by far the most common. Expect at least one decode and one hash question per image. Keyed ciphers (Vigenère, Affine, Playfair) always give the key or numbers in the question or hint.

All keys: [mhscyber.pages.dev/archive.html](https://mhscyber.pages.dev/archive.html)

---

## Routine for every encoded or encrypted question
1. **Read the hint.** It usually names the cipher.
2. **Check what the text looks like** against the Step 1 table.
3. Not sure? Run [dcode Cipher Identifier](https://www.dcode.fr/cipher-identifier).
4. **Decode it** with the matching tool.
5. **Clean up:** add spaces back, remove filler X's (Playfair), and check that I/J reads right.
6. Type the answer after `ANSWER:` in the format of the example, and **save the file**.

---

## Decoder tool

Paste the encrypted or encoded text, and add the key if the question gives one. The tool tries every method in this guide that fits and puts the result that reads most like English first. Each result shows the CyberChef or dcode steps to get the same answer yourself.

> **For practice only.** This tool was made for CyberPatriot, so it isn't allowed in a round. In a round, use CyberChef or dcode with the steps shown under each result.

**Key box:** type a keyword for Vigenère, Playfair, or Bifid (`secret`), one number for a Caesar shift or the number of Rail Fence rails (`3`), or two numbers for Affine (`a=5 b=8` or `5,8`).

<div id="decoder-tool"></div>
<script src="{{ '/assets/decoder.js' | relative_url }}?v={{ site.time | date: '%s' }}"></script>
