# Report status and limitations

| Script | Status |
| --- | --- |
| Mailbox-storage-usage.ps1 | Modernized Exchange Online cmdlets; live validation pending |
| Allow-Disallow-External-Senders.ps1 | Sender authentication reporting; live validation pending |
| Domain-User-Counts-Report.ps1 | Exact mailbox UPN suffix counts; live validation pending |
| Members-in-the-group.ps1 | Direct membership and empty groups; live validation pending |
| MFA-Status.ps1 | Microsoft Graph registration report; live validation pending |
| Users-who-have-not-logged-in-for-90-days.ps1 | Graph successful sign-in timestamps; live validation pending |
| When-was-the-last-time-the-user-logged-in.ps1 | Graph sign-in events; live validation pending |

## Important interpretation

- MFA registration and capability are not MFA enforcement. The registration endpoint may omit users, including disabled accounts.
- Last successful sign-in is distinct from a sign-in attempt. Missing historical data remains Unknown and is not evidence of inactivity.
- Sign-in reports contain available events, not all historical activity. The default Graph sign-in endpoint returns interactive sign-ins; retention and licensing vary.
- Sender authentication is one mail delivery control; other transport rules, moderation or sender restrictions may still block external mail.
- Counts include only returned mailboxes whose UPN suffix exactly matches an accepted domain. The Exchange Online query requests all accepted domains, including those beyond the default 1,000-result limit. [Get-AcceptedDomain parameter reference](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-accepteddomain#-resultsize)
- If Exchange returns no accepted domains, the script warns and skips the mailbox query and CSV export. If it returns accepted domains but no mailboxes, the CSV lists each domain with a count of zero.
- Group membership is direct only and excludes dynamic group expansion and Microsoft 365 Unified Groups.
- Column and output filename changes in these scripts may affect existing automation.
- Synthetic offline tests cannot prove tenant permission, data completeness or runtime API compatibility.

## Spreadsheet safety and compatibility

All reporting scripts pass rows through `lib/ReportCsv.ps1` before writing CSV. Potentially formula-like strings receive a leading apostrophe, including leading whitespace/control characters and common fullwidth formula prefixes. This is a deliberate data transformation for safer initial spreadsheet import; consumers that compare exact raw string values must account for it. Ordinary text, numeric values, booleans and nulls are preserved. The mitigation is not a universal guarantee across spreadsheet products, import settings or re-saves. Import untrusted columns as text, never enable active content, and protect the reports as sensitive data. Offline synthetic tests cover representative fields; live-tenant validation is still pending. Keep the `lib` directory with the scripts.

For a repeatable, privacy-preserving test process, follow the [authorized test-tenant validation checklist](tenant-validation.md).

## References

- https://learn.microsoft.com/en-us/powershell/module/exchange/get-exomailboxstatistics
- https://learn.microsoft.com/en-us/graph/api/authenticationmethodsroot-list-userregistrationdetails
- https://learn.microsoft.com/en-us/entra/identity/monitoring-health/howto-manage-inactive-user-accounts
- https://learn.microsoft.com/en-us/graph/api/signin-list

- https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-distributiongroup
- https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-distributiongroupmember
- https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-exomailbox
