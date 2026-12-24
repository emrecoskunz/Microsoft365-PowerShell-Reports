# Microsoft 365 PowerShell Reports

Read-only reporting scripts for authorized Microsoft 365 administrators and security teams. This project exports Exchange Online and Microsoft Entra ID reporting data to CSV; it does not change tenant configuration.

**Status:** all seven reporting scripts have been modernized; tenant validation is pending. See [report status](docs/report-status.md) for tested behavior, known limitations and remaining work.

## Try a report offline

Download or clone the entire repository. From its root, run this in PowerShell 5.1 or later.
The preview supplies three synthetic accounts to the actual inactive-user report.
It needs no Microsoft 365 tenant, sign-in or Graph modules.

```powershell
./examples/Preview-InactiveUsers.ps1 | Format-Table DisplayName, Status
```

| Account | What to expect |
| --- | --- |
| Dormant | `Inactive` because the last successful sign-in was 120 days ago |
| NoHistory | `Unknown` because there is no sign-in history |
| Recent | Omitted because the last sign-in was within 90 days |

The preview writes two rows to `SampleInactiveUsers.csv` in your current directory.
For another run, pass a fresh filename with `-OutputPath ./Sample2.csv`.
Existing reports are never overwritten.

## Requirements for live reports

- PowerShell 7 recommended (individual scripts require PowerShell 5.1 or later).
- An authorized test tenant, appropriate reporting roles, and relevant Microsoft licensing.
- Exchange Online Management and/or the relevant Microsoft Graph PowerShell modules.

```powershell
Install-Module ExchangeOnlineManagement -Scope CurrentUser
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
Install-Module Microsoft.Graph.Reports -Scope CurrentUser
Install-Module Microsoft.Graph.Users -Scope CurrentUser
```

Review module publishers and organizational policy before installation. No change to execution policy is required by this guide.

## Exchange Online

```powershell
Connect-ExchangeOnline -UserPrincipalName admin@example.com
./Mailbox-storage-usage.ps1 -OutputPath ./MailboxStorageUsageReport.csv
./Allow-Disallow-External-Senders.ps1 -Mode All -OutputPath ./GroupSenderReport.csv
./Domain-User-Counts-Report.ps1 -OutputPath ./DomainMailboxCounts.csv
./Members-in-the-group.ps1 -OutputPath ./GroupMembershipReport.csv
Disconnect-ExchangeOnline -Confirm:$false
```

## Microsoft Entra ID / Graph

Use an authorized reporting account with the required consent, roles and licensing. Grant only the scopes needed for the report you run.

```powershell
Connect-MgGraph -Scopes 'AuditLog.Read.All'
./MFA-Status.ps1 -OutputPath ./MFARegistrationReport.csv
./When-was-the-last-time-the-user-logged-in.ps1 -Days 7 -OutputPath ./UserSignInReport.csv
Disconnect-MgGraph

Connect-MgGraph -Scopes 'User.Read.All','AuditLog.Read.All'
./Users-who-have-not-logged-in-for-90-days.ps1 -InactiveDays 90 -OutputPath ./InactiveUsersReport.csv
Disconnect-MgGraph
```

| Report | Description |
| --- | --- |
| Mailbox storage | Mailbox item counts and total size |
| MFA registration | Registration and capability, not enforcement by Conditional Access |
| Inactive accounts | Last successful sign-in older than the threshold; missing timestamps explicitly labeled Unknown |
| Sign-in events | Available Graph interactive sign-in events within the requested window |
| Group sender settings | Authentication requirement; not a complete mail flow audit |
| Accepted domain counts | Mailbox UPN suffix counts, not total Entra users |
| Group membership | Direct memberships and empty groups; no recursive expansion |

Cloud APIs can return incomplete results due to retention, licensing and permissions; empty data is not evidence of compliance. Modernized scripts do not overwrite existing CSVs and stop on retrieval errors. Store exports securely and do not commit actual reports. All seven scripts now use a shared CSV conversion that prefixes potentially formula-like string values (including selected control-character and fullwidth variants) with an apostrophe. This intentionally changes those CSV fields; numeric and boolean values remain unchanged. Download or clone the entire repository because scripts depend on `lib/ReportCsv.ps1`. CSV quoting and prefixing are not universal protection: when opening reports in a spreadsheet, import untrusted columns as text, do not enable active content, and do not assume an exported/re-saved file remains safe. See [report status](docs/report-status.md) for compatibility notes.

## Development and contribution

```powershell
pwsh -NoProfile -File tests/Test-Syntax.ps1
pwsh -NoProfile -File tests/Test-GraphReports.ps1
pwsh -NoProfile -File tests/Test-ExchangeReports.ps1
```

Offline checks use synthetic data only; live-tenant validation remains necessary. Read [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md) and the [MIT license](LICENSE).

## Türkçe

Microsoft 365 ve Entra ID yöneticileri için salt okunur raporlama scriptleri. MFA kaydı, son başarılı oturum, oturum olayları ve posta kutusu kullanımını CSV olarak dışa aktarır. Önce test ortamında çalıştırın, gerekli en düşük yetkileri kullanın ve gerçek raporları GitHub'a yüklemeyin. MFA kaydı MFA zorunluluğu anlamına gelmez; eksik oturum verileri Unknown olarak işaretlenir.
