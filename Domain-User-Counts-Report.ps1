#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'DomainUserCounts.csv')
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose another file.'
}
# Counts returned mailbox UPN suffixes, not all directory users.
$domains = @(Get-AcceptedDomain -ResultSize Unlimited)
if ($domains.Count -eq 0) {
    Write-Warning 'Exchange returned no accepted domains. Skipped the mailbox query and CSV export.'
    return
}
$counts = @{}
foreach ($domain in $domains) {
    $name = ([string]$domain.DomainName).Trim().TrimEnd('.').ToLowerInvariant()
    if ([string]::IsNullOrWhiteSpace($name)) { throw 'Accepted domain missing name.' }
    $counts[$name] = 0
}
foreach ($mailbox in (Get-EXOMailbox -ResultSize Unlimited -Properties UserPrincipalName)) {
    $upn = [string]$mailbox.UserPrincipalName
    $parts = $upn.Split('@')
    if ($parts.Count -ne 2 -or [string]::IsNullOrWhiteSpace($parts[0]) -or [string]::IsNullOrWhiteSpace($parts[1])) {
        throw 'Mailbox has missing or invalid UPN; report stopped to prevent an incomplete count.'
    }
    $suffix = $parts[1].TrimEnd('.').ToLowerInvariant()
    if ($counts.ContainsKey($suffix)) { $counts[$suffix]++ }
}
$report = @(foreach ($name in ($counts.Keys | Sort-Object)) {
    [pscustomobject]@{ DomainName = $name; MailboxUpnCount = $counts[$name] }
})
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
