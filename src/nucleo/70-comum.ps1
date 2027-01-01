# Peças usadas por mais de um script.
function Hide-NomePW([string]$Texto) {
  if (-not $PW.Conta) { return $Texto }
  $nome = Split-Path $PW.Conta -Leaf
  $Texto = $Texto -replace [regex]::Escape($PW.Conta), '%USERPROFILE%'
  foreach ($n in @($nome, $PW.NomeConta) | Where-Object { $_ -and $_.Length -ge 3 } | Select-Object -Unique) {
    # Nome genérico não identifica ninguém e é palavra comum nos textos: só some depois de uma barra.
    $antes = if ($n -match '^(admin|administrador|user|usuario|usuário|teste|windows|casa|home|game|gamer|jogo|rede|dns)$') { '(?<=\\)' } else { '(?<!\w)' }
    $Texto = $Texto -replace "$antes$([regex]::Escape($n))(?!\w)", '(usuário)'
  }
  $Texto
}

function New-ItemPW([int]$Nivel, [string]$Codigo, [string]$Titulo, [string]$Fazer = '', [string[]]$Detalhes = @()) {
  $d = @($Detalhes | Where-Object { $_ } | ForEach-Object { Hide-NomePW $_ })
  New-AchadoPW $Nivel $Codigo (Hide-NomePW $Titulo) $Fazer $d
}

function Show-EsperaPW([string]$Texto, [Diagnostics.Stopwatch]$Relogio, [int]$Pct = -1) {
  if ([Console]::IsOutputRedirected) { return }
  $tempo = '{0:00}:{1:00}' -f [math]::Floor($Relogio.Elapsed.TotalMinutes), $Relogio.Elapsed.Seconds
  $t = if ($Pct -ge 0) { "  $Texto  $(Get-BarraPW $Pct 100 20)  $Pct%  $tempo" } else { "  $Texto  Tempo: $tempo" }
  if ($t.Length -gt $Largura) { $t = $t.Substring(0, $Largura) }
  Write-PW ("`r" + $t.PadRight($Largura)) 'Destaque' -MesmaLinha
}

# No programa, a ponte troca por 'Clique em Parar'.
function Get-ComoPararPW { 'Aperte F' }

function Test-TeclaPararPW {
  if ([Console]::IsInputRedirected) { return $false }
  $x = $false
  while ([Console]::KeyAvailable) { if ([Console]::ReadKey($true).Key -eq 'F') { $x = $true } }
  $x
}

function Invoke-EsperandoPW([scriptblock]$Bloco, $Dado, [string]$Texto, [scriptblock]$AoParar) {
  # Roda o cmdlet ao lado para a tela continuar contando o tempo.
  $ps = [powershell]::Create(); $parado = $false
  try {
    [void]$ps.AddScript("param(`$Dado) `$ErrorActionPreference = 'Stop'; `$ProgressPreference = 'SilentlyContinue'; " + $Bloco.ToString()).AddArgument($Dado)
    $t = [Diagnostics.Stopwatch]::StartNew(); $h = $ps.BeginInvoke()
    while (-not $h.AsyncWaitHandle.WaitOne(500)) {
      Show-EsperaPW $Texto $t
      if ($AoParar -and -not $parado -and (Test-TeclaPararPW)) { $parado = $true; & $AoParar }
    }
    try { $r = @($ps.EndInvoke($h)) } catch { if (-not $parado) { throw $_.Exception.GetBaseException() }; $r = @() }
    [pscustomobject]@{ Saida = $r; Parado = $parado }
  } finally { Write-PW ''; $ps.Dispose() }
}

function Limit-ListaPW([string[]]$L, [int]$Max = 12) { $L | Select-Object -First $Max; if ($L.Count -gt $Max) { "e mais $($L.Count - $Max)" } }

function Get-ValoresPW([string]$Caminho) {
  $k = Get-Item -LiteralPath $Caminho -ErrorAction SilentlyContinue
  if ($k) { foreach ($n in $k.GetValueNames()) { [pscustomobject]@{ Nome = $n; Valor = $k.GetValue($n, '', 'DoNotExpandEnvironmentNames') } } }
}

function Expand-CaminhoPW([string]$T) {
  # Se outra conta aceitou o aviso de administrador, %APPDATA% apontaria para a pasta errada.
  if ($PW.Conta) {
    foreach ($x in @(@('%USERPROFILE%', ''), @('%APPDATA%', '\AppData\Roaming'), @('%LOCALAPPDATA%', '\AppData\Local'), @('%TEMP%', '\AppData\Local\Temp'), @('%TMP%', '\AppData\Local\Temp'))) { $T = $T -replace $x[0], ($PW.Conta + $x[1]).Replace('$', '$$') }
  }
  [Environment]::ExpandEnvironmentVariables($T)
}

function Test-ArquivoPW([string]$C) { try { [IO.File]::Exists($C) } catch { $false } }

function Get-ArquivoComandoPW([string]$Comando) {
  $w = $PW.Windows.Replace('$', '$$')
  $c = (Expand-CaminhoPW $Comando).Trim() -replace '^("?)\\\?\?\\', '$1' -replace '^("?)\\SystemRoot\\', "`$1$w\" -replace '^("?)System32\\', "`$1$w\System32\"
  $arq = ''; $arg = ''
  if ($c -match '^"([^"]+)"\s*(.*)$') { $arq = $Matches[1]; $arg = $Matches[2] }
  else {
    $p = $c -split ' '
    for ($i = 0; $i -lt $p.Count -and -not $arq; $i++) {
      $t = $p[0..$i] -join ' '
      if ($t -notmatch '^[A-Za-z]:\\|^\\\\') { break }
      foreach ($e in '', '.exe') { if (Test-ArquivoPW ($t + $e)) { $arq = $t + $e; $arg = ($p | Select-Object -Skip ($i + 1)) -join ' '; break } }
    }
    if (-not $arq) {
      if ($c -match '(?i)^(.+?\.(exe|com|bat|cmd|vbs|vbe|js|jse|wsf|hta|ps1|scr|dll|msc|lnk))(?=\s|,|$)\s*(.*)$') { $arq = $Matches[1]; $arg = $Matches[3] }
      else { $arq = $p[0]; $arg = ($p | Select-Object -Skip 1) -join ' ' }
    }
  }
  $arq = $arq.Trim()
  if ($arq -and $arq -notmatch '[\\/]') {
    foreach ($d in $PW.Sis, $PW.Windows, (Join-Path $PW.Sis 'WindowsPowerShell\v1.0'), (Join-Path $PW.Sis 'wbem')) { foreach ($e in '', '.exe') { $t = "$d\$arq$e"; if (Test-ArquivoPW $t) { return [pscustomobject]@{ Arquivo = $t; Argumentos = $arg } } } }
  }
  [pscustomobject]@{ Arquivo = $arq; Argumentos = $arg }
}

function Get-AssinaturaPW([string]$Arquivo) {
  if (-not $PW.Assinaturas) { $PW.Assinaturas = @{} }
  $k = $Arquivo.ToLower()
  if (-not $PW.Assinaturas.ContainsKey($k)) {
    $PW.Assinaturas[$k] = try {
      $s = Get-AuthenticodeSignature -LiteralPath $Arquivo -ErrorAction Stop
      $dono = if ($s.SignerCertificate) { $s.SignerCertificate.Subject } else { '' }
      [pscustomobject]@{ Estado = "$($s.Status)"; Microsoft = ("$($s.Status)" -eq 'Valid' -and $dono -match 'O=Microsoft Corporation') }
    } catch { [pscustomobject]@{ Estado = 'SemLeitura'; Microsoft = $false } }
  }
  $PW.Assinaturas[$k]
}

function Get-LugarPW([string]$Arquivo) {
  if ($Arquivo -match '(?i)\\AppData\\Local\\Temp\\|\\Windows\\Temp\\|\\\$Recycle\.Bin\\') { 'temp' }
  elseif ($Arquivo -match '(?i)\\AppData\\|\\Users\\Public\\|^[A-Z]:\\ProgramData\\|\\Downloads\\') { 'usuario' }
  elseif ($Arquivo -match ('(?i)^' + [regex]::Escape($PW.Windows) + '\\')) { 'windows' } else { 'outro' }
}

function Initialize-ContaPW([string]$Sid) {
  $PW.Windows = Split-Path $PW.Sis; $PW.Dados = [Environment]::GetFolderPath('CommonApplicationData'); $PW.Conta = $null; $PW.NomeConta = ''
  $p = [string](Get-RegistroPW "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$Sid" 'ProfileImagePath').Valor
  $p = $p -replace '^%SystemDrive%', (Split-Path $PW.Windows -Qualifier)
  if ($p -match '^[A-Za-z]:\\[^%]+$') { $PW.Conta = $p.TrimEnd('\') }
  try { $PW.NomeConta = ((New-Object Security.Principal.SecurityIdentifier $Sid).Translate([Security.Principal.NTAccount]).Value -split '\\')[-1] } catch { Write-LogPW 'Nome da conta não lido.' }
}

# Desfazer: mostra só o que o pack mudou e ainda não voltou.
function Invoke-DesfazerPW([string]$Sid) {
  Show-TopoPW 3
  $ab = @(Get-AcoesAbertasPW)
  if (-not $ab.Count) { Write-ParagrafoPW 'O pack não tem nenhuma alteração para desfazer neste PC.'; Wait-EnterPW; return }
  for ($i = 0; $i -lt $ab.Count; $i++) {
    Write-PW ("   {0,-2}  {1}  {2}" -f ($i + 1), ([datetime]$ab[$i].data).ToString('dd/MM HH:mm'), (Get-TituloAcaoPW $ab[$i]))
  }
  Write-PW '   0  Voltar'
  $r = Read-RespostaPW 'O que desfazer? Pode juntar, como 1,3:'
  $e = ConvertTo-EscolhasPW $r $ab.Count
  if (-not $e.Count) { return }
  if (-not (Read-SimNaoPW "Desfazer $(Get-QtdPW $e.Count 'alteração' 'alterações')?")) { return }
  foreach ($n in $e) {
    $nome = Get-TituloAcaoPW $ab[$n - 1]
    try { Undo-AcaoPW $ab[$n - 1] $Sid; Write-PW "  Desfeito: $nome" 'Bom' }
    catch { Write-PW "  Não foi desfeito: $nome" 'Ruim'; Write-ParagrafoPW $_.Exception.Message 'Texto' 4; Write-LogPW $_.Exception.Message }
  }
  Wait-EnterPW
}

function New-ItemDesfazerPW([string]$Id, [string]$Secao) {
  @{ Id = $Id; Titulo = 'Desfazer algo que o pack mudou'; Secao = $Secao; Direto = $true; Desfazer = $true }
}

# Aplica um grupo do catálogo: confere o que já está pronto, muda e confere cada item.
function Invoke-GrupoPW([string]$Grupo, [string]$Sid, [string[]]$Alvos = @('')) {
  $g = $PW.Grupos[$Grupo]
  if (-not $g) { throw 'Esta opção não existe nesta versão do pack.' }
  $fila = @(); $prontas = @()
  foreach ($alvo in $Alvos) { foreach ($id in $g.Ids) {
    $a = Get-AcaoPW $id $alvo
    Assert-UsuarioAcaoPW $a $Sid
    if (Test-JaEstaPW $a (Get-EstadoAcaoPW $a)) { $prontas += $a.Titulo } else { $fila += @{ Id = $id; Alvo = $alvo; Titulo = $a.Titulo } }
  } }
  if (-not $fila.Count) { return New-ItemPW 0 'ja-estava' 'Já estava assim. Não precisei mudar nada.' '' $prontas }
  $n = 0
  foreach ($f in $fila) {
    Write-AndamentoPW $n $fila.Count $f.Titulo
    try {
      [void](Invoke-AcaoPW $f.Id $Sid $f.Alvo)
      New-ItemPW 0 'feito' "Feito e conferido: $($f.Titulo)" 'Para voltar atrás, use a opção Desfazer do menu.'
      Write-LogPW "Feito: $($f.Id)"
    } catch {
      New-ItemPW 2 'nao-mudou' "Não mudei: $($f.Titulo)" 'Leia o motivo abaixo.' @("Por quê: $($_.Exception.Message)")
      Write-LogPW "Falhou: $($f.Id). $($_.Exception.Message)"
    }
    $n++
  }
  Write-AndamentoPW $n $fila.Count 'Pronto'
  Write-PW ''
  New-ItemPW 0 'explicacao' "O que foi feito: $($g.Textos.Titulo)" '' @("O que é: $($g.Textos.Faz)", "O que muda para você: $($g.Textos.Impacto)", "O lado ruim: $($g.Textos.Contras)")
  if ($prontas.Count) { New-ItemPW 0 'ja-estava' 'O resto já estava assim' '' $prontas }
}

function Show-ResultadoPW($Achados, $Item) {
  $arq = Join-Path $PW.PastaRelatorios "$($PW.Nome.ToLower())-$($Item.Id)-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
  Save-TextoPW $arq (@("Opção $($Item.Id): $($Item.Titulo)", '') + @(ConvertTo-RelatorioPW $Achados (Get-NomeWindowsPW (Get-SistemaPW))))
  $acoes = @($Item.Acoes | ForEach-Object { $id = $_; $script:Itens | Where-Object { $_.Id -eq $id } })
  while ($true) {
    Show-TopoPW 3
    Write-PW "  $($Item.Titulo)" 'Destaque'
    Write-PW ''
    Show-AchadosPW $Achados
    Write-PW ''
    foreach ($a in $acoes) { Write-PW "   $($a.Id)  $($a.Titulo)" 'Destaque' }
    Write-PW '   1  Abrir o relatório completo'
    Write-PW '   0  Voltar ao menu'
    $r = Read-RespostaPW 'Número:'
    if (@($acoes | Where-Object { $_.Id -eq $r }).Count) { return $r }
    switch ($r) {
      '1' { Start-Process (Join-Path $PW.Sis 'notepad.exe') -ArgumentList "`"$arq`""; Write-ParagrafoPW 'Abri o relatório no Bloco de Notas. Se ele não apareceu, clique no ícone dele na barra de tarefas.' 'Fraco'; Wait-EnterPW }
      { $_ -in '0', 'v', 'voltar', '' } { return }
    }
  }
}

$script:NaFila = $false
$script:RedeGuardada = $false

# Uma confirmação só, um item por vez, um relatório no fim. Um erro não derruba o resto.
function Invoke-FilaPW($Fila, [string]$Sid) {
  $n = @($Fila).Count
  Show-TopoPW 3
  Write-PW "  $n itens na fila. Eles rodam um de cada vez, nesta ordem."
  $comFicha = @($Fila | Where-Object { -not $_.Direto })
  if ($comFicha.Count) {
    foreach ($i in $comFicha) { Show-OpcaoPW $i }
    if (-not (Read-SimNaoPW "Rodar os $n, um depois do outro?")) { return }
  }
  $achados = @(); $feitos = 0; $script:NaFila = $true
  try {
    foreach ($i in $Fila) {
      Write-AndamentoPW $feitos $n $i.Titulo 'Item'
      Write-LogPW "Opção $($i.Id) (fila)."
      try { $achados += @(Invoke-OpcaoPW $i $Sid | Where-Object { $_ }) }
      catch {
        Write-LogPW "Erro na opção $($i.Id): $($_.Exception.Message)"
        $achados += New-ItemPW 2 "erro-$($i.Id)" "Não terminou: $($i.Titulo)" 'Mande esta tela em github.com/devchell/pack-windows/issues.' @("Por quê: $($_.Exception.Message)")
      }
      $feitos++
    }
  } finally { $script:NaFila = $false; $script:RedeGuardada = $false }
  Write-AndamentoPW $n $n 'Pronto' 'Item'
  if ($achados.Count) { [void](Show-ResultadoPW $achados @{ Id = 'fila'; Titulo = "Fila de $n itens"; Acoes = @() }) }
  else { Wait-EnterPW }
}

# Menu dos scripts Rede, Processos e boot, FPS e Debloat. Cada um define $script:Itens e Invoke-OpcaoPW.
function Invoke-MenuPW([string]$Pasta, [string]$Sid, [bool]$SemAdmin = $false, [string]$Rodape = '') {
  Initialize-TelaPW @('Conferir o Windows', 'Escolher', 'Executar')
  Show-TopoPW 1
  if (-not $SemAdmin -and -not (Test-AdminPW)) {
    Show-FalhaPW 'Falta a permissão de administrador.' 'Este script precisa dela para mudar o Windows.' 'Abra pelo arquivo .bat e aceite o aviso do Windows.'
    Wait-EnterPW 'Enter para fechar'; return
  }
  $s = Get-SistemaPW
  $motivos = @(Test-ConferenciaPW $s (Read-ColetaPW $Pasta))
  if ($motivos.Count) { Show-FalhaPW 'Parei na conferência.' ($motivos -join ' ') ''; Wait-EnterPW 'Enter para fechar'; return }
  try {
    if ($SemAdmin) {
      if ($Pasta) { $PW.PastaUsuario = [IO.Path]::GetDirectoryName($Pasta) }
      [void][IO.Directory]::CreateDirectory($PW.PastaUsuario)
      $PW.Log = Join-Path $PW.PastaUsuario "$($PW.Nome.ToLower()).log"
      $PW.PastaRelatorios = Join-Path $PW.PastaUsuario 'relatorios'
      [void][IO.Directory]::CreateDirectory($PW.PastaRelatorios)
      Initialize-ContaPW (Get-SidPW)
    } else {
      if ($Sid -notmatch '^S-1-(5-21|12-1)-[\d-]+$') { throw 'Não consegui saber qual conta do Windows está em uso. Abra pelo arquivo .bat.' }
      Initialize-PastaSeguraPW
      $PW.Log = Join-Path $PW.PastaSegura 'pack.log'
      $PW.PastaRelatorios = Join-Path $PW.PastaSegura 'relatorios'
      Restore-FrequenciaPW
      Initialize-ContaPW $Sid
    }
  } catch { Show-FalhaPW 'Parei antes de começar.' $_.Exception.Message ''; Wait-EnterPW 'Enter para fechar'; return }
  Write-LogPW "Início. $(Get-NomeWindowsPW $s)"
  while ($true) {
    Show-TopoPW 2
    Write-PW "  $(Get-NomeWindowsPW $s)" 'Fraco'
    $secao = ''
    foreach ($i in $script:Itens) {
      if ($i.Secao -ne $secao) { $secao = $i.Secao; Write-PW ''; Write-PW "  $secao" 'Destaque' }
      Write-PW ("   {0,-2}  {1}" -f $i.Id, $i.Titulo) 'Texto'
    }
    Write-PW ''
    Write-PW '   0  Sair'
    if ($Rodape) { Write-PW ''; Write-ParagrafoPW $Rodape 'Fraco' }
    $juntas = @($script:Juntas | Where-Object { $j = $_; $script:Itens | Where-Object { $_.Id -eq $j -and -not $_.Desfazer } })
    Set-JuntaPW $juntas
    $r = Read-RespostaPW 'Número:'
    if ($r -in '0', 's', 'sair') { Write-PW ''; Write-PW '  Até mais. Pode fechar a janela.' 'Bom'; return }
    $fila = @(Get-FilaPW $r $juntas)
    if ($fila.Count -gt 1) {
      Invoke-FilaPW @($fila | ForEach-Object { $id = $_; $script:Itens | Where-Object { $_.Id -eq $id } | Select-Object -First 1 }) $Sid
      continue
    }
    $i = $script:Itens | Where-Object { $_.Id -eq $r } | Select-Object -First 1
    if (-not $i) { Write-PW '  Digite um dos números do menu.' 'Atencao'; Start-Sleep -Milliseconds 900; continue }
    # Uma análise pode levar direto à ação, sem voltar ao menu.
    while ($i) {
    $atual = $i; $i = $null
    Show-TopoPW 3
    try {
      if ($atual.Desfazer) { Invoke-DesfazerPW $Sid; break }
      if (-not $atual.Direto) {
        Show-OpcaoPW $atual
        if (-not (Read-SimNaoPW 'Continuar?')) { break }
        Write-PW ''
      }
      Write-LogPW "Opção $($atual.Id)."
      $achados = @(Invoke-OpcaoPW $atual $Sid | Where-Object { $_ })
      if ($achados.Count) {
        $prox = Show-ResultadoPW $achados $atual
        if ($prox) { $i = $script:Itens | Where-Object { $_.Id -eq $prox } | Select-Object -First 1 }
      }
    } catch { Write-LogPW "Erro na opção $($atual.Id): $($_.Exception.Message)"; Show-FalhaPW 'Algo deu errado nesta opção.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
    }
  }
}
