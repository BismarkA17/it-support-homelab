# IT Support Home Lab: Azure, Windows Server, Active Directory & Microsoft 365

A working small-company IT environment, built in Microsoft Azure and Microsoft 365, used to practise first and second line support end to end: user accounts, Group Policy, file permissions, DHCP, printing, cloud identity and MFA, Exchange Online, troubleshooting and documented tickets.

**Fictional company:** Xotic Inc, a 50-person logistics firm with an office and a branch site. Domain `corp.xotic.local`. See [company profile](docs/company-profile.md).

## What's in the lab

```mermaid
flowchart LR
    subgraph AZ["Azure (rg-homelab)"]
        subgraph OFF["Office network · UK South · 10.0.1.0/24"]
            DC["DC01 · Windows Server 2022<br/>AD DS · DNS · DHCP<br/>File shares · Print server"]
        end
        subgraph BR["Branch network · UK West · 10.1.0.0/16"]
            BRS["Branch subnet<br/>(DNS points to DC01)"]
        end
        OFF <-- "VNet peering" --> BR
    end
    ADMIN["IT admin (RDP)"] -- "NSG: RDP 3389 from<br/>approved IPs only" --> DC
    subgraph M365["Microsoft 365 · xoticinc.onmicrosoft.com"]
        ENTRA["Entra ID<br/>Users · licences<br/>Conditional Access MFA"]
        EXO["Exchange Online<br/>Shared mailbox · distribution list<br/>Message trace"]
    end
    ADMIN -- "Admin centres" --> M365
```

| Area | What's built | Status |
| --- | --- | --- |
| Azure | Two virtual networks (office + branch) joined by VNet peering, network security group allowing RDP only from approved IPs, nightly auto-shutdown, budget alerts | Done |
| Domain controller | DC01, Windows Server 2022, static IP, Active Directory Domain Services and DNS | Done |
| Users and groups | 50 users across 5 department OUs (Sales, Finance, HR, IT, Operations) and `SG-<Dept>` security groups, created from a CSV by PowerShell | Done |
| Joiners and leavers | Onboarding script (CSV to accounts and groups) and offboarding script (disable, strip groups, move to Disabled Users) | Done |
| Password policy | 12-character minimum, lockout after 5 failed attempts for 10 minutes (Default Domain Policy) | Done |
| File shares | 5 department shares, share + NTFS permissions through security groups, access-based enumeration | Done |
| Group Policy | Department S: drive maps, desktop standards (no Control Panel, 10-minute screen lock), logon banner, USB storage block, department printers | Done |
| DHCP | Authorised DHCP server, `10.0.1.100–200` scope with exclusions, gateway and DNS options, printer reservations | Done |
| Print server | Two shared printers published in AD, deployed to Finance and Operations by Group Policy | Done |
| Service desk | Tickets logged and resolved with notes, knowledge-base articles and runbooks | Done (ongoing) |
| Staff PC | Domain-joined client for testing as an end user | Planned (blocked by Azure VM capacity on the free trial) |
| Microsoft 365 / Entra ID | Business Premium tenant: cloud users and licences, Conditional Access policy requiring MFA, shared mailbox, distribution list, sign-in logs, message trace | Done |
| Hybrid identity / Intune | Sync on-prem AD users to Entra ID (Entra Connect), device management with Intune | Planned |

## How it was built

Everything is scripted so it can be rebuilt, then checked by hand in the Windows consoles.

| Script | What it does |
| --- | --- |
| [`scripts/deploy-lab.sh`](scripts/deploy-lab.sh) | Azure CLI: resource group, VNet, NSG, DC01, promotes it to a domain controller |
| [`scripts/New-XoticUsers.ps1`](scripts/New-XoticUsers.ps1) | Builds the OU structure and security groups, creates 50 users from [`xotic-users.csv`](scripts/xotic-users.csv) |
| [`scripts/Remove-XoticLeaver.ps1`](scripts/Remove-XoticLeaver.ps1) | Offboards a leaver: disable, remove groups, record the ticket, move to Disabled Users |
| [`scripts/Set-XoticAccess.ps1`](scripts/Set-XoticAccess.ps1) | Department shares and NTFS permissions, drive-map, desktop, logon-banner and USB Group Policies |
| [`scripts/Set-XoticServices.ps1`](scripts/Set-XoticServices.ps1) | DHCP role, scope, options and reservations; print server, shared printers and printer Group Policy |
| [`scripts/start-lab.sh`](scripts/start-lab.sh) / [`stop-lab.sh`](scripts/stop-lab.sh) / [`update-home-ip.sh`](scripts/update-home-ip.sh) | Day-to-day running and cost control |

Every step is explained in [how the lab is built](docs/how-the-lab-is-built.md), and each session is recorded in the [build log](docs/build-log.md).

## Microsoft 365

Most small businesses now run on Microsoft 365, so the lab has a cloud side too: a Business Premium tenant for Xotic Inc (`xoticinc.onmicrosoft.com`), managed through the Microsoft 365, Entra and Exchange admin centres.

| What | How it's set up |
| --- | --- |
| Users and licences | Three staff accounts created and licensed with Business Premium; first sign-in forces a password change |
| MFA | Conditional Access policy **Require MFA - All users**: all users, all cloud apps, require multifactor authentication. One break-glass admin excluded so the tenant can't be locked out. Security defaults turned off, since Conditional Access replaces them |
| Password protection | Entra Password Protection rejected a common password at first sign-in |
| Sign-in logs | Used to check who signed in, from where, and whether MFA was applied |
| MFA reset | "Require re-register MFA" for a user with a new phone (TICKET-007) |
| Shared mailbox | **IT Support** mailbox for the team, no extra licence needed |
| Distribution list | **All Staff** for company-wide email |
| Message trace | Exchange admin centre, used to confirm whether an email was delivered |

## Support tickets

Each ticket was reproduced in the lab, diagnosed and fixed, then written up. Full notes are in [`docs/tickets`](docs/tickets).

| Ticket | Problem | Cause | Fix |
| --- | --- | --- | --- |
| [TICKET-001](docs/build-log.md#session-2-active-directory-basics) | User forgot password | — | Verified identity, reset in ADUC with change at next logon |
| [TICKET-002](docs/build-log.md#session-2-active-directory-basics) | Account locked out | 6 failed logins hit the lockout policy | Confirmed with PowerShell, unlocked in ADUC |
| [TICKET-003](docs/build-log.md#session-2-active-directory-basics) | Leaver offboarding | — | Disabled, groups removed, moved to Disabled Users by script |
| [TICKET-004](docs/tickets/TICKET-004-finance-access-denied.md) | "Access denied" on the Finance share, colleagues fine | User missing from `SG-Finance` | Re-added to group, verified with Effective Access, log off and on |
| [TICKET-005](docs/tickets/TICKET-005-locked-leaver-account.md) | Caller asks to unlock a locked account | Account belonged to a disabled leaver | Not unlocked; checked event 4740 and escalated as a possible security issue |
| [TICKET-006](docs/tickets/TICKET-006-dns-outage.md) | Whole team can't reach the S: drive, internet fine | DNS Server service stopped on DC01 | Ping by IP worked, nslookup failed; restarted DNS, checked logs and recovery settings |
| [TICKET-007](docs/tickets/TICKET-007-new-phone-mfa.md) | New phone, can't get MFA codes | Authenticator registered on the old phone | Verify identity, require MFA re-registration in Entra, confirm in sign-in logs |

**Knowledge base** (end-user and technician guides): [`docs/kb`](docs/kb) · **Runbooks:** [`docs/runbooks`](docs/runbooks)

## Screenshots

| | |
| --- | --- |
| ![Group Policy linked to the domain, Xotic OU and Computers OU](screenshots/03-gpmc-linked-gpos.png) | ![Drive map GPO targeting each department's group](screenshots/04-drive-maps-gpo.png) |
| Group Policy objects linked at the right level: domain, users OU, computers OU | One GPO maps S: to each department's share using item-level targeting |
| ![Finance user's effective access on the Finance share](screenshots/05-effective-access-finance-user.png) | ![Sales user's effective access on the Finance share](screenshots/06-effective-access-sales-user.png) |
| Finance user: Modify (read, write, delete, no permission changes) | Sales user: denied everything |
| ![DHCP scope with printer reservations](screenshots/07-dhcp-reservations.png) | ![Print Management showing the shared department printers](screenshots/08-print-management.png) |
| DHCP scope with printer reservations | Department printers shared from DC01 |
| ![Access script output](screenshots/01-script-access-output.png) | ![Services script output](screenshots/02-script-services-output.png) |
| `Set-XoticAccess.ps1` run | `Set-XoticServices.ps1` run |
| ![Conditional Access policy requiring MFA for all users](screenshots/10-conditional-access-mfa-policy.png) | ![First sign-in forces a password change](screenshots/11-first-signin-password-change.png) |
| Conditional Access: MFA required for all users, break-glass admin excluded | New user's first sign-in forces a password change |
| ![MFA registration required at sign-in](screenshots/12-mfa-registration-forced.png) | ![Sign-in log details in Entra](screenshots/13-signin-log-details.png) |
| MFA registration enforced by the policy | Entra sign-in log used to check a user's sign-in |
| ![Exchange message trace showing a delivered email](screenshots/14-exchange-message-trace.png) | |
| Exchange message trace confirming delivery | |

## Skills practised

Active Directory (users, OUs, security groups) · Group Policy (security settings, preferences, item-level targeting, gpupdate/gpresult) · NTFS and share permissions · DNS · DHCP · print server · Windows Server 2022 · PowerShell · Event Viewer (event 4740) · Azure (VMs, VNets, peering, NSGs, Azure CLI, cost control) · Microsoft 365 admin (users, licences) · Entra ID (Conditional Access, MFA, sign-in logs) · Exchange Online (shared mailboxes, distribution lists, message trace) · ticket handling, escalation and documentation

## Repo layout

```
scripts/       build and admin scripts (Azure CLI and PowerShell)
docs/
  build-log.md            what was done each session
  how-the-lab-is-built.md every build step explained
  company-profile.md      the fictional company
  tickets/                ticket write-ups
  kb/                     knowledge-base articles
  runbooks/               step-by-step procedures
screenshots/   evidence from the lab
```
