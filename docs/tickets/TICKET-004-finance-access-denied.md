# TICKET-004: "Access denied" on the Finance share

| Field | Value |
| --- | --- |
| Type | Incident |
| Priority | P3 (one user, workaround: colleagues can send files) |
| User | Chloe Harris, Finance |
| Date | 2026-12-15 |
| Status | Resolved |

## Reported
"I was working in the Finance folder this morning, but now it says access denied. Nobody else in Finance has mentioned a problem."

## Diagnosis
1. Colleagues unaffected, so the share and server are fine: the problem is specific to this user.
2. Checked she should have access: she is in the Finance department (existing access, not a new request).
3. **Effective Access** on `C:\Shares\Finance` for `charris`: denied.
4. ADUC > Chloe Harris > **Member Of**: only `Domain Users`. **`SG-Finance` missing.** ([screenshot](../../screenshots/09-ticket-access-denied-member-of.png))

## Cause
The user had been removed from the `SG-Finance` security group, which is the only group with NTFS Modify on the Finance share.

## Fix
- Added `charris` back to `SG-Finance` in ADUC.
- Verified with Effective Access (read, write and delete allowed) and `Get-ADPrincipalGroupMembership charris`.
- Asked the user to **log off and back on**: group membership is read into the login token at sign-in, so the change only applies after a new logon.

## Follow-up
Raised a query on how the membership was removed, in case another change removed it by mistake.
