$ErrorActionPreference = 'Stop'
$taskNames = [ordered]@{
    'الأكواد وصفحات الويب' = 'Code and Web Pages'
    'الجداول والبيانات' = 'Spreadsheets and Data'
    'السيرة الذاتية والتقديم' = 'CVs and Applications'
    'الشهادات' = 'Certificates'
    'الصوت والفيديو' = 'Audio and Video'
    'الصور والتصميمات' = 'Images and Designs'
    'المستندات' = 'Documents'
    'الملفات المضغوطة' = 'Archives'
    'ملفات أخرى' = 'Other Files'
    'ملفات تثبيت البرامج' = 'Software Installers'
}
$taskRoots = @([Environment]::GetFolderPath('Desktop'), (Join-Path $env:USERPROFILE 'Downloads'))
$taskPlan = @()
foreach ($taskRoot in $taskRoots) {
    foreach ($taskName in $taskNames.Keys) {
        $taskSource = Join-Path $taskRoot $taskName
        if (-not (Test-Path -LiteralPath $taskSource)) { continue }
        $taskDestination = Join-Path $taskRoot $taskNames[$taskName]
        if (Test-Path -LiteralPath $taskDestination) { throw "Destination already exists: $taskDestination" }
        $taskItems = @(Get-ChildItem -LiteralPath $taskSource -File -Recurse -Force | ForEach-Object { [pscustomobject]@{ Relative=$_.FullName.Substring($taskSource.Length); Bytes=$_.Length } })
        $taskPlan += [pscustomobject]@{ Source=$taskSource; Destination=$taskDestination; Files=$taskItems }
    }
}
$taskPlan | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'folder-renames-2026-11-13.json') -Encoding UTF8
foreach ($taskEntry in $taskPlan) {
    Rename-Item -LiteralPath $taskEntry.Source -NewName (Split-Path -Leaf $taskEntry.Destination)
    foreach ($taskFile in $taskEntry.Files) {
        $taskNewFile = Get-Item -LiteralPath ($taskEntry.Destination + $taskFile.Relative)
        if ($taskNewFile.Length -ne $taskFile.Bytes) { throw 'File verification failed' }
    }
    if (Test-Path -LiteralPath $taskEntry.Source) { throw 'Old folder still exists' }
}
$taskLogPath = Join-Path $PSScriptRoot 'file-organization-2026-11-13.csv'
$taskLog = Import-Csv -LiteralPath $taskLogPath -Encoding UTF8
foreach ($taskRow in $taskLog) {
    foreach ($taskEntry in $taskPlan) {
        if ($taskRow.Destination.StartsWith($taskEntry.Source + '\', [StringComparison]::OrdinalIgnoreCase)) {
            $taskRow.Destination = $taskEntry.Destination + $taskRow.Destination.Substring($taskEntry.Source.Length)
            $taskRow.Category = Split-Path -Leaf $taskEntry.Destination
            break
        }
    }
}
$taskLog | Export-Csv -LiteralPath $taskLogPath -NoTypeInformation -Encoding UTF8
$taskOrganizerPath = Join-Path $PSScriptRoot 'organize-files.ps1'
$taskOrganizer = Get-Content -LiteralPath $taskOrganizerPath -Raw -Encoding UTF8
foreach ($taskName in $taskNames.Keys) { $taskOrganizer = $taskOrganizer.Replace("'$taskName'", "'$($taskNames[$taskName])'") }
Set-Content -LiteralPath $taskOrganizerPath -Value $taskOrganizer -Encoding UTF8
Write-Output "Renamed and verified $($taskPlan.Count) folders."
$taskPlan | Select-Object Source,Destination | ConvertTo-Json
