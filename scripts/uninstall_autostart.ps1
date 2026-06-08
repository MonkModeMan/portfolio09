param(
    [string]$TaskName = "Portfolio09-C-HTTP-Server"
)

$ErrorActionPreference = "Stop"

$StartupDir = [Environment]::GetFolderPath("Startup")
$StartupFile = Join-Path $StartupDir "$TaskName.cmd"
$task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
$removed = $false

if ($null -ne $task) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    Write-Host "Autostart task removed: $TaskName"
    $removed = $true
}

if (Test-Path $StartupFile) {
    Remove-Item -LiteralPath $StartupFile -Force
    Write-Host "Startup folder entry removed: $StartupFile"
    $removed = $true
}

if (-not $removed) {
    Write-Host "Autostart setting was not found: $TaskName"
}
