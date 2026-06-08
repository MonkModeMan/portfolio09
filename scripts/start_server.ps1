param(
    [int]$Port = 8090
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$ExePath = Join-Path $ProjectRoot "c_http_server.exe"
$SourcePath = Join-Path $ProjectRoot "src\server.c"

function Test-PortOpen {
    param(
        [string]$HostName,
        [int]$PortNumber
    )

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $connect = $client.BeginConnect($HostName, $PortNumber, $null, $null)
        if (-not $connect.AsyncWaitHandle.WaitOne(500, $false)) {
            return $false
        }
        $client.EndConnect($connect)
        return $true
    }
    catch {
        return $false
    }
    finally {
        $client.Close()
    }
}

Set-Location $ProjectRoot

if (Test-PortOpen -HostName "127.0.0.1" -PortNumber $Port) {
    Write-Host "C HTTP server is already running on http://localhost:$Port"
    exit 0
}

if (-not (Test-Path $ExePath)) {
    $gcc = Get-Command gcc -ErrorAction SilentlyContinue
    if ($null -eq $gcc) {
        throw "c_http_server.exe was not found and gcc is not available."
    }

    & $gcc.Source -Wall -Wextra -std=c11 -O2 -o $ExePath $SourcePath -lws2_32
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to build c_http_server.exe."
    }
}

$processInfo = New-Object System.Diagnostics.ProcessStartInfo
$processInfo.FileName = $ExePath
$processInfo.Arguments = "$Port"
$processInfo.WorkingDirectory = $ProjectRoot
$processInfo.UseShellExecute = $false
$processInfo.CreateNoWindow = $true

$process = [System.Diagnostics.Process]::Start($processInfo)
Start-Sleep -Milliseconds 500

if (-not (Test-PortOpen -HostName "127.0.0.1" -PortNumber $Port)) {
    throw "Failed to start C HTTP server on http://localhost:$Port"
}

Write-Host "C HTTP server started on http://localhost:$Port (PID: $($process.Id))"
