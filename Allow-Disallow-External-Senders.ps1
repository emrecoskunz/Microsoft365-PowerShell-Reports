#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'DistributionGroupSenderReport.csv'),
    [ValidateSet('Restricted','ExternalAllowed','All')]
    [string]$Mode = 'Restricted'
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose another file.'
}
$report = @(foreach ($group in (Get-DistributionGroup -ResultSize Unlimited)) {
    $authRequired = $group.RequireSenderAuthenticationEnabled
    $state = if ($authRequired -is [bool] -and $authRequired) { 'AuthenticatedOnly' } elseif ($authRequired -is [bool] -and -not $authRequired) { 'ExternalNotBlockedByThisSetting' } else { 'Unknown' }
    if ($Mode -eq 'Restricted' -and $state -ne 'AuthenticatedOnly') { continue }
    if ($Mode -eq 'ExternalAllowed' -and $state -ne 'ExternalNotBlockedByThisSetting') { continue }
    [pscustomobject]@{
        DisplayName = $group.DisplayName
        PrimarySmtpAddress = [string]$group.PrimarySmtpAddress
        RequireSenderAuthenticationEnabled = $authRequired
        SenderAuthenticationState = $state
    }
})
if ($report.Count -eq 0) {
    Write-Warning 'No matching records. No report was written.'
    return
}
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
