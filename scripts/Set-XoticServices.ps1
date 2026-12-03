<#
  Session 4 - DHCP and print server.
  Run on DC01 as XOTIC\xoticadmin in an elevated PowerShell window. Safe to run more than once.

  Note for interviews: in Azure the platform hands out IP addresses itself, so this DHCP
  scope is configured and authorised exactly as it would be in a physical office, but Azure
  VMs keep using Azure's addressing.
#>
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, GroupPolicy
$domain   = Get-ADDomain
$domainDN = $domain.DistinguishedName
$dns      = $domain.DNSRoot
$server   = $env:COMPUTERNAME

# ---------- DHCP ----------
Write-Host "`n[1/3] DHCP role, authorisation and scope" -ForegroundColor Cyan
Install-WindowsFeature DHCP -IncludeManagementTools | Out-Null
netsh dhcp add securitygroups | Out-Null
Restart-Service DHCPServer
try { Add-DhcpServerInDC -DnsName "$server.$dns" -IPAddress 10.0.1.4 } catch { }
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\ServerManager\Roles\12' -Name ConfigurationState -Value 2
if (-not (Get-DhcpServerv4Scope -ScopeId 10.0.1.0 -ErrorAction SilentlyContinue)) {
    Add-DhcpServerv4Scope -Name 'London Office LAN' -StartRange 10.0.1.100 -EndRange 10.0.1.200 -SubnetMask 255.255.255.0 -LeaseDuration 8.00:00:00 -State Active
    Add-DhcpServerv4ExclusionRange -ScopeId 10.0.1.0 -StartRange 10.0.1.100 -EndRange 10.0.1.109
}
Set-DhcpServerv4OptionValue -ScopeId 10.0.1.0 -Router 10.0.1.1 -DnsServer 10.0.1.4 -DnsDomain $dns -Force
foreach ($r in @(@{ip='10.0.1.150';mac='00-15-5D-0A-01-50';n='PRN-FIN-01'}, @{ip='10.0.1.151';mac='00-15-5D-0A-01-51';n='PRN-OPS-01'})) {
    if (-not (Get-DhcpServerv4Reservation -ScopeId 10.0.1.0 -ErrorAction SilentlyContinue | Where-Object IPAddress -eq $r.ip)) {
        Add-DhcpServerv4Reservation -ScopeId 10.0.1.0 -IPAddress $r.ip -ClientId $r.mac -Name $r.n -Description 'Network printer'
    }
}
Write-Host "  Scope 10.0.1.100-200 (100-109 excluded), 8-day leases, 2 printer reservations" -ForegroundColor Green

# ---------- Print server ----------
Write-Host "`n[2/3] Print server and shared printers" -ForegroundColor Cyan
Install-WindowsFeature Print-Server -IncludeManagementTools | Out-Null
try { Add-PrinterDriver -Name 'Generic / Text Only' } catch { }
$printers = @(
    @{n='FIN-Printer-01'; ip='10.0.1.150'; loc='London office, Floor 2, Finance'},
    @{n='OPS-Printer-01'; ip='10.0.1.151'; loc='London office, Floor 1, Operations'}
)
foreach ($p in $printers) {
    if (-not (Get-PrinterPort -Name "IP_$($p.ip)" -ErrorAction SilentlyContinue)) { Add-PrinterPort -Name "IP_$($p.ip)" -PrinterHostAddress $p.ip }
    if (-not (Get-Printer -Name $p.n -ErrorAction SilentlyContinue)) {
        Add-Printer -Name $p.n -DriverName 'Generic / Text Only' -PortName "IP_$($p.ip)" -Shared -ShareName $p.n -Published -Location $p.loc
    }
    Write-Host "  \\$server\$($p.n) shared and published in AD" -ForegroundColor Green
}

# ---------- Deploy printers by GPO ----------
Write-Host "`n[3/3] GPO: Xotic - Printers (Finance and Operations)" -ForegroundColor Cyan
try { $gpo = Get-GPO -Name 'Xotic - Printers' } catch { $gpo = New-GPO -Name 'Xotic - Printers' -Comment 'Adds the department printer for SG-Finance and SG-Operations.' }
try { New-GPLink -Guid $gpo.Id -Target "OU=Xotic,$domainDN" | Out-Null } catch { }
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$map = @{ 'FIN-Printer-01'='Finance'; 'OPS-Printer-01'='Operations' }
$items = foreach ($k in $map.Keys) {
    $grp = "SG-$($map[$k])"; $sid = (Get-ADGroup $grp).SID.Value
    $uid = '{' + ([guid]::NewGuid().ToString().ToUpper()) + '}'
    "  <SharedPrinter clsid=""{9A5E9697-9095-436d-A0EE-4D128FDFBCE5}"" name=""$k"" status=""$k"" image=""2"" changed=""$stamp"" uid=""$uid"" bypassErrors=""1""><Properties action=""U"" comment="""" path=""\\$server\$k"" location="""" default=""1"" skipLocal=""0"" deleteAll=""0"" persistent=""0"" deleteMaps=""0"" port=""""/><Filters><FilterGroup bool=""AND"" not=""0"" name=""$($domain.NetBIOSName)\$grp"" sid=""$sid"" userContext=""1"" primaryGroup=""0"" localGroup=""0""/></Filters></SharedPrinter>"
}
$xml = "<?xml version=""1.0"" encoding=""utf-8""?>`r`n<Printers clsid=""{1F577D12-3D1B-471e-A1B7-060317597B9C}"">`r`n" + ($items -join "`r`n") + "`r`n</Printers>"
$id = $gpo.Id.ToString().ToUpper(); $gpoPath = "C:\Windows\SYSVOL\domain\Policies\{$id}"
New-Item "$gpoPath\User\Preferences\Printers" -ItemType Directory -Force | Out-Null
Set-Content "$gpoPath\User\Preferences\Printers\Printers.xml" $xml -Encoding UTF8
$gpoDN = "CN={$id},CN=Policies,CN=System,$domainDN"
Set-ADObject $gpoDN -Replace @{ gPCUserExtensionNames = '[{00000000-0000-0000-0000-000000000000}{A8C42CEA-CDB8-4388-97F4-5831F933DA84}][{BC75B1ED-5833-4858-9BB8-CBF0B166DF9D}{A8C42CEA-CDB8-4388-97F4-5831F933DA84}]' }
$ver = [int](Get-ADObject $gpoDN -Properties versionNumber).versionNumber + 65536
Set-ADObject $gpoDN -Replace @{ versionNumber = $ver }
Set-Content "$gpoPath\GPT.INI" "[General]`r`nVersion=$ver" -Encoding ASCII
Write-Host "  Finance users get FIN-Printer-01, Operations users get OPS-Printer-01" -ForegroundColor Green

Write-Host "`nDone." -ForegroundColor Cyan
Get-DhcpServerv4Scope | Format-Table ScopeId, Name, StartRange, EndRange, State -AutoSize
Get-Printer | Where-Object Shared | Format-Table Name, ShareName, PortName, Location -AutoSize
