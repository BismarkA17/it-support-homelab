# Build log

One entry per session: what was done, what broke, what was learned.

## Session 1: Stage 0 setup

Date: 2026-11-16

- Created GitHub repo and folder structure
- Azure free trial active ("Azure subscription 1", $200 credit for 30 days, spending limit on)
- Budget `homelab-budget`: US$15/month (billing currency is USD), email alerts at 50%, 90% and 100% of actual cost
- Resource group `rg-homelab` created in UK South

Notes:

- Fictional company: Xotic Inc (logistics), domain corp.xotic.local
- Free trial ends 30 days after sign-up; aim to finish Stages 1-4 inside that window

## Session 2: Active Directory basics

Date: 2026-11-18

- Connected to DC01 over RDP (Windows App). First fault: typo in the IP (40.120.59.239 vs .58.239), fixed by checking the address
- Fixed clipboard not pasting into the RDP session (clipboard redirection, reconnect)
- Explored ADUC: default containers vs OUs (Group Policy only links to OUs)
- Ran New-XoticUsers.ps1: created Xotic OU structure (5 department OUs, Computers, Disabled Users, Groups), 5 SG-<Dept> security groups, 50 users from xotic-users.csv with change-password-at-next-logon
- TICKET-001: password reset for Chloe Harris (Finance) in ADUC
- Default Domain Policy: account lockout threshold 5, lockout duration 10 min, reset counter 10 min, minimum password length 12. Verified with Get-ADDefaultDomainPasswordPolicy
- TICKET-002: simulated 6 failed logins for charris, confirmed LockedOut = True, unlocked via ADUC Account tab, verified LockedOut = False
- TICKET-003: offboarded leaver Jack Hughes (Sales) with Remove-XoticLeaver.ps1: disabled, groups removed, moved to Disabled Users

Notes:

- Script doesn't set DisplayName; fix in a later session
- Password and lockout policies must be set at domain level (Default Domain Policy), not on an OU
- Disable leavers rather than deleting, to keep files, mailbox and audit trail

## Session 3: File shares, Group Policy, DHCP, printing and tickets

Date: 2026-12-15

- Upgraded the Azure subscription to Pay-As-You-Go (free trial ending); allowed RDP from the new mobile network range after moving house
- Reset the xoticadmin password from Cloud Shell with `az vm run-command` (Set-ADAccountPassword)
- Ran Set-XoticAccess.ps1: 5 department shares (share: Authenticated Users, NTFS: SG-<Dept> Modify, inheritance removed, access-based enumeration); GPOs for S: drive maps (item-level targeting), desktop standards, logon banner (domain root) and USB storage block (Computers OU)
- Ran Set-XoticServices.ps1: DHCP role authorised in AD, scope 10.0.1.100-200 with exclusions and printer reservations; print server with FIN-Printer-01 and OPS-Printer-01 published in AD and deployed by GPO
- Verified in GPMC (settings reports), Effective Access (Finance user allowed, Sales user denied), DHCP console and Print Management
- TICKET-004: Finance user access denied (missing from SG-Finance), fixed and verified
- TICKET-005: request to unlock a locked account belonging to a disabled leaver; not unlocked, escalated, event 4740 checked
- TICKET-006: DNS Server service stopped; diagnosed with ping (IP OK) vs nslookup (failed), restarted and checked logs
- Tried to build LAPTOP-001; blocked by Azure SkuNotAvailable in UK South and UK West, retry planned

Notes:

- Checking Effective Access on C:\Shares instead of C:\Shares\Finance gives misleading results: the parent inherits from C:\
- Group membership changes need the user to sign out and in
- Free-trial subscriptions are read-only for a short time while the upgrade to Pay-As-You-Go completes

## Session 4: Microsoft 365, Entra ID and Exchange Online

Date: 2026-12-16

- Created a Microsoft 365 Business Premium trial tenant for Xotic Inc (xoticinc.onmicrosoft.com); set the trial to cancel at expiry so it can't roll into a paid plan
- Created and licensed three staff users (Chloe Harris, James Smith, Sarah Jenkins); fixed a doubled display name
- Turned off security defaults and created Conditional Access policy "Require MFA - All users" (all users, all resources, require MFA), with the admin account excluded as break-glass
- Tested as Chloe: first sign-in forced a password change, Entra Password Protection rejected a common password, then MFA registration was enforced
- Reviewed the sign-in in Entra sign-in logs
- TICKET-007: new phone, can't get MFA codes; required MFA re-registration and confirmed the new sign-in
- Exchange admin centre: created an IT Support shared mailbox and an All Staff distribution list; used message trace to confirm a delivered email

Notes:

- Conditional Access and security defaults can't both be on; Conditional Access gives more control
- Always keep a break-glass admin excluded from MFA policies, or a misconfiguration can lock everyone out
- Shared mailboxes don't need their own licence
