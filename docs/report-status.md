# Report status and limitations

| Script | Status |
| --- | --- |
| Mailbox-storage-usage.ps1 | Modernized Exchange Online cmdlets; live validation pending |
| Allow-Disallow-External-Senders.ps1 | Existing distribution group report; review pending |
| Domain-User-Counts-Report.ps1 | Existing report; review pending |
| Members-in-the-group.ps1 | Existing report; review pending |
| MFA-Status.ps1 | Microsoft Graph registration report; live validation pending |
| Users-who-have-not-logged-in-for-90-days.ps1 | Graph successful sign-in timestamps; live validation pending |
| When-was-the-last-time-the-user-logged-in.ps1 | Graph sign-in events; live validation pending |

## Important interpretation

- MFA registration and capability are not MFA enforcement. The registration endpoint may omit users, including disabled accounts.
- Last successful sign-in is distinct from a sign-in attempt. Missing historical data remains Unknown and is not evidence of inactivity.
- Sign-in reports contain available events, not all historical activity. The default Graph sign-in endpoint returns interactive sign-ins; retention and licensing vary.
- Legacy Exchange scripts may use hard-coded output locations or older cmdlets. Review before use.
- Synthetic offline tests cannot prove tenant permission, data completeness or runtime API compatibility.

## References

- https://learn.microsoft.com/en-us/powershell/module/exchange/get-exomailboxstatistics
- https://learn.microsoft.com/en-us/graph/api/authenticationmethodsroot-list-userregistrationdetails
- https://learn.microsoft.com/en-us/entra/identity/monitoring-health/howto-manage-inactive-user-accounts
- https://learn.microsoft.com/en-us/graph/api/signin-list
