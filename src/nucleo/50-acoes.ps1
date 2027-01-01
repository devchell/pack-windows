# Catálogo fechado: só existe a ação escrita aqui. O diário guarda o Id e o alvo, nunca um comando.
function Register-AcaoPW([hashtable]$Acao) {
  $campos = @('Id', 'Titulo', 'Faz', 'Impacto', 'Pros', 'Contras', 'Risco', 'Volta', 'AntesValido')
  # Com Resolver ou Ler, o lugar do valor só é conhecido na hora, a partir do alvo.
  if (-not $Acao.ContainsKey('Resolver') -and -not $Acao.ContainsKey('Ler')) { $campos += 'Caminho', 'Nome', 'Tipo', 'Novo' }
  foreach ($c in $campos) { if (-not $Acao.ContainsKey($c)) { throw "Ação sem o campo $c." } }
  foreach ($c in 'Caminho', 'Nome', 'Tipo', 'Novo', 'Resolver', 'Ler', 'Escrever', 'NovoDe', 'JaEsta', 'PorUsuario', 'Alvo') {
    if (-not $Acao.ContainsKey($c)) { $Acao[$c] = $null }
  }
  $PW.Catalogo[$Acao.Id] = [pscustomobject]$Acao
}
# Devolve uma cópia da ação já apontada para o alvo. O alvo passa por validação própria de cada ação.
function Get-AcaoPW([string]$Id, [string]$Alvo = '') {
  $a = $PW.Catalogo[$Id]
  if (-not $a) { return $null }
  $a = $a.PSObject.Copy()
  if (-not $a.Resolver) {
    if ($Alvo) { throw 'O alvo desta alteração não é válido. Não mexi em nada.' }
    return $a
  }
  $r = & $a.Resolver $Alvo
  if (-not $r) { throw 'O alvo desta alteração não é válido. Não mexi em nada.' }
  $a.Alvo = $Alvo
  foreach ($k in $r.Keys) { $a.$k = $r[$k] }
  $a
}
function Get-EstadoAcaoPW($Acao) {
  $e = if ($Acao.Ler) { & $Acao.Ler $Acao } else { Get-RegistroPW $Acao.Caminho $Acao.Nome }
  # Binário vira texto hexadecimal: dá para comparar e para guardar no diário.
  if ($e.Valor -is [byte[]]) { $e = [pscustomobject]@{ Existe = $e.Existe; Valor = (@($e.Valor | ForEach-Object { $_.ToString('x2') }) -join ''); Tipo = $e.Tipo } }
  $e
}
function Test-EstadoAcaoPW($Acao, $Estado) {
  if (-not $Estado.Existe) { return [bool](& $Acao.AntesValido $Estado) }
  $Estado.Tipo -eq $Acao.Tipo -and [bool](& $Acao.AntesValido $Estado)
}
function Get-NovoAcaoPW($Acao, $Antes) { if ($Acao.NovoDe) { & $Acao.NovoDe $Antes } else { $Acao.Novo } }
function Test-JaEstaPW($Acao, $Estado) {
  if (-not $Estado.Existe -or $Estado.Tipo -ne $Acao.Tipo) { return $false }
  if ($Acao.JaEsta) { return [bool](& $Acao.JaEsta $Estado) }
  $Estado.Valor -eq (Get-NovoAcaoPW $Acao $Estado)
}
function Assert-UsuarioAcaoPW($Acao, [string]$Sid) {
  if (($Acao.Caminho -like 'HKCU:*' -or $Acao.PorUsuario) -and $Sid -and $Sid -ne (Get-SidPW)) {
    throw 'Esta opção vale por usuário, e a permissão de administrador veio de outra conta. Entre no Windows com a conta certa e tente de novo.'
  }
}
function Set-EstadoAcaoPW($Acao, $Estado) {
  if ($Acao.Escrever) { & $Acao.Escrever $Acao $Estado }
  elseif ($Estado.Existe) {
    $v = $Estado.Valor
    if ($Acao.Tipo -eq 'Binary') {
      $h = [string]$v
      $v = [byte[]]@(for ($i = 0; $i -lt $h.Length; $i += 2) { [Convert]::ToByte($h.Substring($i, 2), 16) })
    }
    if (-not (Test-Path -LiteralPath $Acao.Caminho)) { [void](New-Item -Path $Acao.Caminho -Force) }
    [void](New-ItemProperty -LiteralPath $Acao.Caminho -Name $Acao.Nome -Value $v -PropertyType $Acao.Tipo -Force)
  } elseif ((Get-RegistroPW $Acao.Caminho $Acao.Nome).Existe) {
    Remove-ItemProperty -LiteralPath $Acao.Caminho -Name $Acao.Nome
  }
  $c = Get-EstadoAcaoPW $Acao
  if ($c.Existe -ne $Estado.Existe -or ($Estado.Existe -and $c.Valor -ne $Estado.Valor)) { throw 'O Windows não guardou o valor.' }
}
function Invoke-AcaoPW([string]$Id, [string]$Sid, [string]$Alvo = '') {
  $a = Get-AcaoPW $Id $Alvo
  if (-not $a) { throw 'Ação fora do catálogo.' }
  Assert-UsuarioAcaoPW $a $Sid
  $antes = Get-EstadoAcaoPW $a
  if (Test-JaEstaPW $a $antes) { return 'ja-estava' }
  if (-not (Test-EstadoAcaoPW $a $antes)) { throw 'O valor atual não é um dos que eu conheço. Deixei como estava.' }
  $u = [guid]::NewGuid().ToString('N')
  $base = @{ uid = $u; acao = $Id; sid = Get-SidPW; antes = @{ existe = $antes.Existe; valor = $antes.Valor } }
  if ($Alvo) { $base.alvo = $Alvo }
  Add-DiarioPW ($base + @{ estado = 'inicio' })
  try { Set-EstadoAcaoPW $a ([pscustomobject]@{ Existe = $true; Valor = (Get-NovoAcaoPW $a $antes) }) }
  catch {
    $m = $_.Exception.Message
    try { Set-EstadoAcaoPW $a $antes; Add-DiarioPW @{ uid = $u; acao = $Id; estado = 'desfeito' } }
    catch { throw "A alteração falhou e a volta automática também. Confira no Windows. Detalhe: $m" }
    throw "A alteração falhou e já voltei ao valor anterior. Detalhe: $m"
  }
  Add-DiarioPW @{ uid = $u; acao = $Id; estado = 'feito' }
  'feito'
}
function Get-AcoesAbertasPW {
  $todas = @(Get-DiarioPW | Where-Object { $_.uid })
  $fechadas = @($todas | Where-Object { $_.estado -eq 'desfeito' } | ForEach-Object { $_.uid })
  $abertas = @($todas | Where-Object { $_.estado -eq 'inicio' -and $fechadas -notcontains $_.uid })
  [array]::Reverse($abertas); $abertas
}
# O título de um registro do diário, com o alvo já resolvido quando existe.
function Get-TituloAcaoPW($Registro) {
  $a = $null
  try { $a = Get-AcaoPW ([string]$Registro.acao) ([string]$Registro.alvo) } catch { $a = $PW.Catalogo[[string]$Registro.acao] }
  if ($a) { $a.Titulo } else { 'Alteração de uma versão mais nova do pack' }
}
function Undo-AcaoPW($Registro, [string]$Sid) {
  $a = Get-AcaoPW ([string]$Registro.acao) ([string]$Registro.alvo)
  if (-not $a) { throw 'Esta alteração foi feita por uma versão mais nova do pack. Baixe a versão atual para desfazer.' }
  Assert-UsuarioAcaoPW $a $Sid
  if (($a.Caminho -like 'HKCU:*' -or $a.PorUsuario) -and $Registro.sid -ne (Get-SidPW)) { throw 'Esta alteração foi feita em outra conta do Windows. Entre naquela conta para desfazer.' }
  $antes = [pscustomobject]@{ Existe = [bool]$Registro.antes.existe; Valor = $Registro.antes.valor; Tipo = $a.Tipo }
  if (-not (Test-EstadoAcaoPW $a $antes)) { throw 'O valor antigo anotado no diário não é válido para esta opção. Não mexi em nada.' }
  $agora = Get-EstadoAcaoPW $a
  $ehNovo = $agora.Existe -and $agora.Valor -eq (Get-NovoAcaoPW $a $antes)
  $ehAntigo = $agora.Existe -eq $antes.Existe -and (-not $antes.Existe -or $agora.Valor -eq $antes.Valor)
  if (-not $ehNovo -and -not $ehAntigo) { throw 'Outro programa mudou este valor depois. Não mexi em nada.' }
  if (-not $ehAntigo) { Set-EstadoAcaoPW $a $antes }
  Add-DiarioPW @{ uid = $Registro.uid; acao = $a.Id; estado = 'desfeito' }
}
