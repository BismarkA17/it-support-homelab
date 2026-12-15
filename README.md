# IT Support Home Lab: Azure, Windows Server & Active Directory

A working small-company IT environment, built in Microsoft Azure, used to practise first and second line support end to end: user accounts, Group Policy, file permissions, DHCP, printing, troubleshooting and documented tickets.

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
| Microsoft 365 / Entra ID | Cloud users, licences, MFA, shared mailboxes, message trace | Planned |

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

## Skills practised

Active Directory (users, OUs, security groups) · Group Policy (security settings, preferences, item-level targeting, gpupdate/gpresult) · NTFS and share permissions · DNS · DHCP · print server · Windows Server 2022 · PowerShell · Event Viewer (event 4740) · Azure (VMs, VNets, peering, NSGs, Azure CLI, cost control) · ticket handling, escalation and documentation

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
