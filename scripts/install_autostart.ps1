param(
    [string]$TaskName = "Portfolio09-C-HTTP-Server",
    [int]$Port = 8090,
    [switch]$StartNow
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$StartScript = Join-Path $ProjectRoot "scripts\start_server.ps1"
$StartupDir = [Environment]::GetFolderPath("Startup")
$StartupFile = Join-Path $StartupDir "$TaskName.cmd"

if (-not (Test-Path $StartScript)) {
    throw "Start script was not found: $StartScript"
}

$arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$StartScript`" -Port $Port"
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $arguments -WorkingDirectory $ProjectRoot
$trigger = New-ScheduledTaskTrigger -AtLogOn
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -MultipleInstances IgnoreNew `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1)

try {
    Register-ScheduledTask `
        -TaskName $TaskName `
        -Action $action `
        -Trigger $trigger `
        -Principal $principal `
        -Settings $settings `
        -Description "Start the Portfolio09 C HTTP server on http://localhost:$Port at user logon." `
        -Force | Out-Null

    Write-Host "Autostart task registered: $TaskName"
}
catch {
    $startupCommand = "@echo off`r`nstart `"`" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$StartScript`" -Port $Port`r`n"
    Set-Content -LiteralPath $StartupFile -Value $startupCommand -Encoding ASCII
    Write-Host "Task Scheduler registration failed. Startup folder entry was created instead: $StartupFile"
}

if ($StartNow) {
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File $StartScript -Port $Port
}
