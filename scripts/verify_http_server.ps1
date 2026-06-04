param(
    [string]$HostName = "localhost",
    [int]$Port = 8090
)

$ErrorActionPreference = "Stop"
$BaseUrl = "http://${HostName}:$Port"

function Assert-True {
    param(
        [bool]$Condition,
        [string]$Message
    )

    if (-not $Condition) {
        throw "[NG] $Message"
    }

    Write-Host "[OK] $Message"
}

function Invoke-RawHttpRequest {
    param(
        [string]$RequestText
    )

    $client = New-Object System.Net.Sockets.TcpClient
    $client.Connect($HostName, $Port)

    try {
        $stream = $client.GetStream()
        $stream.ReadTimeout = 3000
        $bytes = [System.Text.Encoding]::ASCII.GetBytes($RequestText)
        $stream.Write($bytes, 0, $bytes.Length)

        $buffer = New-Object byte[] 4096
        $builder = New-Object System.Text.StringBuilder

        do {
            $count = $stream.Read($buffer, 0, $buffer.Length)
            if ($count -gt 0) {
                [void]$builder.Append([System.Text.Encoding]::UTF8.GetString($buffer, 0, $count))
            }
        } while ($count -gt 0)

        return $builder.ToString()
    }
    finally {
        $client.Close()
    }
}

function Get-StatusCodeOrError {
    param(
        [string]$Uri,
        [string]$Method = "GET"
    )

    try {
        $response = Invoke-WebRequest -Uri $Uri -Method $Method -UseBasicParsing
        return [int]$response.StatusCode
    }
    catch {
        return [int]$_.Exception.Response.StatusCode
    }
}

Write-Host "Verify C HTTP server: $BaseUrl"

$socketResult = Test-NetConnection -ComputerName $HostName -Port $Port -WarningAction SilentlyContinue
Assert-True $socketResult.TcpTestSucceeded "socket communication: TCP port $Port accepts connections"

$index = Invoke-WebRequest -Uri "$BaseUrl/" -UseBasicParsing
Assert-True ($index.StatusCode -eq 200) "static file: / returns 200"
Assert-True ($index.Content -like "*HTTP Server*") "static file: index.html content is returned"
Assert-True ($index.Headers["Content-Type"] -like "text/html*") "content type: HTML response has text/html"

$css = Invoke-WebRequest -Uri "$BaseUrl/style.css" -UseBasicParsing
Assert-True ($css.StatusCode -eq 200) "static file: /style.css returns 200"
Assert-True ($css.Content -like "*--accent*") "static file: style.css content is returned"
Assert-True ($css.Headers["Content-Type"] -like "text/css*") "content type: CSS response has text/css"

$query = Invoke-WebRequest -Uri "$BaseUrl/?from=test" -UseBasicParsing
Assert-True ($query.StatusCode -eq 200) "request parsing: query string is ignored and / maps to index.html"

$notFoundStatus = Get-StatusCodeOrError -Uri "$BaseUrl/not-found.html"
Assert-True ($notFoundStatus -eq 404) "status code: missing file returns 404"

$methodStatus = Get-StatusCodeOrError -Uri "$BaseUrl/" -Method "POST"
Assert-True ($methodStatus -eq 405) "status code: unsupported method POST returns 405"

$forbidden = Invoke-RawHttpRequest "GET /../README.md HTTP/1.1`r`nHost: localhost`r`n`r`n"
Assert-True ($forbidden.StartsWith("HTTP/1.1 403 Forbidden")) "status code: path traversal attempt returns 403"

$badRequest = Invoke-RawHttpRequest "INVALID_REQUEST`r`n`r`n"
Assert-True ($badRequest.StartsWith("HTTP/1.1 400 Bad Request")) "request parsing: malformed request returns 400"

Write-Host "All verification checks passed."
