# Stops what start-telemetry.ps1 and start-services.ps1 started. -Services or -Telemetry limits it to one.
param([switch]$Services, [switch]$Telemetry)
. "$PSScriptRoot\common.ps1"

$all = -not ($Services -or $Telemetry)
if ($all -or $Services) {
    Stop-Background 'gateway', 'event-catalog', 'booking', 'payment', 'notification', 'fake-psp'
}
if ($all -or $Telemetry) { Stop-Background 'alloy', 'loki', 'alertmanager', 'prometheus' }
