# Contributing

Contributions that solve real Microsoft 365 reporting problems are welcome.

- Discuss substantial changes in an issue before implementation.
- Use a topic branch and keep pull requests focused. Describe the problem, fix and verification.
- Run `pwsh -NoProfile -File tests/Test-Syntax.ps1` and `pwsh -NoProfile -File tests/Test-GraphReports.ps1`.
- Also run `pwsh -NoProfile -File tests/Test-ExchangeReports.ps1`.
- Disclose untested tenant behavior. Do not submit production data, credentials or tokens.
- Prefer supported APIs, minimal read permissions and non-destructive behavior.
- Contribute only material you have the right to distribute under the repository's MIT license. No repetitive automated or cosmetic spam contributions.
