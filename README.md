# Tradução PT-BR — FINAL FANTASY VII (Steam)

Tradução de fã do **FINAL FANTASY VII** da Steam para o português do Brasil, feita pela [Lumen Connection](https://lumenconnection.com.br/mods).

**[⬇ Baixar a versão mais recente](https://github.com/LFNG15/FF7-Traducao-PTBR/releases/latest)**

## O que está traduzido

- **Diálogos:** 12.431 falas em todos os cenários do jogo (cidades, história, tutoriais e menus de escolha).
- **Menus:** Itens, Magia, Matéria, Equipar, Status, Config., Salvar etc.
- **Itens, magias, matérias e equipamentos:** nomes e descrições.
- **Batalha:** nomes de inimigos, ataques e mensagens.
- **Mapa-múndi:** todas as mensagens.

Os nomes de personagens e lugares (Cloud, Midgar, Junon…) foram mantidos. Alguns poucos nomes de ataques de inimigos ficaram em inglês porque não cabiam no espaço do arquivo de batalha.

## Instalação

1. Feche o jogo.
2. Baixe o `.zip` da [release mais recente](https://github.com/LFNG15/FF7-Traducao-PTBR/releases/latest) e extraia numa pasta qualquer.
3. Dê dois cliques em `INSTALAR.bat`. Ele encontra o jogo pela Steam e, se não encontrar, pede a pasta `FINAL FANTASY VII Steam Edition`.
4. No launcher do jogo, deixe o idioma em **ENGLISH**: o texto em inglês foi substituído pelo português.

Para desinstalar, rode `DESINSTALAR.bat` ou use **Verificar integridade dos arquivos** na Steam.

## Como funciona

O pacote **não contém arquivos do jogo**. O arquivo `traducao.ptbr` tem só as diferenças entre os arquivos originais e os traduzidos (cerca de 1 MB). O instalador:

1. Confere pelo SHA-1 que cada arquivo do jogo é o original esperado, antes de alterar qualquer um.
2. Guarda uma cópia dos originais em `backup_traducao_ptbr`, dentro da pasta do jogo.
3. Aplica o patch e confere que o resultado é idêntico, byte a byte, à versão testada.

Nos cenários do `flevel.lgp`, a diferença é calculada sobre o conteúdo descomprimido. O instalador descomprime o original, aplica o patch e comprime de novo com o mesmo algoritmo LZSS do build.

| Arquivo | O que tem |
| --- | --- |
| `pacote/instalar.ps1`, `INSTALAR.bat` | Instalador |
| `pacote/desinstalar.ps1`, `DESINSTALAR.bat` | Desinstalador |
| `pacote/Ff7Patch.cs` | Aplicador do patch: delta, LZSS e LGP |
| `tools/gerar_patch.py` | Gera o `traducao.ptbr` a partir dos arquivos originais e dos traduzidos |

Para gerar o patch: `python -I tools/gerar_patch.py PASTA_ORIGINAIS PASTA_TRADUZIDOS pacote/traducao.ptbr`.

## Aviso

Projeto de fã, sem afiliação com a Square Enix. FINAL FANTASY é marca registrada da Square Enix. Você precisa ter o jogo original da Steam.
