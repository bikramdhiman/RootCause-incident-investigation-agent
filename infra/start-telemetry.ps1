# Starts Prometheus, Alertmanager, Loki and Alloy. Safe to run twice.
# Jaeger is started by TicketingSystem's own scripts/start-infra.ps1.
. "$PSScriptRoot\common.ps1"

$env:ROOTCAUSE_LOG_GLOB = ($ServiceLogDir -replace '\\', '/') + '/*.log'

function Find-Exe($Folder, $Name) {
    $exe = Get-ChildItem (Join-Path $Infra $Folder) -Recurse -Filter $Name -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $exe) { throw "$Name is missing from .infra\$Folder. See docs/learning/02-telemetry.md." }
    $exe.FullName
}

# Arguments that hold a path are quoted: this folder's name has spaces in it.
Start-Background 'prometheus' 9090 (Find-Exe 'prometheus' 'prometheus.exe') @(
    "--config.file=`"$PSScriptRoot\prometheus.yml`"", '--web.listen-address=127.0.0.1:9090',
    "--storage.tsdb.path=`"$Infra\data\prometheus`"") $Infra
Start-Background 'alertmanager' 9093 (Find-Exe 'alertmanager' 'alertmanager.exe') @(
    "--config.file=`"$PSScriptRoot\alertmanager.yml`"", '--web.listen-address=127.0.0.1:9093',
    "--storage.path=`"$Infra\data\alertmanager`"", '--cluster.listen-address=') $Infra
Start-Background 'loki' 3100 (Find-Exe 'loki' 'loki-windows-amd64.exe') @(
    "-config.file=`"$PSScriptRoot\loki.yml`"") $Infra
Start-Background 'alloy' 12345 (Find-Exe 'alloy' 'alloy-windows-amd64.exe') @(
    'run', "`"$PSScriptRoot\config.alloy`"", '--server.http.listen-addr=127.0.0.1:12345',
    "--storage.path=`"$Infra\data\alloy`"", '--disable-reporting') $Infra

Wait-Port 'prometheus' 9090
Wait-Port 'alertmanager' 9093
Wait-Port 'loki' 3100
Wait-Port 'alloy' 12345
