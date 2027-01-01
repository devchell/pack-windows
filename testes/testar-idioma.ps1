# Testes do idioma. Sem janela e sem rodar nenhum script do pack.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar-idioma.ps1
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
$script:ok = 0; $script:falhas = @()
function Confere([string]$Nome, $Real, $Esperado) {
  if ("$Real" -ceq "$Esperado") { $script:ok++ } else { $script:falhas += "$Nome`n     esperado: $Esperado`n     veio:     $Real" }
}

Add-Type -Path (Join-Path $raiz 'src\app\Idioma.cs')
. (Join-Path $PSScriptRoot 'textos.ps1')

# Regras do tradutor, com um dicionário pequeno.
$t = "`t"
[Idioma]::Carregar((@(
  "# comentário", "",
  "Fechar${t}Close", "Nome${t}Name", "Risco: {0}${t}Risk: {0}", "Você escolheu: {0}${t}You picked: {0}",
  "Apagou {0} arquivos ({1}).${t}Deleted {0} files ({1}).", "{0} de {1}${t}{0} of {1}",
  "{0} {1} de {2}. {3}${t}{0} {1} of {2}. {3}", "{0}: {1}${t}{0}: {1}", "Erro: {0}${t}Error: {0}",
  "Tente de novo.${t}Try again.", "Fechar agora.${t}Close now.", "Apagando${t}Deleting", "Windows${t}="
) -join "`n"))

Confere 'em português o texto não muda' ([Idioma]::Tr('Fechar')) 'Fechar'
[Idioma]::Ingles = $true
Confere 'texto igual' ([Idioma]::Tr('Fechar')) 'Close'
Confere 'mantém os espaços' ([Idioma]::Tr('  Fechar ')) '  Close '
Confere 'modelo com valores' ([Idioma]::Tr('Apagou 3 arquivos (2 MB).')) 'Deleted 3 files (2 MB).'
Confere 'traduz o valor de dentro' ([Idioma]::Tr('Você escolheu: Fechar')) 'You picked: Close'
Confere 'linha por linha' ([Idioma]::Tr("Fechar`nRisco: Fechar")) "Close`nRisk: Close"
Confere 'colunas' ([Idioma]::Tr('   1  Fechar')) '   1  Close'
Confere 'frases juntas' ([Idioma]::Tr('Fechar agora. Tente de novo.')) 'Close now. Try again.'
Confere 'modelo curto com números' ([Idioma]::Tr('3 de 10')) '3 of 10'
Confere 'modelo curto não pega texto comum' ([Idioma]::Tr('Serviço de nuvem')) 'Serviço de nuvem'
Confere 'andamento composto' ([Idioma]::Tr('Apagando 3 de 10. arquivo.txt')) 'Deleting 3 of 10. arquivo.txt'
Confere 'o modelo mais específico ganha' ([Idioma]::Tr('Erro: Fechar')) 'Error: Close'
Confere 'igual marcado com =' ([Idioma]::Tr('Windows')) 'Windows'
Confere 'sem tradução fica como está' ([Idioma]::Tr('Texto desconhecido')) 'Texto desconhecido'
Confere 'vazio' ([Idioma]::Tr('')) ''
Confere 'nulo' ($null -eq [Idioma]::Tr([NullString]::Value)) 'True'

# O dicionário de verdade cobre tudo o que o programa mostra.
$arquivo = Join-Path $raiz 'src\app\idioma-en.txt'
$dic = New-Object 'Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
if (Test-Path $arquivo) {
  foreach ($linha in [IO.File]::ReadAllLines($arquivo)) {
    if (-not $linha -or $linha.StartsWith('#')) { continue }
    $p = $linha.Split("`t")
    if ($p.Count -eq 2) { $dic[$p[0]] = $p[1] } else { $script:falhas += "linha sem um TAB: $linha" }
  }
}
$faltam = @((Get-TextosPW $raiz) | Where-Object { -not $dic.ContainsKey($_) })
Confere 'textos sem tradução' $faltam.Count 0
if ($faltam.Count) { $faltam | Select-Object -First 5 | ForEach-Object { Write-Host "  falta: $_" } }
$ruins = @($dic.GetEnumerator() | Where-Object {
    $pt = $_.Key
    @([regex]::Matches($_.Value, '\{\d+\}') | Where-Object { -not $pt.Contains($_.Value) }).Count -gt 0 })
Confere 'traduções com valor que não existe no português' $ruins.Count 0
$ruins | Select-Object -First 5 | ForEach-Object { Write-Host "  ruim: $($_.Key)" }
Confere 'travessão na tradução' @($dic.Values | Where-Object { $_ -match '[\u2013\u2014]' }).Count 0

# Textos montados em tempo de execução, com o dicionário de verdade. Nada pode sobrar em português.
if (Test-Path $arquivo) {
  [Idioma]::Carregar([IO.File]::ReadAllText($arquivo))
  # Palavra sem acento passa pelo filtro de baixo, então estas conferem o texto exato.
  Confere 'etapa com o nome' ([Idioma]::Tr('Etapa 2 de 3: Escolher')) 'Step 2 of 3: Choose'
  Confere 'etapa de executar' ([Idioma]::Tr('Etapa 2 de 3: Executar')) 'Step 2 of 3: Run'
  Confere 'dica do tema' ([Idioma]::Tr('Tema: Claro. Clique para usar Escuro')) 'Theme: Light. Click to use Dark'
  Confere 'dica do tema do sistema' ([Idioma]::Tr('Tema: Sistema. Clique para usar Claro')) 'Theme: System. Click to use Light'
  $montados = @(
    '1 aparelho(s) com erro no Windows', '12 dias sem verificação de vírus', '1,2 GB de arquivos temporários antigos',
    '14 programas abrem com o Windows', '1 coisa pede atenção', '3 coisas pedem atenção', '8 núcleos, 16 threads', '8 e 16',
    'driver 31.0.15.1', '7,9 GB em uso', 'de 16 GB', 'Disco C:', '120 GB livres', 'Último em 12/03/2026.',
    'Último ponto de restauração há 12 dias', '16 GB a 3200 MHz. KF432C16', '931 GB, SSD NVMe, saudável',
    '931 GB, SATA, com aviso', '931 GB, USB, sem informação', '931 GB, SATA, com defeito', 'Unidade C:', '120 GB livres de 931 GB',
    'código 43 no Gerenciador de Dispositivos', 'Pack Windows, leitura de 12/03/2026 14:30',
    'Salvar em: C:\Users\x\Documents\PackWindows', '2 escondida(s) no Início.',
    'Pack Windows 1.2. Windows build 26300. O único download oficial é github.com/devchell/pack-windows. Ao abrir, o programa pergunta ao GitHub se saiu versão nova e só baixa se você aceitar. Uso gratuito. A licença (Apache 2.0 com Commons Clause) não permite vender. Sem garantia.',
    'Pacote salvo em C:\x\pack.zip.', 'Pacote salvo em C:\x\pack.zip. 3 arquivo(s) estavam em uso e ficaram de fora.',
    'Não deu para salvar o pacote: boom', 'Menu aberto, selecionado', 'Analisando o PC, só leitura. 00:05',
    'Criando o ponto de restauração. 00:05', 'Baixando a versão nova. 00:05', 'Atualizado em 12/03/2026 às 14:30',
    'Posição 2 na fila', 'Ainda trabalhando. Último sinal há 12 s.', 'Sem novidade há 5 min. Pode deixar rodando.',
    'Sem sinal novo há 5 min. Isso é comum, pode deixar rodando.',
    'Nenhum sinal há 15 min. Ainda pode ser normal: espere mais um pouco e não feche a janela.',
    'Reparo inteiro: cerca de 40%', 'Você escolheu: Sim', 'Efeitos: completos', 'Efeitos: auto',
    'Seu PC dá conta, então ficaram completos. Clique para trocar.', 'Escolhido por você. Clique para trocar.',
    "Esta tela parou por um erro. Reinicie o PC e tente de novo.`nDetalhe técnico (PW-APP): boom",
    'Algo falhou. Tente de novo; se repetir, reinicie o PC. Detalhe técnico (PW-APP): boom',
    'Não consegui abrir: boom', 'Não consegui reiniciar: boom',
    'Não deu para atualizar. Você continua na versão atual. Baixe a nova em github.com/devchell/pack-windows/releases. Detalhe técnico (PW-APP): boom',
    'Saiu a versão 1.2.1. Atualizar agora?', 'Efeitos: completos. Seu PC dá conta, então ficaram completos.'
  )
  # As frases longas saem do próprio código, para o teste não ficar diferente do programa.
  $atividade = [IO.File]::ReadAllText((Join-Path $raiz 'src\app\Atividade.cs'))
  $m = [regex]::Match($atividade, 'frase = "Nenhum sinal há " \+ minutos \+ "( min, parece[^"]*)"')
  $montados += 'Nenhum sinal há 45' + $m.Groups[1].Value
  foreach ($f in [regex]::Matches([IO.File]::ReadAllText((Join-Path $raiz 'src\app\Efeitos.cs')), 'motivos\.Add\("([^"]+)"\)')) {
    $en1 = [Idioma]::Tr($f.Groups[1].Value)
    $montados += "Ficaram leves porque $en1 and $en1. Clique para trocar."
    $montados += "Efeitos: auto. Ficaram leves porque $en1."
    $montados += $f.Groups[1].Value
  }
  $portugues = '[ãõçáéíóúâêôàÁÉÍÓÚÂÊÔÃÕÇ]|\b(de|com|para|uso|livres|sem|porque|ficaram|aparelho|coisas?|dias|programas|leitura|fila|menu aberto|driver de|cerca|sinal|Disco|Unidade|Efeitos|Reparo|Salvar|Pacote)\b'
  foreach ($pt in $montados) {
    $en = [Idioma]::Tr($pt)
    $limpo = $en -replace 'github\.com\S*', ''
    Confere "montado: $pt" ([bool]($en -ceq $pt -or $limpo -match $portugues) -and $pt -notmatch '^driver ') 'False'
    if ($en -cne $pt -and $limpo -match $portugues) { Write-Host "  sobrou: $en" }
  }
}

# Palavras que a pessoa digita: a lógica só entende português.
[Idioma]::Ingles = $true
foreach ($par in @(@('RESTART','REINICIAR'), @(' restart ','REINICIAR'), @('today','hoje'), @('Today 14:30','hoje 14:30'), @('yesterday 9h','ontem 9h'), @('n','n'), @('25/12','25/12'), @('restart now','restart now'), @('todayx','todayx'), @('C:\today\x.exe','C:\today\x.exe'))) {
    Confere "digitado em inglês: $($par[0])" ([Idioma]::Digitado($par[0])) $par[1]
}
[Idioma]::Ingles = $false
Confere 'em português nada muda' ([Idioma]::Digitado('restart')) 'restart'

Write-Host ''
$script:falhas | ForEach-Object { Write-Host "FALHOU: $_" }
Write-Host "Passaram: $($script:ok). Falharam: $($script:falhas.Count)."
if ($script:falhas.Count) { exit 1 }
