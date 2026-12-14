# Shared by the start and stop scripts. Everything listens on 127.0.0.1 only.
$ErrorActionPreference = 'Stop'

$Root = Split-Path $PSScriptRoot
$Infra = Join-Path $Root '.infra'
$LogDir = Join-Path $Infra 'logs'
$ServiceLogDir = Join-Path $LogDir 'services'
$PidDir = Join-Path $Infra 'run'
New-Item -ItemType Directory -Force $LogDir, $ServiceLogDir, $PidDir | Out-Null

function Test-Port([int]$Port) {
    $client = New-Object Net.Sockets.TcpClient
    try { $client.Connect('127.0.0.1', $Port); return $true }
    catch { return $false }
    finally { $client.Close() }
}

# Starts a hidden process unless its port already answers, and remembers its id so we can stop it.
function Start-Background($Name, $Port, $Exe, $Arguments, $WorkingDirectory) {
    if (Test-Port $Port) { "$Name already running on port $Port"; return }
    $process = Start-Process -FilePath $Exe -ArgumentList $Arguments -WorkingDirectory $WorkingDirectory `
        -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $LogDir "$Name.out.log") `
        -RedirectStandardError (Join-Path $LogDir "$Name.err.log")
    Set-Content (Join-Path $PidDir "$Name.pid") $process.Id
}

function Wait-Port($Name, $Port, $Seconds = 60) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while (-not (Test-Port $Port) -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 1 }
    if (Test-Port $Port) { "${Name}: up on port $Port" } else { "${Name}: NOT UP, see $LogDir" }
}

# Stops only the processes these scripts started, with their children (dotnet run starts the service as one).
function Stop-Background([string[]]$Names) {
    foreach ($name in $Names) {
        $pidFile = Join-Path $PidDir "$name.pid"
        if (-not (Test-Path $pidFile)) { continue }
        $id = [int](Get-Content $pidFile)
        if (Get-Process -Id $id -ErrorAction SilentlyContinue) {
            cmd /c "taskkill /PID $id /T /F >nul 2>&1"
            "stopped $name"
        }
        Remove-Item $pidFile
    }
}
