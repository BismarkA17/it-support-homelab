# KB-003: "Server can't be found" but the internet works

**Audience:** service desk.

This pattern usually means **DNS** (name lookup) is failing while the network itself is fine.

## Steps
1. `ping <server IP>` (for example `ping 10.0.1.4`). Replies = network and server are up.
2. `nslookup <server name>` (for example `nslookup dc01.corp.xotic.local`). No answer = DNS problem.
3. On the user's PC: `ipconfig /all` and check the DNS server is the domain controller (10.0.1.4), then `ipconfig /flushdns`.
4. If several users are affected: check the **DNS Server** service on the domain controller (Services console). Start it if stopped and check the DNS Server event log for why.
5. Treat a DNS server failure as a priority incident: it affects logins, drives and printers for everyone.
