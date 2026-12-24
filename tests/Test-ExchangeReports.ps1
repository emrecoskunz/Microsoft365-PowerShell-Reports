# Synthetic test fixtures; never connect to a tenant.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
# Brackets exercise literal path handling even on a plain CI runner.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('report [test] ' + [Guid]::NewGuid().ToString())
$null = New-Item -ItemType Directory -Path $tmp
function Assert-That([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}
function Get-DistributionGroup {
    param([string]$ResultSize)
    if ($ResultSize -ne 'Unlimited') { throw 'Expected unlimited groups' }
    [pscustomobject]@{DisplayName='Restricted';PrimarySmtpAddress='restricted@example.com';RequireSenderAuthenticationEnabled=$true}
    [pscustomobject]@{DisplayName='External';PrimarySmtpAddress='external@example.com';RequireSenderAuthenticationEnabled=$false}
    [pscustomobject]@{DisplayName='Unknown';PrimarySmtpAddress='unknown@example.com';RequireSenderAuthenticationEnabled=$null}
}
function Get-DistributionGroupMember {
    param([string]$Identity,[string]$ResultSize)
    if ($ResultSize -ne 'Unlimited') { throw 'Expected unlimited members' }
    if ($Identity -eq 'restricted@example.com') {
        [pscustomobject]@{Name='Synthetic member';PrimarySmtpAddress='member@example.com';RecipientTypeDetails='UserMailbox'}
    }
}
$domainScenario = 'normal'
function Get-AcceptedDomain {
    param([string]$ResultSize)
    if ($domainScenario -eq 'noDomains') { return }
    [pscustomobject]@{DomainName='example.com'}
    [pscustomobject]@{DomainName='example.net'}
    if ($domainScenario -eq 'noMailboxes') { return }
    # Exchange Online returns at most 1,000 rows unless Unlimited is requested.
    $additionalCount = if ($ResultSize -eq 'Unlimited') { 1000 } else { 998 }
    for ($index = 1; $index -le $additionalCount; $index++) {
        [pscustomobject]@{DomainName=('fixture-{0:D4}.example.org' -f $index)}
    }
}
function Get-EXOMailbox {
    param([string]$ResultSize,[string[]]$Properties)
    if ($ResultSize -eq 'Unlimited' -and -not $Properties) {
        [pscustomobject]@{DisplayName='@synthetic'; PrimarySmtpAddress='mailbox@example.com'}
        return
    }
    if ($ResultSize -ne 'Unlimited' -or $Properties -notcontains 'UserPrincipalName') { throw 'Expected required mailbox properties' }
    if ($domainScenario -eq 'noDomains') { throw 'Mailbox query with no accepted domains' }
    if ($domainScenario -eq 'noMailboxes') { return }
    [pscustomobject]@{UserPrincipalName='first@EXAMPLE.COM'}
    [pscustomobject]@{UserPrincipalName='child@sub.example.com'}
    [pscustomobject]@{UserPrincipalName='second@notexample.com'}
    [pscustomobject]@{UserPrincipalName='third@FIXTURE-0999.EXAMPLE.ORG'}
}
function Get-EXOMailboxStatistics {
    param([string]$PrimarySmtpAddress)
    if ($PrimarySmtpAddress -ne 'mailbox@example.com') { throw 'Unexpected mailbox identity' }
    [pscustomobject]@{ItemCount=17; TotalItemSize='1 MB (1048576 bytes)'}
}
try {
    $storage = Join-Path $tmp 'storage.csv'
    & (Join-Path $root 'Mailbox-storage-usage.ps1') -OutputPath $storage
    $st = @(Import-Csv -LiteralPath $storage)
    Assert-That ($st.Count -eq 1) 'Expected one mailbox statistics record'
    Assert-That ($st[0].DisplayName -ceq "'@synthetic") 'Storage report must escape formula-like names'
    Assert-That ($st[0].ItemCount -eq '17') 'Storage item count missing'
    $missingStats = Join-Path $tmp 'missingstats.csv'
    # Replace the stand-in rather than rely on script-scoped state across script invocations.
    function Get-EXOMailboxStatistics {
        param([string]$PrimarySmtpAddress)
        if ($PrimarySmtpAddress -ne 'mailbox@example.com') { throw 'Unexpected mailbox identity' }
        # No statistics records returned.
        return
    }
    $failed = $false
    try { & (Join-Path $root 'Mailbox-storage-usage.ps1') -OutputPath $missingStats } catch { $failed = $_.Exception.Message -match 'exactly one mailbox statistics' }
    Assert-That ($failed -and -not (Test-Path -LiteralPath $missingStats)) 'Missing statistics must fail without writing a partial report'
    $sender = Join-Path $tmp 'sender.csv'
    & (Join-Path $root 'Allow-Disallow-External-Senders.ps1') -OutputPath $sender -Mode All
    $s = @(Import-Csv -LiteralPath $sender)
    Assert-That ($s.Count -eq 3) 'All mode must preserve all three states'
    Assert-That (($s | Where-Object DisplayName -eq 'Unknown').SenderAuthenticationState -eq 'Unknown') 'Missing value must not be interpreted as external allowed'
    $only = Join-Path $tmp 'restricted.csv'
    & (Join-Path $root 'Allow-Disallow-External-Senders.ps1') -OutputPath $only
    Assert-That (@(Import-Csv -LiteralPath $only).Count -eq 1) 'Default mode must preserve restricted filtering'
    $domain = Join-Path $tmp 'domains.csv'
    & (Join-Path $root 'Domain-User-Counts-Report.ps1') -OutputPath $domain
    $d = @(Import-Csv -LiteralPath $domain)
    Assert-That ($d.Count -eq 1002) 'All 1,002 accepted domains must appear, including rows past the default limit'
    Assert-That (($d | Where-Object DomainName -eq 'example.com').MailboxUpnCount -eq '1') 'Domain suffix must match exactly and case-insensitively'
    Assert-That (($d | Where-Object DomainName -eq 'example.net').MailboxUpnCount -eq '0') 'Zero counts must be preserved'
    Assert-That (($d | Where-Object DomainName -eq 'fixture-0999.example.org').MailboxUpnCount -eq '1') 'Domains past the default limit must retain mailbox counts'
    Assert-That (($d | Where-Object DomainName -eq 'fixture-1000.example.org').MailboxUpnCount -eq '0') 'Domains past the default limit must retain zero counts'
    $domainScript = Join-Path $root 'Domain-User-Counts-Report.ps1'
    $domainScenario = 'noMailboxes'
    $zeroPath = Join-Path $tmp 'no-mailboxes.csv'
    & $domainScript -OutputPath $zeroPath
    $zeroRows = @(Import-Csv -LiteralPath $zeroPath)
    Assert-That (($zeroRows.DomainName -join ',') -eq 'example.com,example.net') 'Keep every domain when no mailboxes are returned'
    Assert-That (($zeroRows.MailboxUpnCount -join ',') -eq '0,0') 'Empty mailbox results must retain explicit zero counts'
    $domainScenario = 'noDomains'
    $emptyPath = Join-Path $tmp 'no-domains.csv'
    & $domainScript -OutputPath $emptyPath -WarningVariable warnings -WarningAction SilentlyContinue
    Assert-That ($warnings.Count -eq 1 -and $warnings[0].Message -like '*no accepted domains*') 'Explain why the mailbox query was skipped'
    Assert-That (-not (Test-Path -LiteralPath $emptyPath)) 'Do not write a CSV when no accepted domains are returned'
    $domainScenario = 'normal'
    $members = Join-Path $tmp 'members.csv'
    & (Join-Path $root 'Members-in-the-group.ps1') -OutputPath $members
    $m = @(Import-Csv -LiteralPath $members)
    Assert-That ($m.Count -eq 3) 'Empty groups must be visible'
    Assert-That (@($m | Where-Object MembershipState -eq 'Empty').Count -eq 2) 'Expected two empty groups'
    $blocked = $false
    try { & (Join-Path $root 'Members-in-the-group.ps1') -OutputPath $members } catch { $blocked = $_.Exception.Message -match 'already exists' }
    Assert-That $blocked 'Existing report must not be overwritten'
    Write-Host 'PASS: synthetic Exchange reporting behavior'
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
