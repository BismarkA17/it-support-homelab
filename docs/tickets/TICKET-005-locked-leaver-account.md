# TICKET-005: Request to unlock a locked account (disabled leaver)

| Field | Value |
| --- | --- |
| Type | Incident / possible security event |
| Priority | P2 |
| Account | Jack Hughes (`jhughes`) |
| Date | 2026-12-15 |
| Status | Escalated to manager and security; account left disabled |

## Reported
Caller said: "I can't log in, it says my account is locked. I changed my password yesterday and I have a client meeting in 20 minutes."

## Diagnosis
1. Calmed the caller and asked to verify identity before any change.
2. ADUC > Account tab: **"This account is currently locked out"**, confirming the report.
3. ADUC > General tab, Description: **"Leaver - disabled 2026-11-18 - TICKET-003"**. The account belongs to a former employee and is disabled on purpose.
4. Event Viewer > Security log, filtered on **event ID 4740** (account locked out): shows the lockout time and the **Caller Computer Name**, the device the failed passwords came from.

## Decision
- **Did not unlock or re-enable the account.** A locked, disabled leaver account means someone is actively trying to use it.
- Told the caller IT would need to check and come back to them.
- Escalated to the former manager/HR (has he been rehired?) and to security with the 4740 details.

## Lesson
Not every request should be actioned as asked. Check the account's status and history before unlocking, especially under time pressure.
