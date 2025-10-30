<#
.DESCRIPTION
Scans listening TCP ports on the Windows host and selects unused host ports
to map to container ports 80 and 443. Writes `docker/docker-compose.yml`
from `docker/docker-compose.template.yml` with chosen ports.

.SYNOPSIS
.\find-unused-ports.ps1 [-HttpPref 80] [-HttpsPref 443] [-SearchMin 8000] [-SearchMax 9000] [-Run]

PARAMETER Run
If supplied, the script will run `docker compose -f docker/docker-compose.yml up -d` after generating the file.

NOTE: Requires PowerShell and Docker (with Compose). Run in the repository root via:
  cd path\to\localsendweb; .\scripts\find-unused-ports.ps1 -Run
#>

param(
    [int]$HttpPref = 80,
    [int]$HttpsPref = 443,
    [int]$SearchMin = 8000,
    [int]$SearchMax = 9000,
    [switch]$Run
)

function Get-ListeningPorts {
    $ports = @()
    if (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue) {
        try {
            $ports = Get-NetTCPConnection -State Listen -ErrorAction Stop | Select-Object -ExpandProperty LocalPort
        } catch {
            # fall back to netstat
            $ports = @()
        }
    }
    if (-not $ports -or $ports.Count -eq 0) {
        $netstat = & netstat -ano | Select-String "LISTENING" -ErrorAction SilentlyContinue
        foreach ($line in $netstat) {
            $parts = ($line -split '\s+') | Where-Object { $_ -ne '' }
            if ($parts.Count -ge 2) {
                $addr = $parts[1]
                if ($addr -match ":") {
                    $port = [int]($addr -split ':' | Select-Object -Last 1)
                    $ports += $port
                }
            }
        }
    }
    return ($ports | Where-Object { $_ -ne $null } | Sort-Object -Unique)
}

function Find-FreePort {
    param(
        [int]$preferred,
        [int[]]$used,
        [int]$min = 1024,
        [int]$max = 65535
    )
    if ($preferred -ge $min -and $preferred -le $max -and -not ($used -contains $preferred)) {
        return $preferred
    }
    # prefer searching upward from preferred
    for ($p = $preferred + 1; $p -le $max; $p++) {
        if (-not ($used -contains $p)) { return $p }
    }
    for ($p = $min; $p -le $max; $p++) {
        if (-not ($used -contains $p)) { return $p }
    }
    throw "No free port found in range $min-$max"
}

Write-Host "Scanning for listening TCP ports..."
$used = Get-ListeningPorts
Write-Host "Found listening ports:`n" ($used -join ', ')

$http = Find-FreePort -preferred $HttpPref -used $used -min 1 -max 65535
$used += $http
$https = Find-FreePort -preferred $HttpsPref -used $used -min 1 -max 65535

if ($http -eq $https) {
    $https = Find-FreePort -preferred ($HttpsPref + 1) -used ($used) -min 1 -max 65535
}

Write-Host "Selected mappings: host:$http -> container:80, host:$https -> container:443"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
$template = Join-Path $scriptRoot "..\docker\docker-compose.template.yml"
$out = Join-Path $scriptRoot "..\docker\docker-compose.yml"

if (-not (Test-Path $template)) {
    Write-Error "Template not found: $template"
    exit 2
}

$content = Get-Content $template -Raw
$content = $content -replace '\$\{HTTP_PORT\}',$http
$content = $content -replace '\$\{HTTPS_PORT\}',$https

Set-Content -Path $out -Value $content -Encoding UTF8
Write-Host "Wrote: $out"

if ($Run) {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Error "Docker CLI not found in PATH. Install Docker Desktop and ensure 'docker' is available."
        exit 3
    }
    Write-Host "Running docker compose -f $out up -d"
    docker compose -f $out up -d
}
