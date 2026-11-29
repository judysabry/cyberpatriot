# CyberPatriot Windows Master Checklist (CP-XIX, 2026-27 season)
[← All resources](index.md)

**Covers:** Windows 10 / 11, Windows Server 2019 / 2022. **All divisions, including Middle School** (Middle School: §0–11; §12 is Server-only). For Ubuntu/Mint, see the [Linux Checklist](linux-checklist.md).
**Merged from:** your checklist, the noweshere gist, UAA "Securing CyberPatriot Windows Hosts", the Marshall "Ultimate Windows Checklist", the WPI checklist, a CP-XVII practice-round scoring log, a real CP scoring-engine config (D4stiny), and CIS/ASD baselines. Sources are listed at the end.

> **THE README IS LAW.** If anything here conflicts with the README, the README wins. Never disable, delete, or uninstall something the README says is required ("critical services" and authorized users/apps).
>
> ⭐ = scored in past rounds or practice keys. Do these first.
> ⚠️ = can cost points or break the image if done blindly.

**Shortcuts:** `Win+R`, then type the command, then **`Ctrl+Shift+Enter`** runs it as administrator. On a Mac VM, the Command key = the Windows key, and `Ctrl+G` grabs input in VMware.
`Win+X` → *Terminal (Admin)* opens an admin PowerShell. `Ctrl+Shift+Esc` opens Task Manager.

---

## 0. Competition Workflow (in this order)

1. ☐ **Read the README completely.** Write down: authorized users and admins, required services/apps, prohibited files and software, special instructions, and the password of the account you're logged in as.
2. ☐ **Open every Forensics Question.** Answer them *before* deleting or changing anything they reference. Changes can destroy evidence.
3. ☐ **Start Windows Update now.** It's slow, so let it run in the background (§6).
4. ☐ Run the **read-only recon snippet** (§1) so you have a snapshot of the starting state.
5. ☐ Users and groups (§2), then Policies (§3), then Defender/Firewall (§4–5), then Software (§7), then Services/Features (§8), then Persistence/Backdoors (§9), then Files (§10), then Network/Remote (§11), then Server roles (§12).
6. ☐ **Check the scoring report after every few changes.** If points go DOWN, undo the last change immediately.
7. ☐ Restart after updates and installs (write down passwords first!), then re-check the scoring report.
8. ☐ Final pass (§14).

**Team split suggestion (2–3 people per image):** Person A: forensics, users, policies. Person B: software, services, persistence, files.

---

## 1. Read-Only Recon Snippet (paste into admin PowerShell; changes nothing)
Saves a full snapshot to `Desktop\recon.txt`. Compare it against the README.

```powershell
$o="$env:USERPROFILE\Desktop\recon.txt"
& {
"=== USERS ==="; Get-LocalUser | ft Name,Enabled,PasswordRequired,PasswordExpires,UserMayChangePassword,LastLogon -AutoSize
"=== ADMINISTRATORS ==="; Get-LocalGroupMember Administrators
"=== ALL GROUP MEMBERS ==="; Get-LocalGroup | % { "--- $($_.Name)"; Get-LocalGroupMember $_ -EA 0 | % Name }
"=== SHARES ==="; Get-SmbShare | ft Name,Path,Description -AutoSize
"=== LISTENING PORTS ==="; Get-NetTCPConnection -State Listen | sort LocalPort | select LocalAddress,LocalPort,OwningProcess,@{n='Process';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} | ft -AutoSize
"=== RUNNING / AUTO SERVICES ==="; Get-CimInstance Win32_Service | ? {$_.StartMode -eq 'Auto' -or $_.State -eq 'Running'} | sort Name | ft Name,State,StartMode,PathName -AutoSize
"=== NON-MICROSOFT SCHEDULED TASKS ==="; Get-ScheduledTask | ? TaskPath -notlike '\Microsoft\*' | % { "$($_.TaskPath)$($_.TaskName) [$($_.State)] -> $($_.Actions.Execute) $($_.Actions.Arguments)" }
"=== RUN KEYS ==="; 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' | % { "--- $_"; Get-ItemProperty $_ -EA 0 | select * -ExcludeProperty PS* | fl }
"=== INSTALLED PROGRAMS ==="; Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*,HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*,HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | ? DisplayName | sort DisplayName | ft DisplayName,DisplayVersion,Publisher -AutoSize
"=== HOSTS FILE (non-comment lines) ==="; Get-Content C:\Windows\System32\drivers\etc\hosts | ? {$_ -notmatch '^\s*#' -and $_.Trim()}
"=== DEFENDER ==="; Get-MpComputerStatus | fl AMServiceEnabled,AntivirusEnabled,RealTimeProtectionEnabled,IsTamperProtected,AntivirusSignatureLastUpdated
"=== DEFENDER EXCLUSIONS ==="; Get-MpPreference | fl ExclusionPath,ExclusionExtension,ExclusionProcess
"=== FIREWALL ==="; Get-NetFirewallProfile | ft Name,Enabled,DefaultInboundAction,DefaultOutboundAction
} *>&1 | Out-String -Width 400 | Out-File $o
notepad $o
```

---

## 2. Users & Groups
Tools: `lusrmgr.msc` (not on Home edition), `compmgmt.msc` → Local Users and Groups, `netplwiz` / `control userpasswords2`

### Accounts
- ☐ ⭐ **Delete or disable users not in the README.** `Remove-LocalUser -Name <user>` or `net user <user> /delete`.
  ⚠️ If unsure, **disable** instead: `Disable-LocalUser <user>`. Recreating a deleted user with the same name gets a new SID, so it may not restore the points.
- ☐ ⭐ **Create missing users and groups** that the README lists: `net user <name> <Password> /add` and `net localgroup <group> /add`.
- ☐ ⭐ **Disable Guest:** `net user Guest /active:no`
- ☐ ⭐ **Disable the built-in Administrator** if you are NOT logged in as it: `net user Administrator /active:no`
- ☐ Rename Administrator and Guest (secpol → Security Options → *Accounts: Rename…*). Do this only if the README doesn't forbid it, and don't rename the account you're logged in as.
- ☐ Look for hidden users: accounts ending in `$`, and entries under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\SpecialAccounts\UserList`, which hides users from the login screen.
- ☐ Disable auto-logon: in `netplwiz`, check *"Users must enter a user name and password"*. Also check `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon` → set `AutoAdminLogon` = `0` and **delete** `DefaultPassword`.

### Passwords
- ☐ ⭐ **Give every remaining user a strong password**, except yourself unless the README says otherwise. **Write them down.**
  `net user <user> "Cyb3rP@triot!2026"`
- ☐ ⭐ **Clear "Password never expires":** `Set-LocalUser -Name <user> -PasswordNeverExpires $false`
- ☐ ⭐ **Clear "User cannot change password":** `Set-LocalUser -Name <user> -UserMayChangePassword $true` (or `net user <user> /passwordchg:yes`)
  *(Note: the property is `UserMayChangePassword`. `-UserMayNotChangePassword` does not exist.)*
- ☐ ⭐ **Require a password on every account:** `net user <user> /passwordreq:yes`
- ☐ Clear saved credentials: `cmdkey /list`, then `cmdkey /delete:<target>`. Or use Control Panel → Credential Manager and remove both Windows and Web credentials.

### Groups
- ☐ ⭐ **Administrators:** remove anyone not listed as an admin in the README.
  `Get-LocalGroupMember Administrators` / `Remove-LocalGroupMember -Group Administrators -Member <user>`
- ☐ ⭐ Add any README admins that are missing: `Add-LocalGroupMember -Group Administrators -Member <user>`
- ☐ Review the other groups too: **Remote Desktop Users, Remote Management Users, Backup Operators, Power Users, Hyper-V Administrators, Event Log Readers, Guests**, and any custom group the README mentions. On a DC, also check **Domain Admins, Enterprise Admins, Schema Admins, and Group Policy Creator Owners**.

---

## 3. Local Security Policy (`secpol.msc`)
On a **Domain Controller**, set password, lockout, and audit policy in **`gpmc.msc` → Default Domain Policy** (and Default Domain Controllers Policy), then run `gpupdate /force`. Local secpol is ignored there.
On **Windows Home**, secpol and gpedit don't exist. Use `net accounts`, `auditpol`, and the registry.

### 3a. Password Policy ⭐

| Setting | Value |
|---|---|
| Enforce password history | **24** (5+ minimum) |
| Maximum password age | **90** days (30–90) |
| Minimum password age | **1** day (must be > 0) |
| Minimum password length | **12–14** |
| Password must meet complexity requirements | **Enabled** ⭐ |
| Store passwords using reversible encryption | **Disabled** ⭐ |
| Relax minimum password length limits | Disabled |

Fast way (everything except complexity and reversible encryption):
```cmd
net accounts /uniquepw:24 /maxpwage:90 /minpwage:1 /minpwlen:12 /lockoutthreshold:5 /lockoutduration:30 /lockoutwindow:30
```
Complexity and reversible encryption from the command line, if the GUI is blocked:
```powershell
secedit /export /cfg C:\sec.inf
(gc C:\sec.inf) -replace 'PasswordComplexity = 0','PasswordComplexity = 1' -replace 'ClearTextPassword = 1','ClearTextPassword = 0' | sc C:\sec.inf
secedit /configure /db C:\Windows\security\local.sdb /cfg C:\sec.inf /areas SECURITYPOLICY
```

### 3b. Account Lockout Policy ⭐

| Setting | Value |
|---|---|
| Account lockout threshold | **5** (anything 3–10 has scored; not 0) |
| Account lockout duration | **30** min |
| Reset account lockout counter after | **30** min (≤ duration) |
| Allow Administrator account lockout | Enabled |

### 3c. Audit Policy ⭐
- ☐ Set every category to **Success + Failure** (Local Policies → Audit Policy). Fast way:
  ```cmd
  auditpol /set /category:* /success:enable /failure:enable
  ```
- ☐ Verify with `auditpol /get /category:*`
- ☐ Turn on command-line logging for process creation: `reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" /v ProcessCreationIncludeCmdLine_Enabled /t REG_DWORD /d 1 /f`
- ☐ Turn on PowerShell script block logging: `reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" /v EnableScriptBlockLogging /t REG_DWORD /d 1 /f`
- ☐ Enlarge the Security log: `wevtutil sl Security /ms:209715200`. You can also set it to "Archive when full" in eventvwr.

### 3d. User Rights Assignment (Local Policies)
⚠️ **Never remove LOCAL SERVICE, NETWORK SERVICE, or SERVICE** from any right they already hold.

| Right | Should be |
|---|---|
| Access Credential Manager as a trusted caller | **No one** |
| Access this computer from the network | Administrators, Users (**remove Everyone, Guest**) ⭐ |
| Act as part of the operating system | **No one** ⭐ |
| Allow log on locally | Administrators, Users |
| Allow log on through Remote Desktop Services | Administrators (+ Remote Desktop Users only if RDP is required) |
| Back up files and directories / Restore files and directories | Administrators |
| Change the system time | Administrators, LOCAL SERVICE |
| Create a token object / Create permanent shared objects | **No one** |
| Debug programs | Administrators only ⭐ |
| Deny access to this computer from the network | **Guests** |
| Deny log on locally / Deny log on through RDS | **Guests** |
| Force shutdown from a remote system | Administrators |
| Impersonate a client after authentication | Administrators, LOCAL SERVICE, NETWORK SERVICE, SERVICE |
| Load and unload device drivers | Administrators |
| Lock pages in memory | **No one** |
| Take ownership of files or other objects | Administrators ⭐ |
| Generate security audits | LOCAL SERVICE, NETWORK SERVICE |
| Shut down the system | Administrators, Users |

### 3e. Security Options (Local Policies)

| Setting | Value | Registry (if GUI blocked) |
|---|---|---|
| Accounts: Limit local account use of blank passwords to console logon only | **Enabled** ⭐ | `Lsa\LimitBlankPasswordUse=1` |
| Accounts: Guest account status | **Disabled** ⭐ | — |
| Accounts: Administrator account status | Disabled (if not using it) | — |
| Audit: Shut down system immediately if unable to log security audits | Disabled | — |
| Devices: Prevent users from installing printer drivers | Enabled | — |
| Domain member: Digitally encrypt or sign secure channel data (always) | Enabled | — |
| Interactive logon: Do not require CTRL+ALT+DEL | **Disabled** ⭐ | `Policies\System\DisableCAD=0` |
| Interactive logon: Don't display last signed-in | **Enabled** ⭐ | `Policies\System\DontDisplayLastUserName=1` |
| Interactive logon: Machine inactivity limit | 900 sec | `Policies\System\InactivityTimeoutSecs=900` |
| Interactive logon: Message title / text for users attempting to log on | Set a warning banner | `legalnoticecaption` / `legalnoticetext` |
| Interactive logon: Number of previous logons to cache | **4** or fewer (0 is fine on a standalone machine) | `Winlogon\CachedLogonsCount` |
| Interactive logon: Prompt user to change password before expiration | 5–14 days | — |
| Microsoft network client: Digitally sign communications (always) | **Enabled** | `LanmanWorkstation\Parameters\RequireSecuritySignature=1` |
| Microsoft network client: Send unencrypted password to third-party SMB servers | **Disabled** | `LanmanWorkstation\Parameters\EnablePlainTextPassword=0` |
| Microsoft network server: Digitally sign communications (always) | **Enabled** | `LanmanServer\Parameters\RequireSecuritySignature=1` |
| Network access: Allow anonymous SID/Name translation | **Disabled** | (GUI / secedit only) |
| Network access: Do not allow anonymous enumeration of SAM accounts | **Enabled** ⭐ | `Lsa\RestrictAnonymousSAM=1` |
| Network access: Do not allow anonymous enumeration of SAM accounts and shares | **Enabled** ⭐ | `Lsa\RestrictAnonymous=1` |
| Network access: Do not allow storage of passwords and credentials for network authentication | Enabled | `Lsa\DisableDomainCreds=1` |
| Network access: Let Everyone permissions apply to anonymous users | **Disabled** | `Lsa\EveryoneIncludesAnonymous=0` |
| Network access: Restrict anonymous access to Named Pipes and Shares | Enabled | `LanmanServer\Parameters\RestrictNullSessAccess=1` |
| Network access: Shares that can be accessed anonymously | **(empty)** | — |
| Network security: Do not store LAN Manager hash value on next password change | **Enabled** | `Lsa\NoLMHash=1` |
| Network security: LAN Manager authentication level | **Send NTLMv2 response only. Refuse LM & NTLM** | `Lsa\LmCompatibilityLevel=5` |
| Shutdown: Allow system to be shut down without having to log on | **Disabled** | `Policies\System\ShutdownWithoutLogon=0` |
| UAC: Admin Approval Mode for the Built-in Administrator account | **Enabled** | `Policies\System\FilterAdministratorToken=1` |
| UAC: Behavior of the elevation prompt for administrators | Prompt for consent on the secure desktop | `ConsentPromptBehaviorAdmin=2` |
| UAC: Detect application installations and prompt for elevation | Enabled | `EnableInstallerDetection=1` |
| UAC: Run all administrators in Admin Approval Mode | **Enabled** ⭐ | `EnableLUA=1` (reboot) |
| UAC: Switch to the secure desktop when prompting | Enabled | `PromptOnSecureDesktop=1` |

Registry paths: `Lsa` = `HKLM\SYSTEM\CurrentControlSet\Control\Lsa` · `Policies\System` = `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System` · `Winlogon` = `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon` · `LanmanServer`/`LanmanWorkstation` = `HKLM\SYSTEM\CurrentControlSet\Services\<name>`

Batch version of the registry values above (only if secpol can't be used):
```cmd
set L=HKLM\SYSTEM\CurrentControlSet\Control\Lsa
set P=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System
reg add %L% /v LimitBlankPasswordUse /t REG_DWORD /d 1 /f
reg add %L% /v RestrictAnonymousSAM /t REG_DWORD /d 1 /f
reg add %L% /v RestrictAnonymous /t REG_DWORD /d 1 /f
reg add %L% /v EveryoneIncludesAnonymous /t REG_DWORD /d 0 /f
reg add %L% /v NoLMHash /t REG_DWORD /d 1 /f
reg add %L% /v LmCompatibilityLevel /t REG_DWORD /d 5 /f
reg add %P% /v DisableCAD /t REG_DWORD /d 0 /f
reg add %P% /v DontDisplayLastUserName /t REG_DWORD /d 1 /f
reg add %P% /v ShutdownWithoutLogon /t REG_DWORD /d 0 /f
reg add %P% /v EnableLUA /t REG_DWORD /d 1 /f
reg add %P% /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 2 /f
reg add %P% /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f
reg add %P% /v FilterAdministratorToken /t REG_DWORD /d 1 /f
reg add %P% /v InactivityTimeoutSecs /t REG_DWORD /d 900 /f
```

### 3f. Extra hardening (registry; usually safe)
- ☐ Stop WDigest from storing plaintext passwords: `reg add HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest /v UseLogonCredential /t REG_DWORD /d 0 /f`
- ☐ Turn on LSA protection (needs a reboot): `reg add HKLM\SYSTEM\CurrentControlSet\Control\Lsa /v RunAsPPL /t REG_DWORD /d 1 /f`
- ☐ ⭐ Disable **AlwaysInstallElevated**. If set to 1, any user can install MSIs as SYSTEM. Set it to `0` or delete it in **both** `HKLM\SOFTWARE\Policies\Microsoft\Windows\Installer` and `HKCU\SOFTWARE\Policies\Microsoft\Windows\Installer`.
- ☐ Turn off AutoPlay/AutoRun: `reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer /v NoDriveTypeAutoRun /t REG_DWORD /d 255 /f` and `/v NoAutorun /t REG_DWORD /d 1 /f`
- ☐ Require a password after the screen saver (per user): Settings → Lock screen → Screen saver → "On resume, display logon screen", 10 min. Also Power Options → *Require a password on wakeup*.
- ☐ Turn on DEP for all programs: `bcdedit /set nx OptOut` (reboot). Check exploit protection with `Get-ProcessMitigation -System`.
- ☐ Disable LLMNR: `reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" /v EnableMulticast /t REG_DWORD /d 0 /f`

---

## 4. Windows Defender / Windows Security
- ☐ ⭐ **Turn on real-time protection:** `Set-MpPreference -DisableRealtimeMonitoring $false`
- ☐ Turn on the rest of the protections:
  ```powershell
  Set-MpPreference -DisableBehaviorMonitoring $false -DisableIOAVProtection $false -DisableScriptScanning $false -DisableBlockAtFirstSeen $false -MAPSReporting Advanced -SubmitSamplesConsent SendSafeSamples -PUAProtection Enabled
  ```
- ☐ ⭐ **Remove malicious exclusions.** Check with `Get-MpPreference | fl Exclusion*`, then for example `Remove-MpPreference -ExclusionPath 'C:\'`. Also check `HKLM\SOFTWARE\Microsoft\Windows Defender\Exclusions\Paths|Extensions|Processes`.
- ☐ ⭐ **Delete policy keys that switch Defender off.** Under `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender`, remove `DisableAntiSpyware`, `DisableAntiVirus`, and everything under `Real-Time Protection\Disable*`. In gpedit: Computer Config → Admin Templates → Windows Components → Microsoft Defender Antivirus → set the "Turn off…" settings to **Not configured** or Disabled.
- ☐ Update signatures (`Update-MpSignature`), then run a quick scan (`Start-MpScan -ScanType QuickScan`). Check Protection history.
- ☐ Turn on Tamper Protection (Windows Security → Virus & threat protection settings).
- ☐ Turn on SmartScreen / Reputation-based protection (App & browser control → all toggles on). Policy key: `HKLM\SOFTWARE\Policies\Microsoft\Windows\System` `EnableSmartScreen=1`.
- ☐ Check that the services **WinDefend, WdNisSvc, SecurityHealthService, and wscsvc** are running.
- ☐ Turn on the Security Center notifications for firewall, updates, and AV.

---

## 5. Windows Firewall (`wf.msc`)
- ☐ ⭐ **Turn on all 3 profiles, block inbound, allow outbound:**
  ```powershell
  Set-NetFirewallProfile -All -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow -NotifyOnListen True -LogBlocked True -LogAllowed True -LogMaxSizeKilobytes 16384
  ```
- ☐ Check for a GPO that forces the firewall off: `HKLM\SOFTWARE\Policies\Microsoft\WindowsFirewall\*Profile` `EnableFirewall=0` → delete or set to 1.
- ☐ Make sure the **mpssvc** and **BFE** services are Automatic and running.
- ☐ **Review inbound Allow rules** and disable anything for netcat/nc/ncat, Telnet, unknown EXEs, FTP, SNMP/SMTP, Remote Assistance, Remote Desktop (unless required), and File & Printer Sharing (unless required).
  `Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True | sort DisplayName | ft DisplayName,Profile -AutoSize`
  Find the program behind each rule: `Get-NetFirewallRule -DisplayName '<name>' | Get-NetFirewallApplicationFilter`
- ☐ Add Allow rules only for services the README requires (for example IIS 80/443, or a specific port).
- ☐ ⚠️ `netsh advfirewall reset` restores the default rules. Use it only as a last resort, because it also removes rules the README might require.

---

## 6. Updates
- ☐ ⭐ **Windows Update:** Settings → Windows Update → Check for updates. Start this early; one practice round scored 5 points for it.
- ☐ Make sure updates aren't blocked by policy. Under `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate`, delete a fake **`WUServer`/`WUStatusServer`** and **`AU\NoAutoUpdate=1`**.
- ☐ Make sure the **wuauserv** (Windows Update), **BITS**, and **UsoSvc** services aren't disabled.
- ☐ Turn on automatic updates (Settings, or gpedit → Windows Update → *Configure Automatic Updates* = Enabled, 4).
- ☐ ⭐ **Update third-party apps the README mentions** (Chrome, Firefox, Thunderbird, Notepad++, 7-Zip, PuTTY, etc.):
  ```powershell
  winget upgrade                       # list what's outdated
  winget upgrade --id <Id> --accept-source-agreements --accept-package-agreements
  winget upgrade --all --accept-source-agreements --accept-package-agreements
  ```
  If winget is missing or blocked, use each app's built-in updater (Help → About) or download the latest installer.
- ☐ Repair system files if something looks tampered with: `sfc /scannow`, then `DISM /Online /Cleanup-Image /RestoreHealth`.

---

## 7. Software
- ☐ ⭐ **Uninstall unauthorized software**, but only after forensics is done (Wireshark, for example, may be needed for a question). Check:
  - **Hacking/recon tools:** Wireshark, Nmap/Zenmap, NetStumbler ⭐, Cain & Abel, John the Ripper, Hashcat, Ophcrack, Metasploit, Angry IP Scanner, netcat/ncat
  - **Remote access tools** not in the README: TeamViewer, AnyDesk, VNC (TightVNC/UltraVNC/RealVNC), Radmin
  - **P2P/torrent:** uTorrent, BitTorrent, BitComet, qBittorrent, LimeWire, FrostWire
  - **PUPs/junk:** "PC Cleaner" ⭐, driver updaters, toolbars, coupon or "optimizer" software, crypto miners
  - **Games:** desktop games and Store games (`Get-AppxPackage | select Name`, remove with `Remove-AppxPackage`)
  - **Servers not required:** FileZilla Server, Apache/XAMPP/WAMP, MySQL, TFTP servers
- ☐ Find software hidden from Control Panel. Compare the registry Uninstall keys (in the recon output) with Settings → Apps.
- ☐ Uninstall from Settings → Apps, `appwiz.cpl`, `winget uninstall --id <Id>`, or the program's own `uninstall.exe`. If it's "in use", end its process first.
- ☐ **Browsers** (every installed browser):
  - ☐ Update to the latest version ⭐
  - ☐ Remove unknown or malicious extensions
  - ☐ Turn on Safe Browsing / SmartScreen / "Block dangerous downloads", and turn on the pop-up blocker
  - ☐ Turn off saving passwords and delete saved passwords
  - ☐ Check the homepage and search engine for hijacks, and check proxy settings (`netsh winhttp show proxy`, and in `inetcpl.cpl` → Connections → LAN settings)
  - ☐ Firefox: Settings → Privacy & Security → turn on HTTPS-Only mode and *Block dangerous and deceptive content*

---

## 8. Services & Windows Features
### 8a. Services (`services.msc`)
⚠️ Check the README first. If it says a service is **critical** (e.g. IIS, FTP, RDP), **keep it running and secure it** instead.

**Disable unless the README requires them:**

| Service (Name) | Why |
|---|---|
| Telnet (`TlntSvr`) | Plaintext remote shell ⭐ |
| Microsoft FTP Service (`ftpsvc`) | ⭐ scored in CP-XVII practice |
| World Wide Web Publishing (`W3SVC`) | IIS web server |
| SNMP Service (`SNMP`), SNMP Trap (`SNMPTRAP`) | |
| Remote Registry (`RemoteRegistry`) | ⭐ |
| Routing and Remote Access (`RemoteAccess`) | |
| SSDP Discovery (`SSDPSRV`), UPnP Device Host (`upnphost`) | |
| WebClient (`WebClient`) | Seen in a scoring config |
| Internet Connection Sharing (`SharedAccess`) | |
| Simple TCP/IP Services (`simptcp`) | |
| Remote Procedure Call Locator (`RpcLocator`) | |
| Windows Remote Management (`WinRM`) | Unless remote management is required |
| Remote Desktop Services (`TermService`, `SessionEnv`, `UmRdpService`) | Only if RDP is NOT required |
| Print Spooler (`Spooler`) | If no printing is needed (PrintNightmare) |
| Fax (`Fax`) | |
| Connected Devices Platform (`CDPSvc`) | Listed as a possible point in a practice-round log |
| Mobile Hotspot (`icssvc`), Geolocation (`lfsvc`), Retail Demo (`RetailDemo`), WMP Network Sharing (`WMPNetworkSvc`), Xbox (`XblAuthManager`, `XblGameSave`, `XboxNetApiSvc`) | Unnecessary |
| Third-party: VNC, TeamViewer, AnyDesk, FileZilla Server, Apache, MySQL, Bonjour, SMTP | If not required |

```powershell
$svc = 'TlntSvr','ftpsvc','SNMP','SNMPTRAP','RemoteRegistry','RemoteAccess','SSDPSRV','upnphost','WebClient','SharedAccess','simptcp','RpcLocator','Fax'
foreach ($s in $svc) { if (Get-Service $s -EA 0) { Stop-Service $s -Force -EA 0; Set-Service $s -StartupType Disabled; "disabled $s" } }
```
(Edit the list against the README before you run it. Add `W3SVC`, `Spooler`, `WinRM`, and `TermService` only if they're not required.)

**Must stay ON (Automatic / running):** WinDefend, mpssvc (Firewall), BFE, EventLog, wuauserv, Dnscache, RpcSs, SamSs, Schedule (Task Scheduler), PlugPlay, LanmanWorkstation, CryptSvc, SecurityHealthService, wscsvc.

- ☐ **Investigate suspicious services:** look for no description, odd names, or paths outside `C:\Windows\System32` or `C:\Program Files`.
  `Get-CimInstance Win32_Service | ? { $_.PathName -notmatch '\\Windows\\|Program Files' } | ft Name,DisplayName,State,PathName -AutoSize`
  To remove one: stop it, run `sc.exe delete <name>`, then delete its EXE (after forensics).

- ☐ **Search for a service by keyword.** `-like` isn't case-sensitive, and `*` matches anything:
  ```powershell
  # Short name OR display name
  Get-Service | Where-Object { $_.Name -like '*keyword*' -or $_.DisplayName -like '*keyword*' }

  # Shorter: Get-Service accepts wildcards directly
  Get-Service -Name '*keyword*'          # short name, e.g. "ftpsvc"
  Get-Service -DisplayName '*keyword*'   # friendly name, e.g. "Microsoft FTP Service"

  # Also search description and EXE path (good for finding backdoors)
  Get-CimInstance Win32_Service | Where-Object {
      $_.Name -like '*keyword*' -or $_.DisplayName -like '*keyword*' -or
      $_.Description -like '*keyword*' -or $_.PathName -like '*keyword*'
  } | Select-Object Name, DisplayName, State, StartMode, PathName

  # Services running from user folders (suspicious)
  Get-CimInstance Win32_Service | Where-Object PathName -like '*Users*' | Select-Object Name, PathName
  ```
  Examples: `Get-Service -DisplayName '*remote*'` · `Get-Service -Name '*ftp*'` · `Get-Service -DisplayName '*tel*'` (finds Telnet and Telephony)

### 8b. Windows Optional Features (`optionalfeatures.exe`)
- ☐ ⭐ **Turn off SMBv1:** `Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart` and `Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force`
- ☐ Turn off **Telnet Client, TFTP Client, Simple TCPIP services, and PowerShell 2.0** (a downgrade-attack vector):
  ```powershell
  'TelnetClient','TFTP','SimpleTCP','MicrosoftWindowsPowerShellV2Root','MicrosoftWindowsPowerShellV2' | % { Disable-WindowsOptionalFeature -Online -FeatureName $_ -NoRestart -EA 0 }
  ```
- ☐ Turn off **IIS** (`IIS-WebServerRole`) and **Internet Information Services Hostable Web Core** if a web server isn't required.
- ☐ Check capabilities as well: `Get-WindowsCapability -Online | ? State -eq Installed` (SNMP and OpenSSH Server are installed here on Win10/11). Remove any that aren't required.
- ☐ Server: `Get-WindowsFeature | ? Installed`, then `Uninstall-WindowsFeature Telnet-Client, FS-SMB1, Web-Ftp-Server` (only those not required).

---

## 9. Persistence & Backdoors
- ☐ ⭐ **Sticky Keys and other accessibility backdoors:** press **Shift 5×** at the login screen or desktop. If a command prompt opens, `sethc.exe` has been replaced. Also check `utilman.exe`, `osk.exe`, `magnify.exe`, `narrator.exe`, and `displayswitch.exe`:
  ```powershell
  'sethc','utilman','osk','magnify','narrator','displayswitch' | % { Get-AuthenticodeSignature "C:\Windows\System32\$_.exe" | select @{n='File';e={$_.Path}},Status,@{n='Signer';e={$_.SignerCertificate.Subject}} }
  ```
  Any status other than **Valid**/Microsoft means it was tampered with. Fix it with `sfc /scannow`.
- ☐ ⭐ **Image File Execution Options "Debugger" hijack:** check `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\<exe>` for a `Debugger` value (especially on the accessibility EXEs above). Delete it.
  `Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options' | ? { $_.GetValue('Debugger') } | % { "$($_.PSChildName) -> $($_.GetValue('Debugger'))" }`
- ☐ **Winlogon:** `Shell` must be `explorer.exe`, and `Userinit` must be `C:\Windows\system32\userinit.exe,` (in `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon`).
- ☐ **AppInit_DLLs:** in `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows`, `AppInit_DLLs` should be empty and `LoadAppInit_DLLs`=0.
- ☐ ⭐ **Run / RunOnce keys** (HKLM, HKCU, and WOW6432Node; see the recon output). Delete entries for unknown or malicious EXEs.
- ☐ **Startup folders:** `shell:startup` (per user) and `shell:common startup` (all users). Also Task Manager → Startup apps.
- ☐ ⭐ **Scheduled tasks:** in `taskschd.msc`, look at everything outside `\Microsoft\`. Check the Actions tab for scripts, nc.exe, or PowerShell `-enc` commands. Look for tasks that re-enable services or re-create users.
  `Unregister-ScheduledTask -TaskName '<name>' -Confirm:$false`
- ☐ **Listening ports → process:** `netstat -ano | findstr LISTENING` (or the recon output), then `tasklist /fi "PID eq <pid>"`. Look for nc/ncat, unknown EXEs, or odd high ports. Kill the process (`taskkill /PID <pid> /F`), then remove its EXE and whatever launches it.
- ☐ **Fake system processes:** look for an `svchost.exe` running from somewhere other than `C:\Windows\System32` (the real one is described as "Host Process for Windows Services"), lookalike names such as `scvhost.exe` or `lsas.exe`, and unsigned processes. Process Explorer → Options → Verify Image Signatures shows these.
- ☐ **Registry policy blocks** used to lock you out. Delete these values:
  - `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System` → `DisableTaskMgr`, `DisableRegistryTools`
  - `HKCU\Software\Policies\Microsoft\Windows\System` → `DisableCMD`
  - `HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer` → `NoControlPanel`
  - gpedit → User Config → Admin Templates → Windows Components → MMC → Restricted/Permitted snap-ins → set to Not configured if secpol or gpedit is greyed out
- ☐ **PowerShell profiles** (these run on every launch): `$PROFILE.AllUsersAllHosts`, `$PROFILE.CurrentUserAllHosts`, and `C:\Windows\System32\WindowsPowerShell\v1.0\profile.ps1`
- ☐ WMI persistence (advanced): `Get-CimInstance -Namespace root\subscription -ClassName __EventFilter`, `CommandLineEventConsumer`, and `__FilterToConsumerBinding`
- ☐ If internet is allowed, Sysinternals **Autoruns** shows all of the above on one screen. Use Options → Hide Microsoft entries.

---

## 10. Files
- ☐ Show hidden files, protected OS files, and file extensions: File Explorer → View → Show → Hidden items and File name extensions. In Folder Options, uncheck "Hide protected operating system files".
- ☐ ⭐ **Prohibited media.** Delete these after forensics, and only if the README says they're prohibited:
  ```powershell
  Get-ChildItem C:\Users,C:\ProgramData,C:\Public -Recurse -Force -File -EA 0 -Include *.mp3,*.mp4,*.wav,*.flac,*.aac,*.m4a,*.ogg,*.wma,*.avi,*.mov,*.mkv,*.wmv | select FullName,Length
  ```
- ☐ **Plaintext passwords and other sensitive files** in user folders:
  `Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.txt,*.csv,*.xls*,*.doc* | Select-String -Pattern 'password|passwd|pwd|ssn|credit' -List | select Path`
- ☐ **Hacking tools or scripts outside Program Files:** `nc.exe`/`ncat.exe` (check `C:\Windows\nc.exe`), `*.ps1`, `*.bat`, `*.vbs`, `*.hta`, and unknown EXEs in Downloads, Desktop, AppData, `C:\Windows\Temp`, `C:\Windows\Help`, `C:\Windows\Globalization\Sorting`, `C:\ProgramData`, `C:\Users\Public`, and `C:\PerfLogs`.
  `Get-ChildItem C:\ -Recurse -Force -EA 0 -Include nc.exe,ncat.exe,netcat*.exe,mimikatz*,psexec*`
- ☐ **NTFS permissions:** no *Everyone/Users Full Control* on `C:\`, `C:\Windows`, `C:\Program Files`, other users' profiles, or shared folders. Check with `icacls <path>` and fix with `icacls <path> /remove:g Everyone`.
- ☐ Empty the Recycle Bin when you're done (after forensics).
- ☐ Check the **hosts file** (`C:\Windows\System32\drivers\etc\hosts`) and remove redirects for update, AV, or search sites. Then run `ipconfig /flushdns`.

---

## 11. Network, Sharing & Remote Access
- ☐ ⭐ **Remove non-default shares:** `Get-SmbShare`, then `Remove-SmbShare -Name <share> -Force` (or `net share <share> /delete`).
  ⚠️ **Keep the defaults:** `ADMIN$`, `C$`, `IPC$` (and `NETLOGON`, `SYSVOL` on a DC), plus anything the README requires.
- ☐ For required shares, set share permissions to least privilege (`Get-SmbShareAccess`, `Revoke-SmbShareAccess -AccountName Everyone`) and match them to NTFS permissions.
- ☐ Require SMB signing: `Set-SmbServerConfiguration -RequireSecuritySignature $true -EnableSecuritySignature $true -Force` and `Set-SmbClientConfiguration -RequireSecuritySignature $true -Force`
- ☐ ⭐ **Remote Desktop.** If it is NOT required (one practice round scored 5 points for this), turn it off in `sysdm.cpl` → Remote → *Don't allow remote connections*, or:
  `Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' fDenyTSConnections 1; Disable-NetFirewallRule -DisplayGroup 'Remote Desktop'`
  If it IS required, keep it on and set:
  - NLA on: `...\Terminal Server\WinStations\RDP-Tcp` `UserAuthentication=1`
  - `SecurityLayer=2` (TLS) and `MinEncryptionLevel=3` (High)
  - Only authorized users in Remote Desktop Users
- ☐ **Remote Assistance off:** in `sysdm.cpl`, uncheck "Allow Remote Assistance", or `reg add "HKLM\System\CurrentControlSet\Control\Remote Assistance" /v fAllowToGetHelp /t REG_DWORD /d 0 /f`
- ☐ Check the adapter's DNS servers (`ipconfig /all`) for malicious DNS, and check the proxy settings.
- ☐ Optional: turn off NetBIOS over TCP/IP (adapter → IPv4 → Advanced → WINS) and IPv6 if not used. ⚠️ Low value, and it can break domain functions.

---

## 12. Windows Server 2019 / 2022 Extras (Server images only)

> **Middle School:** Server images appear mainly in high-school rounds. Skip this section unless your round includes a Windows Server image.
- ☐ **Server Manager → Manage → Remove Roles and Features:** list the installed roles (AD DS, DNS, DHCP, File Services, IIS, RDS, Print). Keep the ones the README requires and remove the rest.
- ☐ Turn on IE Enhanced Security Configuration (Server Manager → Local Server).
- **Active Directory (`dsa.msc`, `gpmc.msc`)** — do not remove the AD DS role.
  - ☐ ⭐ Remove unauthorized domain users and admins: check Domain Admins, Enterprise Admins, Schema Admins, Administrators, and Group Policy Creator Owners.
  - ☐ Set password and lockout policy in the **Default Domain Policy**, then run `gpupdate /force`.
  - ☐ Find dangerous per-user flags:
    ```powershell
    Get-ADUser -Filter {PasswordNeverExpires -eq $true} | select Name
    Get-ADUser -Filter {PasswordNotRequired -eq $true} | select Name
    Get-ADUser -Filter {DoesNotRequirePreAuth -eq $true} | select Name          # AS-REP roastable
    Get-ADUser -Filter {AllowReversiblePasswordEncryption -eq $true} | select Name
    ```
  - ☐ Disable the Print Spooler on the DC (PrintNightmare) unless printing is required.
  - ☐ Check `gpresult /r` and the GPOs in GPMC for malicious settings, such as GPOs that disable Defender or the firewall, or add admins.
- **DNS (`dnsmgmt.msc`)**
  - ☐ Zone properties → Zone Transfers → *Only to servers listed* (or off). Dynamic updates → *Secure only*.
  - ☐ Look for suspicious records (for example, update or AV sites redirected).
- **IIS (`inetmgr`)** — if the web server is required:
  - ☐ Remove unneeded sites and apps. Turn off **Directory Browsing**. Turn off Anonymous Authentication if it isn't needed.
  - ☐ Look for web shells in `C:\inetpub\wwwroot` (`*.aspx`, `*.asp`, `*.php`, recently modified files).
  - ☐ Remove WebDAV if it's not used. Add an HTTPS binding if the README asks for one.
- **FTP (IIS FTP / FileZilla)** — if required: turn off anonymous login, require SSL, and use least-privilege folders.
- **File Server:** check share and NTFS permissions (§10, §11).
- **DHCP:** keep legitimate scopes and remove rogue options or reservations.
- ⚠️ If you lose points because a required service (IIS, DNS, etc.) went down, re-enable it immediately.

---

## 13. Forensics Question Toolkit
- Answer format: on the line starting `ANSWER:` in the `Forensics Question N.txt` file on the Desktop. Save the file.
- **Encoded or hashed text:** identify the cipher at **dcode.fr** (Cipher Identifier), then decode with dcode or **CyberChef**. Base64 decodes in PowerShell: `[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('...'))`. Past rounds have used hashes such as RIPEMD-160 and MD5.
- **File hash:** `Get-FileHash <file> -Algorithm SHA256` (or MD5/SHA1)
- **Find a file:** `Get-ChildItem C:\ -Recurse -Force -EA 0 -Filter '*name*'`
- **PCAP:** open it in Wireshark (if installed), filter with `ip.addr==x.x.x.x`, and use File → Export Objects → HTTP to pull out files.
- **User info:** `net user <user>` shows the last logon and group memberships. `Get-LocalUser | select Name,SID`
- **Event logs (`eventvwr.msc` → Security):** 4624 logon, 4625 failed logon, 4720 user created, 4726 user deleted, 4732 added to group, 4688 process created, 7045 service installed (System log).
- **Alternate data streams:** `Get-Item <file> -Stream *`, then `Get-Content <file> -Stream <name>`
- **Who owns a file:** `(Get-Acl <file>).Owner`
- **Backdoor program:** Task Manager → right-click the process → Open file location.

---

## 14. Final Pass
- ☐ All forensics questions answered and saved.
- ☐ Scoring report: no **penalties** (red / negative). Undo anything that caused one.
- ☐ README requirements still met: required services running, authorized users present with the correct rights, required software installed.
- ☐ Restart, then re-check. Look for settings that **reverted** (a GPO overriding them, or a scheduled task or service putting them back).
- ☐ Re-run the recon snippet and diff it against the first one.
- ☐ Read the competition messages and announcements.

---

## ⚠️ Do NOT Do (common point-losers, including bad advice from older checklists)
- ❌ Don't uninstall "everything" or delete files before forensics is done.
- ❌ Don't delete the default `ADMIN$`, `C$`, or `IPC$` shares.
- ❌ Don't disable **Task Scheduler, Plug and Play, Server/Workstation, RPC, DCOM, Event Log, Windows Update, Defender, or Firewall** services. The old Win7 checklists say to disable some of these.
- ❌ Don't set *Access this computer from the network* or *Allow log on locally* to "No one". You'll lock everyone out.
- ❌ Don't remove LOCAL SERVICE, NETWORK SERVICE, or SERVICE from user rights.
- ❌ Don't disable SMB signing. Old checklists say "Digitally sign communications: Disabled", which is wrong.
- ❌ Don't run registry cleaners (CCleaner) or old tools (MBSA, Uniblue, GMER). They're obsolete or risky.
- ❌ Don't enable BitLocker on a competition VM unless the README asks for it.
- ❌ Don't change the password of, rename, or disable the account you're logged in as unless the README says to.
- ❌ Don't touch CyberPatriot's scoring files or services (e.g. "CCS Client" and the scoring report).
- ❌ Don't delete users you're unsure about. Disable them first.

---

## Sources
- noweshere CP Win11/Server 2022 guide (Sep 2026): https://gist.github.com/noweshere/1698a71b989c65910feee43206785883
- UAA "Securing CyberPatriot Windows Hosts": https://hackmd.io/@uaacyber/rJnR5VCDL
- Marshall Cyber Club, The Ultimate Windows Checklist (2018): https://marshallcyberclub.github.io
- WPI CyberPatriot Windows Checklist: https://users.wpi.edu/~ataricco/cp/Documents/CPWindowsChecklist.pdf
- CP-XVII practice-round team scoring log: https://docs.google.com/document/d/15DX0dYDIArAEYGAlWnn2ym0K0RMjpImtKNdN1GFu4MM
- Real CP-IX scoring-engine config (D4stiny): https://gist.github.com/D4stiny/2367313096c5a09cae2b1269fda02052
- CP-XIII Server 2016 training answer key: https://mhscyber.pages.dev/keys/server/CPXIII_Server2016_Training_Answer_Key.pdf
- AFA training modules (Units 5 & 6): https://users.wpi.edu/~ataricco/cp/training.html
- CIS Windows benchmarks (via NIST): https://ncp.nist.gov/checklist/1176
- ASD Windows 11 hardening guide (Jan 2026): https://www.cyber.gov.au/sites/default/files/2026-01/hardening_microsoft_windows_11_workstations_january_2026.pdf
- Practice scoring engines: https://github.com/gmngmstr/CSEW · https://github.com/slyq/Scorpio
