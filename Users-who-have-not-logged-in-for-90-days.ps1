#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'InactiveUsersReport.csv'),
    [ValidateRange(1, 3650)]
    [int]$InactiveDays = 90
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose another file.'
}
# A failed sign-in attempt is not successful use. Missing data is unknown.
$cutoff = [DateTimeOffset]::UtcNow.AddDays(-$InactiveDays)
$report = @(foreach ($user in (Get-MgUser -All -Property 'Id,DisplayName,UserPrincipalName,AccountEnabled,SignInActivity')) {
    $last = $user.SignInActivity.LastSuccessfulSignInDateTime
    if ($null -eq $last) {
        $status = 'Unknown'
        $timestamp = $null
    } else {
        $last = [DateTimeOffset]$last
        if ($last -ge $cutoff) { continue }
        $status = 'Inactive'
        $timestamp = $last.ToUniversalTime().ToString('o')
    }
    [pscustomobject]@{
        DisplayName                  = $user.DisplayName
        UserPrincipalName            = $user.UserPrincipalName
        AccountEnabled               = $user.AccountEnabled
        LastSuccessfulSignInDateTime = $timestamp
        Status                       = $status
    }
})
if ($report.Count -eq 0) {
    Write-Warning 'No matching records. No report was written.'
    return
}
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
