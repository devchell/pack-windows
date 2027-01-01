# Paleta única. Toda cor vem acompanhada de uma palavra, então a tela funciona sem cor.
$script:Cores = @{
  Texto    = @('230;237;243', 'White')
  Fraco    = @('168;179;189', 'Gray')
  Destaque = @('86;194;206', 'Cyan')
  Bom      = @('123;196;127', 'Green')
  Atencao  = @('227;179;65', 'Yellow')
  Ruim     = @('255;138;128', 'Red')
}
$script:Largura = 78

function Initialize-TelaPW([string[]]$Etapas) {
  $PW.Etapas = $Etapas
  $PW.Vt = [bool]$Host.UI.SupportsVirtualTerminal -and -not $env:NO_COLOR -and -not [Console]::IsOutputRedirected
  try {
    $Host.UI.RawUI.WindowTitle = "Pack Windows: $($PW.Titulo)"
    $Host.UI.RawUI.BackgroundColor = 'Black'
    $Host.UI.RawUI.ForegroundColor = 'Gray'
  } catch { }
}

function Write-PW([string]$Texto = '', [string]$Cor = 'Texto', [switch]$MesmaLinha) {
  if ($env:NO_COLOR) { Write-Host $Texto -NoNewline:$MesmaLinha; return }
  if ($PW.Vt) { $e = [char]27; Write-Host "$e[38;2;$($Cores[$Cor][0])m$Texto$e[0m" -NoNewline:$MesmaLinha }
  else { Write-Host $Texto -ForegroundColor $Cores[$Cor][1] -NoNewline:$MesmaLinha }
}

function Split-LinhaPW([string]$Texto, [int]$Max) {
  $linha = ''
  foreach ($p in ($Texto -split '\s+')) {
    if ($linha -and ($linha.Length + 1 + $p.Length) -gt $Max) { $linha; $linha = $p }
    elseif ($linha) { $linha += " $p" } else { $linha = $p }
  }
  if ($linha) { $linha }
}

function Write-ParagrafoPW([string]$Texto, [string]$Cor = 'Texto', [int]$Recuo = 2) {
  foreach ($l in (Split-LinhaPW $Texto ($Largura - $Recuo))) { Write-PW ((' ' * $Recuo) + $l) $Cor }
}

function Write-CampoPW([string]$Rotulo, [string]$Texto, [string]$Cor = 'Texto', [int]$Recuo = 4) {
  $col = 16
  $i = 0
  foreach ($l in (Split-LinhaPW $Texto ($Largura - $Recuo - $col))) {
    Write-PW ((' ' * $Recuo) + $(if ($i -eq 0) { $Rotulo } else { '' }).PadRight($col)) 'Fraco' -MesmaLinha
    Write-PW $l $Cor
    $i++
  }
}

function Get-BarraPW([double]$Parte, [double]$Total, [int]$Tamanho = 28) {
  # 0.0 e 1.0: com inteiros o PowerShell arredonda e a barra só mostra vazio ou cheio.
  $f = if ($Total -gt 0) { [math]::Max(0.0, [math]::Min(1.0, $Parte / $Total)) } else { 0 }
  $n = [int][math]::Floor($f * $Tamanho)
  ([string][char]0x2588 * $n) + ([string][char]0x2591 * ($Tamanho - $n))
}

function Show-TopoPW([int]$Etapa = $PW.Etapa) {
  $PW.Etapa = $Etapa
  if (-not [Console]::IsOutputRedirected) { try { Clear-Host } catch { } }
  Write-PW ''
  $v = "versão $($PW.Versao)"
  Write-PW '  PACK WINDOWS' 'Destaque' -MesmaLinha
  Write-PW ($v.PadLeft($Largura - 14)) 'Fraco'
  Write-PW "  $($PW.Titulo)"
  Write-PW ('  ' + ([string][char]0x2500 * ($Largura - 2))) 'Fraco'
  if ($PW.Etapas.Count) {
    Write-PW "  Etapa $Etapa de $($PW.Etapas.Count)  " 'Fraco' -MesmaLinha
    Write-PW (Get-BarraPW $Etapa $PW.Etapas.Count) 'Destaque' -MesmaLinha
    Write-PW "  $($PW.Etapas[$Etapa - 1])"
  }
  Write-PW ''
}

function Write-AndamentoPW([int]$Feitos, [int]$Total, [string]$Texto, [string]$Rotulo = 'Teste') {
  # Uma linha só, redesenhada no lugar. Com a saída em arquivo, vira uma linha por passo.
  $t = "  $($Rotulo.PadRight(8)) $(Get-BarraPW $Feitos $Total)  $Feitos de $Total  $Texto"
  if ($t.Length -gt $Largura) { $t = $t.Substring(0, $Largura) }
  if ([Console]::IsOutputRedirected) { Write-PW $t 'Destaque' }
  else { Write-PW ("`r" + $t.PadRight($Largura)) 'Destaque' -MesmaLinha }
}

function Read-RespostaPW([string]$Pergunta) {
  Write-PW ''
  Write-PW "  $Pergunta " 'Destaque' -MesmaLinha
  if ($null -ne $PW.Entradas) {
    if ($PW.Entradas.Count -eq 0) { throw 'TESTE: acabaram as respostas da fila.' }
    $r = [string]$PW.Entradas.Dequeue(); Write-Host $r
  } else { $r = [string](Read-Host) }
  $r.Trim()
}

function Read-SimNaoPW([string]$Pergunta) {
  while ($true) {
    switch -Regex (Read-RespostaPW "$Pergunta (s/n)") {
      '^(s|sim|y|yes)$' { return $true }
      '^(n|nao|não|no|v|voltar)$' { return $false }
      default { Write-PW '  Responda s para sim ou n para não.' 'Atencao' }
    }
  }
}

function Wait-EnterPW([string]$Texto = 'Enter para voltar') { [void](Read-RespostaPW $Texto) }

function ConvertTo-EscolhasPW([string]$Texto, [int]$Max) {
  # Aceita "1", "1,3", "1 3", "2-4". Qualquer parte inválida devolve lista vazia.
  $saida = New-Object Collections.Generic.List[int]
  $t = $Texto -replace '\s*(-|a|até)\s*', '-'
  foreach ($p in ($t -split '[,;\s]+' | Where-Object { $_ })) {
    if ($p -notmatch '^(\d{1,3})(?:-(\d{1,3}))?$') { return , @() }
    $a = [int]$Matches[1]; $b = if ($Matches[2]) { [int]$Matches[2] } else { $a }
    if ($a -lt 1 -or $b -gt $Max -or $a -gt $b) { return , @() }
    foreach ($n in $a..$b) { if (-not $saida.Contains($n)) { $saida.Add($n) } }
  }
  , @($saida | Sort-Object)
}

# No console a ajuda abre com ?N; o programa troca esta função e a mostra no próprio bloco.
function Set-AjudaPW([int]$Numero, $Opcao) { }
# No console a lista vira um aviso; o programa troca esta função e desenha as caixas de marcar.
function Set-JuntaPW([string[]]$Numeros) { if ($Numeros.Count -gt 1) { Write-PW "  Pode juntar numa fila: $($Numeros -join ',')" 'Fraco' } }
# "2,5" vira fila só quando todos os números podem rodar juntos. A ordem é a da lista.
function Get-FilaPW([string]$Resposta, [string[]]$Juntas) {
  if ($Resposta -notmatch '^\s*\d{1,2}(\s*,\s*\d{1,2})+\s*$') { return }
  $pedidos = @($Resposta -split ',' | ForEach-Object { $_.Trim() })
  if (@($pedidos | Where-Object { $_ -notin $Juntas }).Count) { return }
  @($Juntas | Where-Object { $_ -in $pedidos })
}

function Show-OpcaoPW($Opcao) {
  Write-PW "  $($Opcao.Titulo)" 'Destaque'
  Write-PW ''
  Write-CampoPW 'O que faz' $Opcao.Faz
  Write-CampoPW 'Impacto' $Opcao.Impacto
  Write-CampoPW 'Prós' $Opcao.Pros
  Write-CampoPW 'Contras' $Opcao.Contras
  Write-CampoPW 'Risco' $Opcao.Risco
  Write-CampoPW 'Tem volta?' $Opcao.Volta
}

# No console o texto já avisa. O app troca esta função para mostrar o botão de reiniciar.
function Request-ReinicioPW {}

function Show-FalhaPW([string]$Titulo, [string]$Texto, [string]$Fazer) {
  Write-PW ''
  Write-PW "  $Titulo" 'Ruim'
  if ($Texto) { Write-ParagrafoPW $Texto }
  if ($Fazer) { Write-PW ''; Write-CampoPW 'O que fazer' $Fazer -Recuo 2 }
  Write-LogPW "FALHA: $Titulo | $Texto"
}
