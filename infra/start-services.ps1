# Builds TicketingSystem and runs its six services with their console logs saved to files, for Alloy to read.
# Start TicketingSystem's infrastructure (scripts/start-infra.ps1) first.
param([string]$Ticketing = (Join-Path (Split-Path (Split-Path $PSScriptRoot)) 'Fintech'))
. "$PSScriptRoot\common.ps1"

if (-not (Test-Path (Join-Path $Ticketing 'TicketingSystem.slnx'))) {
    throw "TicketingSystem not found at $Ticketing. Pass -Ticketing <path>."
}

dotnet build (Join-Path $Ticketing 'TicketingSystem.slnx') --nologo -v quiet
if ($LASTEXITCODE) { throw 'TicketingSystem did not build' }

$services = @(
    @{ Name = 'gateway'; Port = 5000; Project = 'src/Gateway' }
    @{ Name = 'event-catalog'; Port = 5002; Project = 'src/Services/EventCatalog' }
    @{ Name = 'booking'; Port = 5003; Project = 'src/Services/Booking' }
    @{ Name = 'payment'; Port = 5004; Project = 'src/Services/Payment' }
    @{ Name = 'notification'; Port = 5005; Project = 'src/Services/Notification' }
    @{ Name = 'fake-psp'; Port = 5006; Project = 'src/Services/FakePsp' }
)

foreach ($s in $services) {
    if (Test-Port $s.Port) { "$($s.Name) already running on port $($s.Port)"; continue }
    $process = Start-Process dotnet -ArgumentList 'run', '--no-build', '--project', $s.Project `
        -WorkingDirectory $Ticketing -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $ServiceLogDir "$($s.Name).log") `
        -RedirectStandardError (Join-Path $LogDir "$($s.Name).err.log")
    Set-Content (Join-Path $PidDir "$($s.Name).pid") $process.Id
}

foreach ($s in $services) { Wait-Port $s.Name $s.Port 120 }
