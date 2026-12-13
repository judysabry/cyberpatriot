# Audit & Lookup

[← All resources](index.md)

**Read-only commands** for looking things up fast: files, users, groups, services, software, network, startup, policies, Defender and event logs. **Nothing here changes the system**, so every command is safe to run anytime. Type in the **search box** to filter the page; boxes with the same name in a section fill in together. Each section links to the checklist step that **fixes** what you find.

<div id="page-filter"></div>

## Files & folders

▸ Find files by part of the name, in user folders (fastest) *(fill in)*

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Filter '*<part of name>*' | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

▸ Find files by part of the name, whole C: drive (slower) *(fill in)*

```powershell
Get-ChildItem C:\ -Recurse -Force -File -EA 0 -Filter '*<part of name>*' | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

▸ Find folders by part of the name *(fill in)*

```powershell
Get-ChildItem C:\ -Recurse -Force -Directory -EA 0 -Filter '*<part of name>*' | Select-Object FullName | Format-Table -Wrap
```

▸ Find files by type (e.g. mp3, txt, exe) in user folders *(fill in)*

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Filter '*.<extension>' | Select-Object FullName, Length | Format-Table -Wrap
```

▸ Find text files that contain a word *(fill in)*

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.txt,*.csv,*.log,*.ini,*.xml | Select-String -Pattern '<word>' -List | Select-Object Path, Line | Format-Table -Wrap
```

▸ Hidden files in a folder and its subfolders *(fill in)*

```powershell
Get-ChildItem -LiteralPath '<folder path>' -Recurse -Force -File -EA 0 | Where-Object { $_.Attributes -match 'Hidden' } | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

▸ Files changed in the last N days, user folders *(fill in)*

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 | Where-Object LastWriteTime -gt (Get-Date).AddDays(-<days>) | Sort-Object LastWriteTime -Descending | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

▸ Biggest files in user folders (media, archives) *(no typing)*

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 | Sort-Object Length -Descending | Select-Object -First 20 FullName, @{n='MB';e={[math]::Round($_.Length/1MB,1)}}
```

▸ Everything about one file or folder (dates, attributes, size) *(fill in)*

```powershell
Get-Item -LiteralPath '<path>' -Force | Format-List FullName, CreationTime, LastWriteTime, LastAccessTime, Attributes, Length
```

▸ Owner of a file or folder *(fill in)*

```powershell
(Get-Acl -LiteralPath '<path>').Owner
```

▸ Who has access (permissions) *(fill in)*

```powershell
(Get-Acl -LiteralPath '<path>').Access | Format-Table IdentityReference, FileSystemRights, AccessControlType -Wrap
```

▸ Hash of a file (SHA256) *(fill in)*

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath '<path>'
```

▸ Read a file *(fill in)*

```powershell
Get-Content -LiteralPath '<path>' -Force
```

▸ Hidden data streams in a file *(fill in)*

```powershell
Get-Item -LiteralPath '<path>' -Force -Stream *
```

▸ Files in the Recycle Bin *(no typing)*

```powershell
Get-ChildItem 'C:\$Recycle.Bin' -Recurse -Force -File -EA 0 | Select-Object FullName, LastWriteTime | Format-Table -Wrap
```

▸ Every user's Downloads folder (who downloaded what, and when) *(no typing)*

```powershell
Get-ChildItem C:\Users\*\Downloads -Force -File -EA 0 | Sort-Object CreationTime -Descending | Select-Object FullName, CreationTime | Format-Table -Wrap
```

Fix it: [§12 Files](windows-checklist.md#12-files)

## Users

▸ All users and their password status *(no typing)*

```powershell
Get-LocalUser | Format-Table Name, Enabled, PasswordRequired, PasswordLastSet, PasswordExpires, UserMayChangePassword, LastLogon -Wrap
```

▸ Everything about one user (groups, last logon, password) *(fill in)*

```powershell
net user '<user>'
```

▸ Administrators *(no typing)*

```powershell
Get-LocalGroupMember -Group 'Administrators'
```

▸ Which account am I using? *(no typing)*

```powershell
whoami
```

▸ Users who break the password policy *(no typing)*

```powershell
Get-LocalUser | Where-Object Enabled | ForEach-Object { $i = @(); if (-not $_.PasswordRequired) { $i += 'password NOT required' }; if (-not $_.PasswordExpires) { $i += 'never expires' }; if (-not $_.UserMayChangePassword) { $i += 'cannot change password' }; [pscustomobject]@{ User = $_.Name; Problems = $(if ($i) { $i -join '; ' } else { 'OK' }) } } | Format-Table -Wrap
```

▸ Users hidden from the login screen *(no typing)*

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\SpecialAccounts\UserList' -EA 0
```

▸ User SIDs (find look-alike or renamed accounts) *(no typing)*

```powershell
Get-LocalUser | Select-Object Name, SID | Format-Table -Wrap
```

▸ Who is logged on right now *(no typing)*

```powershell
quser
```

▸ User profile folders (leftovers from deleted users) *(no typing)*

```powershell
Get-ChildItem C:\Users -Force -Directory | Select-Object Name, CreationTime | Format-Table -Wrap
```

▸ A user's PowerShell command history (forensics) *(fill in)*

```powershell
Get-Content -LiteralPath 'C:\Users\<user>\AppData\Roaming\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt' -Force
```

▸ Every user's PowerShell command history at once (forensics) *(no typing)*

```powershell
Get-ChildItem C:\Users\*\AppData\Roaming\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt -Force -EA 0 | ForEach-Object { "--- $($_.FullName)"; Get-Content $_.FullName }
```

Fix it: [§3 Users & Groups](windows-checklist.md#3-users--groups) · [§5 Passwords](windows-checklist.md#5-passwords-after-the-policy-so-new-passwords-follow-it)

## Groups

Fix it: **`Get-LocalGroupMember` shows an error?** The group has a deleted account in it. Use the `net localgroup` command below instead.

▸ All groups *(no typing)*

```powershell
Get-LocalGroup | Select-Object Name, Description | Format-Table -Wrap
```

▸ Members of a group *(fill in)*

```powershell
Get-LocalGroupMember -Group '<group>'
```

▸ Members of a group (works even with deleted accounts) *(fill in)*

```powershell
net localgroup '<group>'
```

▸ Every group with its members *(no typing)*

```powershell
Get-LocalGroup | ForEach-Object { "--- $($_.Name)"; Get-LocalGroupMember $_ -EA 0 | ForEach-Object Name }
```

▸ Which groups is a user in? *(fill in)*

```powershell
Get-LocalGroup | Where-Object { Get-LocalGroupMember $_ -EA 0 | Where-Object { $_.Name -like '*\<user>' } } | Select-Object Name | Format-Table -Wrap
```

▸ Sensitive groups at a glance *(no typing)*

```powershell
'Administrators','Remote Desktop Users','Remote Management Users','Backup Operators','Power Users','Event Log Readers','Guests' | ForEach-Object { "--- $_"; Get-LocalGroupMember $_ -EA 0 | ForEach-Object Name }
```

Fix it: [§3 Users & Groups (3.11 Groups)](windows-checklist.md#3-users--groups)

## Services

▸ Search services by name or description *(fill in)*

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<keyword>*' -or $_.DisplayName -like '*<keyword>*' -or $_.Description -like '*<keyword>*' } | Format-Table Name, DisplayName, State, StartMode, Description -Wrap
```

▸ Search services by name, description, or EXE path (backdoors) *(fill in)*

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -like '*<keyword>*' -or $_.DisplayName -like '*<keyword>*' -or $_.Description -like '*<keyword>*' -or $_.PathName -like '*<keyword>*' } | Format-List Name, DisplayName, State, StartMode, Description, PathName
```

▸ Everything about one service *(fill in)*

```powershell
Get-CimInstance Win32_Service -Filter "Name='<service name>'" | Format-List Name, DisplayName, Description, State, StartMode, PathName, StartName
```

▸ Running services *(no typing)*

```powershell
Get-CimInstance Win32_Service -Filter "State='Running'" | Sort-Object Name | Format-Table Name, DisplayName, StartMode -Wrap
```

▸ Services running from unusual folders (not Windows / Program Files) *(no typing)*

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.PathName -notmatch '\\Windows\\|Program Files' } | Format-Table Name, DisplayName, State, PathName -Wrap
```

▸ File sharing and remote services status *(no typing)*

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.Name -match '^(LanmanServer|LanmanWorkstation|TermService|ftpsvc|W3SVC|SMTPSVC|DNS|WinRM|sshd|Spooler|RemoteRegistry|Dhcp)$' } | Format-Table Name, DisplayName, State, StartMode -Wrap
```

Fix it: [§7 Critical Services](windows-checklist.md#7-critical-services-decide-what-the-readme-requires-before-disabling-anything) · [§8 Services & Features](windows-checklist.md#8-services--features)

## Software

Fix it: **winget not working (hangs or errors)?** See the **winget hangs** and **winget errors** tabs in [checklist 10.10](windows-checklist.md#step-10-10)

▸ All installed programs *(no typing)*

```powershell
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | Where-Object DisplayName | Sort-Object DisplayName | Format-Table DisplayName, DisplayVersion, Publisher -Wrap
```

▸ Find a program and its uninstall command *(fill in)*

```powershell
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*, HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | Where-Object DisplayName -like '*<app name>*' | Format-List DisplayName, DisplayVersion, InstallLocation, UninstallString
```

▸ Recently installed programs *(no typing)*

```powershell
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* -EA 0 | Where-Object { $_.DisplayName -and $_.InstallDate } | Sort-Object InstallDate -Descending | Select-Object -First 20 InstallDate, DisplayName
```

▸ A program with its winget Id *(fill in)*

```powershell
winget list --name <app name>
```

▸ Store apps *(fill in)*

```powershell
Get-AppxPackage | Where-Object Name -like '*<app name>*' | Select-Object Name, Version | Format-Table -Wrap
```

Fix it: [§10 Software & App Updates](windows-checklist.md#10-software--app-updates-remove-bad-apps-first-then-update-the-rest)

## Network

Fix it: **not working?** Firewall commands fail → `Start-Service BFE, mpssvc` ([checklist 2.2](windows-checklist.md#step-2-2)) · Share commands fail → `Start-Service LanmanServer` ([7.2](windows-checklist.md#step-7-2)) · No IP / 169.254 → [2.1 troubleshooter](windows-checklist.md#step-2-1)

▸ IP address, DHCP, gateway, DNS *(no typing)*

```powershell
ipconfig /all
```

▸ Network adapters *(no typing)*

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription -Wrap
```

▸ Listening ports and the program behind each *(no typing)*

```powershell
Get-NetTCPConnection -State Listen | Sort-Object LocalPort | Select-Object LocalPort, OwningProcess, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} | Format-Table -Wrap
```

▸ Which program uses a port? (e.g. `0.0.0.0:778` → type `778`) *(fill in)*

```powershell
Get-NetTCPConnection -LocalPort <port> -EA 0 | Select-Object LocalAddress, LocalPort, State, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}} -Unique
```

▸ Which program uses a UDP port? *(fill in)*

```powershell
Get-NetUDPEndpoint -LocalPort <port> -EA 0 | Select-Object LocalAddress, LocalPort, @{n='PID';e={$_.OwningProcess}}, @{n='Name';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}}, @{n='Path';e={(Get-Process -Id $_.OwningProcess -EA 0).Path}}
```

▸ Ports with PIDs, the classic way (PID is the last column) *(no typing)*

```powershell
netstat -ano
```

▸ Active outside connections *(no typing)*

```powershell
Get-NetTCPConnection -State Established | Select-Object LocalPort, RemoteAddress, RemotePort, @{n='Process';e={(Get-Process -Id $_.OwningProcess -EA 0).Name}} | Format-Table -Wrap
```

▸ Shares and their folders *(no typing)*

```powershell
Get-SmbShare | Format-List Name, Path, Description
```

▸ Who can access a share *(fill in)*

```powershell
Get-SmbShareAccess -Name '<share name>'
```

▸ Firewall on/off per profile *(no typing)*

```powershell
Get-NetFirewallProfile | Format-Table Name, Enabled, DefaultInboundAction, DefaultOutboundAction -Wrap
```

▸ Inbound allow rules *(no typing)*

```powershell
Get-NetFirewallRule -Direction Inbound -Action Allow -Enabled True | Sort-Object DisplayName | Format-Table DisplayName, Profile -Wrap
```

▸ Search firewall rules by name *(fill in)*

```powershell
Get-NetFirewallRule | Where-Object DisplayName -like '*<keyword>*' | Format-Table DisplayName, Enabled, Direction, Action -Wrap
```

▸ Hosts file (non-comment lines) *(no typing)*

```powershell
Get-Content -Force C:\Windows\System32\drivers\etc\hosts | Where-Object { $_ -notmatch '^\s*#' -and $_.Trim() }
```

▸ Proxy *(no typing)*

```powershell
netsh winhttp show proxy
```

▸ DNS servers *(no typing)*

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4 | Format-Table InterfaceAlias, ServerAddresses -Wrap
```

Fix it: [§2 Network & Firewall](windows-checklist.md#2-network-firewall--windows-update-start-early) · [§9 Shares & Remote Access](windows-checklist.md#9-shares--remote-access)

## Processes & startup

▸ Running programs with their EXE path *(no typing)*

```powershell
Get-Process | Sort-Object Name | Select-Object Name, Id, Path | Format-Table -Wrap
```

▸ Find a running program by name *(fill in)*

```powershell
Get-Process '*<program name>*' -EA 0 | Select-Object Name, Id, Path, StartTime | Format-Table -Wrap
```

▸ A program by its PID *(fill in)*

```powershell
Get-Process -Id <PID> | Select-Object Name, Id, Path, StartTime | Format-Table -Wrap
```

▸ Everything about a PID: path, command line, parent, user *(fill in)*

```powershell
Get-CimInstance Win32_Process -Filter "ProcessId=<PID>" | Select-Object ProcessId, Name, ExecutablePath, CommandLine, ParentProcessId, @{n='Parent';e={(Get-Process -Id $_.ParentProcessId -EA 0).Name}}, @{n='User';e={$o = Invoke-CimMethod -InputObject $_ -MethodName GetOwner; "$($o.Domain)\$($o.User)"}}, CreationDate | Format-List
```

▸ Which service runs inside a PID (for svchost) *(fill in)*

```powershell
Get-CimInstance Win32_Service -Filter "ProcessId=<PID>" | Select-Object Name, DisplayName, State, PathName | Format-Table -Wrap
```

▸ Programs with their full command line *(no typing)*

```powershell
Get-CimInstance Win32_Process | Select-Object Name, ProcessId, CommandLine | Format-Table -Wrap
```

▸ Non-Microsoft scheduled tasks and what they run *(no typing)*

```powershell
Get-ScheduledTask | Where-Object TaskPath -notlike '\Microsoft\*' | ForEach-Object { "$($_.TaskPath)$($_.TaskName) [$($_.State)] -> $($_.Actions.Execute) $($_.Actions.Arguments)" }
```

▸ Startup programs (Run keys) *(no typing)*

```powershell
'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' | ForEach-Object { "--- $_"; Get-ItemProperty $_ -EA 0 | Select-Object * -ExcludeProperty PS* }
```

▸ Startup folders *(no typing)*

```powershell
Get-ChildItem "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup", 'C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp' -Force
```

▸ Debugger hijacks (Sticky Keys style) *(no typing)*

```powershell
Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options' | Where-Object { $_.GetValue('Debugger') } | ForEach-Object { "$($_.PSChildName) -> $($_.GetValue('Debugger'))" }
```

▸ Winlogon shell and userinit *(no typing)*

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' | Select-Object Shell, Userinit | Format-Table -Wrap
```

Fix it: [§11 Backdoors & Persistence](windows-checklist.md#11-backdoors--persistence)

## Policies

▸ Password and lockout policy *(no typing)*

```powershell
net accounts
```

▸ Audit policy (should be Success and Failure) *(no typing)*

```powershell
auditpol /get /category:*
```

▸ Security options: OK or FIX *(no typing)*

```powershell
$L='HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'; $S='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
@(@($L,'LimitBlankPasswordUse',1),@($L,'RestrictAnonymousSAM',1),@($L,'RestrictAnonymous',1),@($L,'EveryoneIncludesAnonymous',0),@($L,'NoLMHash',1),@($L,'LmCompatibilityLevel',5),@($S,'DisableCAD',0),@($S,'DontDisplayLastUserName',1),@($S,'EnableLUA',1),@($S,'ConsentPromptBehaviorAdmin',2)) | ForEach-Object { $cur = (Get-ItemProperty $_[0] -Name $_[1] -EA 0).($_[1]); [pscustomobject]@{ Setting = $_[1]; Current = $cur; Want = $_[2]; Status = $(if ("$cur" -eq "$($_[2])") { 'OK' } else { 'FIX' }) } } | Format-Table -Wrap
```

▸ Group Policy applied to this computer *(no typing)*

```powershell
gpresult /r
```

Fix it: [§4 Security Policy (4.2 has the full check)](windows-checklist.md#4-security-policy-password-lockout-audit-rights-options)

## Defender

Fix it: **not working, or Defender shows as off?** Start it: `Start-Service WinDefend` · remove the policies that turn it off: [checklist 6.2](windows-checklist.md#step-6-2) · turn protection on: [6.3](windows-checklist.md#step-6-3) · Server with no Defender at all: install it first ([6.1](windows-checklist.md#step-6-1))

▸ Defender status *(no typing)*

```powershell
Get-MpComputerStatus | Format-List AntivirusEnabled, RealTimeProtectionEnabled, IsTamperProtected, AntivirusSignatureLastUpdated
```

▸ Exclusions (what Defender skips) *(no typing)*

```powershell
Get-MpPreference | Format-List ExclusionPath, ExclusionExtension, ExclusionProcess
```

▸ Threats Defender found *(no typing)*

```powershell
Get-MpThreatDetection | Select-Object InitialDetectionTime, Resources | Format-Table -Wrap
```

▸ Policies that turn Defender off *(no typing)*

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender', 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection' -EA 0
```

Fix it: [§6 Windows Defender](windows-checklist.md#6-windows-defender)

## Event logs

Fix it: **not working?** *"The RPC server is unavailable"* means the **Windows Event Log** service is stopped. Start it: `Set-Service EventLog -StartupType Automatic; Start-Service EventLog` · [checklist 8.4](windows-checklist.md#step-8-4)

▸ Recent successful logons (4624) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4624} -MaxEvents 10 -EA 0 | Format-List TimeCreated, Message
```

▸ Recent failed logons (4625) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625} -MaxEvents 10 -EA 0 | Format-List TimeCreated, Message
```

▸ Users created (4720) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4720} -EA 0 | Format-List TimeCreated, Message
```

▸ Users added to a group (4732) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4732} -EA 0 | Format-List TimeCreated, Message
```

▸ Shares added (5142) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=5142} -EA 0 | Format-List TimeCreated, Message
```

▸ Services installed (7045) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=7045} -EA 0 | Format-List TimeCreated, Message
```

▸ Recent security events that mention a name *(fill in)*

```powershell
Get-WinEvent -LogName Security -MaxEvents 2000 -EA 0 | Where-Object Message -like '*<user>*' | Select-Object -First 20 TimeCreated, Id
```

▸ Software installed, **attempted (failed)**, or removed, and by whom (11707 = installed, **11708 = install failed**, 1033 = finished: error status 0 = success, other = failed, 1034/11724 = removed; MSI installers) *(no typing)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='MsiInstaller'} -EA 0 | Where-Object Id -in 1033,1034,11707,11708,11724 | Format-List TimeCreated, Id, @{n='User';e={ try { $_.UserId.Translate([System.Security.Principal.NTAccount]).Value } catch { $_.UserId } }}, Message
```

▸ One program: when it was installed or removed, and by whom *(fill in)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='MsiInstaller'} -EA 0 | Where-Object { $_.Id -in 1033,1034,11707,11708,11724 -and $_.Message -like '*<app name>*' } | Format-List TimeCreated, Id, @{n='User';e={ try { $_.UserId.Translate([System.Security.Principal.NTAccount]).Value } catch { $_.UserId } }}, Message
```

▸ Programs that were started (4688; needs process auditing) *(fill in)*

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4688} -EA 0 | Where-Object Message -like '*<program name>*' | Format-List TimeCreated, Message
```

▸ Installer files in user folders, and who owns them (finds attempted installs) *(no typing)*

```powershell
Get-ChildItem C:\Users -Recurse -Force -File -EA 0 -Include *.msi,*setup*.exe,*install*.exe | Select-Object FullName, CreationTime, @{n='Owner';e={(Get-Acl -LiteralPath $_.FullName).Owner}} | Format-Table -Wrap
```

*Software installed with an EXE installer may not log: check the Downloads folders and PowerShell history above.*

*Most event searches only find something if auditing was already on before the event happened.*

