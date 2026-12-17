# TICKET-007: New phone, can't get MFA codes

| Field | Value |
| --- | --- |
| Type | Service request (account access) |
| Priority | P3 (one user, can work once re-registered) |
| Reported by | Chloe Harris (Finance) |
| Date | 2026-12-16 |
| Status | Resolved |

## Reported
"I've got a new phone and the Authenticator app isn't on it any more. I can't sign in to Outlook or Teams."

## Diagnosis
1. One user only, and the cause is clear: the MFA method is tied to the old phone.
2. **Verify identity before changing anything.** "New phone, please reset my MFA" is a common social-engineering line. In a real request: call back on the number held for the user, or confirm with their line manager. (In the lab the "user" was a test account I controlled.)
3. Entra admin center > Users > Chloe Harris > **Authentication methods**: the only registered method was the Authenticator app on the old phone.

## Fix
- Selected **Require re-register multifactor authentication**, so her next sign-in prompts her to set up MFA again.
- On her next sign-in she was prompted to set up Microsoft Authenticator again and scanned the QR code on the new phone (with a real user, stay on the call while they do this).
- Checked the **sign-in logs** for her account: the new sign-in succeeded and no unexpected locations appeared.

## Lesson
Always verify identity before resetting MFA, then confirm the new sign-in in the logs.
