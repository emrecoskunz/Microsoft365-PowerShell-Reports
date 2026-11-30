#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'UserSignInReport.csv'),
    [ValidateRange(1, 90)]
    [int]$Days = 7
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose another file.'
}
# Export available interactive sign-in events in the requested time window.
$cutoff = [DateTimeOffset]::UtcNow.AddDays(-$Days).ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", [Globalization.CultureInfo]::InvariantCulture)
$report = @(Get-MgAuditLogSignIn -All -Filter "createdDateTime ge $cutoff" |
    ForEach-Object {
        [pscustomobject]@{
            CreatedDateTime = $_.CreatedDateTime
            UserPrincipalName = $_.UserPrincipalName
            UserDisplayName = $_.UserDisplayName
            AppDisplayName = $_.AppDisplayName
            IPAddress = $_.IPAddress
            CountryOrRegion = $_.Location.CountryOrRegion
            ErrorCode = $_.Status.ErrorCode
        }
    })
if ($report.Count -eq 0) {
    Write-Warning 'No matching records. No report was written.'
    return
}
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
