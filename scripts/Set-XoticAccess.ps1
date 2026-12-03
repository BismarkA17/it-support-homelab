<#
  Session 3 - File shares, drive maps, desktop standards, USB block.
  Run on DC01 as XOTIC\xoticadmin in an elevated PowerShell window.
  Safe to run more than once.

  What it builds:
    1. C:\Shares\<Dept> folders, shared as \\DC01\<Dept>
       - Share permission: Authenticated Users = Full Control (the share is the "front door")
       - NTFS permission:  SG-<Dept> = Modify, inheritance removed (NTFS decides who really gets in)
       - Access-based enumeration: users only see folders they can open
    2. GPO "Xotic - Drive Maps"       -> S: drive to each user's department share (item-level targeting by group)
    3. GPO "Xotic - Desktop Standards" -> no Control Panel, company wallpaper, 10-minute locking screensaver
    4. GPO "Xotic - Logon Banner"      -> legal notice before sign-in (linked at the domain, so DC01 shows it too)
    5. GPO "Xotic - Block USB Storage" -> deny all removable storage on company computers
#>
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, GroupPolicy

$domain   = Get-ADDomain
$domainDN = $domain.DistinguishedName
$netbios  = $domain.NetBIOSName
$xoticOU  = "OU=Xotic,$domainDN"
$pcOU     = "OU=Computers,$xoticOU"
$server   = $env:COMPUTERNAME
$depts    = 'Sales','Finance','HR','IT','Operations'

function Get-OrNewGPO($Name, $Comment) {
    try { Get-GPO -Name $Name } catch { New-GPO -Name $Name -Comment $Comment }
}
function Add-Link($Gpo, $Target) {
    try { New-GPLink -Guid $Gpo.Id -Target $Target | Out-Null } catch { }   # already linked
}

# ---------- 1. Department shares ----------
Write-Host "`n[1/5] Department shares and NTFS permissions" -ForegroundColor Cyan
foreach ($d in $depts) {
    $path = "C:\Shares\$d"
    New-Item $path -ItemType Directory -Force | Out-Null
    icacls $path /inheritance:r /grant:r "SYSTEM:(OI)(CI)F" "BUILTIN\Administrators:(OI)(CI)F" "$netbios\SG-$($d):(OI)(CI)M" | Out-Null
    if (-not (Get-SmbShare -Name $d -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name $d -Path $path -FullAccess 'Authenticated Users' -FolderEnumerationMode AccessBased | Out-Null
    }
    Set-Content "$path\README - $d share.txt" "Shared folder for the $d team. Access is managed by IT through SG-$d. Raise a ticket to request access."
    Write-Host "  \\$server\$d  ->  NTFS: SG-$d Modify" -ForegroundColor Green
}

# ---------- 2. Drive maps (Group Policy Preferences) ----------
Write-Host "`n[2/5] GPO: Xotic - Drive Maps (S: per department)" -ForegroundColor Cyan
$gpo = Get-OrNewGPO 'Xotic - Drive Maps' 'Maps S: to the department share using item-level targeting on SG-<Dept>.'
Add-Link $gpo $xoticOU
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$items = foreach ($d in $depts) {
    $sid = (Get-ADGroup "SG-$d").SID.Value
    $uid = '{' + ([guid]::NewGuid().ToString().ToUpper()) + '}'
    "  <Drive clsid=""{935D1B74-9CB8-4e3c-9914-7DD559B7A417}"" name=""S:"" status=""S:"" image=""2"" changed=""$stamp"" uid=""$uid"" bypassErrors=""1""><Properties action=""U"" thisDrive=""NOCHANGE"" allDrives=""NOCHANGE"" userName="""" path=""\\$server\$d"" label=""$d"" persistent=""1"" useLetter=""1"" letter=""S""/><Filters><FilterGroup bool=""AND"" not=""0"" name=""$netbios\SG-$d"" sid=""$sid"" userContext=""1"" primaryGroup=""0"" localGroup=""0""/></Filters></Drive>"
}
$xml = "<?xml version=""1.0"" encoding=""utf-8""?>`r`n<Drives clsid=""{8FDDCC1A-0C3C-43cd-A6B4-71A6DF20DA8C}"">`r`n" + ($items -join "`r`n") + "`r`n</Drives>"
$id      = $gpo.Id.ToString().ToUpper()
$gpoPath = "C:\Windows\SYSVOL\domain\Policies\{$id}"
New-Item "$gpoPath\User\Preferences\Drives" -ItemType Directory -Force | Out-Null
Set-Content "$gpoPath\User\Preferences\Drives\Drives.xml" $xml -Encoding UTF8
$gpoDN = "CN={$id},CN=Policies,CN=System,$domainDN"
Set-ADObject $gpoDN -Replace @{ gPCUserExtensionNames = '[{00000000-0000-0000-0000-000000000000}{2EA1A81B-48E5-45E9-8BB7-A6E3AC170006}][{5794DAFD-BE60-433F-88A2-1A31939AC01F}{2EA1A81B-48E5-45E9-8BB7-A6E3AC170006}]' }
$ver = [int](Get-ADObject $gpoDN -Properties versionNumber).versionNumber + 65536   # user-side version lives in the top 16 bits
Set-ADObject $gpoDN -Replace @{ versionNumber = $ver }
Set-Content "$gpoPath\GPT.INI" "[General]`r`nVersion=$ver" -Encoding ASCII
Write-Host "  Linked to $xoticOU" -ForegroundColor Green

# ---------- 3. Desktop standards (user settings) ----------
Write-Host "`n[3/5] GPO: Xotic - Desktop Standards" -ForegroundColor Cyan
$gpo = Get-OrNewGPO 'Xotic - Desktop Standards' 'Standard staff desktop: no Control Panel, company wallpaper, locking screensaver.'
Add-Link $gpo $xoticOU
$n = $gpo.DisplayName
Set-GPRegistryValue -Name $n -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -ValueName 'NoControlPanel' -Type DWord -Value 1 | Out-Null
Set-GPRegistryValue -Name $n -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System' -ValueName 'Wallpaper' -Type String -Value 'C:\Windows\Web\Wallpaper\Windows\img0.jpg' | Out-Null
Set-GPRegistryValue -Name $n -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System' -ValueName 'WallpaperStyle' -Type String -Value '2' | Out-Null
Set-GPRegistryValue -Name $n -Key 'HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop' -ValueName 'ScreenSaveActive' -Type String -Value '1' | Out-Null
Set-GPRegistryValue -Name $n -Key 'HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop' -ValueName 'ScreenSaverIsSecure' -Type String -Value '1' | Out-Null
Set-GPRegistryValue -Name $n -Key 'HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop' -ValueName 'ScreenSaveTimeOut' -Type String -Value '600' | Out-Null
Write-Host "  No Control Panel, wallpaper, 10-min lock screen" -ForegroundColor Green

# ---------- 4. Logon banner (computer setting, whole domain) ----------
Write-Host "`n[4/5] GPO: Xotic - Logon Banner" -ForegroundColor Cyan
$gpo = Get-OrNewGPO 'Xotic - Logon Banner' 'Legal notice shown before sign-in on every domain computer.'
Add-Link $gpo $domainDN
$n = $gpo.DisplayName
Set-GPRegistryValue -Name $n -Key 'HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System' -ValueName 'legalnoticecaption' -Type String -Value 'Xotic Inc - Authorised use only' | Out-Null
Set-GPRegistryValue -Name $n -Key 'HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System' -ValueName 'legalnoticetext' -Type String -Value 'This system belongs to Xotic Inc. Activity may be monitored. For help contact the IT Service Desk.' | Out-Null
Write-Host "  Linked at the domain root" -ForegroundColor Green

# ---------- 5. Block USB storage (computer setting) ----------
Write-Host "`n[5/5] GPO: Xotic - Block USB Storage" -ForegroundColor Cyan
$gpo = Get-OrNewGPO 'Xotic - Block USB Storage' 'Deny all removable storage classes on company computers.'
Add-Link $gpo $pcOU
Set-GPRegistryValue -Name $gpo.DisplayName -Key 'HKLM\Software\Policies\Microsoft\Windows\RemovableStorageDevices' -ValueName 'Deny_All' -Type DWord -Value 1 | Out-Null
Write-Host "  Linked to $pcOU" -ForegroundColor Green

gpupdate /force | Out-Null
Write-Host "`nDone. Summary:" -ForegroundColor Cyan
Get-SmbShare | Where-Object Name -in $depts | Format-Table Name, Path, FolderEnumerationMode -AutoSize
Get-GPO -All | Where-Object DisplayName -like 'Xotic*' | Format-Table DisplayName, GpoStatus, ModificationTime -AutoSize
