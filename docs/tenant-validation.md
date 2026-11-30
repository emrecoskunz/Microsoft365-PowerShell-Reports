# Authorized test-tenant validation

Offline checks use synthetic stand-ins, not Microsoft services. This checklist is for maintainers and volunteers who have explicit authorization to use an isolated test tenant. Do not run against production or upload raw CSVs, UPNs, IP addresses, tenant IDs, tokens, customer information or screenshots of real accounts.

## Preparation

- Record the commit SHA, PowerShell version, installed Microsoft Graph/Exchange module versions and the date.
- Confirm the test tenant, licensing, retention, authorization and least-privilege reporting permissions using the official Microsoft references in [report status](report-status.md).
- Create or use synthetic mailboxes, groups and test users. Use a fresh local output directory. Never grant broad permissions solely to run this checklist.
- Run all three offline test scripts described in the README before connecting.

## Validation matrix

| Report | Compare with | Record pass/fail/blocked when |
| --- | --- | --- |
| Mailbox storage | Test mailbox statistics in Exchange | Mailbox address, item count and size correspond; retrieval errors do not produce a partial report |
| Group sender authentication | Test groups' sender authentication setting | All/Restricted/ExternalAllowed filters agree with the setting; no claim about overall mail delivery |
| Accepted-domain counts | Test mailbox UPN suffixes | Exact case-insensitive suffix matching, including a zero-count test domain |
| Group members | Direct membership of a populated and empty test group | Direct members match; empty group is represented; nested membership is not expanded |
| MFA registration | Entra registration detail report | Registered/capable values agree; no inference of Conditional Access enforcement |
| Inactive accounts | Available last-successful-sign-in timestamps | Recent, older and missing values interpreted separately; missing is Unknown |
| Sign-in events | Available interactive sign-in events in the same time window | Returned time range, result and identity fields agree within retention limits |

## Safety checks

- Use a test-only display name beginning with a formula-like character; confirm the CSV contains the documented apostrophe prefix. Open CSV using text-only import and do not enable active content.
- Re-run with an existing output path; it must refuse to overwrite.
- Try a known insufficient-permission account if explicitly allowed; report errors as blocked, not as an empty or compliant tenant.
- Disconnect the sessions and remove synthetic exports according to the test tenant's retention policy.

## Reporting

Open an issue containing only the commit, versions, report name, pass/fail/blocked, a redacted error category, and a reproducible synthetic example. Do not include original export files. A maintainer must review evidence before changing the live-validation status.
