$ErrorActionPreference = 'Stop'

$work = 'D:\WEBSITE\cakardewa\public\index-repair-work.html'
$backup = 'D:\WEBSITE\cakardewa\public\index-repair-work-before-fix.html'

if (!(Test-Path -LiteralPath $work)) {
    throw 'Working copy not found. No changes made.'
}

if (!(Test-Path -LiteralPath $backup)) {
    throw 'Safety backup not found. No changes made.'
}

function Convert-CodePointString([int[]]$codes) {
    return (-join ($codes | ForEach-Object { [char]$_ }))
}

$html = [System.IO.File]::ReadAllText(
    $work,
    [System.Text.Encoding]::UTF8
)

$rules = @(
    @{ Bad = (Convert-CodePointString @(226,8364,8221)); Good = (Convert-CodePointString @(8212)) },
    @{ Bad = (Convert-CodePointString @(226,8364,8220)); Good = (Convert-CodePointString @(8211)) },
    @{ Bad = (Convert-CodePointString @(226,8364,8482)); Good = (Convert-CodePointString @(8217)) },
    @{ Bad = (Convert-CodePointString @(226,8364,339)); Good = (Convert-CodePointString @(8220)) },
    @{ Bad = (Convert-CodePointString @(226,8364,166)); Good = (Convert-CodePointString @(8230)) },
    @{ Bad = (Convert-CodePointString @(195,8212)); Good = (Convert-CodePointString @(215)) },
    @{ Bad = (Convert-CodePointString @(226,8224,732)); Good = (Convert-CodePointString @(8600)) },
    @{ Bad = (Convert-CodePointString @(226,8224,8212)); Good = (Convert-CodePointString @(8599)) },
    @{ Bad = (Convert-CodePointString @(226,8224,8216)); Good = (Convert-CodePointString @(8593)) }
)

foreach ($rule in $rules) {
    $html = $html.Replace(
        [string]$rule.Bad,
        [string]$rule.Good
    )
}

$badQuoteStart = Convert-CodePointString @(226,8364)
$quotePattern = [regex]::Escape(
    'pusatnya.' + $badQuoteStart
) + '.{0,3}(?=</p>)'

$html = [regex]::Replace(
    $html,
    $quotePattern,
    ('pusatnya.' + (Convert-CodePointString @(8221)))
)

$badPattern = (
    $rules | ForEach-Object {
        [regex]::Escape([string]$_.Bad)
    }
) -join '|'

$remaining = [regex]::Matches($html, $badPattern).Count
$remainingPrefix = [regex]::Matches(
    $html,
    [regex]::Escape($badQuoteStart)
).Count

if (($remaining -gt 0) -or ($remainingPrefix -gt 0)) {
    Write-Host 'STOP: suspicious text remains. File was not saved.' -ForegroundColor Red
    Write-Host "Remaining patterns: $remaining"
    Write-Host "Remaining prefixes: $remainingPrefix"
    return
}

if ($html -notmatch '50-wedding-songlist/Index_Songlist_50\.html') {
    throw 'Songlist link check failed. File was not saved.'
}

if ($html -notmatch 'mburLogPanel') {
    throw 'MBUR panel check failed. File was not saved.'
}

if ($html -notmatch 'mbur-log') {
    throw 'MBUR endpoint check failed. File was not saved.'
}

$utf8 = New-Object System.Text.UTF8Encoding($false)

[System.IO.File]::WriteAllText(
    $work,
    $html,
    $utf8
)

Write-Host 'WORKING COPY REPAIRED AND CHECKS PASSED' -ForegroundColor Green

Write-Host "`n--- Page title ---" -ForegroundColor Cyan
Select-String -Path $work -Pattern '<title>'

Write-Host "`n--- File details ---" -ForegroundColor Cyan
Get-Item -LiteralPath $work |
    Select-Object FullName, Length, LastWriteTime