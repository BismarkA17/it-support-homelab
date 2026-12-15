# KB-002: An account keeps locking out

**Audience:** service desk.

The lockout policy locks an account for 10 minutes after 5 wrong passwords. If an account locks again straight after being unlocked, an **old password is saved somewhere** and keeps being tried.

## Steps
1. Verify the user's identity.
2. Confirm the lock: ADUC > user > Account tab, or `Get-ADUser <name> -Properties LockedOut`.
3. **Check the account's status first.** Disabled or a leaver? Do not unlock; escalate (see TICKET-005).
4. Find the source: on the domain controller, Event Viewer > Windows Logs > Security > Filter Current Log > event ID **4740**. Open the latest event and read **Caller Computer Name**.
5. Common culprits: the user's phone email app, a second PC, a mapped drive saved with old credentials, Wi-Fi, a scheduled task.
6. Update or remove the saved password on that device, then unlock (`Unlock-ADAccount <name>`).
