# Contributing

Contributions that solve real Microsoft 365 administration and reporting problems are welcome.

- Discuss substantial changes in an issue before implementation.
- Use a topic branch and keep each pull request focused.
- Describe the problem, the proposed fix, and verification performed. Disclose limitations and any untested tenant behavior.
- Run the offline syntax check: `pwsh -NoProfile -File tests/Test-Syntax.ps1`.
- Never include credentials, tokens, tenant IDs, actual mailbox reports, employee information or production screenshots. Use synthetic examples.
- Prefer currently supported Microsoft Graph and Exchange Online cmdlets, minimal read permissions and non-destructive behavior.
- Do not submit repetitive, cosmetic-only or automated spam contributions.

The existing repository has no declared open-source license yet. The maintainer must confirm rights to all existing code and adopt a license before accepting contributions for redistribution.
