#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'ExchangeGroupMembersReport.csv')
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose another file.'
}
# Direct memberships only; nested groups are not recursively expanded.
$report = @(foreach ($group in (Get-DistributionGroup -ResultSize Unlimited)) {
    $identity = [string]$group.PrimarySmtpAddress
    if ([string]::IsNullOrWhiteSpace($identity)) { throw 'Group missing primary SMTP address.' }
    $members = @(Get-DistributionGroupMember -Identity $identity -ResultSize Unlimited)
    if ($members.Count -eq 0) {
        [pscustomobject]@{
            GroupName = $group.DisplayName; GroupEmail = $identity; MemberName = $null
            MemberEmail = $null; RecipientType = $null; MembershipState = 'Empty'
        }
    } else {
        foreach ($member in $members) {
            [pscustomobject]@{
                GroupName = $group.DisplayName; GroupEmail = $identity; MemberName = $member.Name
                MemberEmail = [string]$member.PrimarySmtpAddress
                RecipientType = [string]$member.RecipientTypeDetails; MembershipState = 'DirectMember'
            }
        }
    }
})
if ($report.Count -eq 0) {
    Write-Warning 'No matching records. No report was written.'
    return
}
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
