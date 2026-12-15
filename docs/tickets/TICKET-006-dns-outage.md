# TICKET-006: Finance team can't reach the S: drive (DNS outage)

| Field | Value |
| --- | --- |
| Type | Major incident |
| Priority | P1 (multiple users, month-end deadline) |
| Reported by | Finance manager |
| Date | 2026-12-15 |
| Status | Resolved |

## Reported
"Nobody in Finance can get to the S: drive. It says the server can't be found. The internet seems fine."

## Diagnosis
1. Several users affected, so a server-side fault rather than one user's account or PC. A DNS fault would hit every department, so it was treated as P1 and the senior engineer kept informed.
2. `ping 10.0.1.4` (DC01 by IP): replies, so **the network and server are up**.
3. `nslookup dc01.corp.xotic.local`: **"No response from server"**, so **names can't be resolved**.
4. The S: drive points at `\\DC01\Finance`, which needs DNS to turn "DC01" into an IP address. No DNS means "server can't be found".
5. Services console on DC01: **DNS Server** service stopped (DNS Client was running).

## Fix
- Started the DNS Server service.
- Confirmed `nslookup dc01.corp.xotic.local` returns `10.0.1.4` again; users reconnected to S:.
- Checked Event Viewer > Applications and Services Logs > DNS Server for the reason it stopped; confirmed startup type Automatic and set recovery to restart the service on failure.

## Lesson
Test by IP and by name separately: IP works but name fails = DNS.
