# Instalador da traducao PT-BR de FINAL FANTASY VII (Steam).
# Aplica o patch sobre os arquivos do proprio jogo; nenhum arquivo do jogo
# vem no pacote.
param([string]$Pasta)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'comum.ps1')

Write-Host '=== Traducao PT-BR de FINAL FANTASY VII ===' -ForegroundColor Cyan
$game = if ($Pasta) { $Pasta } else { Select-Game }
if (-not $game) { Write-Host 'Instalacao cancelada.'; exit 1 }
Write-Host "Jogo encontrado em: $game"
if (Test-GameRunning) { exit 1 }

Write-Host 'Preparando o instalador...'
Add-Type -Path (Join-Path $here 'Ff7Patch.cs')
$patches = [Ff7Patch]::Load((Join-Path $here 'traducao.ptbr'))
$backup = Join-Path $game 'backup_traducao_ptbr'

# 1) Confere todos os arquivos antes de alterar qualquer um.
$plan = @()
foreach ($f in $patches) {
    $rel = $f.Rel.Replace('/', '\')
    $dst = Join-Path $game $rel
    $bak = Join-Path $backup $rel
    if (-not (Test-Path $dst)) { Write-Host "Arquivo nao encontrado: $rel" -ForegroundColor Red; exit 1 }
    $cur = [IO.File]::ReadAllBytes($dst)
    $sha = [Ff7Patch]::Sha1($cur)
    if ($sha -eq $f.DstSha) {
        Write-Host "  ja traduzido: $rel"
        continue
    }
    if ($sha -eq $f.SrcSha) {
        $plan += , @($f, $dst, $bak, $cur)
        continue
    }
    if (Test-Path $bak) {
        $old = [IO.File]::ReadAllBytes($bak)
        if ([Ff7Patch]::Sha1($old) -eq $f.SrcSha) {
            $plan += , @($f, $dst, $bak, $old)
            continue
        }
    }
    Write-Host ''
    Write-Host "O arquivo $rel nao e o original esperado." -ForegroundColor Red
    Write-Host 'Pode ser outra versao do jogo ou outro mod instalado.'
    Write-Host 'Na Steam: botao direito no jogo > Propriedades > Arquivos instalados >'
    Write-Host 'Verificar integridade dos arquivos. Depois rode o INSTALAR.bat de novo.'
    exit 1
}

# 2) Aplica.
foreach ($item in $plan) {
    $f, $dst, $bak, $src = $item
    $rel = $f.Rel.Replace('/', '\')
    Write-Host "  traduzindo: $rel"
    $out = [Ff7Patch]::Apply($f, $src)
    if ([Ff7Patch]::Sha1($out) -ne $f.DstSha) {
        Write-Host "Falha ao montar $rel. Nada foi alterado nesse arquivo." -ForegroundColor Red
        exit 1
    }
    if (-not (Test-Path $bak)) {
        New-Item -ItemType Directory -Force -Path (Split-Path $bak) | Out-Null
        [IO.File]::WriteAllBytes($bak, $src)
    }
    [IO.File]::WriteAllBytes($dst, $out)
}

Write-Host ''
Write-Host 'Pronto! Traducao instalada.' -ForegroundColor Green
Write-Host 'IMPORTANTE: no launcher do jogo, deixe o idioma em ENGLISH (o texto em ingles foi substituido pelo portugues).'
Write-Host "Os arquivos originais foram guardados em: $backup"
