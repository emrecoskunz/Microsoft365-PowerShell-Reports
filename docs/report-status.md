# Report status and modernization

The repository includes seven reporting scripts. This document separates modernization work from verified behavior.

| Script | Status |
| --- | --- |
| Mailbox-storage-usage.ps1 | Updated to use Exchange Online REST-backed cmdlets; requires live tenant validation |
| Allow-Disallow-External-Senders.ps1 | Existing read-only distribution group report; review pending |
| Domain-User-Counts-Report.ps1 | Existing report; review pending |
| Members-in-the-group.ps1 | Existing report; review pending |
| MFA-Status.ps1 | Legacy MSOnline dependency; migrate to Microsoft Graph |
| Users-who-have-not-logged-in-for-90-days.ps1 | Legacy AzureAD dependency; migrate to Microsoft Graph and distinguish missing sign-in data |
| When-was-the-last-time-the-user-logged-in.ps1 | Legacy AzureAD dependency; migrate to Microsoft Graph |

## Mailbox storage report

Connect to an authorized Exchange Online tenant with appropriate read permissions, then run:

```powershell
Connect-ExchangeOnline -UserPrincipalName admin@example.com
./Mailbox-storage-usage.ps1 -OutputPath ./MailboxStorageUsageReport.csv
```

The report includes mailbox display name, primary SMTP address, item count and total item size. It stops on retrieval errors, does not overwrite existing reports and performs no tenant configuration changes. This is not a quota or compliance report.

References:
- https://learn.microsoft.com/en-us/powershell/module/exchange/get-exomailboxstatistics
- https://learn.microsoft.com/en-us/powershell/module/exchange/get-exomailbox

Run the syntax checks offline before submitting a change. A syntax pass does not validate cloud permissions, service behavior or report accuracy.
