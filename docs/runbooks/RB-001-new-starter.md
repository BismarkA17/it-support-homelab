# RB-001: New starter

1. Confirm the request is approved and has: full name, job title, department, start date, line manager.
2. Add the person to `scripts/xotic-users.csv` (or create in ADUC in `OU=<Department>,OU=Xotic`).
3. Run `New-XoticUsers.ps1`, or in ADUC set a temporary password and tick "User must change password at next logon".
4. Check the user is in `SG-<Department>` (gives the S: drive, share access and department printer).
5. Set the Display name, job title and manager in ADUC.
6. Record the ticket number in the account description.
7. Send the manager the username and temporary password through an agreed secure route.
