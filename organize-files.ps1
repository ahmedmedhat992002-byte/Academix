$ErrorActionPreference = 'Stop'
$taskRoots = @([Environment]::GetFolderPath('Desktop'), (Join-Path $env:USERPROFILE 'Downloads'))
$taskPlan = @()
foreach ($taskRoot in $taskRoots) {
    $taskResolvedRoot = [IO.Path]::GetFullPath($taskRoot).TrimEnd('\')
    foreach ($taskFile in Get-ChildItem -LiteralPath $taskRoot -File -Force) {
        if (($taskFile.Attributes -band [IO.FileAttributes]::Hidden) -or ($taskFile.Attributes -band [IO.FileAttributes]::System) -or ($null -ne $taskFile.LinkType) -or $taskFile.Name.StartsWith('~$') -or $taskFile.Extension -in @('.lnk','.url','.crdownload','.part','.tmp')) { continue }
        $taskCategory = switch -Regex ($taskFile.Name) {
            '(?i)(\bcv\b|_CV|CV\d|resume|cover.?letter|motivation.?letter)' { 'CVs and Applications'; break }
            '(?i)(Coursera|Certificate|^Cer-)' { 'Certificates'; break }
            default {
                switch ($taskFile.Extension.ToLowerInvariant()) {
                    { $_ -in '.png','.jpg','.jpeg','.gif','.webp','.svg','.bmp','.heic' } { 'Images and Designs'; break }
                    { $_ -in '.pdf','.doc','.docx','.txt','.rtf','.ppt','.pptx' } { 'Documents'; break }
                    { $_ -in '.xlsx','.xls','.csv','.tsv' } { 'Spreadsheets and Data'; break }
                    { $_ -in '.exe','.msi','.msix' } { 'Software Installers'; break }
                    { $_ -in '.zip','.rar','.7z','.tar','.gz' } { 'Archives'; break }
                    { $_ -in '.mp3','.wav','.mp4','.mkv','.mov' } { 'Audio and Video'; break }
                    { $_ -in '.html','.htm','.tsx','.jsx','.js','.ts','.css','.py' } { 'Code and Web Pages'; break }
                    default { 'Other Files' }
                }
            }
        }
        $taskDestination = Join-Path (Join-Path $taskRoot $taskCategory) $taskFile.Name
        $taskResolvedDestination = [IO.Path]::GetFullPath($taskDestination)
        if (-not $taskResolvedDestination.StartsWith($taskResolvedRoot + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Destination outside approved folder' }
        if (Test-Path -LiteralPath $taskDestination) { throw "Destination exists: $taskDestination" }
        $taskPlan += [pscustomobject]@{ Source=$taskFile.FullName; Destination=$taskDestination; Bytes=$taskFile.Length; Category=$taskCategory; Root=$taskRoot }
    }
}
$taskLog = 'C:\Users\ahmed\OneDrive\Desktop\a\file-organization-2026-11-13.csv'
$taskPlan | Export-Csv -LiteralPath $taskLog -NoTypeInformation -Encoding UTF8 -Append
foreach ($taskItem in $taskPlan) {
    $taskParent = Split-Path -Parent $taskItem.Destination
    if (-not (Test-Path -LiteralPath $taskParent)) { New-Item -ItemType Directory -Path $taskParent | Out-Null }
    $taskParentItem = Get-Item -LiteralPath $taskParent -Force
    if ($null -ne $taskParentItem.LinkType) { throw 'Destination is a reparse point' }
    Move-Item -LiteralPath $taskItem.Source -Destination $taskItem.Destination -ErrorAction Stop
}
$taskVerified = 0
foreach ($taskItem in $taskPlan) {
    if ((Test-Path -LiteralPath $taskItem.Source) -or -not (Test-Path -LiteralPath $taskItem.Destination)) { throw "Move verification failed: $($taskItem.Source)" }
    if ((Get-Item -LiteralPath $taskItem.Destination).Length -ne $taskItem.Bytes) { throw 'File size verification failed' }
    $taskVerified++
}
$taskPlan | Group-Object Root,Category | Select-Object Name,Count | ConvertTo-Json
Write-Output "Verified files: $taskVerified"


