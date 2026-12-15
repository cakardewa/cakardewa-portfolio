$ErrorActionPreference = 'Stop'

$work = 'D:\WEBSITE\cakardewa\public\index-repair-work.html'
$backup = 'D:\WEBSITE\cakardewa\public\index-repair-work-before-fix.html'

if (!(Test-Path -LiteralPath $work)) {
    throw 'File kerja tidak ditemukan. Tidak ada perubahan.'
}

if (!(Test-Path -LiteralPath $backup)) {
    throw 'Backup kerja tidak ditemukan. Tidak ada perubahan.'
}

$html = [System.IO.File]::ReadAllText(
    $work,
    [System.Text.Encoding]::UTF8
)

$html = $html.Replace('â€”', '—')
$html = $html.Replace('â€“', '–')
$html = $html.Replace('â€™', '’')
$html = $html.Replace('â€œ', '“')
$html = $html.Replace('â€¦', '…')
$html = $html.Replace('Ã—', '×')
$html = $html.Replace('â†˜', '↘')
$html = $html.Replace('â†—', '↗')
$html = $html.Replace('â†‘', '↑')

$html = [regex]::Replace(
    $html,
    'â€(?:\u009D|\uFFFD)?(?=</p>)',
    '”'
)

$badPattern = 'â€”|â€“|â€™|â€œ|â€|â€¦|Ã—|â†.'

$remaining = [regex]::Matches($html, $badPattern)

if ($remaining.Count -gt 0) {
    Write-Host 'DIBATALKAN: masih ada karakter yang perlu diperiksa.' -ForegroundColor Red
    foreach ($m in $remaining) {
        $start = [Math]::Max(0, $m.Index - 25)
        $length = [Math]::Min(80, $html.Length - $start)
        Write-Host ($html.Substring($start, $length).Replace("`r", ' ').Replace("`n", ' '))
    }
    return
}

if ($html -notmatch '50-wedding-songlist/Index_Songlist_50\.html') {
    throw 'Link Songlist tidak terdeteksi. File tidak disimpan.'
}

if ($html -notmatch 'mburLogPanel') {
    throw 'Panel MBUR-Bot tidak terdeteksi. File tidak disimpan.'
}

if ($html -notmatch 'mbur-log') {
    throw 'Endpoint MBUR-Bot tidak terdeteksi. File tidak disimpan.'
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

[System.IO.File]::WriteAllText(
    $work,
    $html,
    $utf8NoBom
)

Write-Host 'PERBAIKAN SALINAN KERJA BERHASIL' -ForegroundColor Green
Write-Host "`n--- Judul halaman ---" -ForegroundColor Cyan
Select-String -Path $work -Pattern '<title>'

Write-Host "`n--- Pemeriksaan pola yang tersisa ---" -ForegroundColor Cyan
Select-String -Path $work -Pattern 'â€”|â€“|â€™|â€œ|â€|â€¦|Ã—|â†.' |
    Select-Object -First 10

Get-Item -LiteralPath $work |
    Select-Object FullName, Length, LastWriteTime