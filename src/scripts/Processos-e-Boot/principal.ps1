# Processos e boot: mostra o que pesa agora e o que abre com o Windows. Só muda o que o usuário escolher.
$agora = 'O que está aberto agora'
$ligar = 'O que abre com o Windows'
$script:Juntas = @('1','3','5')
$script:Itens = @(
  @{ Acoes = @('2'); Id = '1'; Secao = $agora; Titulo = 'Ver os programas mais pesados'; Faz = 'Mede por 5 segundos quanto cada programa usa de processador e de memória e lista os maiores.'; Impacto = 'Nenhum. Leva uns 10 segundos.'; Pros = 'Soma os processos do mesmo programa, então dá para ver o peso real de um navegador.'; Contras = 'É uma foto do momento. Rode de novo quando o PC estiver travando.'; Risco = 'Nenhum: só lê.'; Volta = 'Nada para desfazer.' }
  @{ Id = '2'; Secao = $agora; Titulo = 'Fechar programas que você escolher'; Faz = 'Lista os programas abertos na sua conta. Você marca quais fechar, e eu peço a cada um que feche do jeito normal, como clicar no X.'; Impacto = 'Libera memória e processador na hora.'; Pros = 'Antivírus, programas de proteção e drivers aparecem em destaque e pedem confirmação extra.'; Contras = 'Se algum não fechar, eu pergunto antes de forçar. Forçar perde o que não foi salvo.'; Risco = 'Baixo. Salve seus trabalhos antes.'; Volta = 'É só abrir o programa de novo.' }
  @{ Acoes = @('4'); Id = '3'; Secao = $ligar; Titulo = 'Ver o que abre com o Windows'; Faz = 'Lista os programas que abrem quando você entra na conta e mostra quais já estão desligados.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Mostra de onde cada programa vem.'; Contras = 'Serviços e tarefas agendadas ficam de fora. O script Segurança lista esses.'; Risco = 'Nenhum: só lê.'; Volta = 'Nada para desfazer.' }
  (New-ItemGrupoPW '4' 'iniciar' $ligar)
  @{ Acoes = @('4'); Id = '5'; Secao = $ligar; Titulo = 'Medir o tempo de inicialização'; Faz = 'Lê os tempos que o próprio Windows anotou nas últimas vezes que o PC ligou e o que ele achou lento.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Não precisa reiniciar para medir.'; Contras = 'Alguns PCs não guardam esse registro. Nesse caso eu aviso.'; Risco = 'Nenhum: só lê.'; Volta = 'Nada para desfazer.' }
  (New-ItemDesfazerPW '6' $ligar)
)

# Protegidos só mudam com alerta e confirmação extra. O terminal deste script e os processos do Windows nem aparecem.
$script:Intocaveis = '(?i)WindowsTerminal|OpenConsole|conhost|PackWindows'
$script:Protecao = '(?i)SecurityHealth|MsMpEng|Defender|Avast|\bAVG|Kaspersky|\bavp\b|Bitdefender|bdagent|\bESET|\begui\b|ekrn|McAfee|Norton|Malwarebytes|\bmbam|Avira|Sophos|Trend ?Micro|Panda Sec|' +
  'vgtray|vgc\b|Vanguard|EasyAntiCheat|BattlEye|BEService|FACEIT|GameGuard|XIGNCODE'
$script:Protegidos = $script:Protecao + '|' +
  'nvcontainer|NVDisplay|NvBackend|\bnvtray|AMDRS|RadeonSoftware|\bcncmd|\batie|igfx|IntelGraphics|Realtek|RtkAud|RtkNGUI|RAVCpl|\bNahimic|Waves|WavesSvc|DolbyDAX|Synaptics|SynTP|ETDCtrl|\bElan|Precision ?Touch|' +
  'WindowsTerminal|OpenConsole|conhost|msedgewebview2|Rtss|iCUE|\bLGHUB|PackWindows'
function Test-DoWindowsPW([string]$Arquivo) {
  if (-not $Arquivo) { return $false }
  (Get-LugarPW $Arquivo) -eq 'windows' -or $Arquivo -match '(?i)\\WindowsApps\\(MicrosoftWindows\.|Microsoft\.(SecHealthUI|WindowsTerminal))'
}
function Test-ProtegidoPW([string]$Nome, [string]$Arquivo) {
  if (Test-DoWindowsPW $Arquivo) { return $true }
  "$Nome $(if ($Arquivo) { Split-Path $Arquivo -Leaf })" -match $script:Protegidos
}
function Get-AlertaPW([string]$Nome, [string]$Arquivo) {
  if (-not (Test-ProtegidoPW $Nome $Arquivo)) { return }
  if ("$Nome $(if ($Arquivo) { Split-Path $Arquivo -Leaf })" -match $script:Protecao) { @{ Cor = 'Ruim'; Texto = 'antivírus ou proteção: sem ele o PC fica exposto e alguns programas não abrem' } }
  else { @{ Cor = 'Atencao'; Texto = 'sistema ou driver: som, vídeo ou touchpad podem parar de funcionar' } }
}

function Get-MemoriaPW {
  # A memória só daquele processo, a mesma do Gerenciador de Tarefas. A soma comum conta a parte dividida várias vezes.
  $m = @{}
  try { foreach ($x in Get-CimInstance Win32_PerfRawData_PerfProc_Process -Property IDProcess, WorkingSetPrivate) { if ($x.IDProcess) { $m[[int]$x.IDProcess] = [int64]$x.WorkingSetPrivate } } } catch { Write-LogPW 'Memória privada não lida; usei a total.' }
  $m
}

# Junta os processos por programa. Antes e Depois: Id, Nome, Cpu (segundos), Memoria (bytes)
function Get-PesoPW($Antes, $Depois, [double]$Segundos, [int]$Nucleos) {
  $a = @{}; foreach ($x in $Antes) { $a["$($x.Id)|$($x.Nome)"] = $x.Cpu }
  $Depois | Group-Object Nome | ForEach-Object {
    $cpu = 0.0; $mem = [int64]0
    foreach ($x in $_.Group) { $mem += $x.Memoria; $k = "$($x.Id)|$($x.Nome)"; if ($a.ContainsKey($k)) { $cpu += [math]::Max([double]0, [double]($x.Cpu - $a[$k])) } }
    [pscustomobject]@{ Nome = $_.Name; Processos = $_.Count; Cpu = [math]::Min([double]100, [math]::Round($cpu / $Segundos / $Nucleos * 100, 1)); Memoria = $mem }
  }
}

function Format-MemoriaPW([int64]$B) { if ($B -ge 1GB) { "$(($B / 1GB).ToString('0.0', [Globalization.CultureInfo]'pt-BR')) GB" } else { "$([math]::Round($B / 1MB)) MB" } }
function Format-PesoPW($P) { "$($P.Nome)$(if ($P.Processos -gt 1) { " ($($P.Processos) processos)" }): $(if ($P.Cpu -lt 0.1) { 'menos de 0,1' } else { $P.Cpu.ToString('0.#', [Globalization.CultureInfo]'pt-BR') })% do processador, $(Format-MemoriaPW $P.Memoria)" }

function Get-AvaliacaoPesoPW($Pesos, [int]$MemUsada) {
  $P = @($Pesos)
  $cpu = @($P | Sort-Object Cpu -Descending | Select-Object -First 8)
  $mem = @($P | Sort-Object Memoria -Descending | Select-Object -First 10)
  $total = ($P | Measure-Object Cpu -Sum).Sum
  if ($cpu.Count -and $cpu[0].Cpu -ge 25) { New-ItemPW 1 'cpu-alta' "$($cpu[0].Nome) está usando $([math]::Round($cpu[0].Cpu))% do processador" 'Se não for algo que você está usando nem algo que você mandou fazer, feche em "Fechar programas que você escolher".' @($cpu | ForEach-Object { Format-PesoPW $_ }) }
  else { New-ItemPW 0 'cpu-ok' "Nenhum programa está pesando no processador (uso total: $([math]::Min([double]100, [math]::Round([double]$total)))%)" '' @($cpu | ForEach-Object { Format-PesoPW $_ }) }
  $det = @($mem | ForEach-Object { Format-PesoPW $_ })
  if ($MemUsada -ge 85) { New-ItemPW 2 'memoria-cheia' "A memória está $MemUsada% cheia" 'Quando ela enche, o Windows usa o disco e tudo fica lento. Feche o que não estiver usando em "Fechar programas que você escolher".' $det }
  elseif ($MemUsada -ge 70) { New-ItemPW 1 'memoria-alta' "A memória está $MemUsada% ocupada" 'Antes de abrir um programa pesado, feche os maiores da lista.' $det }
  else { New-ItemPW 0 'memoria-ok' "Sobra memória: $MemUsada% ocupada" '' $det }
}

function Get-FotoPW {
  foreach ($p in Get-Process) {
    if ($p.Id -in 0, $PID) { continue }
    $c = try { $p.TotalProcessorTime.TotalSeconds } catch { 0 }
    [pscustomobject]@{ Id = $p.Id; Nome = $p.ProcessName; Cpu = [double]$c; Memoria = [int64]$p.WorkingSet64 }
  }
}

function Invoke-PesoPW {
  $a = @(Get-FotoPW); $t = [Diagnostics.Stopwatch]::StartNew()
  while ($t.Elapsed.TotalSeconds -lt 5) { Show-EsperaPW 'Medindo os programas' $t ([int]($t.Elapsed.TotalSeconds * 20)); Start-Sleep -Milliseconds 250 }
  $d = @(Get-FotoPW); $s = $t.Elapsed.TotalSeconds
  Write-PW ''
  $m = Get-MemoriaPW; foreach ($x in $d) { if ($m.ContainsKey($x.Id)) { $x.Memoria = $m[$x.Id] } }
  $so = Get-CimInstance Win32_OperatingSystem
  $uso = [int][math]::Round(100 - $so.FreePhysicalMemory / $so.TotalVisibleMemorySize * 100)
  Get-AvaliacaoPesoPW (Get-PesoPW $a $d $s ([Environment]::ProcessorCount)) $uso
}

# Fechar programas
function Get-AncestraisPW {
  $pai = @{}; foreach ($x in Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId) { $pai[[int]$x.ProcessId] = [int]$x.ParentProcessId }
  $i = $PID; $r = @()
  while ($i -and $i -notin $r) { $r += $i; $i = $pai[$i] }
  $r
}
# Processos: Id, Nome, Arquivo, Sessao, Titulo, Inicio, Memoria, Descricao
function Select-FechaveisPW($Processos, [int]$Sessao, [int[]]$Fora) {
  $ok = @($Processos | Where-Object { $_.Sessao -eq $Sessao -and $_.Id -notin $Fora -and $_.Arquivo -and -not (Test-DoWindowsPW $_.Arquivo) -and "$($_.Nome) $(Split-Path $_.Arquivo -Leaf)" -notmatch $script:Intocaveis })
  $ok | Group-Object Nome | ForEach-Object {
    $desc = [string]($_.Group | Where-Object { $_.Descricao } | Select-Object -First 1).Descricao
    [pscustomobject]@{ Nome = $_.Name; Descricao = $(if ($desc) { $desc } else { $_.Name }); Membros = @($_.Group); Janela = [bool]@($_.Group | Where-Object { $_.Janela }).Count; Memoria = [int64]($_.Group | Measure-Object Memoria -Sum).Sum; Arquivo = $_.Group[0].Arquivo; Protegido = [bool](Test-ProtegidoPW $_.Name $_.Group[0].Arquivo) }
  } | Sort-Object @{ Expression = 'Protegido' }, @{ Expression = 'Memoria'; Descending = $true }
}
function Get-AbertosPW {
  $m = Get-MemoriaPW
  foreach ($p in Get-Process) {
    try {
      [pscustomobject]@{ Id = $p.Id; Nome = $p.ProcessName; Arquivo = [string]$p.Path; Sessao = $p.SessionId; Janela = ($p.MainWindowHandle -ne [IntPtr]::Zero); Inicio = $p.StartTime; Memoria = $(if ($m.ContainsKey($p.Id)) { $m[$p.Id] } else { [int64]$p.WorkingSet64 }); Descricao = "$($p.Description)".Trim() }
    } catch { }
  }
}
function Get-VivosPW($Grupo) {
  # O número de um processo pode ser reaproveitado: confere também a hora em que ele abriu.
  foreach ($m in $Grupo.Membros) {
    $p = Get-Process -Id $m.Id -ErrorAction SilentlyContinue
    if ($p) { $h = try { $p.StartTime } catch { $null }; if ($h -eq $m.Inicio) { $p } }
  }
}
function Close-ProgramaPW($Grupo, [int]$Espera = 8) {
  foreach ($p in Get-VivosPW $Grupo) { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { try { [void]$p.CloseMainWindow() } catch { } } }
  $t = [Diagnostics.Stopwatch]::StartNew()
  while (@(Get-VivosPW $Grupo).Count -and $t.Elapsed.TotalSeconds -lt $Espera) { Show-EsperaPW "Esperando $($Grupo.Descricao) fechar" $t; Start-Sleep -Milliseconds 300 }
  Write-PW ''
  -not @(Get-VivosPW $Grupo).Count
}
function Stop-ProgramaPW($Grupo) {
  foreach ($p in Get-VivosPW $Grupo) { try { Stop-Process -InputObject $p -Force -ErrorAction Stop } catch { } }
  Start-Sleep -Milliseconds 700
  -not @(Get-VivosPW $Grupo).Count
}
function Invoke-FecharPW {
  Write-PW '  Olhando o que está aberto...' 'Fraco'
  $todos = @(Select-FechaveisPW (Get-AbertosPW) (Get-Process -Id $PID).SessionId (Get-AncestraisPW))
  $L = @($todos | Where-Object { -not $_.Protegido } | Select-Object -First 25) + @($todos | Where-Object { $_.Protegido } | Select-Object -First 10)
  if (-not $L.Count) { return New-ItemPW 0 'nada-fechar' 'Não achei nenhum programa seu aberto que dê para fechar' }
  Show-TopoPW 3
  Write-PW '  Abertos agora, do que mais usa memória ao que menos usa:'
  Write-PW ''
  for ($i = 0; $i -lt $L.Count; $i++) { Write-PW ("   {0,-3} {1,8}  {2}{3}" -f ($i + 1), (Format-MemoriaPW $L[$i].Memoria), $L[$i].Descricao, $(if (-not $L[$i].Janela) { ' (sem janela)' })) $(if ($L[$i].Protegido) { (Get-AlertaPW $L[$i].Nome $L[$i].Arquivo).Cor } else { 'Texto' }) }
  Write-PW '   0   Voltar'
  Write-PW ''
  if (@($L | Where-Object { $_.Protegido }).Count) { Write-ParagrafoPW 'Em amarelo (sistema ou driver) e vermelho (proteção): melhor não fechar. Se quiser, eu pergunto de novo antes.' 'Atencao' }
  Write-ParagrafoPW 'Os programas do próprio Windows não entram: fechar um deles trava o PC.' 'Fraco'
  Write-ParagrafoPW 'Salve o que estiver fazendo antes de continuar.' 'Atencao'
  $e = ConvertTo-EscolhasPW (Read-RespostaPW 'Quais fechar? Pode juntar, como 1,3:') $L.Count
  if (-not $e.Count) { return }
  $antes = (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory; $n = 0
  foreach ($x in $e) {
    $g = $L[$x - 1]
    if ($g.Protegido -and -not (Confirm-ProtegidoPW $g.Descricao (Get-AlertaPW $g.Nome $g.Arquivo) 'Fechar')) { New-ItemPW 0 'ficou-aberto' "Continua aberto: $($g.Descricao)"; continue }
    $ok = if ($g.Janela) { Close-ProgramaPW $g } else { $false }
    if ($ok) { New-ItemPW 0 'fechado' "Fechado: $($g.Descricao)"; $n++; continue }
    Write-ParagrafoPW $(if ($g.Janela) { "$($g.Descricao) não fechou. Ele pode estar perguntando se você quer salvar algo: olhe a janela dele antes de responder." } else { "$($g.Descricao) não tem janela para fechar do jeito normal." }) 'Atencao'
    if (-not (Read-SimNaoPW 'Forçar o fechamento? Você perde o que não foi salvo nele.')) { New-ItemPW 1 'ficou-aberto' "Continua aberto: $($g.Descricao)" 'Você escolheu não forçar.'; continue }
    if (Stop-ProgramaPW $g) { New-ItemPW 0 'forcado' "Fechado à força: $($g.Descricao)"; $n++ }
    else { New-ItemPW 2 'nao-fechou' "Não consegui fechar: $($g.Descricao)" 'Feche pelo próprio programa ou reinicie o PC.' }
  }
  if ($n) {
    Start-Sleep -Seconds 1
    $livre = [int64](((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory - $antes) * 1KB)
    if ($livre -ge 50MB) { New-ItemPW 0 'memoria-liberada' "Memória liberada: $(Format-MemoriaPW $livre)" }
  }
}

function Confirm-ProtegidoPW([string]$Nome, $Alerta, [string]$Verbo) {
  Write-PW ''
  Write-ParagrafoPW "Atenção com $Nome. É $($Alerta.Texto)." $Alerta.Cor
  Read-SimNaoPW "$Verbo mesmo assim?"
}

# O que abre com o Windows
function Get-PastasInicioPW {
  @{ Raiz = 'HKLM'; Pasta = Join-Path $PW.Dados 'Microsoft\Windows\Start Menu\Programs\StartUp' }
  if ($PW.Conta) { @{ Raiz = 'HKCU'; Pasta = Join-Path $PW.Conta 'AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup' } }
}
function Test-InicioLigadoPW([string]$Raiz, [string]$Tipo, [string]$Nome) {
  $r = Get-RegistroPW "$Raiz\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\$Tipo" $Nome
  -not ($r.Existe -and $r.Valor -is [byte[]] -and $r.Valor.Count -and ($r.Valor[0] -band 1))
}
function Get-InicioPW([string]$Sid) {
  $eu = "Registry::HKEY_USERS\$Sid"; $r = 'Software\Microsoft\Windows\CurrentVersion\Run'
  foreach ($c in @(@('HKLM', 'Run', 'HKLM:', "HKLM:\$r"), @('HKLM', 'Run32', 'HKLM:', 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'), @('HKCU', 'Run', $eu, "$eu\$r"))) {
    foreach ($v in Get-ValoresPW $c[3]) {
      if (-not $v.Nome -or -not "$($v.Valor)".Trim()) { continue }
      $arq = (Get-ArquivoComandoPW "$($v.Valor)").Arquivo
      New-EntradaInicioPW "$($c[0])|$($c[1])|$($v.Nome)" $v.Nome $arq (Test-InicioLigadoPW $c[2] $c[1] $v.Nome)
    }
  }
  foreach ($p in Get-PastasInicioPW) {
    foreach ($f in Get-ChildItem -LiteralPath $p.Pasta -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' }) {
      $alvo = $f.FullName
      if ($f.Extension -eq '.lnk') { try { $alvo = [string](New-Object -ComObject WScript.Shell).CreateShortcut($f.FullName).TargetPath } catch { } }
      New-EntradaInicioPW "$($p.Raiz)|StartupFolder|$($f.Name)" $f.BaseName $alvo (Test-InicioLigadoPW $(if ($p.Raiz -eq 'HKLM') { 'HKLM:' } else { $eu }) 'StartupFolder' $f.Name)
    }
  }
  # Aplicativos da Loja guardam o estado em outro lugar, que o pack só lê. 2 e 4 são ligados.
  foreach ($app in Get-ChildItem "$eu\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData" -ErrorAction SilentlyContinue) {
    foreach ($t in Get-ChildItem -LiteralPath $app.PSPath -ErrorAction SilentlyContinue) {
      $s = $t.GetValue('State', $null)
      if ($null -ne $s -and $null -ne $t.GetValue('LastDisabledTime', $null)) { [pscustomobject]@{ Alvo = ''; Nome = (Get-NomeLojaPW $app.PSChildName); Arquivo = ''; Ligado = ($s -in 2, 4); Protegido = $false; Loja = $true } }
    }
  }
}
function New-EntradaInicioPW([string]$Alvo, [string]$Nome, [string]$Arquivo, [bool]$Ligado) {
  [pscustomobject]@{ Alvo = $Alvo; Nome = $Nome; Arquivo = $Arquivo; Ligado = $Ligado; Protegido = (Test-ProtegidoPW $Nome $Arquivo); Loja = $false }
}
function Get-NomeLojaPW([string]$Familia) {
  $n = Get-NomeAppPW $Familia
  if ($n -and $n -ne $Familia) { return $n }
  (($Familia -split '_')[0] -split '\.')[-1]
}
function Format-InicioPW($E) { "$($E.Nome)$(if ($E.Loja) { ' (aplicativo da Loja)' } elseif ($E.Protegido) { ' (sistema, driver ou proteção: melhor deixar ligado)' } elseif ($E.Arquivo) { ": $($E.Arquivo)" })" }

function Get-AvaliacaoInicioPW($Lista) {
  $lig = @($Lista | Where-Object { $_.Ligado }); $des = @($Lista | Where-Object { -not $_.Ligado })
  $livres = @($lig | Where-Object { -not $_.Protegido }); $prot = @($lig | Where-Object { $_.Protegido })
  $det = @($livres | ForEach-Object { Format-InicioPW $_ })
  if ($livres.Count -gt 6) { New-ItemPW 1 'inicio-muitos' "$($livres.Count) programas abrem junto com o Windows" 'Em "Desligar um programa da inicialização", tire os que você não precisa logo ao ligar o PC.' $det }
  elseif ($livres.Count) { New-ItemPW 0 'inicio-poucos' "$(Get-QtdPW $livres.Count 'programa abre' 'programas abrem') junto com o Windows" 'Se algum não fizer falta ao ligar o PC, use "Desligar um programa da inicialização".' $det }
  else { New-ItemPW 0 'inicio-limpo' 'Nenhum programa comum abre com o Windows' }
  if (@($livres | Where-Object { $_.Loja }).Count) { New-ItemPW 0 'inicio-loja' 'Aplicativo da Loja você desliga pelo próprio Windows' 'Abra o Gerenciador de Tarefas (Ctrl+Shift+Esc), aba Aplicativos de inicialização.' }
  if ($prot.Count) { New-ItemPW 0 'inicio-protegidos' "$(Get-QtdPW $prot.Count 'item' 'itens') do sistema, de driver ou de proteção: melhor deixar ligado" 'Eles também aparecem na hora de desligar, com alerta.' @($prot | ForEach-Object { $_.Nome }) }
  if ($des.Count) { New-ItemPW 0 'inicio-desligados' "$(Get-QtdPW $des.Count 'já está desligado' 'já estão desligados')" '' @($des | ForEach-Object { $_.Nome }) }
}

function Invoke-DesligarInicioPW([string]$Sid) {
  $L = @(Get-InicioPW $Sid | Where-Object { $_.Ligado -and $_.Alvo -and (ConvertFrom-AlvoInicioPW $_.Alvo) } | Sort-Object Protegido)
  if (-not $L.Count) { return New-ItemPW 0 'nada-desligar' 'Não achei nenhum programa ligado que eu possa desligar' 'Aplicativo da Loja se desliga pelo Windows: Ctrl+Shift+Esc, aba Aplicativos de inicialização.' }
  Show-TopoPW 3
  Write-PW '  Abrem junto com o Windows:'
  Write-PW ''
  for ($i = 0; $i -lt $L.Count; $i++) {
    $al = if ($L[$i].Protegido) { Get-AlertaPW $L[$i].Nome $L[$i].Arquivo }
    Write-PW "   $($i + 1)  $($L[$i].Nome)" $(if ($al) { $al.Cor } else { 'Texto' })
    if ($al) { Write-ParagrafoPW "Melhor não desligar. É $($al.Texto)." $al.Cor 6 }
    if ($L[$i].Arquivo) { Write-ParagrafoPW (Hide-NomePW $L[$i].Arquivo) 'Fraco' 6 }
  }
  Write-PW '   0  Voltar'
  $e = ConvertTo-EscolhasPW (Read-RespostaPW 'Quais desligar? Pode juntar, como 1,3:') $L.Count
  if (-not $e.Count) { return }
  $e = @($e | Where-Object { $p = $L[$_ - 1]; -not $p.Protegido -or (Confirm-ProtegidoPW $p.Nome (Get-AlertaPW $p.Nome $p.Arquivo) 'Desligar') })
  if (-not $e.Count) { return }
  Write-PW ''
  foreach ($n in $e) { Write-PW "   $($L[$n - 1].Nome)" 'Destaque' }
  if (-not (Read-SimNaoPW "Desligar $(Get-QtdPW $e.Count 'programa' 'programas') da inicialização?")) { return }
  Invoke-GrupoPW 'iniciar' $Sid @($e | ForEach-Object { $L[$_ - 1].Alvo })
}

# Tempo de boot. Boots: Data, Total, Principal, Depois (segundos). Lentos: Nome, Segundos
function Get-AvaliacaoBootPW($Boots, $Lentos, [string]$Disco, [double]$DiasLigado, [bool]$Rapida) {
  $B = @($Boots | Where-Object { $_ }); $L = @($Lentos | Where-Object { $_ })
  if (-not $B.Count) { New-ItemPW -1 'boot-sem-registro' 'O Windows não guardou o tempo de inicialização neste PC' 'Isso é comum e não é defeito. "Ver o que abre com o Windows" mostra o que abre junto.' }
  else {
    $m = [math]::Round(($B | Measure-Object Principal -Average).Average)
    $det = @($B | ForEach-Object { "$($_.Data.ToString('dd/MM HH:mm')): $([math]::Round($_.Principal)) s até a área de trabalho e mais $([math]::Round($_.Depois)) s até tudo assentar" })
    if ($m -gt 60) { New-ItemPW 2 'boot-lento' "O Windows leva uns $m segundos até a área de trabalho" 'Veja em "Desligar um programa da inicialização" o que dá para tirar.' $det }
    elseif ($m -gt 30) { New-ItemPW 1 'boot-medio' "O Windows leva uns $m segundos até a área de trabalho" 'Dá para melhorar em "Desligar um programa da inicialização".' $det }
    else { New-ItemPW 0 'boot-ok' "O Windows liga rápido: uns $m segundos até a área de trabalho" '' $det }
  }
  if ($L.Count) {
    $top = @($L | Group-Object Nome | ForEach-Object { [pscustomobject]@{ Nome = $_.Name; Segundos = ($_.Group | Measure-Object Segundos -Maximum).Maximum } } | Sort-Object Segundos -Descending)
    New-ItemPW 1 'boot-culpados' "O próprio Windows anotou $(Get-QtdPW $top.Count 'item lento' 'itens lentos') ao ligar" 'Se for um programa seu, use "Desligar um programa da inicialização". Se for do Windows, deixe.' (Limit-ListaPW @($top | ForEach-Object { "$($_.Nome): $([math]::Round($_.Segundos)) s" }) 8)
  }
  if ($Disco -eq 'HDD') { New-ItemPW 1 'boot-hdd' 'O Windows está em um HD comum' 'Trocar por um SSD é o que mais acelera a inicialização. Nenhum ajuste chega perto.' }
  if ($Rapida -and $DiasLigado -ge 7) { New-ItemPW 1 'sem-reiniciar' "O Windows não reinicia de verdade há $([math]::Floor($DiasLigado)) dias" 'Com a Inicialização Rápida, desligar não limpa tudo. Use Reiniciar uma vez por semana.' }
}
function Get-DadosEventoPW($E) { $h = @{}; foreach ($d in ([xml]$E.ToXml()).Event.EventData.Data) { $h[$d.Name] = $d.'#text' }; $h }
function Get-DiscoSistemaPW {
  try {
    $n = (Get-Partition -DriveLetter ((Split-Path $PW.Windows -Qualifier).TrimEnd(':')) -ErrorAction Stop | Select-Object -First 1).DiskNumber
    [string](Get-PhysicalDisk | Where-Object { $_.DeviceId -eq "$n" } | Select-Object -First 1).MediaType
  } catch { '' }
}
function Invoke-BootPW {
  $log = 'Microsoft-Windows-Diagnostics-Performance/Operational'; $b = @(); $l = @()
  try {
    foreach ($e in Get-WinEvent -FilterHashtable @{ LogName = $log; Id = 100 } -MaxEvents 5 -ErrorAction Stop) {
      $d = Get-DadosEventoPW $e
      $b += [pscustomobject]@{ Data = $e.TimeCreated; Total = [double]$d.BootTime / 1000; Principal = [double]$d.MainPathBootTime / 1000; Depois = [double]$d.BootPostBootTime / 1000 }
    }
  } catch { Write-LogPW "Registro de boot: $($_.Exception.Message)" }
  if ($b.Count) {
    try {
      foreach ($e in Get-WinEvent -FilterHashtable @{ LogName = $log; Id = 101, 102, 103, 106, 109; StartTime = $b[-1].Data.AddMinutes(-5) } -MaxEvents 40 -ErrorAction Stop) {
        $d = Get-DadosEventoPW $e
        $nome = if ($d.FriendlyName) { $d.FriendlyName } else { $d.Name }
        if ($nome) { $l += [pscustomobject]@{ Nome = $nome; Segundos = [double]$d.TotalTime / 1000 } }
      }
    } catch { Write-LogPW "Itens lentos do boot: $($_.Exception.Message)" }
  }
  $dias = ((Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).TotalDays
  $rap = (Get-RegistroPW 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled').Valor -eq 1
  Get-AvaliacaoBootPW $b $l (Get-DiscoSistemaPW) $dias $rap
}

function Invoke-OpcaoPW($Item, [string]$Sid) {
  switch ($Item.Id) {
    '1' { Invoke-PesoPW }
    '2' { Invoke-FecharPW }
    '3' { Get-AvaliacaoInicioPW @(Get-InicioPW $Sid) }
    '4' { Invoke-DesligarInicioPW $Sid }
    '5' { Invoke-BootPW }
  }
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Invoke-MenuPW $Pasta $Sid $false 'Nada fecha e nada é desligado sem você escolher na lista.'
}
