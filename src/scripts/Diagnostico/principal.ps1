$script:DiasErros = 14
$script:DiasRecentes = 21

function Get-EventosPW([hashtable]$Filtro, [int]$Max = 2000) {
  # Sem evento é um resultado normal. Qualquer outra falha sobe para virar "não verificado".
  try { @(Get-WinEvent -FilterHashtable $Filtro -MaxEvents $Max -ErrorAction Stop) }
  catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*' -or $_.FullyQualifiedErrorId -like 'NoMatchingProvidersFound*') { @() } else { throw } }
}

function Get-CampoPW($Evento, [int]$Indice) {
  if ($Evento.Properties.Count -gt $Indice) { [string]$Evento.Properties[$Indice].Value } else { '' }
}

function Get-QuandoPW($Eventos) { ($Eventos | Sort-Object TimeCreated -Descending | Select-Object -First 1).TimeCreated.ToString('dd/MM HH:mm') }

function Get-VezesPW([int]$N) { Get-QtdPW $N 'vez' 'vezes' }

function Get-CulpadoTelaAzulPW([string]$Codigo) {
  $n = 0
  if ($Codigo -match '0x([0-9a-fA-F]+)') { $n = [Convert]::ToInt64($Matches[1], 16) } elseif ($Codigo -match '^\d+$') { $n = [int64]$Codigo }
  $hex = '0x{0:X}' -f $n
  $d = switch ($n) {
    { $_ -in 0x116, 0x117, 0x119, 0x141 } { 'placa de vídeo ou driver de vídeo'; break }
    { $_ -in 0x124 } { 'hardware: processador, memória, fonte ou overclock'; break }
    { $_ -in 0x1A, 0x50, 0x4E, 0x12B } { 'memória RAM ou driver'; break }
    { $_ -in 0x7A, 0x24, 0x77, 0x7B, 0xF4 } { 'disco ou cabo do disco'; break }
    { $_ -in 0x133, 0x9F, 0xD1, 0xA, 0x3B, 0x7E, 0x1E, 0x139 } { 'driver com defeito'; break }
    default { 'causa não identificada só pelo código' }
  }
  [pscustomobject]@{ Hex = $hex; Suspeito = $d; Valor = $n }
}

function Test-ErrosPW {
  $desde = (Get-Date).AddDays(-$DiasErros)
  $sis = @(Get-EventosPW @{ LogName = 'System'; Level = 1, 2; StartTime = $desde } 5000)

  # O 7009 costuma vir junto com um 7000 da mesma falha. Contar os dois dobraria o número.
  $scm = @($sis | Where-Object { $_.ProviderName -eq 'Service Control Manager' })
  $f7000 = @($scm | Where-Object Id -eq 7000 | ForEach-Object { Get-CampoPW $_ 0 })
  $serv = @($scm | Where-Object { $_.Id -in 7000, 7031, 7034 -or ($_.Id -eq 7009 -and $f7000 -notcontains (Get-CampoPW $_ 1)) })
  foreach ($g in ($serv | Group-Object { if ($_.Id -eq 7009) { Get-CampoPW $_ 1 } else { Get-CampoPW $_ 0 } } | Sort-Object Count -Descending | Select-Object -First 5)) {
    New-AchadoPW $(if ($g.Count -ge 5) { 2 } else { 1 }) 'ERRO-SERVICO' "O serviço ""$($g.Name)"" falhou $(Get-VezesPW $g.Count) em $DiasErros dias." 'Se você conhece o programa, atualize ou reinstale. Não desligue o serviço por conta própria.' "Última: $(Get-QuandoPW $g.Group)"
  }

  $ntfs = @($sis | Where-Object { $_.Id -eq 55 -and $_.ProviderName -match 'Ntfs' })
  if ($ntfs.Count) { New-AchadoPW 3 'ERRO-ARQUIVOS-DISCO' "O Windows achou erro na organização dos arquivos do disco ($(Get-VezesPW $ntfs.Count))." 'Copie agora o que for importante para outro lugar. Depois peça ajuda em github.com/devchell/pack-windows/issues para verificar o disco.' "Última: $(Get-QuandoPW $ntfs)" }

  $wu = @($sis | Where-Object { $_.Id -eq 20 -and $_.ProviderName -eq 'Microsoft-Windows-WindowsUpdateClient' })
  if ($wu.Count) { New-AchadoPW $(if ($wu.Count -ge 3) { 2 } else { 1 }) 'ERRO-ATUALIZACAO' "O Windows Update falhou $(Get-VezesPW $wu.Count) em $DiasErros dias." 'Abra Configurações, Windows Update e tente de novo. Uma falha isolada costuma se resolver sozinha.' "Última: $(Get-QuandoPW $wu)" }

  $apps = @(Get-EventosPW @{ LogName = 'Application'; ProviderName = 'Application Error', 'Application Hang'; Id = 1000, 1002; StartTime = $desde })
  $grupos = @($apps | Group-Object { "$(Get-CampoPW $_ 0)".ToLower() } | Sort-Object Count -Descending)
  foreach ($g in ($grupos | Select-Object -First 6)) {
    $t = @($g.Group | Where-Object { $_.Id -eq 1002 }).Count
    $mod = $g.Group | Where-Object { $_.Id -eq 1000 } | ForEach-Object { Get-CampoPW $_ 3 } | Where-Object { $_ } | Group-Object | Sort-Object Count -Descending | Select-Object -First 1
    $video = $mod -and $mod.Name -match '^(nv|ati|amd|ig[dxc]|d3d|dxgi)'
    $det = "Última: $(Get-QuandoPW $g.Group)." + $(if ($t -and $t -eq $g.Count) { ' O programa parou de responder.' } elseif ($t) { " O programa parou de responder em $t delas." }) + $(if ($mod) { " Arquivo envolvido: $($mod.Name)." })
    New-AchadoPW $(if ($g.Count -ge 3) { 2 } else { 1 }) $(if ($video) { 'APP-FECHOU-VIDEO' } else { 'APP-FECHOU' }) "$($g.Name) fechou ou travou $(Get-VezesPW $g.Count) em $DiasErros dias." $(if ($video) { 'O erro passou pelo vídeo. Atualize o driver pelo site da NVIDIA, AMD ou Intel.' } elseif ($g.Name -in 'explorer.exe', 'dwm.exe', 'svchost.exe', 'searchhost.exe', 'startmenuexperiencehost.exe') { 'Este programa faz parte do Windows. Se repetir, instale as atualizações do Windows.' } else { 'Atualize o programa. Se continuar fechando, use a opção de reparar ou verificar arquivos, ou reinstale pela loja ou pelo instalador de onde ele veio.' }) $det
  }
  if ($grupos.Count -gt 6) { New-AchadoPW 1 'APP-FECHOU-OUTROS' "Outros $($grupos.Count - 6) programas também fecharam ou travaram, com menos frequência." }

  $vistos = 'Microsoft-Windows-WindowsUpdateClient', 'Ntfs', 'Microsoft-Windows-Ntfs', 'Microsoft-Windows-Kernel-Power', 'EventLog', 'Microsoft-Windows-WHEA-Logger', 'Microsoft-Windows-WER-SystemErrorReporting', 'disk', 'Display', 'nvlddmkm', 'storahci', 'stornvme'
  $outros = @($sis | Where-Object { $vistos -notcontains $_.ProviderName -and -not ($_.ProviderName -eq 'Service Control Manager' -and $_.Id -in 7000, 7009, 7031, 7034) })
  if ($outros.Count) {
    $top = $outros | Group-Object ProviderName, Id | Sort-Object Count -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Group[0].ProviderName -replace '^Microsoft-Windows-') (evento $($_.Group[0].Id)): $(Get-VezesPW $_.Count)" }
    New-AchadoPW 1 'ERRO-OUTROS' "O Windows anotou mais $($outros.Count) erros que eu não sei explicar." 'Sozinhos eles não indicam defeito, todo PC tem alguns. Só vale investigar se o PC tiver um problema de verdade.' $top
  }
}

function Test-DiscosPW {
  foreach ($d in @(Get-PhysicalDisk)) {
    $tipo = switch ("$($d.MediaType)") { 'SSD' { 'SSD' } 'HDD' { 'HD' } default { 'disco' } }
    $nome = "$tipo de $([math]::Round($d.Size / 1e9)) GB"
    switch ("$($d.HealthStatus)") {
      'Healthy' { New-AchadoPW 0 'DISCO-SAUDE' "O $nome diz que está saudável." }
      'Unknown' { New-AchadoPW -1 'DISCO-SAUDE' "O $nome não informa a própria saúde." '' 'É comum em disco externo e pendrive.' }
      default { New-AchadoPW 3 'DISCO-SAUDE' "O $nome avisa que está com problema." 'Copie os seus arquivos hoje para outro lugar e planeje a troca do disco.' "Estado informado: $($d.HealthStatus)" }
    }
  }
  foreach ($v in @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3')) {
    if (-not $v.Size) { continue }
    $gb = [math]::Round($v.FreeSpace / 1GB, 1); $pct = [math]::Round(100 * $v.FreeSpace / $v.Size)
    $sist = $v.DeviceID -eq $env:SystemDrive
    if ($sist -and $gb -lt 10) { New-AchadoPW 3 'ESPACO-SISTEMA' "O disco $($v.DeviceID) do Windows tem só $(Get-NumeroPW $gb) GB livres." 'Libere pelo menos 20 GB. Comece por programas e vídeos que você não usa.' }
    elseif ($sist -and $gb -lt 20) { New-AchadoPW 2 'ESPACO-SISTEMA' "O disco $($v.DeviceID) do Windows tem $(Get-NumeroPW $gb) GB livres." 'Libere espaço antes da próxima atualização grande do Windows.' }
    elseif (-not $sist -and $pct -lt 5) { New-AchadoPW 1 'ESPACO-OUTRO' "O disco $($v.DeviceID) está quase cheio: $(Get-NumeroPW $gb) GB livres." }
    else { New-AchadoPW 0 'ESPACO' "O disco $($v.DeviceID) tem $(Get-NumeroPW $gb) GB livres ($pct%)." }
  }
  $ev = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'disk', 'storahci', 'stornvme'; Id = 7, 11, 51, 129, 153; StartTime = (Get-Date).AddDays(-30) })
  $ruim = @($ev | Where-Object { $_.Id -eq 7 })
  if ($ruim.Count) { New-AchadoPW 3 'DISCO-BLOCO-RUIM' "Um disco teve trecho ilegível $(Get-VezesPW $ruim.Count) em 30 dias." 'Copie os seus arquivos hoje para outro lugar. Isso pode ser o começo do fim do disco.' "Última: $(Get-QuandoPW $ruim)" }
  $resto = @($ev | Where-Object { $_.Id -ne 7 })
  if ($resto.Count) { New-AchadoPW $(if ($resto.Count -ge 5) { 2 } else { 1 }) 'DISCO-DEMORA' "Um disco demorou ou falhou ao responder $(Get-VezesPW $resto.Count) em 30 dias." 'Se o PC trava por alguns segundos, confira o cabo do disco. Pendrive removido sem ejetar também causa isso.' "Última: $(Get-QuandoPW $resto)" }
  if (-not $ev.Count) { New-AchadoPW 0 'DISCO-ERROS' 'Nenhum erro de leitura dos discos em 30 dias.' }
}

function Test-DriversPW {
  $desde = (Get-Date).AddDays(-30)
  $tdr = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $desde })
  if ($tdr.Count) { New-AchadoPW $(if ($tdr.Count -ge 3) { 3 } else { 2 }) 'VIDEO-REINICIOU' "O driver de vídeo parou e voltou $(Get-VezesPW $tdr.Count) em 30 dias." 'Atualize o driver no site da NVIDIA, AMD ou Intel. Se você usa overclock na placa, volte ao padrão.' "Última: $(Get-QuandoPW $tdr)" }
  $nv = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'nvlddmkm'; Level = 1, 2; StartTime = $desde })
  if ($nv.Count) { New-AchadoPW 2 'VIDEO-NVIDIA' "O driver da NVIDIA anotou $($nv.Count) erros em 30 dias." 'Se um programa fecha sozinho ou a tela pisca, reinstale o driver com a opção de instalação limpa.' "Última: $(Get-QuandoPW $nv)" }
  if (-not $tdr.Count -and -not $nv.Count) { New-AchadoPW 0 'VIDEO' 'Nenhuma falha do driver de vídeo em 30 dias.' }

  $whea = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; Level = 1, 2, 3; StartTime = $desde })
  $fatal = @($whea | Where-Object { $_.Level -le 2 })
  if ($fatal.Count) { New-AchadoPW 3 'HARDWARE-GRAVE' "Uma peça do PC teve erro grave $(Get-VezesPW $fatal.Count) em 30 dias." 'Desfaça qualquer overclock, inclusive o da memória (XMP ou EXPO). Se continuar, leve a um técnico.' "Última: $(Get-QuandoPW $fatal)" }
  elseif ($whea.Count) { New-AchadoPW $(if ($whea.Count -ge 50) { 2 } else { 1 }) 'HARDWARE-CORRIGIDO' "O PC corrigiu sozinho $($whea.Count) erros de hardware em 30 dias." 'Se há travadas, teste sem overclock e sem XMP ou EXPO.' "Última: $(Get-QuandoPW $whea)" }
  else { New-AchadoPW 0 'HARDWARE' 'Nenhum erro de hardware anotado em 30 dias.' }

  # 22 = desativado de propósito. 45 = não está conectado agora.
  $disp = @(Get-CimInstance Win32_PnPEntity -Filter 'ConfigManagerErrorCode <> 0' | Where-Object { $_.ConfigManagerErrorCode -notin 22, 45 })
  if ($disp.Count) { New-AchadoPW 2 'DISPOSITIVO' "$(Get-QtdPW $disp.Count 'dispositivo' 'dispositivos') com problema de driver." 'Instale o driver pelo Windows Update ou pelo site do fabricante. Evite programas que "atualizam todos os drivers".' ($disp | Select-Object -First 6 | ForEach-Object { "$(if ($_.Name) { $_.Name } else { 'Dispositivo sem nome' }) (código $($_.ConfigManagerErrorCode))" }) }
  else { New-AchadoPW 0 'DISPOSITIVO' 'Todos os dispositivos conectados estão funcionando.' }
}

function Test-DesligamentosPW {
  $desde = (Get-Date).AddDays(-30)
  $azul = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $desde })
  foreach ($g in ($azul | Group-Object { (Get-CulpadoTelaAzulPW (Get-CampoPW $_ 0)).Hex })) {
    $c = Get-CulpadoTelaAzulPW $g.Name
    New-AchadoPW 3 "TELA-AZUL-$($c.Hex)" "O PC teve tela azul $(Get-VezesPW $g.Count) em 30 dias. Suspeito: $($c.Suspeito)." 'Mande o código em github.com/devchell/pack-windows/issues. Ele ajuda a achar a causa.' "Código: $($c.Hex). Última: $(Get-QuandoPW $g.Group)"
  }
  $k41 = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $desde })
  $seco = @($k41 | Where-Object { (Get-CampoPW $_ 0) -in '0', '' })
  if ($seco.Count) { New-AchadoPW $(if ($seco.Count -ge 3) { 3 } else { 2 }) 'DESLIGOU-SEM-AVISO' "O PC desligou ou reiniciou sem aviso $(Get-VezesPW $seco.Count) em 30 dias." 'Queda de luz e botão segurado também contam. Se aconteceu com o PC trabalhando pesado, suspeite da fonte ou de calor.' "Última: $(Get-QuandoPW $seco)" }
  if (-not $azul.Count -and -not $k41.Count) { New-AchadoPW 0 'DESLIGAMENTOS' 'Nenhuma tela azul ou desligamento repentino em 30 dias.' }

  $calor = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 86; StartTime = $desde })
  if ($calor.Count) { New-AchadoPW 3 'CALOR-DESLIGOU' "O PC desligou por calor $(Get-VezesPW $calor.Count) em 30 dias." 'Limpe a poeira e confira se as ventoinhas giram. Em notebook, veja também a pasta térmica.' "Última: $(Get-QuandoPW $calor)" }
  $freio = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Processor-Power'; Id = 37; StartTime = $desde })
  if ($freio.Count) { New-AchadoPW 2 'CPU-LIMITADA' 'A placa-mãe limitou a velocidade do processador nos últimos 30 dias.' 'Em notebook, use o carregador original. Em qualquer PC, verifique calor e plano de energia.' "Última: $(Get-QuandoPW $freio)" }
  $bat = @(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
  if (@($bat | Where-Object { $_.BatteryStatus -eq 1 }).Count) { New-AchadoPW 1 'NA-BATERIA' 'O notebook está na bateria agora, e assim ele perde desempenho.' 'Para ter o desempenho completo, ligue o carregador.' }
}

function Test-RecentesPW {
  $desde = (Get-Date).Date.AddDays(-$DiasRecentes)
  $chaves = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
  $prog = foreach ($k in $chaves) {
    foreach ($i in @(Get-ChildItem -LiteralPath $k -ErrorAction SilentlyContinue)) {
      $n = $i.GetValue('DisplayName'); $q = [string]$i.GetValue('InstallDate'); $dt = [datetime]::MinValue
      if ($n -and $i.GetValue('SystemComponent') -ne 1 -and [datetime]::TryParseExact($q, 'yyyyMMdd', [Globalization.CultureInfo]::InvariantCulture, 'None', [ref]$dt) -and $dt -ge $desde) { [pscustomobject]@{ Nome = "$n"; Data = $dt } }
    }
  }
  $prog = @($prog | Sort-Object Data -Descending | Sort-Object Nome -Unique | Sort-Object Data -Descending)
  if ($prog.Count) {
    $det = @($prog | Select-Object -First 12 | ForEach-Object { "$($_.Data.ToString('dd/MM')): $($_.Nome)" })
    if ($prog.Count -gt 12) { $det += "E mais $($prog.Count - 12)." }
    New-AchadoPW 1 'RECENTE-PROGRAMAS' "$(Get-QtdPW $prog.Count 'programa instalado ou atualizado' 'programas instalados ou atualizados') em $DiasRecentes dias." 'Se o problema começou em uma dessas datas, desconfie primeiro do que entrou naquele dia.' $det
  } else { New-AchadoPW 0 'RECENTE-PROGRAMAS' "Nenhum programa com data de instalação nos últimos $DiasRecentes dias." '' 'Nem todo programa informa a data, então pode faltar algum.' }
  $kb = @(Get-HotFix -ErrorAction SilentlyContinue | Where-Object { $_.InstalledOn -and $_.InstalledOn -ge $desde } | Sort-Object InstalledOn -Descending)
  if ($kb.Count) { New-AchadoPW 1 'RECENTE-WINDOWS' "$(Get-QtdPW $kb.Count 'atualização' 'atualizações') do Windows em $DiasRecentes dias." '' ($kb | Select-Object -First 6 | ForEach-Object { "$($_.InstalledOn.ToString('dd/MM')): $($_.HotFixID)" }) }
}

# ---------- medição com um programa aberto ----------
function Get-NvidiaPW([string]$Smi) {
  $l = & $Smi '--query-gpu=temperature.gpu,utilization.gpu,clocks_throttle_reasons.active,memory.used,memory.total' --format=csv,noheader,nounits 2>$null | Select-Object -First 1
  $p = "$l" -split ',\s*'
  if ($p.Count -lt 5) { return $null }
  $n = foreach ($x in $p) { $o = 0.0; if ([double]::TryParse($x, 'Float', [Globalization.CultureInfo]::InvariantCulture, [ref]$o)) { $o } else { $null } }
  $m = [int64]0; if ($p[2] -match '^0x') { $m = [Convert]::ToInt64($p[2], 16) }
  [pscustomobject]@{ Temp = $n[0]; Uso = $n[1]; Motivo = $m; Vram = $n[3]; VramTotal = $n[4] }
}

function Get-AmostraPW([int]$IdJogo, [string]$Smi, [int]$Nucleos, [hashtable]$Pesados) {
  $tot = Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -Filter "Name='_Total'"
  $mem = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
  $dsk = Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk | Where-Object Name -ne '_Total' | Sort-Object PercentIdleTime | Select-Object -First 1
  $gpu = 0.0
  foreach ($e in @(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -Filter "Name LIKE 'pid[_]$IdJogo[_]%'" -ErrorAction SilentlyContinue)) {
    if ($e.Name -like '*engtype_3D*' -or $e.Name -like '*engtype_Graphics*') { $gpu = [math]::Max($gpu, [double]$e.UtilizationPercentage) }
  }
  foreach ($p in @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter 'PercentProcessorTime>0 AND IDProcess>0')) {
    if ($p.IDProcess -in $IdJogo, $PID) { continue }
    $Pesados[($p.Name -replace '#\d+$')] += $p.PercentProcessorTime / $Nucleos
  }
  $nv = if ($Smi) { Get-NvidiaPW $Smi }
  [pscustomobject]@{
    Cpu = [double]$tot.PercentProcessorTime; Vel = [double]$tot.PercentProcessorPerformance; Lim = [double]$tot.PercentPerformanceLimit
    Ram = [double]$mem.AvailableMBytes; Commit = [double]$mem.PercentCommittedBytesInUse
    Disco = $(if ($dsk) { [math]::Max([double]0, 100 - [double]$dsk.PercentIdleTime) } else { 0 })
    Gpu = $gpu; Nv = [bool]$nv; GTemp = $nv.Temp; GUso = $nv.Uso; GMot = [int64]$nv.Motivo; Vram = $nv.Vram; VramTotal = $nv.VramTotal
  }
}

function Get-MediaPW($Lista, [string]$Campo) { [math]::Round([double]($Lista | Measure-Object $Campo -Average).Average, 1) }

function ConvertTo-AchadosMedicaoPW($Amostras, [hashtable]$Pesados) {
  if (@($Amostras).Count -lt 6) { New-AchadoPW -1 'JOGO-POUCO-TEMPO' 'A medição foi curta demais para dizer algo.' 'Deixe o programa aberto por pelo menos 1 minuto.'; return }
  # A primeira leitura dos contadores pode sair errada.
  $a = @($Amostras | Select-Object -Skip 1); $n = $a.Count; $t = [math]::Max(1, [math]::Floor($n / 3))
  $c = @($a | Select-Object -First $t); $f = @($a | Select-Object -Last $t)
  $parte = { param($Teste) 100 * @($a | Where-Object $Teste).Count / $n }
  $r = @(
    if ((& $parte { $_.Vel -lt 85 -and $_.Cpu -gt 20 }) -ge 15) { New-AchadoPW 3 'JOGO-CPU-LENTA' 'O processador rodou abaixo da velocidade normal durante a medição.' 'Verifique calor, poeira e o plano de energia. Notebook precisa estar no carregador.' "Velocidade média: $(Get-NumeroPW (Get-MediaPW $a 'Vel'))% da base." }
    elseif ((Get-MediaPW $f 'Vel') -lt 0.8 * (Get-MediaPW $c 'Vel')) { New-AchadoPW 2 'JOGO-CPU-CAIU' 'O processador foi perdendo velocidade ao longo da medição.' 'Isso combina com calor. Limpe a poeira e meça de novo.' "De $(Get-NumeroPW (Get-MediaPW $c 'Vel'))% para $(Get-NumeroPW (Get-MediaPW $f 'Vel'))%." }
    if ((& $parte { $_.Lim -gt 0 -and $_.Lim -lt 95 }) -ge 15) { New-AchadoPW 3 'JOGO-CPU-LIMITE' 'O Windows ou a placa-mãe limitou o processador durante a medição.' 'Confira o plano de energia. Em notebook, confira também o carregador.' "Limite médio: $(Get-NumeroPW (Get-MediaPW $a 'Lim'))%." }
    if ((& $parte { $_.GMot -band 0x68 }) -ge 5) { New-AchadoPW 3 'JOGO-GPU-CALOR' 'A placa de vídeo reduziu a velocidade por calor ou proteção.' 'Limpe a poeira e melhore a entrada de ar do gabinete.' "Temperatura máxima: $(($a | Measure-Object GTemp -Maximum).Maximum) °C." }
    if ((& $parte { $_.GMot -band 0x80 }) -ge 5) { New-AchadoPW 3 'JOGO-GPU-ENERGIA' 'A placa de vídeo foi freada por falta de energia.' 'Confira os cabos de energia da placa e a potência da fonte.' }
    if ((& $parte { $_.Ram -lt 1024 }) -ge 15) { New-AchadoPW 3 'JOGO-RAM' 'Faltou memória RAM: menos de 1 GB livre em boa parte do tempo.' 'Feche o navegador e outros programas que não estiver usando.' }
    if ((& $parte { $_.Commit -gt 90 }) -ge 15) { New-AchadoPW 3 'JOGO-MEMORIA' 'A memória total do Windows ficou quase no limite.' 'Feche programas e confira se há espaço livre no disco do Windows.' }
    if ((& $parte { $_.Disco -gt 90 }) -ge 20) { New-AchadoPW 2 'JOGO-DISCO' 'Um disco ficou perto de 100% de uso.' 'Veja se havia download ou atualização rodando junto.' }
    if ((& $parte { $_.VramTotal -and $_.Vram -gt 0.95 * $_.VramTotal }) -ge 15) { New-AchadoPW 2 'JOGO-VRAM' 'A memória da placa de vídeo ficou cheia.' 'Baixe a qualidade gráfica no programa que você mediu.' }
    if ($a[0].Nv -and (Get-MediaPW $a 'Gpu') -gt 30 -and (Get-MediaPW $a 'GUso') -lt 5) { New-AchadoPW 3 'JOGO-VIDEO-ERRADO' 'O programa parece usar o vídeo integrado, e não a placa NVIDIA.' 'Confira se o cabo do monitor está ligado na placa de vídeo.' }
    foreach ($p in ($Pesados.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5)) {
      $m = [math]::Round($p.Value / @($Amostras).Count, 1)
      if ($m -ge 8) { New-AchadoPW 2 'JOGO-PROGRAMA' "O programa ""$($p.Key)"" usou $(Get-NumeroPW $m)% do processador durante a medição." 'Se você não precisa dele agora, feche.  Se não conhece, pergunte em github.com/devchell/pack-windows/issues antes de mexer.' }
    }
  )
  if ($r.Count) { $r } else { New-AchadoPW 0 'JOGO' 'Nenhum gargalo claro durante a medição.' }
  New-AchadoPW 1 'JOGO-MEDIAS' 'Médias da medição' '' @("Processador: $(Get-NumeroPW (Get-MediaPW $a 'Cpu'))%", "RAM livre: $(Get-NumeroPW ((Get-MediaPW $a 'Ram') / 1024)) GB", "Uso da placa de vídeo: $(Get-NumeroPW (Get-MediaPW $a 'Gpu'))%", $(if ($a[0].Nv) { "Temperatura da placa de vídeo: $(Get-NumeroPW (Get-MediaPW $a 'GTemp')) °C" }))
}

function Get-JogosAbertosPW {
  # Lista pelo título da janela e pela memória. O processo do programa não é aberto nem tocado.
  $fora = 'explorer', 'chrome', 'msedge', 'firefox', 'opera', 'brave', 'discord', 'spotify', 'steamwebhelper', 'code', 'claude', 'applicationframehost', 'textinputhost', 'systemsettings'
  @(Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.WorkingSet64 -gt 200MB -and $fora -notcontains $_.Name -and $_.Name -notmatch ' client$|clientservices$|launcher$' } | Sort-Object WorkingSet64 -Descending | Select-Object -First 9)
}

function Invoke-MedicaoPW([int]$Segundos = 900) {
  Show-TopoPW 2
  $jogos = @(Get-JogosAbertosPW)
  if (-not $jogos.Count) { Write-ParagrafoPW 'Não achei um programa aberto. Abra o programa que fica lento e volte aqui.' 'Atencao'; Wait-EnterPW; return }
  Write-PW '  Qual programa você quer medir?'
  Write-PW ''
  for ($i = 0; $i -lt $jogos.Count; $i++) { Write-PW "   $($i + 1)  $($jogos[$i].Name)" }
  Write-PW '   0  Voltar'
  do { $r = Read-RespostaPW 'Número:'; if ($r -in '0', 'v', 'voltar') { return }; $e = ConvertTo-EscolhasPW $r $jogos.Count } while ($e.Count -ne 1)
  $jogo = $jogos[$e[0] - 1]
  Show-TopoPW 3
  Write-ParagrafoPW "Use o programa normalmente por $(Get-QtdPW ([math]::Ceiling($Segundos / 60)) 'minuto' 'minutos'). Eu só leio os medidores do Windows, sem tocar no programa."
  $clique = if ($PackHost) { '' } else { ' Não clique dentro desta janela: o clique pausa a medição.' }
  Write-ParagrafoPW "$(Get-ComoPararPW) para terminar antes, ou feche o programa.$clique" 'Fraco'
  Write-PW ''
  $smi = Join-Path $PW.Sis 'nvidia-smi.exe'; if (-not [IO.File]::Exists($smi)) { $smi = '' }
  $nuc = [math]::Max(1, [Environment]::ProcessorCount)
  $am = New-Object Collections.Generic.List[object]; $pes = @{}
  $t = [Diagnostics.Stopwatch]::StartNew(); $parar = $false
  while (-not $parar -and $t.Elapsed.TotalSeconds -lt $Segundos -and (Get-Process -Id $jogo.Id -ErrorAction SilentlyContinue)) {
    $am.Add((Get-AmostraPW $jogo.Id $smi $nuc $pes))
    $txt = '  Medindo  {0}  {1:mm\:ss} de {2:mm\:ss}' -f (Get-BarraPW $t.Elapsed.TotalSeconds $Segundos), $t.Elapsed, [timespan]::FromSeconds($Segundos)
    if (-not [Console]::IsOutputRedirected) { Write-PW "`r$txt" 'Destaque' -MesmaLinha }
    for ($k = 0; $k -lt 16 -and -not $parar; $k++) {
      Start-Sleep -Milliseconds 250
      if (Test-TeclaPararPW) { $parar = $true }
    }
  }
  Write-PW ''
  Show-ResultadoPW @(ConvertTo-AchadosMedicaoPW $am.ToArray() $pes)
}

# ---------- telas ----------
$script:Testes = @(
  [pscustomobject]@{ Titulo = 'Erros do Windows e de programas'; Faz = "Lê os erros que o Windows anotou nos últimos $DiasErros dias e agrupa os repetidos."; Impacto = 'Nenhum. Só leitura.'; Pros = 'Mostra qual programa ou serviço vem falhando.'; Contras = 'Todo PC tem alguns erros antigos, e nem todo erro é um problema.'; Risco = 'Nenhum.'; Volta = 'Não precisa, nada é alterado.'; Acao = { Test-ErrosPW } }
  [pscustomobject]@{ Titulo = 'Discos: saúde, erros e espaço'; Faz = 'Pergunta a cada disco se ele está saudável, vê o espaço livre e procura falhas de leitura.'; Impacto = 'Nenhum. Só leitura.'; Pros = 'Pode avisar antes de você perder arquivos.'; Contras = 'Um disco pode falhar sem avisar. Mantenha cópia do que importa.'; Risco = 'Nenhum.'; Volta = 'Não precisa, nada é alterado.'; Acao = { Test-DiscosPW } }
  [pscustomobject]@{ Titulo = 'Vídeo, drivers e peças'; Faz = 'Procura quedas do driver de vídeo, erros de hardware e dispositivos com problema.'; Impacto = 'Nenhum. Só leitura.'; Pros = 'Ajuda a explicar tela preta, programa que fecha e travada.'; Contras = 'Aponta o suspeito, mas não testa a peça.'; Risco = 'Nenhum.'; Volta = 'Não precisa, nada é alterado.'; Acao = { Test-DriversPW } }
  [pscustomobject]@{ Titulo = 'Tela azul, desligamento e calor'; Faz = 'Procura telas azuis, desligamentos repentinos e avisos de calor dos últimos 30 dias.'; Impacto = 'Nenhum. Só leitura.'; Pros = 'Traduz o código da tela azul para um suspeito.'; Contras = 'Queda de luz aparece igual a defeito na fonte.'; Risco = 'Nenhum.'; Volta = 'Não precisa, nada é alterado.'; Acao = { Test-DesligamentosPW } }
  [pscustomobject]@{ Titulo = 'O que mudou há pouco tempo'; Faz = "Lista programas e atualizações dos últimos $DiasRecentes dias."; Impacto = 'Nenhum. Só leitura.'; Pros = 'Bom para problema que começou "do nada".'; Contras = 'Alguns programas não informam a data de instalação.'; Risco = 'Nenhum.'; Volta = 'Não precisa, nada é alterado.'; Acao = { Test-RecentesPW } }
)
$script:OpcaoMedir = [pscustomobject]@{ Titulo = 'Medir o PC durante o uso'; Faz = 'Lê uso, velocidade e temperatura a cada 4 segundos, por até 15 minutos, com o programa que fica lento aberto.'; Impacto = 'Uso pequeno de processador durante a medição.'; Pros = 'Mostra o que está segurando o PC: calor, memória, disco ou outro programa.'; Contras = 'Precisa que você use o PC durante a medição. A temperatura só aparece em placa NVIDIA.'; Risco = 'Nenhum. Só lê, não toca no programa.'; Volta = 'Não precisa, nada é alterado.' }

# O que outro script do pack consegue arrumar. O resto só quem usa o PC resolve.
function Get-ConsertosPW($Achados) {
  $doWindows = '^(explorer|dwm|svchost|searchhost|startmenuexperiencehost)\.exe '
  $arquivos = @($Achados | Where-Object { $_.Codigo -eq 'ERRO-ATUALIZACAO' -or ($_.Codigo -eq 'APP-FECHOU' -and $_.Titulo -match $doWindows) }).Count
  $disco = @($Achados | Where-Object Codigo -eq 'ERRO-ARQUIVOS-DISCO').Count
  $c = @()
  if ($arquivos -or $disco) {
    $passos = @(
      if ($disco) { 'Toque em "Verificar o disco do Windows". Se achar erro, responda Sim para corrigir.' }
      if ($arquivos) { 'Toque em "Verificar os arquivos do Windows". Se achar defeito, responda Sim para reparar.' }
    )
    $c += @{ Menu = 'Arrumar o Windows'; Pasta = 'Reparo-do-Windows'; Passos = $passos }
  }
  if (@($Achados | Where-Object Codigo -eq 'ESPACO-SISTEMA').Count) {
    $c += @{ Menu = 'Liberar espaço no disco'; Pasta = 'Limpeza'; Passos = @('Escolha o que quer limpar. Cada opção explica antes o que apaga.') }
  }
  if (@($Achados | Where-Object Codigo -eq 'CPU-LIMITADA').Count) {
    $c += @{ Menu = 'Ajustar o plano de energia'; Pasta = 'FPS'; Passos = @('Toque em "Plano de energia de alto desempenho". Em notebook, deixe na tomada.') }
  }
  if (@($Achados | Where-Object { $_.Codigo -in 'JOGO-RAM', 'JOGO-MEMORIA', 'JOGO-PROGRAMA' }).Count) {
    $c += @{ Menu = 'Fechar programas pesados'; Pasta = 'Processos-e-Boot'; Passos = @('Toque em "Fechar programas que você escolher". Salve seus arquivos antes.') }
  }
  , $c
}

function Start-ConsertoPW($Conserto) {
  $nome = $Conserto.Pasta
  $bat = if ($PSScriptRoot) { Join-Path $PSScriptRoot "$nome\$nome.bat" }
  Show-TopoPW 4
  if (-not $bat -or -not [IO.File]::Exists($bat)) {
    Write-ParagrafoPW "Não achei a pasta $nome junto deste script. Extraia o zip inteiro e abra o Diagnóstico de novo." 'Atencao'
    Wait-EnterPW; return
  }
  Write-PW "  $($Conserto.Menu)" 'Destaque'; Write-PW ''
  Write-ParagrafoPW 'Vai abrir outra janela. O Windows pede permissão de administrador.'
  Write-PW ''
  Write-ParagrafoPW 'Na janela nova:'
  foreach ($p in $Conserto.Passos) { Write-ParagrafoPW $p 'Texto' 4 }
  Write-PW ''
  if (Read-SimNaoPW 'Abrir agora?') {
    Start-Process (Join-Path $PW.Sis 'cmd.exe') -ArgumentList "/d /s /c `"`"$bat`"`""
    Write-PW '  Aberto. Continue na outra janela.' 'Bom'; Wait-EnterPW
  }
}

function Show-ResultadoPW($Achados) {
  $quando = Get-Date -Format 'yyyyMMdd-HHmmss'
  $arq = Join-Path $PW.PastaUsuario "relatorios\diagnostico-$quando.txt"
  Save-TextoPW $arq (ConvertTo-RelatorioPW $Achados (Get-NomeWindowsPW (Get-SistemaPW)))
  $consertos = Get-ConsertosPW $Achados
  while ($true) {
    Show-TopoPW 4
    Show-AchadosPW $Achados
    Write-PW ''
    $g = @($Achados | Where-Object Nivel -eq 3).Count; $m = @($Achados | Where-Object Nivel -eq 2).Count; $x = @($Achados | Where-Object Nivel -eq -1).Count
    if ($g) { Write-ParagrafoPW "$(Get-QtdPW $g 'item grave' 'itens graves'). Comece pelo primeiro da lista." 'Ruim' }
    elseif ($m) { Write-ParagrafoPW "$(Get-QtdPW $m 'item' 'itens') para olhar com calma. Nada grave nestes testes." 'Atencao' }
    else { Write-ParagrafoPW 'Nada preocupante encontrado nestes testes.' 'Bom' }
    if ($x) { Write-ParagrafoPW "$(Get-QtdPW $x 'item não pôde ser verificado' 'itens não puderam ser verificados')." 'Fraco' }
    if (@($Achados | Where-Object { $_.Codigo -in 'DESLIGOU-SEM-AVISO', 'CALOR-DESLIGOU' }).Count) {
      Write-ParagrafoPW 'Desligar sozinho nenhum script conserta. Confira a fonte, o cabo de energia e a temperatura.' 'Atencao'
    }
    Write-PW ''
    Write-PW '   1  Abrir o relatório completo'
    for ($i = 0; $i -lt $consertos.Count; $i++) { Write-PW "   $($i + 2)  $($consertos[$i].Menu)" }
    Write-PW '   0  Voltar ao menu'
    $r = Read-RespostaPW 'Número:'
    if ($r -eq '1') { Start-Process (Join-Path $PW.Sis 'notepad.exe') -ArgumentList "`"$arq`""; Write-ParagrafoPW 'Abri o relatório no Bloco de Notas. Se ele não apareceu, clique no ícone dele na barra de tarefas.' 'Fraco'; Wait-EnterPW }
    elseif ($r -match '^[23]$' -and ([int]$r - 2) -lt $consertos.Count) { Start-ConsertoPW $consertos[[int]$r - 2] }
    elseif ($r -in '0', 'v', 'voltar', '') { return }
  }
}

function Invoke-TestesPW([int[]]$Quais) {
  Show-TopoPW 3
  $r = New-Object Collections.Generic.List[object]; $i = 0
  foreach ($q in $Quais) {
    $t = $Testes[$q - 1]
    Write-AndamentoPW $i $Quais.Count $t.Titulo
    try { foreach ($a in @(& $t.Acao)) { if ($a) { $r.Add($a) } } }
    catch { $r.Add((New-AchadoPW -1 "FALHOU-TESTE-$q" "Não consegui terminar: $($t.Titulo)." '' $_.Exception.Message)); Write-LogPW "Teste ${q}: $($_.Exception.Message)" }
    $i++
    Write-AndamentoPW $i $Quais.Count $t.Titulo
  }
  Write-PW ''
  , $r.ToArray()
}

function Read-UltimaEscolhaPW {
  $a = Join-Path $PW.PastaUsuario 'Diagnostico\escolha.txt'
  if (-not [IO.File]::Exists($a)) { return , @() }
  , (ConvertTo-EscolhasPW ([IO.File]::ReadAllText($a)).Trim() $Testes.Count)
}

function Select-TestesPW {
  $ultima = Read-UltimaEscolhaPW; $erro = ''
  while ($true) {
    Show-TopoPW 2
    if ($erro) { Write-PW "  $erro" 'Atencao'; Write-PW ''; $erro = '' }
    Write-PW '  Quais testes você quer?'; Write-PW ''
    for ($i = 0; $i -lt $Testes.Count; $i++) { Write-PW "   $($i + 1)  $($Testes[$i].Titulo)"; Set-AjudaPW ($i + 1) $Testes[$i] }
    Write-PW ''
    Write-ParagrafoPW 'Pode juntar: 1,3 ou 2-4. Digite ? e o número para ler sobre um teste, por exemplo ?2. 0 volta.' 'Fraco'
    if ($ultima.Count) { Write-ParagrafoPW "Enter repete a última escolha: $($ultima -join ', ')." 'Fraco' }
    $r = Read-RespostaPW 'Testes:'
    if ($r -in '0', 'v', 'voltar') { return , @() }
    if ($r -match '^\?\s*(\d)$' -and [int]$Matches[1] -in 1..$Testes.Count) { $n = [int]$Matches[1]; Show-TopoPW 2; Show-OpcaoPW $Testes[$n - 1]; Wait-EnterPW; continue }
    $e = if (-not $r -and $ultima.Count) { $ultima } else { ConvertTo-EscolhasPW $r $Testes.Count }
    if ($e.Count) { Save-TextoPW (Join-Path $PW.PastaUsuario 'Diagnostico\escolha.txt') @($e -join ','); return , $e }
    $erro = 'Não entendi. Tente de novo.'
  }
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Initialize-TelaPW @('Conferir o Windows', 'Escolher', 'Analisar', 'Ver o resultado')
  # A mesma pasta em que o .bat salvou os dados.
  if ($Pasta) { $PW.PastaUsuario = [IO.Path]::GetDirectoryName($Pasta) }
  [void][IO.Directory]::CreateDirectory($PW.PastaUsuario)
  $PW.Log = Join-Path $PW.PastaUsuario 'diagnostico.log'
  Show-TopoPW 1
  $s = Get-SistemaPW
  $motivos = @(Test-ConferenciaPW $s (Read-ColetaPW $Pasta))
  if ($motivos.Count) { Show-FalhaPW 'Parei na conferência.' ($motivos -join ' ') ''; Wait-EnterPW 'Enter para fechar'; return }
  Write-LogPW "Início. $(Get-NomeWindowsPW $s)"
  while ($true) {
    Show-TopoPW 2
    Write-PW "  $(Get-NomeWindowsPW $s)" 'Fraco'
    Write-PW ''
    Write-PW '   1  Analisar tudo' -MesmaLinha; Write-PW '   (recomendado, até 1 minuto)' 'Fraco'
    Write-PW '   2  Escolher os testes'
    Write-PW '   3  Medir o PC durante o uso'
    Write-PW '   4  Abrir os relatórios antigos'
    Write-PW '   0  Sair'
    Write-PW ''
    Write-ParagrafoPW 'A análise só lê. Quando der para arrumar, o resultado mostra o caminho e pergunta antes.' 'Fraco'
    switch (Read-RespostaPW 'Número:') {
      '1' { Show-ResultadoPW (Invoke-TestesPW (1..$Testes.Count)) }
      '2' { $e = Select-TestesPW; if ($e.Count) { Show-ResultadoPW (Invoke-TestesPW $e) } }
      '3' { Show-TopoPW 2; Show-OpcaoPW $OpcaoMedir; if (Read-SimNaoPW 'Quer medir agora?') { Invoke-MedicaoPW } }
      '4' { $d = Join-Path $PW.PastaUsuario 'relatorios'; [void][IO.Directory]::CreateDirectory($d); Start-Process (Join-Path $env:SystemRoot 'explorer.exe') -ArgumentList "`"$d`"" }
      { $_ -in '0', 's', 'sair' } { Write-PW ''; Write-PW '  Até mais. Pode fechar a janela.' 'Bom'; return }
    }
  }
}
