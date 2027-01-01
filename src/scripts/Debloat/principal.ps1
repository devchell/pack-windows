# Debloat: tira o que veio junto com o Windows e quase ninguém usa. Nada de serviço, atualização, Loja, Xbox ou Edge.
$olhar = 'Primeiro, olhe'
$tirar = 'Tirar ou desligar'
$script:Juntas = @('3','4','5')
$script:Itens = @(
  @{ Acoes = @('2', '3', '4', '5'); Id = '1'; Secao = $olhar; Titulo = 'Ver o que veio instalado e pode sair'
     Faz = 'Compara os seus aplicativos com a lista fechada do pack e mostra se sugestões, widgets e busca na internet estão ligados.'
     Impacto = 'Nenhum. Só lê.'
     Pros = 'Você vê tudo antes de decidir.'
     Contras = 'Programa de fabricante, como antivírus de teste, não entra. Esse você remove em Configurações, Aplicativos.'
     Risco = 'Nenhum. Não muda nada.'
     Volta = 'Não precisa.' }
  (New-ItemGrupoPW '2' 'debloat-app' $tirar)
  (New-ItemGrupoPW '3' 'debloat-sugestoes' $tirar)
  (New-ItemGrupoPW '4' "debloat-widgets-$($PW.Alvo)" $tirar)
  (New-ItemGrupoPW '5' 'debloat-busca' $tirar)
  (New-ItemDesfazerPW '6' $tirar)
)

# Só o que está na lista fechada, instalado nesta conta e que o Windows deixa remover.
function Select-RemoviveisPW($Pacotes) {
  $vistos = @{}
  foreach ($p in $Pacotes) {
    if ($p.NonRemovable -or $p.IsFramework -or $vistos[$p.PackageFamilyName]) { continue }
    $nome = Get-NomeAppPW $p.Name
    if (-not $nome -or -not (ConvertFrom-AlvoAppPW $p.PackageFamilyName)) { continue }
    $vistos[$p.PackageFamilyName] = $true
    [pscustomobject]@{ Nome = $nome; Alvo = [string]$p.PackageFamilyName }
  }
}
function Get-RemoviveisPW { @(Select-RemoviveisPW (Get-AppxPackage) | Sort-Object Nome) }

# Ajustes: Titulo, Opcao, Ligado (o Windows ainda mostra), $null quando não deu para ler
function Get-AvaliacaoDebloatPW($Apps, $Ajustes) {
  $n = @($Apps).Count
  if ($n) { New-ItemPW 1 'apps' "$(Get-QtdPW $n 'aplicativo que veio com o Windows pode' 'aplicativos que vieram com o Windows podem') sair" 'Você escolhe quais saem. Se usa algum, deixe.' @($Apps | ForEach-Object { $_.Nome }) }
  else { New-ItemPW 0 'apps-nada' 'Nenhum aplicativo da lista está na sua conta' }
  foreach ($a in $Ajustes) {
    if ($null -eq $a.Ligado) { New-ItemPW -1 "$($a.Codigo)-nao-lido" "Não consegui ler: $($a.Titulo)" }
    elseif ($a.Ligado) { New-ItemPW 1 "$($a.Codigo)-ligado" "$($a.Titulo): ligado" 'Dá para desligar nesta mesma página.' }
    else { New-ItemPW 0 "$($a.Codigo)-desligado" "$($a.Titulo): já desligado" }
  }
}
function Test-GrupoLigadoPW([string]$Grupo) {
  try { if (-not $PW.Grupos[$Grupo]) { throw 'grupo desconhecido' }; foreach ($id in $PW.Grupos[$Grupo].Ids) { $a = Get-AcaoPW $id; if (-not (Test-JaEstaPW $a (Get-EstadoAcaoPW $a))) { return $true } }; $false }
  catch { Write-LogPW "Debloat: não li $Grupo. $($_.Exception.Message)"; $null }
}
# Alguns Windows 11 recusam a regra dos Widgets (proteção do próprio Windows). Aí a chave fica com o usuário.
# Sem o pacote, o Windows 11 não tem Widgets nem a chave deles. Se a consulta falhar, considera que tem.
function Test-WidgetsExistemPW {
  if ($PW.Alvo -ne 'win11') { return $true }
  try { [bool]@(Get-AppxPackage -Name 'MicrosoftWindows.Client.WebExperience' -ErrorAction Stop).Count }
  catch { Write-LogPW "Debloat: não li o pacote dos Widgets. $($_.Exception.Message)"; $true }
}
function Test-WidgetsLigadoPW([string]$Grupo) {
  if (-not (Test-WidgetsExistemPW)) { return $false }
  $ligado = Test-GrupoLigadoPW $Grupo
  if ($ligado -and $PW.Alvo -eq 'win11') {
    $botao = Get-RegistroPW 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarDa'
    if ($botao.Existe -and $botao.Valor -eq 0) { return $false }
  }
  $ligado
}
function Invoke-WidgetsPW($Item, [string]$Sid) {
  if (-not (Test-WidgetsExistemPW)) { return New-ItemPW 0 'widgets-ausentes' 'Os Widgets não estão instalados neste PC' 'Não há o que desligar.' }
  $r = @(Invoke-GrupoPW $Item.Grupo $Sid)
  $r
  if ($PW.Alvo -ne 'win11' -or -not @($r | Where-Object { $_.Codigo -eq 'nao-mudou' }).Count) { return }
  Start-Process 'ms-settings:taskbar'
  New-ItemPW 1 'widgets-manual' 'Este Windows só deixa você desligar os Widgets' 'Abri as Configurações da barra de tarefas. Desligue a chave Widgets.'
}
function New-OutraContaPW { New-ItemPW -1 'outra-conta' 'A permissão de administrador veio de outra conta' 'A lista seria a dela, não a sua. Entre com uma conta de administrador e abra o pack de novo.' }

function Invoke-VerDebloatPW([string]$Sid) {
  if ($Sid -ne (Get-SidPW)) { return New-OutraContaPW }
  Show-TopoPW 3
  Write-PW '  Comparando os seus aplicativos com a lista do pack...' 'Fraco'
  $w = "debloat-widgets-$($PW.Alvo)"
  Get-AvaliacaoDebloatPW (Get-RemoviveisPW) @(
    @{ Codigo = 'sugestoes'; Titulo = 'Sugestões e aplicativos instalados sozinhos'; Opcao = 3; Ligado = Test-GrupoLigadoPW 'debloat-sugestoes' }
    @{ Codigo = 'widgets'; Titulo = $(if ($PW.Alvo -eq 'win11') { 'Widgets na barra de tarefas' } else { 'Notícias e Interesses na barra de tarefas' }); Opcao = 4; Ligado = Test-WidgetsLigadoPW $w }
    @{ Codigo = 'busca'; Titulo = 'Resultados da internet na busca'; Opcao = 5; Ligado = Test-GrupoLigadoPW 'debloat-busca' }
  )
}
function Invoke-RemoverAppsPW([string]$Sid) {
  if ($Sid -ne (Get-SidPW)) { return New-OutraContaPW }
  $L = @(Get-RemoviveisPW)
  if (-not $L.Count) { return New-ItemPW 0 'apps-nada' 'Nenhum aplicativo da lista está na sua conta' }
  Show-TopoPW 3
  Write-PW '  Vieram com o Windows e podem sair:'
  Write-PW ''
  for ($i = 0; $i -lt $L.Count; $i++) { Write-PW "   $("$($i + 1)".PadLeft(2))  $($L[$i].Nome)" }
  Write-PW '    0  Voltar'
  $e = ConvertTo-EscolhasPW (Read-RespostaPW 'Quais remover? Pode juntar, como 1,3 ou 2-5:') $L.Count
  if (-not $e.Count) { return }
  Write-PW ''
  foreach ($n in $e) { Write-PW "   $($L[$n - 1].Nome)" 'Destaque' }
  Write-ParagrafoPW 'O que eles guardaram neste PC sai junto e não volta.' 'Atencao' 2
  if (-not (Read-SimNaoPW "Remover $(Get-QtdPW $e.Count 'aplicativo' 'aplicativos') da sua conta?")) { return }
  Invoke-GrupoPW 'debloat-app' $Sid @($e | ForEach-Object { $L[$_ - 1].Alvo })
}

function Invoke-OpcaoPW($Item, [string]$Sid) {
  switch ($Item.Id) {
    '1' { Invoke-VerDebloatPW $Sid }
    '2' { Invoke-RemoverAppsPW $Sid }
    '4' { Invoke-WidgetsPW $Item $Sid }
    '6' { Invoke-DesfazerPW $Sid }
    default { Invoke-GrupoPW $Item.Grupo $Sid }
  }
}
function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Invoke-MenuPW $Pasta $Sid $false 'Nada sai sem você escolher. Loja, Xbox, Edge e atualizações ficam como estão.'
}
