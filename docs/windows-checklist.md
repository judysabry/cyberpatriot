# CyberPatriot Windows Checklist (CP-XIX, 2026-27 season)
[← All resources](index.md)

**Covers:** Windows 10 / 11 and Windows Server 2019 / 2022, for **all divisions, including Middle School**. Note: the official CP-XVI **Middle School State Round** included a **Windows Server 2022** image, so §13 can matter for middle school too. For Ubuntu/Mint, see the [Linux Checklist](linux-checklist.md).

**How to use:** each step says **what we're doing**, followed by the **PowerShell command** for it (click **Copy**). Run everything in an **admin PowerShell**: `Win+X` → **Terminal (Admin)** / **Windows PowerShell (Admin)**. File and folder commands include **`-Force`** so they also find **hidden and system** items. Add it yourself to any command you write.

> **THE README IS LAW.** If anything here conflicts with the README, the README wins. Never disable, delete, or uninstall something the README says is required.
>
> ⭐ = scored in an **official** CyberPatriot answer key (35 released training/practice keys, CP-XII → CP-18, plus the **CP-18 Round 1**, **CP-18 Round 2** and **CP-19 Middle School Introductory Round** scored-round answers); items seen only in community practice images have no star · ⚠️ = can cost points if done blindly · Fill in the boxes above a command (the gray text is a sample, e.g. **jdoe** or **ftpsvc**) or edit the command directly.
>
> **Usually critical:** on **Server** images, **Remote Desktop** (−5 when disabled in 6 of 7 official keys) and any README **file share**. See §7 before disabling services.
>
> **Never touch `C:\CyberPatriot` or the "CCS Client" scoring service** (practice images: `C:\aeacus`). Don't delete, disable, or exclude them (Rules Book 3011.4.4).

---

## 0. Workflow

☐ **0.1** **Read the README.** Note the authorized users and admins, required services and apps, prohibited files, and your password.

☐ **0.2** **Answer the forensics questions first.** Fixes can destroy evidence. See the [Forensics guide](forensics-guide.md).

☐ **0.3** **Start Windows Update now.** It runs in the background (details: 2.7 to 2.9).

```powershell
Start-Process ms-settings:windowsupdate
```

☐ **0.4** **Take a snapshot of the system** (§1). Then work through the sections in order (§2 → §12, then §13 on **Server** images, then §14). **Domain controller?** Do the user and password parts with §13 (13.3 to 13.6) instead of §3 to §5.

☐ **0.5** **Check the scoring report after every few changes.** If points go **down**, undo the last change.

☐ **0.6** **Restart after updates** (write down passwords first), then re-check the score (14.3).

> **Last year's Middle School State Round** (official CP-18 category list, **Windows Server 2022**): **3 forensics + 28 items**: User Auditing **6**, Local Policy **5**, Application Security **4**, Account Policy 2, Prohibited Files 2, Unwanted Software 2, Uncategorized OS 2, and 1 each of Application Updates, Defensive Countermeasures, Malware, Service Auditing, OS Updates.
>
> **Middle School State Round profile** (official CP-XVI category list, Windows 10): **2 forensics questions + 23 items**: User Auditing **6**, Local Policy **3**, Account Policy **2**, Unwanted Software **2**, and **1 each** of Application Security, Application Updates, Defensive Countermeasures, **Malware** (backdoors, §11), OS Updates, **Prohibited Files** (§12), Service Auditing, Uncategorized OS Settings. That round also had **Windows Server 2022** and **Ubuntu 20** images.
>
> **What a real scored round looks like** (official CP-18 Round 1, Windows 11): **2 forensics questions + 20 items**. **User Auditing was 7 of the 20** (remove users, remove admins, create a user, update the Remote Desktop Users group), so do **§3 Users & Groups early and carefully**. The rest were 1–2 each: password/lockout policy, security options, firewall, Remote Assistance off, FTP off, Windows Update, app updates (Notepad++, Chrome), removing Wireshark/CCleaner, and RDP NLA. Every one is a ⭐ step below.

> **Official CP-18 Round 2** (Windows 11): **2 forensics + 18 items**. User Auditing 6 (remove users, remove admins, change an insecure password, **"User has a password"**) · reversible encryption off · lockout duration · *Do not require CTRL+ALT+DEL* disabled · firewall on · Remote Desktop off · **World Wide Web Publishing** stopped · 7-Zip and LibreOffice updated · MP3s removed · **TicTacToe** and **Cursor** removed · **Tini backdoor** removed.

> **Your own Introductory Round** (official CP-19 Middle School, Windows 11): **3 forensics answers + 12 items**, no user items. Password complexity · RDP NLA · LibreOffice and OpenRocket updated · firewall on · *Do not require CTRL+ALT+DEL* disabled · netcat backdoor removed · MP3 files removed · Angry IP Scanner, AnyDesk, Minesweeper removed · Remote Assistance off.

---

## 1. Snapshot (read-only; changes nothing)

☐ **1.1** **Save users, groups, shares, ports, services, tasks, startup entries, programs, hosts, Defender, and firewall to `Desktop\recon.txt`.**

```powershell
$o="$env:USERPROFILE\Desktop\recon.txt"
& {
"=== USERS ==="; Get-LocalUser | ft Name,Enabled,PasswordRequired,PasswordExpires,UserMayChangePassword,LastLogon -Wrap
"=== ADMINISTRATORS ==="; net localgroup Administrators
"=== ALL GROUP MEMBERS ==="; Get-LocalGroup | % { "--- $($_.Name)"; Get-LocalGroupMember $_ -EA 0 | % Name }
"=== SHARES ==="; Get-SmbShare | ft Name,Path,Description -Wrap
"=== LISTENING PORTS ==="; Get-NetTCPConnection -State Listen | sort LocalPort | select LocalAddress,LocalPort,OwningProcess,@{n='Process';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} | ft -Wrap
"=== RUNNING / AUTO SERVICES ==="; Get-CimInstance Win32_Service | ? {$_.StartMode -eq 'Auto' -or $_.State -eq 'Running'} | sort Name | ft Name,State,StartMode,PathName -Wrap
"=== NON-MICROSOFT SCHEDULED TASKS ==="; Get-ScheduledTask | Where-Object TaskPath -notlike '\Microsoft\*' | Select-Object @{n='Task';e={$_.TaskPath + $_.TaskName}}, State, @{n='Program';e={$f = [regex]::Matches("$($_.Actions.Arguments)", '(?i)"[^"]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)"|[^"\s]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)\b') | ForEach-Object { $_.Value.Trim('"') }; (@($_.Actions.Execute) + $f | Where-Object { $_ }) -join '  +  '}} | Format-List
"=== RUN KEYS ==="; 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' | % { "--- $_"; Get-ItemProperty $_ -EA 0 | select * -ExcludeProperty PS* | fl }
"=== INSTALLED PROGRAMS ==="; Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*,HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*,HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | ? DisplayName | sort DisplayName | ft DisplayName,DisplayVersion,Publisher -Wrap
"=== HOSTS FILE ==="; Get-Content -Force C:\Windows\System32\drivers\etc\hosts | ? {$_ -notmatch '^\s*#' -and $_.Trim()}
"=== DEFENDER ==="; Get-MpComputerStatus | fl AMServiceEnabled,AntivirusEnabled,RealTimeProtectionEnabled,IsTamperProtected,AntivirusSignatureLastUpdated
"=== DEFENDER EXCLUSIONS ==="; Get-MpPreference | fl ExclusionPath,ExclusionExtension,ExclusionProcess
"=== FIREWALL ==="; Get-NetFirewallProfile | ft Name,Enabled,DefaultInboundAction,DefaultOutboundAction -Wrap
} *>&1 | Out-String -Width 400 | Out-File $o
notepad $o
```

On a **domain controller**, local-user commands don't work. Use the AD commands in §13 instead.

---

## 2. Network, Firewall & Windows Update (start early)

> Do this section first: check the internet, turn on the firewall, and start Windows Update, which runs in the background while you work on the rest.

☐ **2.1** **No internet? Troubleshoot step by step** (the DHCP Client service being off was scored in a practice image). Work through the tabs **left to right**, testing after each fix. Keep the firewall **on** throughout.

<div class="tabs" markdown="1">

**1. Diagnose**

Step 1: see your IP settings *(no typing needed)*. Look at **DHCP Enabled**, **IPv4 Address**, **Default Gateway**.

```powershell
ipconfig /all
```

Step 2: test the internet by number *(no typing needed)*.

```powershell
Test-NetConnection 8.8.8.8
```

Step 3: test the internet by name *(no typing needed)*.

```powershell
Test-NetConnection google.com -Port 443
```

**2a. DHCP service (try first)**

Step 1: check the DHCP Client service *(no typing needed)*. Look for **Running**.

```powershell
Get-Service Dhcp | Format-Table Name, Status, StartType -Wrap
```

Step 2: start it, and make it start every boot *(no typing needed)*.

```powershell
Set-Service Dhcp -StartupType Automatic
Start-Service Dhcp
```

Step 3: ask for a new IP address *(no typing needed)*. Then run **7. Test again**. Still 169.254? Go to **2b**.

```powershell
ipconfig /renew
```

**2b. DHCP on the adapter**

Step 1: find the adapter's name *(no typing needed)*. Copy the **Name** column (often **Ethernet0**).

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription -Wrap
```

Step 2: turn the adapter on *(fill in the box)*.

```powershell
Enable-NetAdapter -Name '<adapter name>'
```

Step 3: turn DHCP on for the adapter *(fill in the box)*.

```powershell
Set-NetIPInterface -InterfaceAlias '<adapter name>' -Dhcp Enabled
```

Step 4: reset DNS to automatic *(fill in the box)*.

```powershell
Set-DnsClientServerAddress -InterfaceAlias '<adapter name>' -ResetServerAddresses
```

Step 5: restart the adapter *(fill in the box)*.

```powershell
Restart-NetAdapter -Name '<adapter name>'
```

Step 6: ask for a new IP address *(no typing needed)*.

```powershell
ipconfig /renew
```

**3. Firewall blocking**

Step 1: check the outbound setting *(no typing needed)*. Should say **Allow** (or NotConfigured).

```powershell
Get-NetFirewallProfile | Format-Table Name, Enabled, DefaultOutboundAction -Wrap
```

Step 2: check for outbound block rules *(no typing needed)*.

```powershell
$r = Get-NetFirewallRule -Direction Outbound -Action Block -Enabled True -EA 0; if ($r) { $r | Format-Table DisplayName, Profile -Wrap } else { 'OK: no outbound block rules' }
```

Step 3: fix: allow outbound, keep the firewall on *(no typing needed)*.

```powershell
Set-NetFirewallProfile -All -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow
```

Step 4: fix: turn off outbound block rules *(no typing needed)*.

```powershell
Get-NetFirewallRule -Direction Outbound -Action Block -Enabled True | Disable-NetFirewallRule
```

Step 5: fix: remove a policy forcing Block *(no typing needed)*.

```powershell
Get-ChildItem 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsFirewall' -EA 0 | % { Remove-ItemProperty $_.PSPath -Name DefaultOutboundAction -EA 0 }
gpupdate /force
```

**4. DNS / proxy / hosts**

Step 1: check the DNS servers *(no typing needed)*.

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4 | Format-Table InterfaceAlias, ServerAddresses -Wrap
```

Step 2: check for a proxy *(no typing needed)*. Should say **Direct access (no proxy server)**.

```powershell
netsh winhttp show proxy
```

Step 3: remove a proxy *(no typing needed)*.

```powershell
netsh winhttp reset proxy
```

Step 4: check the hosts file *(no typing needed)*. Lines blocking Microsoft/Google sites are bad: delete them in Notepad (step 5).

```powershell
Get-Content -Force C:\Windows\System32\drivers\etc\hosts | ? { $_ -notmatch '^\s*#' -and $_.Trim() }
```

Step 5: open the hosts file to edit it *(no typing needed)*. Delete the bad lines, then save.

```powershell
notepad C:\Windows\System32\drivers\etc\hosts
```

Step 6: clear the DNS cache *(no typing needed)*.

```powershell
ipconfig /flushdns
```

**5. Other blockers**

Step 1: list IPsec rules *(no typing needed)*. Unexpected ones can block traffic.

```powershell
Get-NetIPsecRule -PolicyStore ActiveStore -EA 0 | Format-Table DisplayName, Enabled, Action -Wrap
```

Step 2: turn off an IPsec rule *(fill in the box)*.

```powershell
Disable-NetIPsecRule -DisplayName '<rule name>'
```

Step 3: list third-party firewall and antivirus software *(no typing needed)*. Remove ones the README doesn't need (step 10.4).

```powershell
Get-CimInstance -Namespace root/SecurityCenter2 -ClassName FirewallProduct -EA 0 | Select-Object displayName | Format-Table -Wrap
Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -EA 0 | Select-Object displayName | Format-Table -Wrap
```

**6. VMware / your computer**

Step 1: on **your own computer** (not the VM), admin PowerShell: check VMware's network services *(no typing needed)*.

```powershell
Get-Service VMnetDHCP, 'VMware NAT Service' | Format-Table Name, Status -Wrap
```

Step 2: start them *(no typing needed)*.

```powershell
Start-Service VMnetDHCP, 'VMware NAT Service'
```

Step 3: in VMware, **VM → Settings → Network Adapter**: tick **Connected** and **Connect at power on**, choose **NAT**. Still stuck: **Edit → Virtual Network Editor → Change Settings → Restore Defaults**.

**7. Test again**

Step 1: test by number, then by name *(no typing needed)*. Both should say **True**.

```powershell
Test-NetConnection 8.8.8.8
Test-NetConnection google.com -Port 443
```

</div>

**Reading "1. Diagnose" (`ipconfig /all`):**

| You see | Cause | Go to |
|---|---|---|
| **DHCP Enabled: No** and IPv4 **169.254.x.x**, or no IPv4, or no Default Gateway | DHCP is off inside Windows | **Tab 2a** (service), then **2b** (adapter) |
| Still **169.254** after 2a and 2b | The VM's network adapter | VMware → VM **Settings → Network Adapter → Connected + NAT** ("Share with my Mac" in Fusion), then `ipconfig /renew` |
| Good IP, but `8.8.8.8` **fails** | Firewall blocking outbound | **Tab 3** |
| `8.8.8.8` works but `google.com` **fails** | DNS, proxy, or hosts file | **Tab 4** (delete bad hosts lines in Notepad) |
| Browser works but winget/updates don't | Proxy or winget | **Tab 4**, then step 10.10 → **winget hangs** |
| Good IP and DNS, but **specific sites or everything fails** with no firewall rules | IPsec rules or third-party security software | **Tab 5** |
| **Your own computer** has no internet either, or the VM never gets an IP | Host network, VMware NAT/DHCP services, or adapter settings | **Tab 6** |

- Working looks like: **DHCP Enabled: Yes**, IPv4 **192.168.x.x / 172.16.x.x / 10.x.x.x**, a **Default Gateway**, and both tests **True**.
- If the README gives a **static IP**, set that instead of DHCP.
- Find `<adapter name>` in `Get-NetAdapter` (often **Ethernet0**).

**Competition network (outside the image):**
- The scoring client needs **outbound ports 80 and 443** to CyberPatriot's servers. **School filters, firewalls, and proxies** are the most common blocker.
- Before competition day, ask your coach to run CyberPatriot's **Connection Test** tool on each computer (from the coaches' dashboard). If it fails, contact the CyberPatriot Program Office: cpoc@uscyberpatriot.org.
- The **scoring report** shows your **connection status**. If the network drops mid-round, **keep working**: progress uploads when it comes back (Rules Book 3006). Have a **phone hotspot** ready as a backup.

☐ **2.2** ⭐ **Turn the firewall on for all profiles, block inbound, allow outbound, and log.**

```powershell
Set-NetFirewallProfile -All -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow -NotifyOnListen True -LogBlocked True -LogAllowed True -LogMaxSizeKilobytes 16384
```

☐ **2.3** **Remove a policy that forces the firewall off.**

```powershell
Get-ChildItem -Force 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsFirewall' -EA 0 | % { Remove-ItemProperty $_.PSPath -Name EnableFirewall -EA 0 }
```

☐ **2.4** **Find suspicious inbound allow rules** (rules that let other computers connect in). Start with **Custom rules only** (rules added by hand have **no group**; planted rules are usually there), then **Risky built-in groups** (Windows' own rules for remote access and sharing). Also watch the **Program** column in *All allow rules*: a backdoor can be disguised with a real group name.

<div class="tabs" markdown="1">

**Custom rules only**

```powershell
$app = @{}; Get-NetFirewallApplicationFilter | ForEach-Object { $app[$_.InstanceID] = $_.Program }; $port = @{}; Get-NetFirewallPortFilter | ForEach-Object { $port[$_.InstanceID] = $_ }; Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True | Where-Object { -not $_.DisplayGroup } | ForEach-Object { [pscustomobject]@{ Rule = $_.DisplayName; Program = $app[$_.Name]; Protocol = $port[$_.Name].Protocol; Port = $port[$_.Name].LocalPort } } | Format-Table -Wrap
```

**By program**

```powershell
$app = @{}; Get-NetFirewallApplicationFilter | ForEach-Object { $app[$_.InstanceID] = $_.Program }; Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True | ForEach-Object { [pscustomobject]@{ Program = $app[$_.Name]; Rule = $_.DisplayName } } | Group-Object Program | Sort-Object Name | ForEach-Object { [pscustomobject]@{ Program = $_.Name; Rules = $_.Count; Names = ($_.Group.Rule | Select-Object -Unique) -join ', ' } } | Format-Table -Wrap
```

- Each program once, with how many inbound allow rules let it in, and their names. Much shorter than **All allow rules**.
- Look for programs that shouldn't accept connections: `nc.exe`, files in `C:\Windows\` itself, `ProgramData`, `Users`, or `Temp`. **Any** = rules not tied to a program (judge those by port in **Custom rules only**).

**Risky built-in groups**

<div class="fw-picker" markdown="1">

Step 1: **check** which ticked groups are switched on *(no typing)*.

```powershell
$groups = 'Remote Assistance'
Get-NetFirewallRule -DisplayGroup $groups -EA 0 | Group-Object DisplayGroup | ForEach-Object { [pscustomobject]@{ Group = $_.Name; Rules = $_.Count; SwitchedOn = @($_.Group | Where-Object Enabled -eq 'True').Count } } | Format-Table -Wrap
```

Step 2: **disable** the ticked groups *(no typing)*. Only groups with *SwitchedOn* above 0 matter.

```powershell
$groups = 'Remote Assistance'
foreach ($g in $groups) { Disable-NetFirewallRule -DisplayGroup $g -EA 0; "disabled: $g" }
```

Step 3: **undo**, switching the ticked groups back on, if you disabled one the README needs *(no typing)*.

```powershell
$groups = 'Remote Assistance'
foreach ($g in $groups) { Enable-NetFirewallRule -DisplayGroup $g -EA 0; "enabled: $g" }
```

</div>

- ⚠️ **Remote Desktop** and **File and Printer Sharing** start **unticked** because they're often **required** (check the README). Groups that aren't installed are skipped.

**All allow rules**

```powershell
$app = @{}; Get-NetFirewallApplicationFilter | ForEach-Object { $app[$_.InstanceID] = $_.Program }; $port = @{}; Get-NetFirewallPortFilter | ForEach-Object { $port[$_.InstanceID] = $_ }; Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True | ForEach-Object { [pscustomobject]@{ Rule = $_.DisplayName; Group = $_.DisplayGroup; Program = $app[$_.Name]; Protocol = $port[$_.Name].Protocol; Port = $port[$_.Name].LocalPort } } | Sort-Object Group, Rule | Format-Table -Wrap
```

**Search**

```powershell
Get-NetFirewallRule | Where-Object DisplayName -like '*<keyword>*' | Format-Table DisplayName, DisplayGroup, Enabled, Direction, Action -Wrap
```

```powershell
Get-NetFirewallApplicationFilter | Where-Object Program -like '*<program name>*' | Get-NetFirewallRule | Format-Table DisplayName, DisplayGroup, Enabled, Direction, Action -Wrap
```

- Box 1: by rule name (e.g. `update`). Box 2: every rule for one program (e.g. `nc`).

**GUI**

```powershell
wf.msc
```

</div>

**Red flags** (disable unless the README needs them):

| Look for | Example |
|---|---|
| **Program** in a user, Temp, or Downloads folder | `C:\Users\bob\AppData\…\nc.exe` |
| Hacking or remote tools | **nc / ncat / netcat**, **telnet**, VNC, TeamViewer, AnyDesk |
| **Program = Any and Port = Any** | An "allow everything" rule |
| Suspicious ports | **4444**, **1337/31337** (backdoors), **23** (Telnet), **21** (FTP), **5900** (VNC), **3389** (RDP, only if not required) |
| Odd or misspelled names | "Windows Updater", "svchost" rules not from Microsoft |

*In the GUI (`wf.msc` → Inbound Rules): sort by **Group** (custom rules have none) and add the **Program** and **Local Port** columns (View → Add/Remove Columns).*

☐ **2.5** **Inspect one rule** (program, port, and where it applies) *(fill in the rule name from 2.4)*.

```powershell
$r = Get-NetFirewallRule -DisplayName '<rule name>'; $r | Format-List DisplayName, DisplayGroup, Enabled, Direction, Action, Profile; $r | Get-NetFirewallApplicationFilter | Format-List Program; $r | Get-NetFirewallPortFilter | Format-List Protocol, LocalPort
```

☐ **2.6** **Turn off a bad rule.** **Disable** is safest (you can undo it); **Delete** removes it for good. Pick a tab.

<div class="tabs" markdown="1">

**Disable (recommended)**

```powershell
Disable-NetFirewallRule -DisplayName '<rule name>'
```

**Delete**

```powershell
Remove-NetFirewallRule -DisplayName '<rule name>'
```

**Disable a whole group**

```powershell
Disable-NetFirewallRule -DisplayGroup '<group name>'
```

**Undo (turn back on)**

```powershell
Enable-NetFirewallRule -DisplayName '<rule name>'
```

</div>

- ⚠️ Don't disable rules for services the README requires (e.g. **Remote Desktop** or **File and Printer Sharing**, see §7).
- Run **2.4 → Custom rules only** again afterwards to check that the rule shows as gone (it only lists **enabled** rules).

☐ **2.7** **Make sure Windows Update isn't blocked** (fake update server, auto-update turned off).

```powershell
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name WUServer,WUStatusServer -EA 0
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -Name NoAutoUpdate -EA 0
Set-Service wuauserv -StartupType Manual; Set-Service BITS -StartupType Manual
Start-Service wuauserv, BITS
```

☐ **2.8** ⭐ **Turn on automatic updates** (auto download and install).

```powershell
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name NoAutoUpdate -Value 0 -Type DWord
Set-ItemProperty $p -Name AUOptions -Value 4 -Type DWord
```

☐ **2.9** ⭐ **Install Windows updates** (opens Windows Update; click "Check for updates").

```powershell
Start-Process ms-settings:windowsupdate
```

---

## 3. Users & Groups

> **Domain controller** (Server with Active Directory)? These local-user commands don't work there: use 13.3 to 13.6.

☐ **3.1** **List all local users** (compare with the README).

```powershell
Get-LocalUser | Format-Table Name, Enabled, PasswordRequired, PasswordExpires, UserMayChangePassword -Wrap
```

☐ **3.2** ⭐ **Delete an unauthorized user.** ⚠️ If unsure, **disable** instead (last tab).

<div class="tabs" markdown="1">

**List users**

```powershell
Get-LocalUser | Format-Table Name, Enabled, Description -Wrap
```

- Compare with the README's authorized users.

**Delete**

```powershell
Remove-LocalUser -Name '<user>'
```

**Disable instead**

```powershell
Disable-LocalUser -Name '<user>'
```

</div>

☐ **3.3** **Disable a user** (safer than deleting).

```powershell
Disable-LocalUser -Name '<user>'
```

☐ **3.4** ⭐ **Create a user the README lists but is missing.** It asks for a password.

<div class="tabs" markdown="1">

**List users**

```powershell
Get-LocalUser | Format-Table Name, Enabled, Description -Wrap
```

- Compare with the README's authorized users.

**Create**

```powershell
New-LocalUser -Name '<user>' -Password (Read-Host -AsSecureString 'Password')
```

</div>

☐ **3.5** ⭐ **Disable the Guest account.**

```powershell
Disable-LocalUser -Name 'Guest'
```

☐ **3.6** **Disable the built-in Administrator** (only if you are NOT logged in as it).

```powershell
Disable-LocalUser -Name 'Administrator'
```

☐ **3.7** **List administrators** (compare with the README's admin list).

```powershell
Get-LocalGroupMember -Group 'Administrators'
```

☐ **3.8** ⭐ **Remove admin rights from a user who shouldn't have them.**

<div class="tabs" markdown="1">

**List admins**

```powershell
Get-LocalGroupMember -Group 'Administrators'
```

- Compare with the README's admin list.

**Remove admin**

```powershell
Remove-LocalGroupMember -Group 'Administrators' -Member '<user>'
```

</div>

☐ **3.9** **Give admin rights to a README admin who lacks them.**

```powershell
Add-LocalGroupMember -Group 'Administrators' -Member '<user>'
```

☐ **3.10** **Check other sensitive groups** (Remote Desktop Users, Remote Management Users, Backup Operators, Power Users, Event Log Readers, Guests).

```powershell
'Remote Desktop Users','Remote Management Users','Backup Operators','Power Users','Event Log Readers','Guests' | % { "--- $_"; Get-LocalGroupMember $_ -EA 0 | % Name }
```

☐ **3.11** ⭐ **Groups: list all groups / create a group / add a user to a group / remove a user from a group** (from the README; scored e.g. "Added X to group Y", "X is not a Remote Desktop User member"). Pick a tab.

<div class="tabs" markdown="1">

**List all groups**

```powershell
Get-LocalGroup | Select-Object Name, Description | Format-Table -Wrap
```

**Create a group**

```powershell
New-LocalGroup -Name '<group>'
```

**Add a user**

```powershell
Add-LocalGroupMember -Group '<group>' -Member '<user>'
Get-LocalGroupMember -Group '<group>'
```

**Remove a user**

```powershell
Remove-LocalGroupMember -Group '<group>' -Member '<user>'
Get-LocalGroupMember -Group '<group>'
```

**List members**

```powershell
Get-LocalGroupMember -Group '<group>'
```

**A user's groups**

```powershell
net user '<user>'
```

**Domain (DC)**

```powershell
Get-ADGroup -Filter * | Select-Object Name | Format-Table -Wrap
New-ADGroup -Name '<group>' -GroupScope Global
Add-ADGroupMember -Identity '<group>' -Members '<user>'
Remove-ADGroupMember -Identity '<group>' -Members '<user>' -Confirm:$false
Get-ADGroupMember -Identity '<group>' | Select-Object SamAccountName | Format-Table -Wrap
```

</div>

- **"A user's groups"** lists the user's groups under *Local Group Memberships*.
- If `Get-LocalGroupMember` errors on a group with deleted accounts, use `net localgroup '<group>'`, `net localgroup '<group>' '<user>' /add`, and `net localgroup '<group>' '<user>' /delete` instead.
- **All groups with their members at once:** see the §1 snapshot ("ALL GROUP MEMBERS").

☐ **3.12** **Look for hidden users** (accounts hidden from the login screen).

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\SpecialAccounts\UserList' -EA 0
```

☐ **3.13** **Turn off automatic login** and remove any stored login password.

```powershell
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -Name AutoAdminLogon -Value '0'
Remove-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -Name DefaultPassword -EA 0
```

---

## 4. Security Policy (password, lockout, audit, rights, options)

☐ **4.1** ⭐ **Apply password policy, lockout policy, and key user rights in one step.**
Values: history 24 · max age 90 · min age 1 · min length 12 · complexity on · no reversible encryption · lockout after **5** tries (the official key penalizes < 5) for 30 min · Guest disabled · anonymous SID lookup off.
User rights: debug / take ownership / drivers / backup / restore = Administrators; **change system time** = Administrators + LOCAL SERVICE ⭐; **create global objects** = Administrators + SERVICE accounts ⭐; "act as OS", "create token", "lock pages", "Credential Manager" = no one; Guests denied network, local, and RDP logon; network and local logon = Administrators + Users ("**Everyone may not access this computer from the network**" ⭐ scored in CP-17 and CP-18 Server 2022 Practice).
Scored in Server keys: max password age, password history, lockout threshold, lockout observation window (ResetLockoutCount), no reversible encryption.
⚠️ **Workstations only.** On a domain controller, use §13.

```powershell
@"
[Unicode]
Unicode=yes
[System Access]
MinimumPasswordAge = 1
MaximumPasswordAge = 90
MinimumPasswordLength = 12
PasswordComplexity = 1
PasswordHistorySize = 24
ClearTextPassword = 0
LockoutBadCount = 5
LockoutDuration = 30
ResetLockoutCount = 30
EnableGuestAccount = 0
LSAAnonymousNameLookup = 0
[Privilege Rights]
SeTrustedCredManAccessPrivilege =
SeTcbPrivilege =
SeCreateTokenPrivilege =
SeCreatePermanentPrivilege =
SeLockMemoryPrivilege =
SeDebugPrivilege = *S-1-5-32-544
SeTakeOwnershipPrivilege = *S-1-5-32-544
SeLoadDriverPrivilege = *S-1-5-32-544
SeBackupPrivilege = *S-1-5-32-544
SeRestorePrivilege = *S-1-5-32-544
SeRemoteShutdownPrivilege = *S-1-5-32-544
SeSystemtimePrivilege = *S-1-5-32-544,*S-1-5-19
SeCreateGlobalPrivilege = *S-1-5-32-544,*S-1-5-6,*S-1-5-19,*S-1-5-20
SeNetworkLogonRight = *S-1-5-32-544,*S-1-5-32-545
SeInteractiveLogonRight = *S-1-5-32-544,*S-1-5-32-545
SeDenyNetworkLogonRight = *S-1-5-32-546
SeDenyInteractiveLogonRight = *S-1-5-32-546
SeDenyRemoteInteractiveLogonRight = *S-1-5-32-546
[Version]
signature="`$CHICAGO`$"
Revision=1
"@ | Out-File "$env:TEMP\sec.inf" -Encoding Unicode
secedit /configure /db "$env:TEMP\sec.sdb" /cfg "$env:TEMP\sec.inf" /areas SECURITYPOLICY USER_RIGHTS
```
*(SIDs: `S-1-5-32-544` = Administrators, `-545` = Users, `-546` = Guests. If the README requires RDP for non-admins, don't apply the RDP deny line to them.)*

☐ **4.2** **Check all policies** (current value vs recommended). Run these before and after the rest of this section. Anything marked **FIX** or outside the recommended range needs attention.

<div class="tabs" markdown="1">

**Password & lockout**

```powershell
secedit /export /cfg "$env:TEMP\s.inf" | Out-Null
$inf = Get-Content "$env:TEMP\s.inf"
function Get-Inf($k) { $l = $inf | Where-Object { $_ -match "^\s*$k\s*=" } | Select-Object -First 1; if ($l) { ($l -split '=',2)[1].Trim() } else { '(not set)' } }
$want = [ordered]@{ 'MinimumPasswordLength'='>= 12'; 'PasswordHistorySize'='>= 5 (24 best)'; 'MaximumPasswordAge'='30 to 90'; 'MinimumPasswordAge'='>= 1'; 'PasswordComplexity'='1'; 'ClearTextPassword'='0'; 'LockoutBadCount'='5 to 10'; 'LockoutDuration'='>= 15'; 'ResetLockoutCount'='>= 15'; 'EnableGuestAccount'='0'; 'LSAAnonymousNameLookup'='0' }
$want.GetEnumerator() | ForEach-Object { [pscustomobject]@{ Setting = $_.Key; Current = (Get-Inf $_.Key); Recommended = $_.Value } } | Format-Table -Wrap
net accounts
```

**Security options**

```powershell
$L='HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'; $S='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
$W='HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters'; $V='HKLM:\SYSTEM\CurrentControlSet\Services\LanManServer\Parameters'
$checks = @(
  @($L,'LimitBlankPasswordUse',1,'Blank passwords: console only'),
  @($L,'RestrictAnonymousSAM',1,'No anonymous SAM enumeration'),
  @($L,'RestrictAnonymous',1,'No anonymous SAM + shares enumeration'),
  @($L,'EveryoneIncludesAnonymous',0,'Everyone excludes anonymous'),
  @($L,'NoLMHash',1,'No LM hash stored'),
  @($L,'LmCompatibilityLevel',5,'NTLMv2 only, refuse LM & NTLM'),
  @($S,'DisableCAD',0,'Require CTRL+ALT+DEL'),
  @($S,'DontDisplayLastUserName',1,'Hide last user name'),
  @($S,'ShutdownWithoutLogon',0,'No shutdown without logon'),
  @($S,'EnableLUA',1,'UAC on'),
  @($S,'ConsentPromptBehaviorAdmin',2,'UAC prompt for admins'),
  @($S,'PromptOnSecureDesktop',1,'UAC secure desktop'),
  @($S,'FilterAdministratorToken',1,'UAC for built-in Administrator'),
  @($W,'RequireSecuritySignature',1,'SMB client signing (always)'),
  @($W,'EnablePlainTextPassword',0,'No plain-text SMB passwords'),
  @($V,'RequireSecuritySignature',1,'SMB server signing (always)')
)
$checks | ForEach-Object { $cur = (Get-ItemProperty $_[0] -Name $_[1] -EA 0).($_[1]); [pscustomobject]@{ Setting = $_[3]; Current = $cur; Want = $_[2]; Status = $(if ("$cur" -eq "$($_[2])") { 'OK' } else { 'FIX' }) } } | Format-Table -Wrap
```

**Audit**

```powershell
auditpol /get /category:* | Select-String 'No Auditing|Success|Failure'
```

**User rights**

```powershell
secedit /export /cfg "$env:TEMP\s.inf" /areas USER_RIGHTS | Out-Null
Get-Content "$env:TEMP\s.inf" | Select-String '^Se\w+\s*=' | ForEach-Object {
  $n, $v = $_.Line -split '\s*=\s*', 2
  $who = $v -split ',' | ForEach-Object { $x = $_.Trim().Trim('*'); try { (New-Object System.Security.Principal.SecurityIdentifier $x).Translate([System.Security.Principal.NTAccount]).Value } catch { $x } }
  [pscustomobject]@{ Right = $n; Who = ($who -join ', ') }
} | Format-Table -Wrap -AutoSize
```

**GUI**

```powershell
secpol.msc
```

</div>

- **Audit:** every line should say *Success and Failure*. Any *No Auditing* line → run 4.3.
- **User rights:** look for **Everyone**, **Guests**, or regular users on sensitive rights (e.g. SeDebugPrivilege, SeTakeOwnershipPrivilege, SeSystemtimePrivilege). Fix with 4.1.
- **On a domain controller:** check the domain policy with `Get-ADDefaultDomainPasswordPolicy` (see §13).

☐ **4.3** ⭐ **Turn on all auditing (Success + Failure).** This doesn't show on secpol's "Audit Policy" page, so verify with the second line. (Scored subcategories include *Detailed File Share [Failure]* in CP-17 Server 2022 Practice and *Security State Change [Success]* in CP-18 Server 2019 Training 2.)

```powershell
auditpol /set /category:* /success:enable /failure:enable
auditpol /get /category:*
```

☐ **4.4** **Log the full command line of new processes, and PowerShell script blocks.**

```powershell
$p='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name ProcessCreationIncludeCmdLine_Enabled -Value 1 -Type DWord
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name EnableScriptBlockLogging -Value 1 -Type DWord
```

☐ **4.5** **Make the Security log bigger** (200 MB).

```powershell
wevtutil sl Security /ms:209715200
```

☐ **4.6** ⭐ **Security options: accounts, logon screen, network, LAN Manager.** Sets these:
- *Limit blank passwords to console only* ⭐
- *Do not require CTRL+ALT+DEL* = Disabled ⭐
- *Don't display last user name*
- *Shutdown without logon* = Disabled
- *Machine inactivity limit* 900 s
- *No anonymous enumeration of SAM accounts / shares* ⭐
- *Let Everyone permissions apply to anonymous users* = Disabled ⭐ (CP-17 and CP-18 Server 2022 Practice)
- *No LM hash*
- *NTLMv2 only* (refuse LM & NTLM)
- *No storage of network credentials*
- *Restrict anonymous access to pipes and shares*
- *Cached logons* = 4

```powershell
$L='HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
$S='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
Set-ItemProperty $L -Name LimitBlankPasswordUse -Value 1 -Type DWord
Set-ItemProperty $L -Name RestrictAnonymousSAM -Value 1 -Type DWord
Set-ItemProperty $L -Name RestrictAnonymous -Value 1 -Type DWord
Set-ItemProperty $L -Name EveryoneIncludesAnonymous -Value 0 -Type DWord
Set-ItemProperty $L -Name NoLMHash -Value 1 -Type DWord
Set-ItemProperty $L -Name LmCompatibilityLevel -Value 5 -Type DWord
Set-ItemProperty $L -Name DisableDomainCreds -Value 1 -Type DWord
Set-ItemProperty $S -Name DisableCAD -Value 0 -Type DWord
Set-ItemProperty $S -Name DontDisplayLastUserName -Value 1 -Type DWord
Set-ItemProperty $S -Name ShutdownWithoutLogon -Value 0 -Type DWord
Set-ItemProperty $S -Name InactivityTimeoutSecs -Value 900 -Type DWord
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\LanManServer\Parameters' -Name RestrictNullSessAccess -Value 1 -Type DWord
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -Name CachedLogonsCount -Value '4' -Type String
```

☐ **4.7** ⭐ **UAC: on, highest level** (Admin Approval Mode, secure desktop prompt, detect installers). Needs a restart if EnableLUA was 0.

```powershell
$S='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
Set-ItemProperty $S -Name EnableLUA -Value 1 -Type DWord
Set-ItemProperty $S -Name ConsentPromptBehaviorAdmin -Value 2 -Type DWord
Set-ItemProperty $S -Name PromptOnSecureDesktop -Value 1 -Type DWord
Set-ItemProperty $S -Name FilterAdministratorToken -Value 1 -Type DWord
Set-ItemProperty $S -Name EnableInstallerDetection -Value 1 -Type DWord
```

☐ **4.8** ⭐ **SMB signing (always) for client and server** (scored in the CP18 Win11 key); never send plain-text passwords to SMB servers.

```powershell
Set-SmbClientConfiguration -RequireSecuritySignature $true -EnableSecuritySignature $true -Force
Set-SmbServerConfiguration -RequireSecuritySignature $true -EnableSecuritySignature $true -Force
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' -Name EnablePlainTextPassword -Value 0 -Type DWord
Set-SmbClientConfiguration -EnableInsecureGuestLogons $false -Force
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows\LanmanWorkstation'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name AllowInsecureGuestAuth -Value 0 -Type DWord
```

- Last 3 lines: **Enable insecure guest logons = Disabled** (scored in a practice image).

☐ **4.9** **SMB: require version 3.1.1 minimum and enable SMB over QUIC** (both scored in a practice image). Needs **Windows 11 24H2 / Server 2025**; on older Windows these parameters don't exist (red error = skip).

```powershell
Set-SmbServerConfiguration -Smb2DialectMin SMB311 -Force
Set-SmbClientConfiguration -Smb2DialectMin SMB311 -Force
Set-SmbClientConfiguration -EnableSMBQUIC $true -Force
Set-SmbServerConfiguration -EnableSMBQUIC $true -Force
Get-SmbServerConfiguration | Select-Object Smb2DialectMin, EnableSMBQUIC | Format-Table -Wrap
```

☐ **4.10** **Logon banner** (warning title and text).

```powershell
$S='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
Set-ItemProperty $S -Name legalnoticecaption -Value 'Authorized Use Only'
Set-ItemProperty $S -Name legalnoticetext -Value 'This system is for authorized users only. Activity is monitored.'
```

☐ **4.11** **Extra hardening:** no plain-text passwords in memory (WDigest), turn off **AlwaysInstallElevated** (lets anyone install as SYSTEM), turn off AutoPlay, turn off LLMNR.

```powershell
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest' -Name UseLogonCredential -Value 0 -Type DWord
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Installer' -Name AlwaysInstallElevated -EA 0
Remove-ItemProperty 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Installer' -Name AlwaysInstallElevated -EA 0
$p='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name NoDriveTypeAutoRun -Value 255 -Type DWord
Set-ItemProperty $p -Name NoAutorun -Value 1 -Type DWord
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name EnableMulticast -Value 0 -Type DWord
```

☐ **4.12** **Turn on DEP for all programs** (needs a restart).

```powershell
bcdedit /set nx OptOut
```

---

## 5. Passwords (after the policy, so new passwords follow it)

☐ **5.1** ⭐ **Find which users break the password policy** (scored as "User X has a password" / "User X password expires"). Lists every enabled user with its problems; fix each with 5.2 to 5.5. Windows can't show password length, complexity, or whether a password is blank, so **reset passwords for all users except yourself** anyway. *"Last-set date unknown"* is common on competition images and does **not** mean blank; ignore it for your own account (marked **(you)**).

```powershell
Get-LocalUser | Where-Object Enabled | ForEach-Object {
  $i = @()
  if (-not $_.PasswordRequired) { $i += 'password NOT required (fix: 5.5)' }
  if (-not $_.PasswordLastSet) { $i += 'last-set date unknown, reset to be safe (fix: 5.2)' }
  elseif ($_.PasswordLastSet -lt (Get-Date).AddDays(-90)) { $i += 'password older than 90 days (fix: 5.2)' }
  if (-not $_.PasswordExpires) { $i += 'password never expires (fix: 5.3)' }
  if (-not $_.UserMayChangePassword) { $i += 'cannot change password (fix: 5.4)' }
  $name = $_.Name; if ($name -eq $env:USERNAME) { $name += ' (you)' }
  [pscustomobject]@{ User = $name; Problems = $(if ($i) { $i -join '; ' } else { 'OK' }) }
} | Format-Table -AutoSize -Wrap
```

☐ **5.2** ⭐ **Set a strong password for a user** (everyone except yourself). Click **🔑 Password** (top bar) to copy a policy-safe password, run the command, and **paste it at the prompt** (don't type it into the command). **Write it down.**

<div class="tabs" markdown="1">

**Who needs it**

```powershell
Get-LocalUser | Where-Object Enabled | Format-Table Name, PasswordRequired, PasswordLastSet, PasswordExpires -Wrap
```

- Reset everyone except yourself anyway (Windows can't show if a password is weak or blank). Full problem list: 5.1.

**net user (recommended)**

```powershell
net user '<user>' *
```

**PowerShell**

```powershell
Set-LocalUser -Name '<user>' -Password (Read-Host -AsSecureString 'New password')
```

</div>

- **Use net user first.** It resets the password as an administrator, and gives a clear error if the password breaks the policy. `Set-LocalUser` can be rejected with **InvalidPasswordException** even for a good password (e.g. because of the 1-day *minimum password age* set in 4.1).
- Paste the password at **both** prompts (nothing shows as you type). Check the policy with `net accounts`.

☐ **5.3** ⭐ **Make passwords expire** (clear "Password never expires") for all users. Each user is shown as **OK**; **"backup method"** means that user's password is weak or blank, so give them a strong one with **5.2**.

```powershell
Get-LocalUser | Where-Object Enabled | ForEach-Object {
  $n = $_.Name
  try { Set-LocalUser -Name $n -PasswordNeverExpires $false -EA Stop; "${n}: OK" }
  catch { $u = [ADSI]"WinNT://$env:COMPUTERNAME/$n,user"; $u.Put('UserFlags', ($u.UserFlags.Value -band (-bnot 0x10000))); $u.SetInfo(); "${n}: OK (backup method; set a strong password with 5.2)" }
}
```

- *InvalidPasswordException* with the plain `Set-LocalUser` command means a user's current password doesn't meet the new policy. This version handles it.

☐ **5.4** **Let users change their password** (clear "User cannot change password"). **"backup method"** means a weak or blank password: fix it with **5.2**.

```powershell
Get-LocalUser | Where-Object Enabled | ForEach-Object {
  $n = $_.Name
  try { Set-LocalUser -Name $n -UserMayChangePassword $true -EA Stop; "${n}: OK" }
  catch { $u = [ADSI]"WinNT://$env:COMPUTERNAME/$n,user"; $u.Put('UserFlags', ($u.UserFlags.Value -band (-bnot 0x40))); $u.SetInfo(); "${n}: OK (backup method; set a strong password with 5.2)" }
}
```

☐ **5.5** ⭐ **Require a password on every account.** ("User has a password" scored in CP-18 Round 2)

```powershell
Get-LocalUser | ? Enabled | % { net user $_.Name /passwordreq:yes }
```

☐ **5.6** **Force a user to choose a new password at next login** (optional; new passwords follow the policy).

```powershell
net user '<user>' /logonpasswordchg:yes
```

☐ **5.7** **Delete saved Windows credentials** (list first, then delete each target).

```powershell
cmdkey /list
cmdkey /delete:<target>
```

---

## 6. Windows Defender

> ⚠️ **Do the steps in order, and leave Tamper Protection (6.9) for LAST.** Once Tamper Protection is on, it **blocks your own fixes** (6.2 to 6.5): removing Defender policy keys, `Set-MpPreference`, and removing exclusions. If one of those commands fails or "doesn't stick", Tamper Protection is probably already on. Turn it **off**, make the fix, then turn it back **on**.

☐ **6.1** ⭐ **Server only: install Defender if it's missing. Do this first:** the next steps use Defender commands, which fail with *"Remove-MpPreference is not recognized"* (or Set-/Get-MpPreference) while Defender is missing. Scored in CP17 Server 2022: "Defender Antivirus Service has been installed". **Restart afterwards**, then go on to 6.2. *(Windows 10/11 always has Defender: skip to 6.2.)*

<div class="tabs" markdown="1">

**Check**

```powershell
Get-WindowsFeature Windows-Defender | Format-Table Name, InstallState -Wrap
```

- **Installed** = nothing to do. **Available** = missing: use **Install**.

**Install**

```powershell
Install-WindowsFeature -Name Windows-Defender
```

- Then **restart** (`Restart-Computer`) and open a **new** PowerShell window. Until then the Defender commands in 6.2 to 6.5 say *"not recognized"*.

</div>

☐ **6.2** **First, delete policy settings that force Defender off.** Otherwise the next steps won't stick. *(Do before 6.9 Tamper Protection.)*

```powershell
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender'
Remove-ItemProperty $p -Name DisableAntiSpyware,DisableAntiVirus -EA 0
Remove-Item "$p\Real-Time Protection" -Recurse -EA 0
New-Item "$p\Real-Time Protection" -Force | Out-Null
Set-ItemProperty "$p\Real-Time Protection" -Name DisableRealtimeMonitoring -Value 0 -Type DWord
```

☐ **6.3** **Turn on real-time protection and the other shields.** *(Do before 6.9 Tamper Protection.)*

```powershell
Set-MpPreference -DisableRealtimeMonitoring $false -DisableBehaviorMonitoring $false -DisableIOAVProtection $false -DisableScriptScanning $false -DisableBlockAtFirstSeen $false -MAPSReporting Advanced -SubmitSamplesConsent SendSafeSamples -PUAProtection Enabled
```

☐ **6.4** **List exclusions** (folders, file types, or programs Defender skips). *(Do before 6.9 Tamper Protection.)*

Fast way: reads the exclusions straight from the registry *(no typing needed)*. Lines marked **(policy)** come from Group Policy.

```powershell
$found=0; foreach($b in 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Exclusions','HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions'){ foreach($t in 'Paths','Extensions','Processes'){ $k=Get-Item "$b\$t" -EA 0; if($k){ foreach($v in $k.Property){ $found++; "$t : $v" + $(if($b -like '*Policies*'){' (policy)'}) } } } }; if(!$found){'No exclusions found (if you expected some, use Windows Security below)'}
```

Slow way (can take a minute or more, especially when Defender is off or still starting): `Get-MpPreference | Format-List ExclusionPath, ExclusionExtension, ExclusionProcess`. Or GUI: **Windows Security → Virus & threat protection → Manage settings → Exclusions → Add or remove exclusions**.

> A **(policy)** exclusion comes back after `Remove-MpPreference`. Delete it from the registry instead *(fill in the box)*: `Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions\Paths' -Name '<path>'` (use `Extensions` or `Processes` for those types).

☐ **6.5** ⭐ **Remove a malicious exclusion** (e.g. `C:\`). ⚠️ **Never remove exclusions for the scoring engine:** `C:\CyberPatriot` (competition) or `C:\aeacus` (practice images). Removing them can let Defender block scoring. *(Do before 6.9 Tamper Protection.)*

<div class="tabs" markdown="1">

**List exclusions**

```powershell
$found=0; foreach($b in 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Exclusions','HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions'){ foreach($t in 'Paths','Extensions','Processes'){ $k=Get-Item "$b\$t" -EA 0; if($k){ foreach($v in $k.Property){ $found++; "$t : $v" + $(if($b -like '*Policies*'){' (policy)'}) } } } }; if(!$found){'No exclusions found'}
```

- A line ending in **(policy)** comes back after the Remove tabs: use the **Policy** tabs for it (rare; images may set both, so check the list again after).

**Remove folder**

```powershell
Remove-MpPreference -ExclusionPath '<path>'
```

**Remove extension**

```powershell
Remove-MpPreference -ExclusionExtension '<extension>'
```

- For `.exe`, remove both spellings: type `exe`, run it, then `.exe` and run it again.

**Remove program**

```powershell
Remove-MpPreference -ExclusionProcess '<program.exe>'
```

**Policy: 1. Open editor**

```powershell
gpedit.msc
```

- **Computer Configuration → Administrative Templates → Windows Components → Microsoft Defender Antivirus → Exclusions** → double-click **Extension Exclusions** (file types), **Path Exclusions** (folders) or **Process Exclusions** (programs) → **Not Configured** → **OK**. ("Windows Defender does not exclude .exe file extensions" scored in CP-17 and CP-18 Server 2022 Practice.)

**Policy: 2. Apply now**

```powershell
gpupdate /target:computer /force
```

**Policy: 3. Still listed?**

```powershell
Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions\Extensions' -Name '<extension>'
```

- Only if a **(policy)** line is still there after steps 1 and 2. Type the name exactly as listed (e.g. `exe`). For folders use `Paths`, for programs `Processes` instead of `Extensions`.

**"Not recognized"?**

Getting *"Remove-MpPreference is not recognized"* even though Defender is installed? Go one step at a time.

Step 1: is Defender missing, or waiting for a restart? *(no typing needed)*

```powershell
Get-WindowsFeature Windows-Defender | Format-Table Name, InstallState -Wrap
```

- **Available** = not installed: do [6.1](#step-6-1). **InstallPending** = installed but needs a restart: do Step 2. **Installed** = skip to Step 3.

Step 2: restart *(no typing needed)*. The Defender commands only work after the restart.

```powershell
Restart-Computer
```

Step 3: open a **new** PowerShell window: right-click Start → **Windows PowerShell (Admin)**. A window that was open before Defender was installed doesn't know its commands. Use the blue **Windows PowerShell**, not PowerShell 7.

Step 4: load the Defender commands *(no typing needed)*. No output = it worked. Then go back to the **Remove** tabs.

```powershell
Import-Module ConfigDefender
```

**No-command way**

If Step 4 of **"Not recognized"?** still errors, remove the exclusion with the mouse:

```powershell
start windowsdefender:
```

- Opens **Windows Security** → **Virus & threat protection** → **Manage settings** → **Exclusions: Add or remove exclusions** → click the exclusion (e.g. `.exe`, then `exe`) → **Remove**.
- A **(policy)** exclusion has no Remove button there: use the **Policy** tabs.
- Then run **List exclusions** again. Nothing listed = done.

</div>

☐ **6.6** **Update signatures and run a quick scan.** ⚠️ Answer the forensics questions first (0.2): the scan can quarantine a backdoor (e.g. netcat) that a question asks about.

```powershell
Update-MpSignature
Start-MpScan -ScanType QuickScan
```

☐ **6.7** **Check that Defender is on.**

```powershell
Get-MpComputerStatus | Format-List AntivirusEnabled, RealTimeProtectionEnabled, IsTamperProtected, AntivirusSignatureLastUpdated
```

☐ **6.8** ⭐ **Turn on SmartScreen, set to Warn** (scored in an official key and the Dictator practice image).

```powershell
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name EnableSmartScreen -Value 1 -Type DWord
Set-ItemProperty $p -Name ShellSmartScreenLevel -Value 'Warn' -Type String
```

☐ **6.9** **Turn on Tamper Protection: do this LAST**, after 6.1 to 6.8 are done and Defender shows as on (6.7). GUI only; the command opens the page, then switch **Tamper Protection → On**. Check: `(Get-MpComputerStatus).IsTamperProtected` should be **True**. If a Defender fix later fails, switch it **Off**, make the fix, then switch it back **On**.

```powershell
Start-Process windowsdefender://threatsettings
```

---

## 7. Critical Services (decide what the README requires before disabling anything)

> **If the README calls a service "critical" or "required": keep it running and harden it.** Never disable or remove it.
> From 28 official keys: **Remote Desktop** on Server images cost **−5 when disabled in 6 of 7 keys**, and deleting files from a required **SMB share** cost **−5**. **FTP** was the most common service to *disable* when it was **not** required (16 keys).

☐ **7.1** **Check the services that usually matter, and stop the ones the README doesn't need.** Run **Check status**, compare each **Running** service with the README (table below), then use **Stop & disable** for the ones you decided against. Type the **Name** column value (e.g. `ftpsvc`).

<div class="tabs" markdown="1">

**Check status**

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -match '^(LanmanServer|TermService|ftpsvc|W3SVC|SMTPSVC|DNS|WinRM|sshd|Spooler|Apache.*)$' } | Format-Table Name, DisplayName, State, StartMode, Description -Wrap
```

**Stop & disable a service**

```powershell
Stop-Service -Name '<service name>' -Force
Set-Service -Name '<service name>' -StartupType Disabled
Get-CimInstance Win32_Service -Filter "Name='<service name>'" | Format-Table Name, State, StartMode -Wrap
```

**Undo (turn back on)**

```powershell
Set-Service -Name '<service name>' -StartupType Automatic
Start-Service -Name '<service name>'
Get-CimInstance Win32_Service -Filter "Name='<service name>'" | Format-Table Name, State, StartMode -Wrap
```

</div>

| Name | What it is | README needs it → | Not mentioned → |
|---|---|---|---|
| **ftpsvc** | FTP server | keep + harden (7.4) | **stop** ⭐ (16 keys) |
| **W3SVC** | IIS web server | keep + harden (7.5) | **stop** ⭐ |
| **SMTPSVC** | Mail server | keep | **stop** ⭐ |
| **DNS** | DNS server | keep + harden (7.6) | **stop** ⭐ (keep on a domain controller) |
| **WinRM** | Remote PowerShell | keep + harden (7.8) | stop |
| **sshd** | SSH server | keep | stop |
| **Apache…** | Apache web server | keep + harden (7.5) | stop |
| **Spooler** | Printing | keep | stop |
| **TermService** | Remote Desktop | keep + harden (7.3), **usually required on Server** | stop on workstations (also 9.4) |
| **LanmanServer** | File sharing (SMB) | keep + secure (7.2) | ⚠️ usually **leave it**; remove bad **shares** instead (9.2) |

- To stop **several at once**, use the service picker in **8.2**.

☐ **7.2** ⭐ **File sharing (SMB).** Make sure required shares work and are secure. ⚠️ Never delete files inside a required share (−5).

<div class="tabs" markdown="1">

**List shares (find the name)**

```powershell
Get-SmbShare | Format-List Name, Path, Description
```

- **Name** = the **share name** to type in the other tabs (hidden shares end in `$`: include it). **Path** = the folder on disk (you don't need to type it). Ignore `ADMIN$`, `C$`, `IPC$`.

**Remove a share: by name**

```powershell
Remove-SmbShare -Name '<share name>' -Force
```

- For a share the README **doesn't** list (unauthorized). Only the sharing stops: the folder and its files stay. Answer forensics questions about it first. ⚠️ Never remove `ADMIN$`, `C$`, `IPC$` or a README-required share.

**Remove a share: by path**

```powershell
Get-SmbShare | Where-Object Path -eq '<path>' | Remove-SmbShare -Force
```

- Use if **by name** gives an error. Copy the **Path** from **List shares**.

**Who has access: share**

```powershell
Get-SmbShareAccess -Name '<share name>' | Format-Table AccountName, AccessRight, AccessControlType -Wrap
```

- **Share permissions** = who may connect over the network (Read / Change / Full). A user needs share **and** folder access; the **stricter** one wins.
- Look for **Everyone** (especially **Full**), **Guests**, or users the README doesn't mention.

**Who has access: folder**

```powershell
(Get-Acl -LiteralPath (Get-SmbShare -Name '<share name>').Path).Access | Format-Table IdentityReference, FileSystemRights, AccessControlType -Wrap
```

- **Folder (NTFS) permissions** = who may read or write the files. It finds the share's folder by itself, so you only type the share name.

**Check it works**

```powershell
Set-Service LanmanServer -StartupType Automatic; Start-Service LanmanServer
Enable-NetFirewallRule -DisplayName 'File and Printer Sharing (SMB-In)'
Test-NetConnection localhost -Port 445
net view \\localhost
Get-ChildItem -Force '\\localhost\<share name>'
```

- *"Cannot find path"* on the last line? Check the share name includes its **`$`** if hidden, that the first line started the service, and that the share allows your account (see **Grant access**). The files themselves are in the folder shown by **List shares → Path**.

**List users & groups**

```powershell
Get-LocalGroup | Select-Object Name, Description | Format-Table -Wrap
Get-LocalUser | Where-Object Enabled | Select-Object Name, FullName | Format-Table -Wrap
```

Members of one group *(fill in the group)*:

```powershell
Get-LocalGroupMember -Group '<group>'
```

- Copy a **Name** from here into the **user or group** box in **Grant access** (e.g. a README group like `Sales`, or a username). If `Get-LocalGroupMember` errors, use `net localgroup '<group>'`.

**1. Grant share access**

```powershell
Grant-SmbShareAccess -Name '<share name>' -AccountName '<user or group>' -AccessRight Change -Force
```

- **Do this first**, before removing Everyone, so the share keeps working. **Change** = read and write; use `Read` for read-only. Don't know who? Use `Authenticated Users` (anyone who logs in), or a user/group from the README (**List users & groups**).

**2. Remove share access**

```powershell
Revoke-SmbShareAccess -Name '<share name>' -AccountName '<account to remove>' -Force
```

- Usually `Everyone`; also `Guests` or a user the README doesn't allow. Copy the **AccountName** exactly from **Who has access: share**, then check again there. ⚠️ Never remove the share itself if the README requires it.

**3. Grant folder access**

```powershell
icacls (Get-SmbShare -Name '<share name>').Path /grant '<user or group>:(OI)(CI)M'
```

- Only needed if **Who has access: folder** doesn't already let them write. `M` = modify (read and write); use `RX` for read-only. `(OI)(CI)` = also applies to files and subfolders.

**4. Remove folder access**

```powershell
icacls (Get-SmbShare -Name '<share name>').Path /remove:g '<account to remove>'
```

- Removes what that account was **allowed** on the folder (e.g. `Everyone`). Copy the name from **Who has access: folder**, then check again there. Names shown as `BUILTIN\Users` can be typed as just `Users`.

**Harden**

```powershell
Set-SmbServerConfiguration -EnableSMB1Protocol $false -RequireSecuritySignature $true -EnableSecuritySignature $true -Force
Set-SmbShare -Name '<share name>' -EncryptData $true -Force
auditpol /set /subcategory:"Detailed File Share" /success:enable /failure:enable
auditpol /set /subcategory:"File Share" /success:enable /failure:enable
```

**SMB compression**

```powershell
Get-SmbServerConfiguration | Select-Object DisableCompression | Format-Table -Wrap
Set-SmbServerConfiguration -DisableCompression $false -Force
```

- Scored in CP17 Server 2022: "SMB compression is no longer disabled" (Server 2022 / Windows 11 only)

</div>

☐ **7.3** ⭐ **Remote Desktop.** Usually **critical on Server images**. Keep it on and secure it there. On workstations, if the README doesn't require it, turn it off (step 9.4).

<div class="tabs" markdown="1">

**Check it works**

```powershell
Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 0 -Type DWord
Set-Service TermService -StartupType Automatic; Start-Service TermService
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop'
Test-NetConnection localhost -Port 3389
```

**Harden**

```powershell
$p='HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp'
Set-ItemProperty $p -Name UserAuthentication -Value 1 -Type DWord
Set-ItemProperty $p -Name SecurityLayer -Value 2 -Type DWord
Set-ItemProperty $p -Name MinEncryptionLevel -Value 3 -Type DWord
$t='HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'; if(!(Test-Path $t)){New-Item $t -Force | Out-Null}
Set-ItemProperty $t -Name fDisablePNPRedir -Value 1 -Type DWord
Get-LocalGroupMember 'Remote Desktop Users'
```

- Network Level Authentication (scored in 2 keys), TLS security layer (scored), high encryption, and **no Plug and Play device redirection** (`fDisablePNPRedir`, scored in the official CP-XV Windows 10 Training key)

</div>

☐ **7.4** ⭐ **FTP.** The most common service item: **disable it unless the README requires it.** If it's required, harden it.

<div class="tabs" markdown="1">

**List FTP sites**

```powershell
Import-Module WebAdministration; Get-Website | Format-Table Name, State, PhysicalPath, Bindings -Wrap
```

- The FTP site is the one with **ftp** in Bindings. Its **Name** is the `<FTP site>` box in the Harden tabs (keep the single quotes; names have spaces).

**Real folder path**

```powershell
Import-Module WebAdministration; Get-Website | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Folder = [Environment]::ExpandEnvironmentVariables($_.PhysicalPath) } } | Format-Table -Wrap
```

- Turns `%SystemDrive%\inetpub\wwwroot` into `C:\inetpub\wwwroot`. Use the **Folder** in permission commands (12.7, 12.8): `Get-Acl` and `icacls` don't understand `%…%`.

**Any %…% path**

```powershell
[Environment]::ExpandEnvironmentVariables('<path to resolve>')
```

- Paste any path with `%…%` in it (e.g. `%SystemDrive%\inetpub\ftproot`, `%windir%\Temp`) to get the real path.

**Not required: disable**

```powershell
Stop-Service ftpsvc -Force; Set-Service ftpsvc -StartupType Disabled
```

**Check it works**

```powershell
Set-Service ftpsvc -StartupType Automatic; Start-Service ftpsvc
Enable-NetFirewallRule -DisplayGroup 'FTP Server' -EA 0
Test-NetConnection localhost -Port 21
```

**Harden (IIS FTP)**

```powershell
Import-Module WebAdministration
Set-ItemProperty 'IIS:\Sites\<FTP site>' -Name ftpServer.security.authentication.anonymousAuthentication.enabled -Value $false
Set-ItemProperty 'IIS:\Sites\<FTP site>' -Name ftpServer.security.ssl.controlChannelPolicy -Value 1
Set-ItemProperty 'IIS:\Sites\<FTP site>' -Name ftpServer.security.ssl.dataChannelPolicy -Value 1
```

- No anonymous login
- Require TLS: only if a certificate is assigned to the FTP site, otherwise logins break

**FTP: who has access**

```powershell
Import-Module WebAdministration; (Get-Acl -LiteralPath ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty 'IIS:\Sites\<FTP site>' -Name physicalPath)))).Access | Format-Table IdentityReference, FileSystemRights, AccessControlType -Wrap
```

- The FTP folder's permissions (who can read or write the files). Scored in the official CP-XV Windows 10 Training key ("Set permissions for the FTP directory"): the FTP folder shouldn't give **Everyone** (or anonymous users) write access. Grant only the README's FTP users.

**FTP: 1. Grant access**

```powershell
Import-Module WebAdministration; icacls ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty 'IIS:\Sites\<FTP site>' -Name physicalPath))) /grant '<user or group>:(OI)(CI)M'
```

- **Do this first**, before removing Everyone. `M` = read and write; use `RX` for read-only. Names: **List users & groups** in 7.2.

**FTP: 2. Remove access**

```powershell
Import-Module WebAdministration; icacls ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty 'IIS:\Sites\<FTP site>' -Name physicalPath))) /remove:g '<account to remove>'
```

- Usually `Everyone`. Copy the name from **FTP: who has access**, then check again there.
- Who may **log in** to FTP is a separate list: IIS Manager → the FTP site → **FTP Authorization Rules** (remove "All Users" / anonymous Write if the README doesn't need it).

</div>

*FileZilla Server:* open its admin interface, turn off anonymous login, and require TLS. Update it with `winget upgrade`. ⚠️ Don't delete files the README says belong on the FTP server.

☐ **7.5** ⭐ **Web server (IIS / Apache).** Disable it if it isn't required ("World Wide Web Publishing service stopped and disabled" scored in CP-18 Round 2). If it's required, hide version info and turn off directory listing.

<div class="tabs" markdown="1">

**List websites**

```powershell
Import-Module WebAdministration; Get-Website | Format-Table Name, State, PhysicalPath, Bindings -Wrap
```

- Its **Name** (usually `Default Web Site`) is the `<site>` box in **Website: who has access**

```powershell
Import-Module WebAdministration; (Get-Acl -LiteralPath ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty 'IIS:\Sites\<site>' -Name physicalPath)))).Access | Format-Table IdentityReference, FileSystemRights, AccessControlType -Wrap
```

- The website folder's permissions (usually `C:\inetpub\wwwroot`). Visitors only **read** pages, so **Everyone** or **Users** with **Modify / Write / FullControl** is a problem (scored in the Lakeside practice image).

**Website: 1. Grant access**

```powershell
Import-Module WebAdministration; icacls ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty 'IIS:\Sites\<site>' -Name physicalPath))) /grant '<user or group>:(OI)(CI)M'
```

- Only if the README says someone must edit the website. `M` = read and write; `RX` = read-only. The web server itself doesn't need this.

**Website: 2. Remove access**

```powershell
Import-Module WebAdministration; icacls ([Environment]::ExpandEnvironmentVariables((Get-ItemProperty 'IIS:\Sites\<site>' -Name physicalPath))) /remove:g '<account to remove>'
```

- Usually `Everyone`. Copy the name from **Website: who has access**, then check again there and check the site still works (**Check it works**).

**Harden IIS** (keep the single quotes). No output or an error = IIS isn't installed.

**Real folder path**

```powershell
Import-Module WebAdministration; Get-Website | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Folder = [Environment]::ExpandEnvironmentVariables($_.PhysicalPath) } } | Format-Table -Wrap
```

- Turns `%SystemDrive%\inetpub\wwwroot` into `C:\inetpub\wwwroot`. Use the **Folder** in permission commands (12.7, 12.8): `Get-Acl` and `icacls` don't understand `%…%`.

**Any %…% path**

```powershell
[Environment]::ExpandEnvironmentVariables('<path to resolve>')
```

- Paste any path with `%…%` in it (e.g. `%SystemDrive%\inetpub\ftproot`, `%windir%\Temp`) to get the real path.

**Not required: disable**

```powershell
Stop-Service W3SVC -Force; Set-Service W3SVC -StartupType Disabled
```

**Check it works**

```powershell
Set-Service W3SVC -StartupType Automatic; Start-Service W3SVC
Test-NetConnection localhost -Port 80
(Invoke-WebRequest http://localhost -UseBasicParsing).StatusCode
```

**Harden IIS**

```powershell
Import-Module WebAdministration
Set-WebConfigurationProperty -PSPath 'IIS:\Sites\<site>' -Filter /system.webServer/directoryBrowse -Name enabled -Value $false
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter system.webServer/security/requestFiltering -Name removeServerHeader -Value $true
Get-ChildItem -Force C:\inetpub\wwwroot -Recurse -Include *.aspx,*.asp,*.php | Sort-Object LastWriteTime -Descending | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

**Harden Apache**

```powershell
Get-ChildItem C:\ -Recurse -Force -Filter httpd.conf -EA 0 | Select-Object FullName | Format-Table -Wrap
notepad '<path to httpd.conf>'
Get-Service Apache* | Restart-Service
```

- Scored in CP18 Win11: "Disable Apache server signature". Find httpd.conf, then set ServerSignature Off / ServerTokens Prod
- In the file: ServerSignature Off   and   ServerTokens Prod   then restart the Apache service:

</div>

☐ **7.6** ⭐ **DNS Server.** Disable it on images that don't need it ("DNS Server service has been stopped and disabled": CP-17 and CP-18 Server 2022 Practice). On a domain controller it's required, so harden it instead.

<div class="tabs" markdown="1">

**Not required: disable**

```powershell
Stop-Service DNS -Force; Set-Service DNS -StartupType Disabled
```

**Required: harden**

```powershell
Get-DnsServerZone | ? { -not $_.IsAutoCreated } | Select-Object ZoneName | Format-Table -Wrap
Set-DnsServerPrimaryZone -Name '<zone>' -SecureSecondaries NoTransfer -DynamicUpdate Secure
```

</div>

☐ **7.7** ⭐ **Mail (SMTP).** Disable it unless the README requires it ("SMTP service has been stopped and disabled": CP-18 Server 2019 Training and Training 2).

```powershell
Stop-Service SMTPSVC -Force -EA 0; Set-Service SMTPSVC -StartupType Disabled -EA 0
```

☐ **7.8** **Remote management (WinRM).** If it's required, keep it encrypted (scored in CP18 Win11). If it isn't, disable it.

<div class="tabs" markdown="1">

**Required: harden**

```powershell
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows\WinRM\Service'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name AllowUnencryptedTraffic -Value 0 -Type DWord
Set-ItemProperty $p -Name AllowBasic -Value 0 -Type DWord
```

**Not required: disable**

```powershell
Stop-Service WinRM -Force; Set-Service WinRM -StartupType Disabled
```

</div>

---

## 8. Services & Features

☐ **8.1** **Search for a service by keyword**, with its **description**. Pick a tab: **Name or description** searches the service name, display name, **and** description (e.g. `ftp`, `telnet`, `smb`, `sharing`, `lanman`); **+ EXE path** also searches where the service's program lives, to find hidden or backdoor services (e.g. keyword `Users` or `Temp` finds a service whose EXE runs from a user or temp folder).

<div class="tabs" markdown="1">

**Name or description**

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<keyword>*' -or $_.DisplayName -like '*<keyword>*' -or $_.Description -like '*<keyword>*' } | Format-Table Name, DisplayName, State, StartMode, Description -Wrap
```

**+ EXE path (backdoors)**

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<keyword>*' -or $_.DisplayName -like '*<keyword>*' -or $_.Description -like '*<keyword>*' -or $_.PathName -like '*<keyword>*' } | Format-List Name, DisplayName, State, StartMode, Description, PathName
```

</div>

☐ **8.2** ⭐ **Stop and disable unnecessary services.** **Tick the services to disable**, and the command updates automatically. ⚠️ **Untick anything the README requires.** The bottom group is ticked only if the README doesn't need it.

<div class="svc-picker" markdown="1">

```powershell
$svc = 'TlntSvr','ftpsvc','SNMP','SNMPTRAP','RemoteRegistry','RemoteAccess','SSDPSRV','upnphost','WebClient','SharedAccess','simptcp','RpcLocator','Fax'
foreach ($s in $svc) { if (Get-Service $s -EA 0) { Stop-Service $s -Force -EA 0; Set-Service $s -StartupType Disabled; "disabled $s" } }
```

</div>

☐ **8.3** ⭐ **Stop and disable one service.** (Service Auditing: 2 items in the CP-XVI Middle School State Round, Server 2022) ⚠️ Check the README first: never disable a required service. Pick the tab that matches what you know.

<div class="tabs" markdown="1">

**Find service**

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<keyword>*' -or $_.DisplayName -like '*<keyword>*' -or $_.Description -like '*<keyword>*' } | Format-Table Name, DisplayName, State, StartMode, Description -Wrap
```

- Type a word like `ftp` or `telnet`. The **Name** column is the service name for the next tab.

**Service name**

```powershell
Stop-Service '<service name>' -Force; Set-Service '<service name>' -StartupType Disabled
```

- The short name, e.g. `ftpsvc` (FTP), `RemoteRegistry`, `TlntSvr` (Telnet). Find it with 8.1.

**Display name**

```powershell
Get-Service -DisplayName '*<display name>*'
```

```powershell
Get-Service -DisplayName '*<display name>*' | Stop-Service -Force -PassThru | Set-Service -StartupType Disabled
```

- The name shown in the Services window, e.g. `FTP` for "Microsoft FTP Service".
- Box 1 lists what matches. Run box 2 only if **only** the right service is listed.

**From a PID**

```powershell
Get-CimInstance Win32_Service -Filter "ProcessId=<PID>" | Select-Object Name, DisplayName, State | Format-Table -Wrap
```

- Shows which service runs inside a process (the PID from 11.10 or Task Manager).
- Then use the **Service name** tab. ⚠️ One svchost PID can hold several Windows services: stop only the bad one, never the whole process.

**EXE path**

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.PathName -like '*<exe path>*' } | Select-Object Name, DisplayName, State, PathName | Format-Table -Wrap
```

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.PathName -like '*<exe path>*' } | ForEach-Object { Stop-Service $_.Name -Force; Set-Service $_.Name -StartupType Disabled; "Disabled $($_.Name)" }
```

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.PathName -like '*<exe path>*' } | ForEach-Object { Stop-Service $_.Name -Force -EA 0; sc.exe delete $_.Name }
```

- Type the **full path** of the program, e.g. `C:\Windows\svchost32.exe` (from 11.10 or 8.5).
- Box 1 lists the services that run it. Box 2 disables them. Box 3 **deletes** them: only for malware, after forensics.
- ⚠️ Never type a real Windows path such as `C:\Windows\System32\svchost.exe`: it matches dozens of Windows services.

**Services window**

```powershell
services.msc
```

- Double-click the service → **Stop** → Startup type **Disabled** → **OK**.

</div>

☐ **8.4** ⭐ **Make sure the security services are running, and start any that are stopped** ("Event log service is running" was scored in an official key; DHCP in a practice image): Defender, DHCP Client, Firewall, Base Filtering Engine, Event Log, Windows Update, Task Scheduler.

<div class="tabs" markdown="1">

**Check status**

```powershell
Get-Service WinDefend, mpssvc, BFE, EventLog, wuauserv, Schedule, Dnscache, Dhcp, wscsvc -EA 0 | Format-Table Name, DisplayName, Status, StartType -Wrap
```

**Start all security services**

```powershell
'mpssvc','BFE','EventLog','Schedule','Dnscache','Dhcp','WinDefend','wscsvc' | ForEach-Object { $n = $_; if (-not (Get-Service $n -EA 0)) { return }; try { Set-Service $n -StartupType Automatic -EA Stop } catch { "${n}: could not set Automatic: $($_.Exception.Message)" }; try { Start-Service $n -EA Stop } catch { "${n}: could not start: $($_.Exception.Message)" } }
Get-Service WinDefend, mpssvc, BFE, EventLog, wuauserv, Schedule, Dnscache, Dhcp, wscsvc -EA 0 | Format-Table Name, Status, StartType -Wrap
```

**Start one service**

```powershell
Set-Service -Name '<service name>' -StartupType Automatic
Start-Service -Name '<service name>'
Get-CimInstance Win32_Service -Filter "Name='<service name>'" | Format-Table Name, DisplayName, State, StartMode -Wrap
```

</div>

- Type the service's **Name** (e.g. `EventLog`), not its display name. Not sure of the name? Search it in **8.1**.
- `WinDefend` may refuse to change its startup type (it's protected); that's fine if it's **Running**. `wscsvc` (Security Center) doesn't exist on Server.
- A service that won't start usually needs another service first: `Get-Service '<service name>' -RequiredServices`
- **"Access is denied"?** First make sure PowerShell is **Administrator**. Still denied: `sc.exe config <service name> start= auto` then `sc.exe start <service name>`. Still denied: set it in the registry and restart: `Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\<service name>' -Name Start -Value 2 -Type DWord` (**2** = Automatic).
- `wuauserv` (Windows Update) is left out on purpose: **Manual** is its normal setting (only fix it if it's **Disabled**, in 2.7).

☐ **8.5** **Find services running from unusual folders** (not Windows or Program Files).

```powershell
Get-CimInstance Win32_Service | ? { $_.PathName -notmatch '\\Windows\\|Program Files' } | Format-Table Name, DisplayName, State, PathName -Wrap
```
⚠️ The CyberPatriot scoring service (`C:\CyberPatriot`) will show here. **Leave it alone.**

☐ **8.6** **Delete a malicious service** (after forensics, 0.2). Find it with 8.5 first.

```powershell
Stop-Service '<service name>' -Force; sc.exe delete '<service name>'
```

☐ **8.7** ⭐ **Turn off SMBv1.**

```powershell
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
```

☐ **8.8** **Turn off Telnet Client, TFTP, Simple TCP/IP, and PowerShell 2.0.**

```powershell
'TelnetClient','TFTP','SimpleTCP','MicrosoftWindowsPowerShellV2Root','MicrosoftWindowsPowerShellV2' | % { Disable-WindowsOptionalFeature -Online -FeatureName $_ -NoRestart -EA 0 }
```

☐ **8.9** **List enabled Windows features and capabilities** (look for IIS, SNMP, OpenSSH Server).

```powershell
Get-WindowsOptionalFeature -Online | ? State -eq Enabled | Select-Object FeatureName | Format-Table -Wrap
Get-WindowsCapability -Online | ? State -eq Installed | Select-Object Name | Format-Table -Wrap
```

---

## 9. Shares & Remote Access

☐ **9.1** **List shares.** Keep `ADMIN$`, `C$`, `IPC$` (and `NETLOGON`/`SYSVOL` on a DC) plus README-required shares. Any **other** share whose path is the whole drive `C:\` is not built-in: remove it in 9.2 ("File share disabled for C drive" scored in CP-18 Server 2019 Training 2).

```powershell
Get-SmbShare | Format-List Name, Path, Description
```

☐ **9.2** ⭐ **Remove an unauthorized share.** Pick a tab: use the share's **Name** (hidden shares end in **`$`**, so include it and keep the single quotes, e.g. `'secret$'`), or the folder **Path** from the first tab.

<div class="tabs" markdown="1">

**List shares**

```powershell
Get-SmbShare | Format-List Name, Path, Description
```

- Keep `ADMIN$`, `C$`, `IPC$` (and `NETLOGON`/`SYSVOL` on a DC) plus README-required shares.
- ⚠️ **Never remove `ADMIN$`, `C$` or `IPC$`.** They're Windows' built-in shares: removing them isn't scored, Windows blocks it (*"The request is not supported"*), and they come back after a restart anyway.

**By share name**

```powershell
Remove-SmbShare -Name '<share name>' -Force
```

**By folder path**

```powershell
Get-SmbShare | Where-Object Path -eq '<path>' | Remove-SmbShare -Force
```

</div>

☐ **9.3** **Check who can access a required share, and remove Everyone.** Grant the right users **first**, so the share keeps working. More options (folder permissions, groups): 7.2.

<div class="tabs" markdown="1">

**Who has access**

```powershell
Get-SmbShareAccess -Name '<share name>' | Format-Table AccountName, AccessRight, AccessControlType -Wrap
```

**1. Grant access**

```powershell
Grant-SmbShareAccess -Name '<share name>' -AccountName 'Authenticated Users' -AccessRight Change -Force
```

- Anyone who logs in can read and write. If the README names users or a group, put that name instead of `Authenticated Users`.

**2. Remove Everyone**

```powershell
Revoke-SmbShareAccess -Name '<share name>' -AccountName 'Everyone' -Force
```

</div>

☐ **9.4** ⭐ **Turn OFF Remote Desktop** (only if the README doesn't require it). ⚠️ On **Server** images it's usually required: check 7.3 first.

```powershell
Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 1 -Type DWord
Disable-NetFirewallRule -DisplayGroup 'Remote Desktop'
```

☐ **9.5** ⭐ **If Remote Desktop IS required: require NLA, TLS, and high encryption.** (NLA scored in CP-18 Round 1 and the CP-19 Middle School Introductory Round)

```powershell
$p='HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp'
Set-ItemProperty $p -Name UserAuthentication -Value 1 -Type DWord
Set-ItemProperty $p -Name SecurityLayer -Value 2 -Type DWord
Set-ItemProperty $p -Name MinEncryptionLevel -Value 3 -Type DWord
```

☐ **9.6** ⭐ **Turn off Remote Assistance.** (scored in the official CP-XV and CP-XVI Windows 10 keys and the CP-19 Middle School Introductory Round)

```powershell
Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Remote Assistance' -Name fAllowToGetHelp -Value 0 -Type DWord
```

☐ **9.7** **Make WinRM refuse unencrypted traffic and basic auth** (scored in the CP18 Win11 key).

```powershell
$p='HKLM:\SOFTWARE\Policies\Microsoft\Windows\WinRM\Service'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name AllowUnencryptedTraffic -Value 0 -Type DWord
Set-ItemProperty $p -Name AllowBasic -Value 0 -Type DWord
```

☐ **9.8** **Check DNS servers** (malicious DNS).

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4 | Format-Table InterfaceAlias, ServerAddresses -Wrap
```

---

## 10. Software & App Updates (remove bad apps first, then update the rest)

☐ **10.1** **List all installed programs.** The **winget** tab shows the **Id** to use with `winget upgrade/uninstall --id`. The **registry** tab also finds programs hidden from Control Panel and winget.

<div class="tabs" markdown="1">

**winget programs only**

```powershell
winget list --source winget
```

- Only programs winget knows (can be upgraded with --id). "Id" column = what you pass to --id (maximize the window if Ids are cut off with …)

**Everything winget sees**

```powershell
winget list
```

- Also shows programs installed other ways (Ids like ARP\Machine\X64\…, still work for uninstall)

**Registry list (finds hidden programs)**

```powershell
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | ? DisplayName | Sort-Object DisplayName | Format-Table DisplayName, DisplayVersion, Publisher, @{n='Key (winget ARP Id)';e={$_.PSChildName}} -Wrap
```

</div>

*A registry program with no matching winget Id can still be removed by winget as `winget uninstall --id "ARP\Machine\X64\<Key>"` (or `X86`/`User`), or by step 10.4.*

☐ **10.2** ⭐ **Search for common prohibited software** (hacking tools, remote access, P2P, games, junk). (scored removals: Angry IP Scanner, AnyDesk, Minesweeper in the CP-19 Middle School Introductory Round; Wireshark, CCleaner in CP-18 Round 1; TicTacToe, Cursor in CP-18 Round 2)

*Every program removed in the official Windows/Server keys: Wireshark, CCleaner, PC Cleaner, NetStumbler, Vistumbler, Nmap, Hashcat, Hash Suite, Angry IP Scanner, Burp Suite, Metasploit (and its installer), Brutus (zip), TeamViewer, AnyDesk, TV 3L PC, Open TFTP Server, BitTorrent, Adaware Web Companion, Reimage Repair, RealPlayer, Jellyfin Media Player, Python 3, GooseDesktop, Pong, Minesweeper, TicTacToe, Cursor, a shellshock script, and the netcat and Tini backdoors (11.11, 12.5).*

<div class="tabs" markdown="1">

**Installed programs**

```powershell
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | ? { $_.DisplayName -match 'wireshark|nmap|stumbler|cain|john|hashcat|ophcrack|metasploit|burp|angry ip|teamviewer|anydesk|vnc|radmin|torrent|bitcomet|limewire|frostwire|cleaner|jellyfin|python|game|adaware|web companion|goose|realplayer|reimage|tv ?3l|pong|tftp|brutus|hash suite|tiled|roblox|epic games|2048|minesweeper|solitaire|tictactoe|tic tac toe|cursor|zip ?ripper|crack' } | Select-Object DisplayName, UninstallString | Format-Table -Wrap
```

- Remove what you find with 10.3 or 10.4.

**Portable programs and archives**

```powershell
Get-ChildItem C:\ -Directory -Force -EA 0 | Where-Object Name -ne 'Windows' | Get-ChildItem -Recurse -Force -EA 0 | Where-Object Name -match 'goose|pong|brutus|metasploit|shellshock|hashcat|hash ?suite|nmap|wireshark|stumbler|ophcrack|cain|mimikatz|angry ?ip|anydesk|teamviewer|cleaner|tftp|tictactoe|minesweeper|crack' | Select-Object FullName | Format-Table -Wrap
```

- Finds programs that were just unzipped or copied (no uninstall entry, so the **Installed programs** tab misses them), plus zips and installers. Scored this way: GooseDesktop folder, **pong** folder in the home folder, **brutus** zip in Public Downloads, **Metasploit** installer in C:\TODO.
- Searches all of C:\ except Windows, so give it a minute.
- Delete what you find with the **No uninstall string** tab in 10.4.

</div>

*(Forensics first (0.2): a question may need Wireshark. Check the README: Python, for example, may be required.)*

☐ **10.3** ⭐ **Uninstall a program with winget.** Find its **Id** with `winget list --name`, then uninstall by Id.

<div class="tabs" markdown="1">

**1. Find the Id**

```powershell
winget list --name <app name>
```

**2. Uninstall**

```powershell
winget uninstall --id "<Id>" --source winget
```

</div>

*Id cut off with `…`? Maximize the PowerShell window and run it again. Ids like `ARP\Machine\X64\{…}` still work for **uninstall** (keep the quotes). If the program isn't listed or winget hangs, use step 10.4.*

☐ **10.4** ⭐ **Uninstall a program from the registry list** (works without winget). Find it, run its uninstaller, then confirm it's gone. ⚠️ Check the README first (e.g. Python may be required).

<div class="tabs" markdown="1">

**⭐ Recommended**

Steps 1–3 only find, close, and copy; **Step 4 uninstalls**.

Step 1: find the program and its uninstall string *(fill in the box)*. Use a short, unique part of the name, e.g. `anydesk`. Check that **only the right program** is listed.

```powershell
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | Where-Object DisplayName -like '*<app name>*' | Format-List DisplayName, UninstallString
```

Step 2: close the program if it's running *(no typing needed)*.

```powershell
Get-Process '*<app name>*' -EA 0 | Stop-Process -Force
```

Step 3: copy its uninstall string to the clipboard *(no typing needed)*.

```powershell
(Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | Where-Object DisplayName -like '*<app name>*' | Select-Object -First 1).UninstallString | Set-Clipboard
```

Step 4: **this step does the uninstall.** Press **Win+R**, then **Ctrl+V**, then **Ctrl+Shift+Enter** (runs it **as Administrator**; plain Enter fails with "access denied" for most programs). Click **Yes**, then click through the uninstall wizard if one opens.

- ⚠️ If it starts with `MsiExec.exe /I`, change **/I** to **/X** before pressing Enter (/I repairs instead of removing).

Step 5: run **Step 1** again. No output = removed. Then check the scoring report.

**MSI**

```powershell
msiexec /x '<GUID with braces>' /qn
```

- For uninstall strings that start with `MsiExec.exe`: copy the **\{GUID\}** part (with the braces) from Step 1. `/qn` = silent, no wizard.

**Run the string yourself**

```powershell
& "<path to uninstaller.exe>"
```

- Quoted path: put **&** in front in PowerShell. Add options (e.g. /S) after the closing quote.
- "File not found": the program is already removed and only its leftover registry entry remains.

**No uninstall string (portable)**

For a program that has **no** uninstall string, e.g. GooseDesktop or Pong (it was unzipped or copied, never installed). You delete its folder.

Step 1: if it's running, find where its EXE is *(fill in the box)*. Write the path down: a forensics question may ask for it.

```powershell
Get-Process '*<app name>*' -EA 0 | Select-Object Name, Path | Format-Table -Wrap
```

Step 2: not running? Find its files *(fill in the box)*. Searches all of C:\ except Windows, so give it a minute.

```powershell
Get-ChildItem C:\ -Directory -Force -EA 0 | Where-Object Name -ne 'Windows' | Get-ChildItem -Recurse -Force -EA 0 | Where-Object Name -like '*<app name>*' | Select-Object FullName | Format-Table -Wrap
```

Step 3: close it *(fill in the box)*. Otherwise Windows says the folder "is open in another program".

```powershell
Get-Process '*<app name>*' -EA 0 | Stop-Process -Force
```

Step 4: **this step deletes it.** Paste the **folder** that holds the EXE (the path from Step 1 or 2 without `\<name>.exe` on the end). For a single file, e.g. a `.zip` or `.msi`, paste the whole file path.

```powershell
Remove-Item '<folder or file path>' -Recurse -Force
```

Step 5: check that nothing starts it again *(fill in the box)*. No output = nothing to fix. If something shows, remove it: a Run key with [11.6](#step-11-6), a Startup folder shortcut found in [11.7](#step-11-7) with `Remove-Item`, a scheduled task with the **Comes back** tab in [12.5](#step-12-5).

```powershell
Get-CimInstance Win32_StartupCommand | Where-Object Command -like '*<app name>*' | Select-Object Name, Command, Location | Format-Table -Wrap
```

Step 6: run **Step 2** again. No output = removed. Then check the scoring report.

**Other ways**

```powershell
appwiz.cpl
```

```powershell
Get-Package '*<app name>*' | Uninstall-Package -Force
```

```powershell
Remove-Item '<path>' -Recurse -Force
```

- **appwiz.cpl:** Programs and Features (the normal Windows uninstall window).
- **Get-Package:** works for MSI programs.
- **Remove-Item:** deletes a leftover program folder after uninstalling.

</div>

*Silent switches for EXE uninstallers: add **`/S`** (NSIS) or **`/VERYSILENT`** (Inno Setup).*

☐ **10.5** **Remove Store games and apps.**

```powershell
Get-AppxPackage | Select-Object Name | Format-Table -Wrap
Get-AppxPackage '*<store app>*' | Remove-AppxPackage
```

☐ **10.6** ⭐ **Firefox: install updates automatically** (scored in a key). Removes a policy that blocks updates.

```powershell
$p='HKLM:\SOFTWARE\Policies\Mozilla\Firefox'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Remove-ItemProperty $p -Name DisableAppUpdate -EA 0
Set-ItemProperty $p -Name AppAutoUpdate -Value 1 -Type DWord
```
Also in Firefox: Settings → General → **Firefox Updates** → *Automatically install updates*.

☐ **10.7** ⭐ **Firefox: HTTPS-Only Mode and pop-up blocker** (pop-up blocker scored in the official CP-XV Windows 10 key; HTTPS-Only only in a practice image).

```powershell
$p='HKLM:\SOFTWARE\Policies\Mozilla\Firefox'; if(!(Test-Path $p)){New-Item $p -Force | Out-Null}
Set-ItemProperty $p -Name HttpsOnlyMode -Value 'force_enabled' -Type String
New-Item "$p\PopupBlocking" -Force | Out-Null
Set-ItemProperty "$p\PopupBlocking" -Name Default -Value 1 -Type DWord
```

- Also set it in Firefox itself: **Settings → Privacy & Security → HTTPS-Only Mode → Enable in all windows**, and **Permissions → Block pop-up windows** ✔. Then restart Firefox.

☐ **10.8** **Check proxy settings** (malware often sets one).

```powershell
netsh winhttp show proxy
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' | Select-Object ProxyEnable, ProxyServer | Format-Table -Wrap
```

☐ **10.9** **Browsers** (GUI): update them, remove unknown extensions, turn on Safe Browsing / SmartScreen and the pop-up blocker, and turn off saved passwords.

☐ **10.10** ⭐ **Update apps** (Chrome, Firefox, Notepad++, PuTTY, etc.). ⚠️ Update **in place**: don't uninstall a required app or install it to another folder ("not installed at the default location" is **−5** in 5 Server keys). Run `winget upgrade` first: the **Id** column is the Id to use. winget is on Windows 10/11 only, if present.

<div class="tabs" markdown="1">

**One app (by Id)**

```powershell
winget upgrade
winget upgrade --id <Id> --accept-source-agreements --accept-package-agreements
```

**Find the Id by name**

```powershell
winget list --name <app name>
winget upgrade
winget search <app name>
```

- Installed apps: the "Id" column is what you pass to --id (maximize the window if it's cut off with …)
- Apps with updates available
- The winget catalog (use when the Id starts with ARP\\ or MSIX\\, which can't be upgraded)

**By name (no Id)**

```powershell
winget upgrade --name "<app name>" --accept-source-agreements --accept-package-agreements
```

**All apps**

```powershell
winget upgrade --all --accept-source-agreements --accept-package-agreements
```

**No winget**

```powershell
Start-Process chrome 'chrome://settings/help'
Start-Process msedge 'edge://settings/help'
Start-Process 'https://www.mozilla.org/firefox/new/'
Start-Process 'https://notepad-plus-plus.org/downloads/'
Start-Process 'https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html'
Start-Process 'https://www.7-zip.org/'
Start-Process 'ms-windows-store://downloadsandupdates'
Start-Process ms-settings:windowsupdate-options
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | ? DisplayName -like '*<app name>*' | Select-Object DisplayName, DisplayVersion | Format-Table -Wrap
```

- 1) Use the app's own updater (opens the right page/menu):
- Firefox: menu \> Help \> About Firefox   \|  Thunderbird: menu \> Help \> About Thunderbird
- Notepad++: ? menu \> Update Notepad++    \|  GIMP / VLC / Inkscape: Help \> Check for Updates
- 2) Or download the latest installer from the OFFICIAL site and install it over the old version:
- 3) Store apps: Microsoft Store \> Library \> Get updates
- 4) Microsoft products: Settings \> Windows Update \> Advanced options \> "Receive updates for other Microsoft products"
- Check the installed version afterwards:

**winget hangs (spinning)**

```powershell
winget source update
winget upgrade --id <Id> --source winget --accept-source-agreements --accept-package-agreements
Test-NetConnection cdn.winget.microsoft.com -Port 443
netsh winhttp show proxy
```

- Spinning / \\ \| - for minutes? Press Ctrl+C, then:
- A) Refresh the source with visible output (the first run can take 1-3 min)
- B) Upgrade using ONLY the main source (skips the Microsoft Store source, which often hangs)
- C) Still hangs? Check that Windows itself (not just Firefox) can reach winget

**winget errors**

```powershell
winget source reset --force
winget source update
winget upgrade --source winget
Test-NetConnection cdn.winget.microsoft.com -Port 443
Get-Content -Force C:\Windows\System32\drivers\etc\hosts | ? { $_ -notmatch '^\s*#' -and $_.Trim() }
netsh winhttp show proxy
netsh winhttp reset proxy
Set-Service W32Time -StartupType Automatic; Start-Service W32Time; w32tm /resync /force
Add-AppxPackage -DisableDevelopmentMode -Register "$((Get-AppxPackage Microsoft.DesktopAppInstaller).InstallLocation)\AppxManifest.xml"
```

- "Failed when opening source(s)". Try in order:
- Blocked connection? (check the hosts file and proxy, which are often planted)
- Wrong clock breaks HTTPS
- Repair winget (App Installer)

</div>

**Tip:** add `--source winget` to any winget command if it hangs or the Store source fails.

Common Ids: `Mozilla.Firefox` · `Google.Chrome` · `Notepad++.Notepad++` · `PuTTY.PuTTY` · `Mozilla.Thunderbird` · `7zip.7zip` · `GIMP.GIMP` · `Inkscape.Inkscape` · `RARLab.WinRAR`
If the Id starts with `ARP\...`, winget didn't install that app: run `winget search <app name>`, then `winget install --id <Id>` to install over it. No winget (Server)? See the **[No winget]** tab: use the app's own updater or its official installer. Don't uninstall first; install over the old version.

---

## 11. Backdoors & Persistence

☐ **11.1** **Check the Sticky Keys and other accessibility backdoors.** Each must be signed by Microsoft (`Valid`).

```powershell
'sethc','utilman','osk','magnify','narrator','displayswitch' | % { Get-AuthenticodeSignature "C:\Windows\System32\$_.exe" | Select-Object Path, Status }
```
If one isn't `Valid`, repair it with `sfc /scannow`.

☐ **11.2** **Find "Debugger" hijacks** (a program set to launch instead of another).

```powershell
Get-ChildItem -Force 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options' | ? { $_.GetValue('Debugger') } | % { "$($_.PSChildName) -> $($_.GetValue('Debugger'))" }
```

☐ **11.3** **Remove a Debugger hijack.**

```powershell
Remove-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\<program.exe>' -Name Debugger
```

☐ **11.4** **Check that Winlogon is normal** (Shell = `explorer.exe`, Userinit = `C:\Windows\system32\userinit.exe,`).

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' | Select-Object Shell, Userinit | Format-Table -Wrap
```

☐ **11.5** **List startup programs** (Run / RunOnce keys).

```powershell
'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' | % { "--- $_"; Get-ItemProperty $_ -EA 0 | Select-Object * -ExcludeProperty PS* }
```

☐ **11.6** **Remove a startup entry.**

```powershell
Remove-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name '<entry name>'
```

☐ **11.7** **List the startup folders.**

```powershell
Get-ChildItem "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup", 'C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp' -Force
```

☐ **11.8** **List suspicious scheduled tasks** and what they run. Backdoors use tasks to restart themselves, often with Windows-sounding names and even inside `\Microsoft\Windows\`. Start with **Suspicious (anywhere)**.

<div class="tabs" markdown="1">

**Suspicious (anywhere)**

```powershell
Get-ScheduledTask | Where-Object { $e = "$($_.Actions.Execute) $($_.Actions.Arguments)"; $_.Actions.Execute -and ($e -match 'powershell|cmd\.exe|wscript|cscript|mshta|\\nc\.exe|ncat|netcat|\\Users\\|ProgramData|\\Temp\\|AppData|\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta)\b' -or $e -notmatch 'system32|Program ?Files|SysWOW64') } | Select-Object @{n='Task';e={$_.TaskPath + $_.TaskName}}, State, @{n='Program';e={$f = [regex]::Matches("$($_.Actions.Arguments)", '(?i)"[^"]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)"|[^"\s]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)\b') | ForEach-Object { $_.Value.Trim('"') }; (@($_.Actions.Execute) + $f | Where-Object { $_ }) -join '  +  '}} | Format-List
```

```powershell
Get-ScheduledTask | Where-Object { $e = "$($_.Actions.Execute) $($_.Actions.Arguments)"; $_.Actions.Execute -and ($e -match 'powershell|cmd\.exe|wscript|cscript|mshta|\\nc\.exe|ncat|netcat|\\Users\\|ProgramData|\\Temp\\|AppData|\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta)\b' -or $e -notmatch 'system32|Program ?Files|SysWOW64') } | Select-Object @{n='Task';e={$_.TaskPath + $_.TaskName}}, State, @{n='Program';e={$f = [regex]::Matches("$($_.Actions.Arguments)", '(?i)"[^"]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)"|[^"\s]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)\b') | ForEach-Object { $_.Value.Trim('"') }; (@($_.Actions.Execute) + $f | Where-Object { $_ }) -join '  +  '}} | Out-GridView -Title 'Suspicious scheduled tasks'
```

- Box 1: one block per task in the console. Box 2: the same list in a window you can sort and filter (type in its filter box). **Program** = what the task starts: the .exe, plus any script (.ps1, .bat, .vbs, .js…) or program named in its command. Full command: **One task's details**.
- Checks **every** task, including ones hidden in `\Microsoft\`, by **what it runs**: PowerShell, cmd, script hosts, netcat, or a program outside System32 / Program Files.
- A few real Windows tasks may appear: judge each by its name, folder and program.

**Non-Microsoft folders**

```powershell
Get-ScheduledTask | Where-Object TaskPath -notlike '\Microsoft\*' | Select-Object @{n='Task';e={$_.TaskPath + $_.TaskName}}, State, @{n='Program';e={$f = [regex]::Matches("$($_.Actions.Arguments)", '(?i)"[^"]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)"|[^"\s]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)\b') | ForEach-Object { $_.Value.Trim('"') }; (@($_.Actions.Execute) + $f | Where-Object { $_ }) -join '  +  '}} | Format-List
```

```powershell
Get-ScheduledTask | Where-Object TaskPath -notlike '\Microsoft\*' | Select-Object @{n='Task';e={$_.TaskPath + $_.TaskName}}, State, @{n='Program';e={$f = [regex]::Matches("$($_.Actions.Arguments)", '(?i)"[^"]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)"|[^"\s]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)\b') | ForEach-Object { $_.Value.Trim('"') }; (@($_.Actions.Execute) + $f | Where-Object { $_ }) -join '  +  '}} | Out-GridView -Title 'Non-Microsoft scheduled tasks'
```

- Box 1: console list. Box 2: a window you can sort and filter.
- Tasks outside `\Microsoft\`: everything added by apps or by hand. Planted tasks are often here (e.g. `\WindowsUpdateHelper`).

**One task's details**

```powershell
Get-ScheduledTask -TaskName '<task name>' | Format-List TaskPath, TaskName, State, Author, Description, @{n='Program';e={$f = [regex]::Matches("$($_.Actions.Arguments)", '(?i)"[^"]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)"|[^"\s]+\.(ps1|bat|cmd|vbs|vbe|js|jse|wsf|hta|exe|dll)\b') | ForEach-Object { $_.Value.Trim('"') }; (@($_.Actions.Execute) + $f | Where-Object { $_ }) -join '  +  '}}, @{n='RunsAs';e={$_.Principal.UserId}}, @{n='Triggers';e={($_.Triggers | ForEach-Object { $_.CimClass.CimClassName -replace 'MSFT_Task|Trigger' }) -join ', '}}
```

- **Runs**: the program and arguments. **RunsAs** `SYSTEM` + **Triggers** `Boot`/`Logon` or a repeating time = a typical backdoor.

**GUI**

```powershell
taskschd.msc
```

- Task Scheduler Library: click each folder, check the **Actions** tab of anything odd.

</div>

**Signs of a backdoor task:**
- It runs **nc.exe**, **powershell** / **cmd** with a long command, or a program in `C:\Windows\` itself, `ProgramData`, `Users`, or `Temp`.
- A Windows-sounding name in the wrong place: "WindowsUpdateHelper" in the root folder (real Windows Update tasks are in `\Microsoft\Windows\WindowsUpdate\`), "SysHealth" running `svchost32.exe`.
- Runs as **SYSTEM** at **startup** or **every minute**.
- ⚠️ Answer forensics questions first, then delete it with **11.9**.

☐ **11.9** **Delete a malicious scheduled task.**

```powershell
Unregister-ScheduledTask -TaskName '<task name>' -Confirm:$false
```
*Then delete the program it ran (11.11, or the 12.5 tabs).*

☐ **11.10** ⭐ **Find network backdoors** (programs listening on ports: nc.exe, disguised EXEs). ⚠️ Answer forensics questions about the port or path **before** removing anything.

<div class="tabs" markdown="1">

**List all**

Step 1: list every listening program with its folder and signature *(no typing needed)*.

```powershell
Get-NetTCPConnection -State Listen | Sort-Object LocalPort -Unique | ForEach-Object { $p = Get-Process -Id $_.OwningProcess -EA 0; [pscustomobject]@{ Port = $_.LocalPort; Address = $_.LocalAddress; PID = $_.OwningProcess; Name = $p.ProcessName; Path = $p.Path; Signed = if ($p.Path) { (Get-AuthenticodeSignature $p.Path).Status } } } | Format-Table -Wrap
```

**Only unusual folders**

Step 1: show only listening programs outside System32 and Program Files *(no typing needed)*.

```powershell
Get-NetTCPConnection -State Listen | ForEach-Object { $p = Get-Process -Id $_.OwningProcess -EA 0; [pscustomobject]@{ Port = $_.LocalPort; PID = $_.OwningProcess; Name = $p.ProcessName; Path = $p.Path } } | Where-Object { $_.Path -and $_.Path -notmatch '^C:\\Windows\\System32\\|^C:\\Program Files' } | Sort-Object Port -Unique | Format-Table -Wrap
```

**Connected now**

Step 1: show programs connected to another computer right now *(no typing needed)*.

```powershell
Get-NetTCPConnection -State Established | Where-Object { $_.RemoteAddress -notmatch '^(127\.|::1)' } | Select-Object LocalPort, RemoteAddress, RemotePort, OwningProcess, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).ProcessName}} | Format-Table -Wrap
```

**Port → program**

Step 1: from an address like `0.0.0.0:778`, type only the port after the colon (`778`) *(fill in the box)*. `Get-Process -Id` needs a **PID** (a process number), not an address.

```powershell
$port = <port>
```

Step 2: TCP port → PID, name and path *(no typing needed)*.

```powershell
Get-NetTCPConnection -LocalPort $port -EA 0 | Select-Object LocalAddress, LocalPort, State, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} -Unique
```

Step 3: nothing found? Try UDP *(no typing needed)*.

```powershell
Get-NetUDPEndpoint -LocalPort $port -EA 0 | Select-Object LocalAddress, LocalPort, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}}
```

**PID → details**

Step 1: type the PID (from `netstat -ano`'s last column or the **PID** column above) *(fill in the box)*.

```powershell
$procId = <PID>
```

Step 2: name and path *(no typing needed)*.

```powershell
Get-Process -Id $procId | Select-Object Id, Name, Path, StartTime | Format-Table -Wrap
```

Step 3: everything: command line, parent program, user *(no typing needed)*.

```powershell
Get-CimInstance Win32_Process -Filter "ProcessId=$procId" | Select-Object ProcessId, Name, ExecutablePath, CommandLine, ParentProcessId, @{n='Parent';e={(Get-Process -Id $_.ParentProcessId -EA 0).Name}}, @{n='User';e={$o = Invoke-CimMethod -InputObject $_ -MethodName GetOwner; "$($o.Domain)\$($o.User)"}}, CreationDate | Format-List
```

Step 4: it's **svchost**? See which service runs inside it *(no typing needed)*.

```powershell
Get-CimInstance Win32_Service -Filter "ProcessId=$procId" | Select-Object Name, DisplayName, State, PathName | Format-Table -Wrap
```

**Find what starts it**

Step 1: type the suspicious program's name *(fill in the box)*.

```powershell
$bad = '<program name>'
```

Step 2: scheduled tasks that run it *(no typing needed)*.

```powershell
Get-ScheduledTask | Where-Object { ($_.Actions.Execute + ' ' + $_.Actions.Arguments) -match $bad } | Select-Object TaskPath, TaskName | Format-Table -Wrap
```

Step 3: services that run it *(no typing needed)*.

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.PathName -match $bad } | Select-Object Name, State, PathName | Format-Table -Wrap
```

Step 4: startup (Run) entries *(no typing needed)*. Look for anything odd, not only the name.

```powershell
'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' | ForEach-Object { Get-ItemProperty $_ -EA 0 } | Format-List
```

Step 5: firewall rules that allow it *(no typing needed)*.

```powershell
Get-NetFirewallApplicationFilter | Where-Object { $_.Program -match $bad } | Get-NetFirewallRule | Select-Object DisplayName, Enabled, Direction, Action | Format-Table -Wrap
```

</div>

**Normal (leave these alone):**

| Port | Program | What it is |
|---|---|---|
| 135 | svchost | RPC (Windows internals) |
| 139, 445 | System | File sharing (SMB) |
| 3389 | svchost | Remote Desktop |
| 5985 | System | WinRM (common on Server) |
| 80, 443, 21 | System / inetinfo | Website / FTP, **if the README needs them** |
| 49664–49670 | lsass, wininit, services, spoolsv, svchost | Windows' own background ports |

**Suspicious signs (more signs = more likely a backdoor):**
- **Name** is a hacking tool or a disguise: `nc`, `ncat`, `netcat`, `powershell`, `cmd`, or a look-alike such as `svchost32`, `scvhost`, `lsas`.
- **Folder** is odd: `C:\Windows\` itself (not System32), `ProgramData`, `Temp`, `AppData`, `Users\Public`, or a random folder.
- **Signed** says **NotSigned** (a few real apps aren't signed, so check the name and folder too).
- **Port** is unusual: 4444, 1337, 31337, **7777** (Tini backdoor), 6666, 9999, 5555, 8888, or a random high number outside 49664–49670.
- **Address** is `0.0.0.0` or `::` (anyone can connect). Not proof alone.
- ⚠️ A listening **powershell** whose path is the real `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe`: don't delete PowerShell; use **Find what starts it** and remove that task or service.

**Remove it:** follow [11.11](#step-11-11) (stop it, delete the file, check it doesn't come back).

☐ **11.11** ⭐ **Remove a backdoor: stop it and delete its file.** (Netcat backdoor removal scored in the CP-19 Middle School Introductory Round) ⚠️ Answer the forensics questions first.

Step 1: find the backdoor's **PID** (listening programs outside System32 and Program Files) *(no typing needed)*. More ways to look: 11.10.

```powershell
Get-NetTCPConnection -State Listen | ForEach-Object { $p = Get-Process -Id $_.OwningProcess -EA 0; [pscustomobject]@{ Port = $_.LocalPort; PID = $_.OwningProcess; Name = $p.ProcessName; Path = $p.Path } } | Where-Object { $_.Path -and $_.Path -notmatch '^C:\\Windows\\System32\\|^C:\\Program Files' } | Sort-Object Port -Unique | Format-Table -Wrap
```

Step 2: type the backdoor's PID from Step 1 *(fill in the box)*.

```powershell
$procId = <PID>
```

Step 3: stop it and delete its file *(no typing needed)*. It waits until the program has fully closed, tries the delete for up to 10 seconds, and says **Deleted** or **NOT deleted**. It never deletes real Windows programs such as `powershell.exe`.

```powershell
$exe = (Get-Process -Id $procId).Path; Stop-Process -Id $procId -Force; Wait-Process -Id $procId -Timeout 15 -EA 0; if ((Split-Path $exe -Leaf) -in 'powershell.exe','pwsh.exe','cmd.exe','svchost.exe') { "Kept $exe (real Windows program): delete what starts it instead (11.10, Find what starts it)" } else { foreach ($i in 1..10) { Remove-Item $exe -Force -EA 0; if (-not (Test-Path $exe)) { break }; Start-Sleep 1 }; if (Test-Path $exe) { "NOT deleted: $exe is still in use or protected. See 12.5 below." } else { "Deleted $exe" } }
```

*Permission denied in Step 3, or it keeps coming back? Use the tabs in [12.5](#step-12-5).*

Step 4: wait a minute, then check it's gone *(no typing needed)*. **False** = done; check the scoring report.

```powershell
"Back again: $([bool](Get-Process | Where-Object { $_.Path -eq $exe }))"
```

*Says **True**? Something restarts it: run **Find what starts it** in 11.10, then delete the task ([11.9](#step-11-9)) or Run entry ([11.6](#step-11-6)), and repeat Step 3.*

☐ **11.12** **Remove blocks on admin tools** (Task Manager, CMD, Registry Editor, Control Panel).

```powershell
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System' -Name DisableTaskMgr,DisableRegistryTools -EA 0
Remove-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\System' -Name DisableCMD -EA 0
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -Name NoControlPanel -EA 0
```

☐ **11.13** **Check that AppInit_DLLs is empty** (a DLL-injection backdoor).

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows' | Select-Object AppInit_DLLs, LoadAppInit_DLLs | Format-Table -Wrap
```

☐ **11.14** **Check PowerShell profiles** (they run on every launch).

```powershell
$PROFILE.AllUsersAllHosts, $PROFILE.CurrentUserAllHosts | ? { Test-Path $_ } | % { "--- $_"; Get-Content -Force $_ }
```

☐ **11.15** **Repair tampered system files.**

```powershell
sfc /scannow
DISM /Online /Cleanup-Image /RestoreHealth
```

---

## 12. Files

☐ **12.1** ⭐ **Find and delete prohibited media** (delete after forensics (0.2), if the README prohibits it).

<div class="tabs" markdown="1">

**Find**

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.mp3,*.mp4,*.wav,*.flac,*.aac,*.m4a,*.ogg,*.wma,*.avi,*.mov,*.mkv,*.wmv | Select-Object FullName, Length | Format-Table -Wrap
```

**Delete**

```powershell
Remove-Item '<path>' -Force
```

- Paste a full path from **Find**. Permission denied, or it's a running program? Use the tabs in [12.5](#step-12-5).

</div>

☐ **12.2** **Delete a file.**

```powershell
Remove-Item '<path>' -Force
```
*Permission denied, or the file is a running program? Use the tabs in [12.5](#step-12-5).*

☐ **12.3** **Find files with passwords or sensitive data**, including **hidden files with credit card numbers** (the second command finds 13 to 16 digit numbers; scored in a practice image). Text files only; open Office files by hand.

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.txt,*.csv,*.log,*.ini | Select-String -Pattern 'password|passwd|pwd|ssn|credit' -List | Select-Object Path | Format-Table -Wrap
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.txt,*.csv,*.log,*.ini,*.xml,*.json | Select-String -Pattern '\b(?:\d[ -]?){13,16}\b' -List | Select-Object Path, Line | Format-Table -Wrap
```

☐ **12.4** ⭐ **Find hacking-tool archives, installers, and exploit scripts by name.** Keys scored removing a *Brutus* archive, a *Metasploit* installer, a *shellshock* script, and an encrypted text file. Review each result before deleting it. Unzipped programs (GooseDesktop, Pong): search with the **Portable programs** tab in 10.2 and delete with the **No uninstall string** tab in 10.4.

<div class="tabs" markdown="1">

**Find**

```powershell
cmd /c dir /s /b /a-d C:\Users C:\ProgramData "C:\Program Files" "C:\Program Files (x86)" 2>$null | Select-String -Pattern 'brutus|metasploit|shellshock|exploit|nmap|wireshark|cain|hashcat|hydra|ophcrack|mimikatz|netcat|keylog|ripper|crack'
```

- Fast: it lists names only, then filters. Each result is a full path to check.

**Delete**

```powershell
Remove-Item '<path>' -Force
```

- Paste a full path from **Find**. Permission denied, or it's a running program? Use the tabs in [12.5](#step-12-5).

</div>

☐ **12.5** ⭐ **Find hacking tools and scripts** (netcat, Tini, mimikatz, psexec). ("Removed Tini backdoor" scored in CP-18 Round 2; Tini listens on TCP **7777**)

<div class="tabs" markdown="1">

**Find**

```powershell
where.exe /r C:\ nc.exe ncat.exe netcat*.exe tini.exe mimikatz* psexec* 2>$null
```

- Searches all of C:\ (netcat is often hidden in System32), so give it a minute. Open a second PowerShell window and keep working meanwhile.
- Type `where.exe`, not `where` (in PowerShell, `where` means something else).
- ⚠️ Answer forensics questions about the tool **before** deleting it.

**Delete**

```powershell
Get-Process | Where-Object { $_.Path -eq '<file path>' } | Stop-Process -Force; Start-Sleep 1; Remove-Item '<file path>' -Force
```

- Paste a full path from **Find**. It stops the program if it's running, then deletes the file.

**Comes back**

```powershell
Get-ScheduledTask | Where-Object { $_.Actions.Execute -like "*$(Split-Path '<file path>' -Leaf)*" } | ForEach-Object { "Deleting task $($_.TaskName)"; Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false }
```

- A scheduled task restarts it. This deletes that task; then use **Delete** again. Other places that start programs: 11.5 (Run keys) and 8.3 (**EXE path** tab, services).

**Permission denied**

```powershell
takeown /f '<file path>' /a; icacls '<file path>' /grant Administrators:F; Remove-Item '<file path>' -Force
```

- First make sure PowerShell says **Administrator** in its title bar, and try **Delete** (the file may just be running).
- Still denied: this takes ownership, gives Administrators full control, then deletes. ⚠️ Only for the malware file, never real Windows files.

**Confirm**

```powershell
Test-Path '<file path>'
```

- **False** = deleted. Then check the scoring report.

</div>

☐ **12.6** **Find scripts in user and temp folders.**

```powershell
Get-ChildItem C:\Users, C:\Windows\Temp, C:\ProgramData, C:\PerfLogs -Recurse -Force -File -EA 0 -Include *.ps1,*.bat,*.vbs,*.hta,*.exe | ? FullName -notmatch 'AppData\\Local\\Microsoft' | Select-Object FullName, CreationTime | Format-Table -Wrap
```

☐ **12.7** **Check permissions on a folder** (no Everyone / Users Full Control).

<div class="tabs" markdown="1">

**Check permissions**

```powershell
(Get-Acl '<path>').Access | Format-Table IdentityReference, FileSystemRights, AccessControlType -Wrap
```

- Use a real path like `C:\inetpub\wwwroot`. Path has `%…%` in it? Use the next tab first.

**Resolve %…% path**

```powershell
[Environment]::ExpandEnvironmentVariables('<path to resolve>')
```

- Turns e.g. `%SystemDrive%\inetpub\wwwroot` into `C:\inetpub\wwwroot`. `Get-Acl` and `icacls` don't understand `%…%`.

**Website & FTP folders**

```powershell
Import-Module WebAdministration; Get-Website | ForEach-Object { [pscustomobject]@{ Name = $_.Name; Folder = [Environment]::ExpandEnvironmentVariables($_.PhysicalPath) } } | Format-Table -Wrap
```

- The real folder of every IIS website and FTP site, ready to paste into **Check permissions**.

</div>

☐ **12.8** **Remove "Everyone" from a folder's permissions.**

```powershell
icacls '<path>' /remove:g Everyone
```

☐ **12.9** **Stop a specific user from writing to a folder** (scored: "User X can't write to the folder"). Check first, then pick a tab.

<div class="tabs" markdown="1">

**Check**

```powershell
icacls '<path>'
```

**Read-only for the user**

```powershell
icacls '<path>' /remove:g '<user>'
icacls '<path>' /grant '<user>:(OI)(CI)RX'
```

**Deny write (always works)**

```powershell
icacls '<path>' /deny '<user>:(OI)(CI)W'
```

</div>

- If the user gets write access through a **group** (e.g. Users or Everyone), removing them alone won't help. Use **Deny write**, or fix the group's permission.

☐ **12.10** **Check the hosts file** (redirects of update, AV, or search sites).

```powershell
Get-Content -Force C:\Windows\System32\drivers\etc\hosts | ? { $_ -notmatch '^\s*#' -and $_.Trim() }
notepad C:\Windows\System32\drivers\etc\hosts
ipconfig /flushdns
```

---

## 13. Windows Server 2019 / 2022 (Server images only)

> **Middle School:** the official CP-XVI **Middle School State Round** included a **Windows Server 2022** image (30 items, 6 of them **Application Security**: critical-service settings, see §7). Use this section whenever your round includes a Server image.

☐ **13.1** **List installed roles and features.**

```powershell
Get-WindowsFeature | ? Installed | Select-Object Name, DisplayName | Format-Table -Wrap
```

☐ **13.2** **Remove a role or feature that isn't required.**

```powershell
Uninstall-WindowsFeature -Name '<feature>'
```

☐ **13.3** **List members of the admin groups** (domain controller).

```powershell
'Domain Admins','Enterprise Admins','Schema Admins','Administrators','Group Policy Creator Owners' | % { "--- $_"; Get-ADGroupMember $_ | % SamAccountName }
```

☐ **13.4** **Remove an unauthorized domain admin / user.**

```powershell
Remove-ADGroupMember -Identity 'Domain Admins' -Members '<user>' -Confirm:$false
Remove-ADUser -Identity '<user>' -Confirm:$false
```

☐ **13.5** **Set the domain password and lockout policy** (on a DC, this replaces §4's password part).

```powershell
Set-ADDefaultDomainPasswordPolicy -Identity (Get-ADDomain).DNSRoot -MinPasswordLength 12 -PasswordHistoryCount 24 -MaxPasswordAge 90.00:00:00 -MinPasswordAge 1.00:00:00 -ComplexityEnabled $true -ReversibleEncryptionEnabled $false -LockoutThreshold 5 -LockoutDuration 00:30:00 -LockoutObservationWindow 00:30:00
gpupdate /force
```

☐ **13.6** **Find dangerous user flags.**

```powershell
Get-ADUser -Filter {PasswordNeverExpires -eq $true} | Select-Object Name | Format-Table -Wrap
Get-ADUser -Filter {PasswordNotRequired -eq $true} | Select-Object Name | Format-Table -Wrap
Get-ADUser -Filter {DoesNotRequirePreAuth -eq $true} | Select-Object Name | Format-Table -Wrap
Get-ADUser -Filter {AllowReversiblePasswordEncryption -eq $true} | Select-Object Name | Format-Table -Wrap
```

☐ **13.7** **DNS: stop zone transfers and allow only secure updates.**

```powershell
Get-DnsServerZone | ? { -not $_.IsAutoCreated } | Select-Object ZoneName | Format-Table -Wrap
Set-DnsServerPrimaryZone -Name '<zone>' -SecureSecondaries NoTransfer -DynamicUpdate Secure
```

☐ **13.8** **IIS (if required): turn off directory browsing** and look for web shells.

```powershell
Import-Module WebAdministration
Set-WebConfigurationProperty -Filter /system.webServer/directoryBrowse -Name enabled -Value $false -PSPath 'IIS:\Sites\Default Web Site'
Get-ChildItem -Force C:\inetpub\wwwroot -Recurse -Include *.aspx,*.asp,*.php | Sort-Object LastWriteTime -Descending | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

☐ **13.9** **Check Group Policy results** (GPOs that disable Defender or the firewall, or add admins).

```powershell
gpresult /r
```

---

## 14. Final Pass

☐ **14.1** **All forensics answers saved?** No penalties (red) on the scoring report?

☐ **14.2** **Required services still running?** (e.g. IIS, DNS, RDP, if the README requires them; full check: **Check status** in 7.1)

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<required service>*' -or $_.DisplayName -like '*<required service>*' } | Format-Table Name, DisplayName, State, StartMode, Description -Wrap
```

☐ **14.3** **Restart, then re-check the score.** Look for settings that reverted (a GPO undoing your fixes: 13.9; a scheduled task: 11.8).

```powershell
Restart-Computer
```

☐ **14.4** **Re-run the §1 snapshot and compare it with the first one.**

---

## Official vulnerability categories → checklist sections

CyberPatriot reports scores by these categories (from the official CP-18 Round 1 and CP-XVI Middle School State Round releases). Use this to see where your missing points are.

| Category | What it covers | Checklist |
|---|---|---|
| **User Auditing** | Authorized users, admins, groups, per-user settings | §3, §5 |
| **Account Policies** | Password policy, lockout policy | §4.1 |
| **Local Policies** | Audit policy, user rights, security options, UAC | §4 |
| **Defensive Countermeasures** | Firewall, antivirus, encryption | §2, §6 |
| **Service Auditing** | Enable/disable services | §7, §8 |
| **Operating System Updates** | Windows Update, automatic update settings | §2.7–2.9 |
| **Application Updates** | App updates, app auto-update settings | §10 (10.6, 10.10) |
| **Application Security Settings** | Critical service settings, required app settings, app permissions | §7, §10.7 |
| **Policy Violation: Unwanted Software** | Games, servers, scareware, adware, hacking tools | §10 |
| **Policy Violation: Prohibited Files** | Media files, software archives, confidential files | §12 |
| **Policy Violation: Malware** | Backdoors, remote admin tools, keyloggers, password sniffers | §11, §12 |
| **Uncategorized OS Settings** | Remote access, file sharing, screen locking, group policy, OS permissions | §9, §4.10–4.12 |
| **Forensic Questions** | The Desktop question files | [Forensics guide](forensics-guide.md) |

---

## ⚠️ Do NOT do
- ❌ Uninstall everything, or delete files before forensics is done
- ❌ Delete the default `ADMIN$`, `C$`, `IPC$` shares
- ❌ Disable Task Scheduler, Plug and Play, RPC, DCOM, Event Log, Windows Update, Defender, or the Firewall
- ❌ Set network or local logon rights to "No one"; remove LOCAL SERVICE / NETWORK SERVICE / SERVICE from rights
- ❌ Lockout threshold below 5 (the official key: **-10 pts**)
- ❌ Remove required software or users (**-5 each**), or turn off RDP when it's required (**-5**)
- ❌ Touch `C:\CyberPatriot` or the CCS Client service
- ❌ Change, rename, or disable the account you're logged in as (unless the README says so)
- ❌ Delete users you're unsure about. Disable them first.
