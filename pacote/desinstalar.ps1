# Desinstalador da traducao PT-BR de FINAL FANTASY VII (Steam).
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'comum.ps1')

$game = Select-Game
if (-not $game) { Write-Host 'Cancelado.'; exit 1 }
if (Test-GameRunning) { exit 1 }
$backup = Join-Path $game 'backup_traducao_ptbr'
if (-not (Test-Path $backup)) { Write-Host 'Nenhum backup encontrado nessa pasta.' -ForegroundColor Red; exit 1 }
Get-ChildItem -Path $backup -Recurse -File | ForEach-Object {
    $rel = $_.FullName.Substring($backup.Length + 1)
    Copy-Item $_.FullName (Join-Path $game $rel) -Force
    Write-Host "  restaurado: $rel"
}
Write-Host 'Jogo restaurado para o original (ingles).' -ForegroundColor Green
