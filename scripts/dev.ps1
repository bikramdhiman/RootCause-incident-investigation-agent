# Everyday commands. There is no make on this laptop, so this stands in for a Makefile.
#   ./scripts/dev.ps1 test     run the tests
#   ./scripts/dev.ps1 lint     check style
#   ./scripts/dev.ps1 format   fix style
#   ./scripts/dev.ps1 check    lint + tests (what CI runs)
param([Parameter(Mandatory)][ValidateSet('test', 'lint', 'format', 'check')][string]$Task)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

function Invoke-Uv { python -m uv @args; if ($LASTEXITCODE) { exit $LASTEXITCODE } }

switch ($Task) {
    'test'   { Invoke-Uv run pytest }
    'lint'   { Invoke-Uv run ruff check .; Invoke-Uv run ruff format --check . }
    'format' { Invoke-Uv run ruff check --fix .; Invoke-Uv run ruff format . }
    'check'  { Invoke-Uv run ruff check .; Invoke-Uv run ruff format --check .; Invoke-Uv run pytest }
}
