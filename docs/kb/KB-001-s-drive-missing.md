# KB-001: My S: drive is missing

**Applies to:** all staff. **Audience:** service desk.

The S: drive is a shortcut to your department's shared folder on the server (for example `\\DC01\Finance`). It is added automatically by Group Policy when you sign in, based on your department's security group.

## Quick checks
1. **Just you or everyone?** Everyone in a team or office = likely a server or DNS problem, escalate (see TICKET-006).
2. **On the network?** In the office, or on the VPN if working remotely.
3. **Sign out and back in.** The drive is added at sign-in.
4. **Re-apply policy:** open a command prompt and run `gpupdate /force`, then sign out and in.
5. **Can you open the share directly?** Type `\\DC01\<Department>` into File Explorer. Works = the mapping is the issue; fails = network, DNS or permissions.

## Service desk checks
- `gpresult /r` on the user's PC: is the user in the `SG-<Department>` group, and did "Xotic - Drive Maps" apply?
- ADUC > user > Member Of: is the user in the right department group?
- If the user was just added to a group, they must sign out and back in.
