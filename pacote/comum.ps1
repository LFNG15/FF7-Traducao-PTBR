# Funcoes compartilhadas pelo instalador e pelo desinstalador.
$gameName = 'FINAL FANTASY VII Steam Edition'
$marker = 'ff7\workingdir\data\field\flevel.lgp'

function Find-Game {
    $cands = @()
    foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam') {
        try {
            $p = Get-ItemProperty -Path $k -ErrorAction Stop
            foreach ($v in 'SteamPath', 'InstallPath') { if ($p.$v) { $cands += $p.$v } }
        } catch {}
    }
    $libs = @()
    foreach ($s in $cands) {
        $libs += $s
        $vdf = Join-Path $s 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $libs += $m.Groups[1].Value.Replace('\\', '\')
            }
        }
    }
    foreach ($l in ($libs | Select-Object -Unique)) {
        $g = Join-Path $l "steamapps\common\$gameName"
        if (Test-Path (Join-Path $g $marker)) { return $g }
    }
    return $null
}

function Select-Game {
    $game = Find-Game
    if (-not $game) {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = "Selecione a pasta '$gameName' (onde fica o FFVII.exe)"
        if ($dlg.ShowDialog() -ne 'OK') { return $null }
        $game = $dlg.SelectedPath
    }
    if (-not (Test-Path (Join-Path $game $marker))) {
        Write-Host "Pasta invalida: $game" -ForegroundColor Red
        return $null
    }
    return $game
}

function Test-GameRunning {
    if (Get-Process -Name 'FFVII', 'FFVII_LAUNCHER', 'ff7_en' -ErrorAction SilentlyContinue) {
        Write-Host 'Feche o jogo antes de continuar.' -ForegroundColor Red
        return $true
    }
    return $false
}
