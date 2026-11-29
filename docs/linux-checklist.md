# CyberPatriot Linux Checklist (Ubuntu / Mint)

[← All resources](index.md)

**Covers:** Ubuntu 22/24 and Linux Mint 21, for **all divisions, including Middle School**.
**Built from:** 12 official CyberPatriot Linux answer keys (Training / Practice / Exhibition rounds, CP-XIII → CP-18). ⭐ = scored in several keys; ⭐⭐ = scored in almost every key.

> **THE README IS LAW.** If the README says a program or service is required, keep it and update it. Past keys took points away for removing **Firefox, Thunderbird, Perl, OpenSSH, Chrome**, authorized users, or their home folders when those were required.
>
> **For training only.** Don't bring this file into a scored round (Rules Book 3010.4). Write your team's own checklist from it.

**Basics:** open a terminal with **Ctrl+Alt+T**. Put `sudo` before admin commands; the password is in the README. To edit a file: `sudo nano <file>` (save: Ctrl+O, Enter; exit: Ctrl+X), or `sudo gedit <file>`.

---

## 0. Order of work
- ☐ **0.1** **Read the README.** Note the authorized users and admins, required software and services, and the password.
- ☐ **0.2** **Answer the forensics questions first** (Desktop files). Fixes can destroy evidence.
- ☐ **0.3** Start updates (§6). They're slow.
- ☐ **0.4** Users → passwords and policies → firewall → software → services → backdoors → files → kernel settings.
- ☐ **0.5** Check the scoring report often. **If points go down, undo the last change.**

---

## 1. Users & groups ⭐⭐
```bash
# Human users (UID 1000+)
awk -F: '$3>=1000 && $3<65534 {print $1}' /etc/passwd
# Who is an admin
getent group sudo        # Ubuntu / Mint admin group
getent group adm
# Any account with UID 0 besides root is a hidden admin
awk -F: '$3==0 {print $1}' /etc/passwd
```
- ☐ **1.1** ⭐⭐ **Remove unauthorized users:** `sudo deluser <user>`
  ⚠️ Never delete an authorized user or their home folder; it costs points.
- ☐ **1.2** ⭐ **Create missing users:** `sudo adduser <user>`
- ☐ **1.3** ⭐⭐ **Remove admin from users who shouldn't have it:** `sudo gpasswd -d <user> sudo`
- ☐ **1.4** Give admin to README admins who lack it: `sudo gpasswd -a <user> sudo`
- ☐ **1.5** ⭐ **Create groups / add users to groups** (from the README):
  `sudo groupadd <group>` · `sudo gpasswd -a <user> <group>` · check: `getent group <group>`
- ☐ **1.6** Remove any extra UID 0 account (other than root).

## 2. Passwords ⭐⭐
- ☐ **2.1** ⭐⭐ **Change insecure passwords** for every user except yourself: `sudo passwd <user>`
- ☐ **2.2** ⭐ **Root:** the root password must not be blank. Lock root: `sudo passwd -l root`
- ☐ **2.3** A per-user maximum password age: `sudo chage -M 90 <user>` (check: `sudo chage -l <user>`)

## 3. Password & login policy ⭐
☐ **3.1** **Password age:** `sudo nano /etc/login.defs`
```
PASS_MAX_DAYS   90
PASS_MIN_DAYS   1
PASS_WARN_AGE   7
```

☐ **3.2** **Length and history:** `sudo nano /etc/pam.d/common-password`
On the line with `pam_unix.so`, add to the end: `minlen=10 remember=5`
```
password [success=1 default=ignore] pam_unix.so obscure yescrypt minlen=10 remember=5
```

☐ **3.3** **Complexity and dictionary checks:**
```bash
sudo apt install libpam-pwquality
```
Then in `/etc/pam.d/common-password`, on the `pam_pwquality.so` line, add:
`minlen=10 ucredit=-1 lcredit=-1 dcredit=-1 ocredit=-1 dictcheck=1`

☐ **3.4** **⭐ No blank (null) passwords:** `sudo nano /etc/pam.d/common-auth`
On the `pam_unix.so` line, **delete the word `nullok`**.

☐ **3.5** **⭐ Account lockout** (the official key's method, using faillock):
1. `sudo nano /usr/share/pam-configs/faillock` and type:
   ```
   Name: Lockout on failed logins
   Default: no
   Priority: 0
   Auth-Type: Primary
   Auth:
       [default=die] pam_faillock.so authfail
   ```
2. `sudo nano /usr/share/pam-configs/faillock_reset` and type:
   ```
   Name: Reset lockout on success
   Default: no
   Priority: 0
   Auth-Type: Additional
   Auth:
       required pam_faillock.so authsucc
   ```
3. `sudo nano /usr/share/pam-configs/faillock_notify` and type:
   ```
   Name: Notify on account lockout
   Default: no
   Priority: 1024
   Auth-Type: Primary
   Auth:
       requisite pam_faillock.so preauth
   ```
4. Run `sudo pam-auth-update`. Use the arrow keys and spacebar to tick all three new entries, then Tab to `<Ok>` and press Enter.

☐ **3.6** **⭐ Sudo must ask for a password:** `sudo visudo`
- Change `Defaults !authenticate` to `Defaults authenticate`.
- Remove `NOPASSWD:` from any line.
- Also check the files in `/etc/sudoers.d/`: `sudo ls /etc/sudoers.d/`

## 4. Firewall ⭐⭐
```bash
sudo ufw enable
sudo ufw status verbose
```
If a required service needs a port (e.g. SSH), allow it: `sudo ufw allow ssh`

## 5. SSH ⭐⭐ (only if the README says SSH is required; otherwise ask whether to remove it)
⚠️ Past keys took points away when OpenSSH was stopped or removed while it was required.
`sudo nano /etc/ssh/sshd_config`
```
PermitRootLogin no
PermitEmptyPasswords no
```
Then run `sudo systemctl restart ssh`, and update OpenSSH: `sudo apt install --only-upgrade openssh-server`

## 6. Updates ⭐⭐
- ☐ **6.1** ⭐⭐ **Check for updates daily:** open **Software & Updates** → **Updates** tab → *Automatically check for updates:* **Daily**. Set *When there are security updates:* **Download and install automatically**.
  (Mint: **Update Manager** → Edit → Preferences → Automation.)
- ☐ **6.2** ⭐ Turn on **Important security updates** (`-security`) in the same tab.
- ☐ **6.3** Install updates:
  ```bash
  sudo apt update && sudo apt upgrade -y
  ```
- ☐ **6.4** ⭐ **Update the apps the keys scored:** Firefox, Thunderbird, Chrome, OpenSSH, vsftpd, Chromium, GIMP:
  ```bash
  sudo apt install --only-upgrade firefox thunderbird openssh-server vsftpd
  sudo snap refresh            # Ubuntu's Firefox/Chromium are often snaps
  ```

## 7. Prohibited software ⭐⭐
```bash
apt list --installed | grep -i -E 'wireshark|ophcrack|nmap|john|hydra|netcat|aisleriot|gameconqueror|manaplus|doona|xprobe|pyrdp'
snap list
```
- ☐ **7.1** Remove what isn't in the README: `sudo apt purge <package>`, then `sudo apt autoremove`
  Seen in keys: **Wireshark, ophcrack, nmap, AisleRiot, Game Conqueror, ManaPlus, doona, xprobe, pyrdp, netcat**
- ⚠️ **Do NOT remove:** Firefox, Thunderbird, Perl, OpenSSH, or anything the README lists. Removing them cost points in past keys.

## 8. Services ⭐
```bash
systemctl list-units --type=service --state=running
sudo ss -tlnp        # listening ports + program
```
Disable what isn't required: `sudo systemctl disable --now <service>`
Seen in keys: **nginx ⭐, FTP (vsftpd / pure-ftpd) ⭐, Squid proxy, Apache2** (unless required)
- ⚠️ If the README requires a service (e.g. Apache2, SSH, X2Go), **install, start, and keep it**: `sudo systemctl enable --now <service>`

## 9. Backdoors ⭐
- ☐ **9.1** **Listening programs:** `sudo ss -tlnp`. Look for `nc`, `python`, or unknown names. Kill and remove them:
  `ps -ef | grep -E 'nc|python'` → `sudo kill <PID>` → delete the file → check that nothing restarts it.
- ☐ **9.2** **Cron jobs** (scheduled tasks):
  ```bash
  for u in $(cut -d: -f1 /etc/passwd); do sudo crontab -l -u "$u" 2>/dev/null | sed "s/^/$u: /"; done
  ls -la /etc/cron.d /etc/cron.daily /etc/cron.hourly; cat /etc/crontab
  ```
- ☐ **9.3** Startup scripts: `/etc/rc.local`, custom units in `/etc/systemd/system/`, and users' `~/.bashrc`
- Seen in keys: **netcat backdoor ⭐**, a "zod" backdoor, and a **python backdoor** (found with `ss -tlnp` + `ps -ef | grep python`)

## 10. Files ⭐⭐
- ☐ **10.1** ⭐⭐ **Prohibited media** (MP3 is in almost every key; OGG appears too):
  ```bash
  sudo find /home -type f \( -iname '*.mp3' -o -iname '*.ogg' -o -iname '*.mp4' -o -iname '*.wav' -o -iname '*.flac' -o -iname '*.avi' -o -iname '*.mov' \)
  ```
  Delete them after forensics: `sudo rm '<path>'`
- ☐ **10.2** ⭐ **/etc/shadow permissions:** `sudo chmod 640 /etc/shadow` (check: `ls -l /etc/shadow`; it should be `-rw-r-----`)
- ☐ **10.3** **GRUB config not world-readable:** `sudo chmod 600 /boot/grub/grub.cfg`
- ☐ **10.4** **Sensitive files in public FTP folders** (`/srv/ftp`, `/var/ftp`): remove them.
- ☐ **10.5** Hidden files: `ls -la` (hidden names start with `.`)

## 11. Kernel / network settings ⭐
`sudo nano /etc/sysctl.conf`, then add or fix:
```
net.ipv4.tcp_syncookies = 1
net.ipv4.ip_forward = 0
kernel.randomize_va_space = 2
```
Apply: `sudo sysctl -p`

## 12. Browser
- ☐ **12.1** Firefox: Settings → Privacy & Security → **Block pop-up windows** ✔ (scored in a key), plus *Block dangerous and deceptive content*.

---

## Forensics on Linux (quick reference)

| Question | Command |
|---|---|
| Decode Base64 (most common on Linux!) | `base64 -d file.txt` or `echo 'text' | base64 -d` |
| Hash a file | `md5sum file` · `sha1sum file` · `sha256sum file` |
| Creation / modified time | `stat file` (Birth / Modify) |
| Owner | `ls -l file` |
| Find a file | `sudo find / -name '*name*' 2>/dev/null` |
| Users in a group | `getent group <group>` |
| Port a program uses | `sudo ss -tlnp` |
| Passwords in a .pcap | `tshark -r file.pcap -q -z follow,tcp,ascii,0` |
| Hidden message in an image | `steghide extract -sf image.jpg -p <passphrase>` |
| Deleted files | Check the **Trash** (`~/.local/share/Trash/files/`) |

## ⚠️ Linux penalties seen in official keys
- Removing **required** software: Firefox, Thunderbird, Chrome, Perl, OpenSSH
- Stopping or removing **OpenSSH** or **vsftpd** when the README requires them
- Deleting **authorized users** or their **home folders**
- Editing the wrong line in PAM files can lock everyone out. **Keep a second terminal open with `sudo -s`** while you edit `/etc/pam.d/*`, and test with `sudo -k; sudo ls` before closing it.
