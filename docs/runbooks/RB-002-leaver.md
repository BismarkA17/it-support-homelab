# RB-002: Leaver

1. Confirm the leaving date and the manager's instructions (files, email forwarding).
2. At the agreed time run: `.\Remove-XoticLeaver.ps1 -Username <name> -Ticket <ticket>`
   - disables the account (never delete: keeps files, mailbox and audit trail)
   - writes "Leaver - disabled <date> - <ticket>" in the description
   - removes all group memberships
   - moves the account to `OU=Disabled Users`
3. Reset the password.
4. Collect the laptop and other kit.
5. If the leaver later asks for access, do not re-enable without manager/HR approval (see TICKET-005).
