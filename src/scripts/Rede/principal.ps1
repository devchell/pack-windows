# Rede: as opções 1 a 6 só leem. As opções de reset mudam a rede, sempre com confirmação e cópia da configuração antes.
$so = 'Nada para desfazer: esta opção só lê.'
$script:Juntas = @('1','2','3','4','5','6','15','12','13','14','16','11','10','8','9')
$script:Itens = @(
  @{ Id = '1'; Secao = 'Medir (envia testes curtos para fora)'; Titulo = 'Analisar a conexão'; Faz = 'Mede o tempo de resposta e a perda até o seu roteador e até a internet, ao mesmo tempo, por uns 30 segundos.'; Impacto = 'Envia pings para 1.1.1.1 (Cloudflare) e 8.8.8.8 (Google).'; Pros = 'Mostra se o problema está dentro de casa ou depois do roteador.'; Contras = 'Alguns roteadores não respondem ping. Nesse caso eu aviso e não chuto.'; Risco = 'Nenhum.'; Volta = $so }
  @{ Id = '2'; Secao = 'Medir (envia testes curtos para fora)'; Titulo = 'Comparar servidores de DNS'; Faz = 'Pergunta o endereço de cinco sites conhecidos ao seu DNS atual e a três públicos, e compara o tempo.'; Impacto = 'Envia umas 40 consultas de DNS. Leva menos de um minuto.'; Pros = 'Você descobre se o DNS está atrasando a abertura dos sites.'; Contras = 'DNS não muda a velocidade nem o ping da internet.'; Risco = 'Nenhum. Eu não troco o seu DNS.'; Volta = $so }
  @{ Id = '3'; Secao = 'Medir (envia testes curtos para fora)'; Titulo = 'Medir a estabilidade por 5 minutos'; Faz = 'Testa o roteador e a internet uma vez por segundo e anota cada queda com o horário.'; Impacto = 'Envia um teste por segundo. Dá para parar antes do fim.'; Pros = 'Pega a queda rápida que o teste curto não vê.'; Contras = 'Só mostra o que acontecer nesses minutos. Rode na hora em que a internet falhar.'; Risco = 'Nenhum.'; Volta = $so }
  @{ Id = '4'; Secao = 'Olhar o seu PC (nada sai daqui)'; Titulo = 'Wi-Fi: sinal, canal e banda'; Faz = 'Mostra a força do sinal e se você está na faixa de 2,4 ou de 5 GHz.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Explica muita travada de quem joga no Wi-Fi.'; Contras = 'O Windows 11 pode pedir a permissão de localização para mostrar isso.'; Risco = 'Nenhum. O nome da rede não entra no relatório.'; Volta = $so }
  @{ Id = '5'; Secao = 'Olhar o seu PC (nada sai daqui)'; Titulo = 'Programas usando a internet agora'; Faz = 'Lista os programas com conexão aberta e quantas cada um tem.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Acha o download ou o backup que está disputando a sua internet.'; Contras = 'Não mede a velocidade de cada um. Alguns programas usam outro tipo de conexão e podem não aparecer.'; Risco = 'Nenhum. Eu não fecho nada.'; Volta = $so }
  @{ Id = '6'; Secao = 'Olhar o seu PC (nada sai daqui)'; Titulo = 'Placa de rede e cabo'; Faz = 'Confere a velocidade do cabo, o modo de transmissão, os erros e a data do driver.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Descobre cabo ruim que derruba a placa para 100 Mbps.'; Contras = 'A placa pode ser de 100 Mbps de fábrica.'; Risco = 'Nenhum.'; Volta = $so }
)
$script:Fora = '1.1.1.1', '8.8.8.8'

function Get-PlacaUsoPW {
  # A placa que leva para a internet é a da rota padrão com a menor métrica.
  $r = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object { [int]$_.RouteMetric + [int]$_.InterfaceMetric } | Select-Object -First 1
  if (-not $r) { return }
  $a = Get-NetAdapter -InterfaceIndex $r.InterfaceIndex -IncludeHidden -ErrorAction SilentlyContinue | Select-Object -First 1
  $rot = if ($r.NextHop -and $r.NextHop -ne '0.0.0.0') { [string]$r.NextHop } else { '' }
  $tipo = if (-not $a) { 'outra' } elseif ($a.NdisPhysicalMedium -eq 9) { 'wifi' } elseif ($a.Virtual -or -not $rot) { 'virtual' } else { 'cabo' }
  [pscustomobject]@{ Indice = $r.InterfaceIndex; Roteador = $rot; Tipo = $tipo; Nome = $(if ($a) { [string]$a.InterfaceDescription } else { '' }) }
}

function Test-PingPW([string]$Alvo, [int]$Espera = 1000) {
  $p = New-Object Net.NetworkInformation.Ping
  try { $r = $p.Send($Alvo, $Espera); if ($r.Status -eq 'Success') { [int]$r.RoundtripTime } else { -1 } } catch { -1 } finally { $p.Dispose() }
}

function Test-PortaPW([string]$Alvo, [int]$Espera = 1500) {
  # Para rede que bloqueia ping: tempo para abrir uma conexão comum, a mesma que o navegador usa.
  $c = New-Object Net.Sockets.TcpClient
  try {
    $t = [Diagnostics.Stopwatch]::StartNew(); $h = $c.BeginConnect($Alvo, 443, $null, $null)
    if ($h.AsyncWaitHandle.WaitOne($Espera) -and $c.Connected) { [int]$t.ElapsedMilliseconds } else { -1 }
  } catch { -1 } finally { $c.Close() }
}

function Test-ForaPW([string]$Alvo, [bool]$PorPorta) { if ($PorPorta) { Test-PortaPW $Alvo } else { Test-PingPW $Alvo } }

function Test-SoPortaPW {
  # Verdadeiro quando o ping para fora não passa, mas a conexão comum passa.
  foreach ($n in 1..2) { foreach ($a in $script:Fora) { if ((Test-PingPW $a) -ge 0) { return $false } } }
  foreach ($a in $script:Fora) { if ((Test-PortaPW $a) -ge 0) { return $true } }
  $false
}

function Get-ResumoPingPW([int[]]$Tempos) {
  $ok = @($Tempos | Where-Object { $_ -ge 0 }); $n = @($Tempos).Count
  $dif = @(for ($i = 1; $i -lt $ok.Count; $i++) { [math]::Abs($ok[$i] - $ok[$i - 1]) })
  [pscustomobject]@{
    Total = $n; Perdidos = $n - $ok.Count; Perda = $(if ($n) { [math]::Round(100 * ($n - $ok.Count) / $n, 1) } else { 0 })
    Media = $(if ($ok.Count) { [math]::Round(($ok | Measure-Object -Average).Average) } else { -1 })
    Variacao = $(if ($dif.Count) { [math]::Round(($dif | Measure-Object -Average).Average, 1) } else { 0 })
    Pior = $(if ($ok.Count) { ($ok | Measure-Object -Maximum).Maximum } else { -1 })
  }
}

function Get-TextoPingPW([string]$Nome, $R) {
  if ($R.Media -lt 0) { return "${Nome}: não respondeu" }
  "${Nome}: média $($R.Media) ms, variação $(Get-NumeroPW $R.Variacao) ms, pior $($R.Pior) ms, perda $(Get-NumeroPW $R.Perda)% ($($R.Perdidos) de $($R.Total))"
}

function Get-AvaliacaoConexaoPW($Roteador, $Internet, [string]$Tipo, [switch]$Longo) {
  # $Roteador vazio ou sem resposta nenhuma: não dá para culpar nem inocentar a rede de casa.
  $det = @($(if ($Roteador) { Get-TextoPingPW 'Roteador' $Roteador }), (Get-TextoPingPW 'Internet' $Internet))
  $casa = $Roteador -and $Roteador.Media -ge 0
  $dica = if ($Tipo -eq 'wifi') { 'Teste com cabo. Se melhorar, o problema é o Wi-Fi: chegue mais perto do roteador ou use a rede de 5 GHz.' } else { 'Troque o cabo de rede e a porta do roteador. Depois rode de novo.' }
  if ($Internet.Media -lt 0) {
    if ($casa) { return New-ItemPW 3 'sem-internet' 'O roteador responde, mas a internet não.' 'Reinicie o roteador e o modem. Se continuar, ligue para o provedor.' $det }
    return New-ItemPW 3 'sem-rede' 'Nem o roteador nem a internet responderam.' 'Confira o cabo ou o Wi-Fi e reinicie o roteador.' $det
  }
  $achou = $false
  if ($casa -and ($Roteador.Perda -ge 2 -or $Roteador.Media -gt 20 -or $Roteador.Variacao -gt 10)) {
    $achou = $true; New-ItemPW 2 'casa' 'O problema começa dentro de casa, entre o PC e o roteador.' $dica $det
  } else {
    $onde = if ($casa) { 'A rede de casa está boa. ' } else { '' }
    if ($Internet.Perda -ge 2) { $achou = $true; New-ItemPW 2 'perda' "$($onde)A conexão está perdendo pacotes no caminho até a internet." $(if ($Longo) { 'Mostre este relatório ao provedor.' } else { 'Use "Medir a estabilidade por 5 minutos" na hora do problema e mostre o relatório ao provedor.' }) $det }
    elseif ($Internet.Variacao -gt 15) { $achou = $true; New-ItemPW 2 'variacao' "$($onde)O tempo de resposta está oscilando muito." 'Pause downloads, streaming e backup. Rode de novo para comparar.' $det }
    elseif ($Internet.Media -gt 80) { $achou = $true; New-ItemPW 1 'lento' "$($onde)A resposta da internet está lenta." 'Pause downloads e rode de novo. Se continuar, fale com o provedor.' $det }
  }
  if (-not $casa) { New-ItemPW -1 'roteador-mudo' 'O roteador não respondeu ao teste. Isso é comum.' 'Não dá para separar a rede de casa do provedor. Compare com cabo e Wi-Fi.' }
  if (-not $achou) { New-ItemPW 0 'ok' 'A conexão respondeu bem durante este teste.' $(if ($Longo) { 'Se o problema não apareceu agora, rode de novo na hora em que a internet falhar.' } else { 'Se a internet falha só às vezes, use "Medir a estabilidade por 5 minutos" na hora do problema.' }) $det }
}

function Get-AvisosPlacaPW($Placa) {
  if ($Placa.Tipo -eq 'virtual') { New-ItemPW 1 'vpn' 'A internet está passando por uma VPN ou placa virtual.' 'Se você não precisa dela agora, desligue e rode de novo para comparar.' @($Placa.Nome) }
  elseif ($Placa.Tipo -eq 'wifi') { New-ItemPW 1 'wifi' 'Você está no Wi-Fi.' 'O cabo costuma oscilar menos.' }
}

function Invoke-ConexaoPW {
  $placa = Get-PlacaUsoPW
  if (-not $placa) { return New-ItemPW 3 'sem-rota' 'O Windows não tem um caminho para a internet agora.' 'Confira o cabo, o Wi-Fi e o modo avião.' }
  $porta = Test-SoPortaPW
  $rot = New-Object Collections.Generic.List[int]; $int = New-Object Collections.Generic.List[int]
  foreach ($n in 1..30) {
    Write-AndamentoPW $n 30 'Medindo' 'Rodada'
    $t = [Diagnostics.Stopwatch]::StartNew()
    if ($placa.Roteador) { $rot.Add((Test-PingPW $placa.Roteador)) }
    $int.Add((Test-ForaPW $script:Fora[$n % 2] $porta))
    $falta = 800 - $t.ElapsedMilliseconds; if ($falta -gt 0) { Start-Sleep -Milliseconds $falta }
  }
  Write-PW ''
  Get-AvaliacaoConexaoPW $(if ($rot.Count) { Get-ResumoPingPW $rot }) (Get-ResumoPingPW $int) $placa.Tipo
  Get-AvisosPlacaPW $placa
  if ($porta) { New-ItemPW 1 'ping-bloqueado' 'A sua rede bloqueia ping para fora. Medi pelo tempo de abrir uma conexão comum.' '' }
}

function Get-MedianaPW([double[]]$L) {
  if (-not $L.Count) { return -1 }
  $o = @($L | Sort-Object); $m = [math]::Floor($o.Count / 2)
  if ($o.Count % 2) { $o[$m] } else { ($o[$m - 1] + $o[$m]) / 2 }
}

function Get-AvaliacaoDnsPW($Medidas) {
  # Cada medida: Nome, Atual (bool), Tempo (mediana em ms, -1 sem resposta), Falhas, Total.
  $det = @($Medidas | Sort-Object { if ($_.Tempo -lt 0) { 99999 } else { $_.Tempo } } | ForEach-Object {
      "$($_.Nome): $(if ($_.Tempo -lt 0) { 'não respondeu' } else { "$(Get-NumeroPW ([math]::Round($_.Tempo))) ms" })$(if ($_.Tempo -ge 0 -and $_.Falhas) { ", $($_.Falhas) de $($_.Total) sem resposta" })" })
  $atual = @($Medidas | Where-Object { $_.Atual }); $vivos = @($atual | Where-Object { $_.Tempo -ge 0 })
  $pub = $Medidas | Where-Object { -not $_.Atual -and $_.Tempo -ge 0 } | Sort-Object Tempo | Select-Object -First 1
  if (-not $vivos.Count -and -not $pub) { return New-ItemPW 3 'dns-nada' 'Nenhum servidor de DNS respondeu.' 'Use "Analisar a conexão" para ver se há internet.' $det }
  if (-not $atual.Count) { return New-ItemPW -1 'dns-sem-atual' 'Não consegui descobrir qual DNS o seu PC usa.' '' $det }
  if (-not $vivos.Count) { return New-ItemPW 2 'dns-mudo' 'O seu DNS atual não respondeu.' 'Reinicie o roteador e rode de novo.' $det }
  $meu = ($vivos | Sort-Object Tempo | Select-Object -First 1).Tempo
  if (@($vivos | Where-Object { $_.Falhas * 5 -ge $_.Total }).Count) { New-ItemPW 2 'dns-falha' 'O seu DNS atual deixou perguntas sem resposta.' 'Isso faz site demorar ou não abrir. Reinicie o roteador e rode de novo.' $det }
  elseif ($pub -and $meu - $pub.Tempo -gt 20) { New-ItemPW 1 'dns-lento' "O DNS $($pub.Nome) respondeu mais rápido que o seu." 'Pode ajudar a abrir sites. Não muda o ping. Troque só se você souber voltar.' $det }
  else { New-ItemPW 0 'dns-ok' 'O seu DNS está respondendo bem. Trocar não traria diferença que você perceba.' '' $det }
}

function Measure-DnsPW([string]$Servidor, [string]$Dominio) {
  $t = [Diagnostics.Stopwatch]::StartNew()
  try { [void](Resolve-DnsName -Name $Dominio -Type A -Server $Servidor -DnsOnly -NoHostsFile -QuickTimeout -ErrorAction Stop); $t.Elapsed.TotalMilliseconds } catch { -1 }
}

function Invoke-DnsPW {
  $placa = Get-PlacaUsoPW
  $lista = @()
  if ($placa) {
    foreach ($s in @((Get-DnsClientServerAddress -InterfaceIndex $placa.Indice -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses | Where-Object { $_ } | Select-Object -First 2)) { $lista += @{ Nome = "O seu ($s)"; Ip = $s; Atual = $true } }
  }
  $meus = @($lista | ForEach-Object { $_.Ip })
  foreach ($x in @('Cloudflare', '1.1.1.1'), @('Google', '8.8.8.8'), @('Quad9', '9.9.9.9')) { if ($x[1] -notin $meus) { $lista += @{ Nome = "$($x[0]) ($($x[1]))"; Ip = $x[1]; Atual = $false } } }
  $sites = 'microsoft.com', 'google.com', 'wikipedia.org', 'github.com', 'mozilla.org'
  $tot = $lista.Count * $sites.Count * 2; $n = 0
  $medidas = foreach ($d in $lista) {
    [void](Measure-DnsPW $d.Ip 'example.com')
    $tempos = foreach ($volta in 1..2) { foreach ($site in $sites) { $n++; Write-AndamentoPW $n $tot $d.Nome 'Consulta'; Measure-DnsPW $d.Ip $site } }
    $bons = @($tempos | Where-Object { $_ -ge 0 })
    [pscustomobject]@{ Nome = $d.Nome; Atual = $d.Atual; Tempo = (Get-MedianaPW $bons); Falhas = @($tempos).Count - $bons.Count; Total = @($tempos).Count }
  }
  Write-PW ''
  Get-AvaliacaoDnsPW @($medidas)
}

function Get-QuedasPW($Amostras) {
  # Queda = três testes seguidos sem resposta da internet. Diz se o roteador sumiu junto.
  $ini = $null; $n = 0; $casa = 0
  $fecha = { if ($n -ge 3) { [pscustomobject]@{ Hora = $ini; Segundos = $n; EmCasa = ($casa * 2 -ge $n) } } }
  foreach ($a in $Amostras) {
    if ($a.I -lt 0) { if (-not $n) { $ini = $a.Hora }; $n++; if ($null -ne $a.R -and $a.R -lt 0) { $casa++ } }
    else { & $fecha; $n = 0; $casa = 0 }
  }
  & $fecha
}

function Get-AvaliacaoEstavelPW($Amostras, [string]$Tipo) {
  $int = Get-ResumoPingPW @($Amostras | ForEach-Object { $_.I })
  $r = @($Amostras | Where-Object { $null -ne $_.R } | ForEach-Object { $_.R })
  $rot = if ($r.Count) { Get-ResumoPingPW $r }
  $mudo = -not $rot -or $rot.Media -lt 0
  if ($mudo) { $Amostras = @($Amostras | ForEach-Object { [pscustomobject]@{ Hora = $_.Hora; I = $_.I; R = $null } }) }
  $quedas = @(Get-QuedasPW $Amostras)
  if ($quedas.Count -and $int.Media -ge 0) {
    $casa = @($quedas | Where-Object { $_.EmCasa }).Count
    $linhas = @(Limit-ListaPW @($quedas | ForEach-Object { "$($_.Hora.ToString('HH:mm:ss')): uns $($_.Segundos) s$(if ($_.EmCasa) { ', o roteador sumiu junto' })" }))
    $titulo = "A internet caiu $(Get-QtdPW $quedas.Count 'vez' 'vezes') durante o teste."
    if ($mudo) { New-ItemPW 2 'quedas' $titulo 'O roteador não responde ao teste, então não sei em qual lado foi. Repita com cabo.' $linhas }
    elseif ($casa * 2 -ge $quedas.Count) { New-ItemPW 2 'quedas-casa' "$titulo O roteador sumiu junto." $(if ($Tipo -eq 'wifi') { 'O problema está no Wi-Fi ou no roteador. Teste com cabo.' } else { 'O problema está no cabo, na porta ou no roteador. Troque o cabo primeiro.' }) $linhas }
    else { New-ItemPW 2 'quedas-fora' "$titulo O roteador continuou respondendo." 'O problema está depois do roteador. Mostre este relatório ao provedor.' $linhas }
  }
  $resto = @(Get-AvaliacaoConexaoPW $(if (-not $mudo) { $rot }) $int $Tipo -Longo)
  if ($quedas.Count) { $resto = @($resto | Where-Object { $_.Codigo -notin 'ok', 'perda' }) }
  $resto
}

function Invoke-EstavelPW([int]$Segundos = 300) {
  $placa = Get-PlacaUsoPW
  if (-not $placa) { return New-ItemPW 3 'sem-rota' 'O Windows não tem um caminho para a internet agora.' 'Confira o cabo, o Wi-Fi e o modo avião.' }
  $porta = Test-SoPortaPW
  Write-ParagrafoPW "Pode usar o PC normalmente. $(Get-ComoPararPW) para terminar antes." 'Fraco'
  $am = New-Object Collections.Generic.List[object]; $t = [Diagnostics.Stopwatch]::StartNew(); $parou = $false
  while ($t.Elapsed.TotalSeconds -lt $Segundos) {
    if (Test-TeclaPararPW) { $parou = $true; break }
    $v = [Diagnostics.Stopwatch]::StartNew()
    $am.Add([pscustomobject]@{ Hora = (Get-Date); R = $(if ($placa.Roteador) { Test-PingPW $placa.Roteador 900 }); I = (Test-ForaPW $script:Fora[$am.Count % 2] $porta) })
    Show-EsperaPW 'Medindo.' $t ([math]::Min(100, [int](100 * $t.Elapsed.TotalSeconds / $Segundos)))
    $falta = 1000 - $v.ElapsedMilliseconds; if ($falta -gt 0) { Start-Sleep -Milliseconds $falta }
  }
  Write-PW ''
  if ($am.Count -lt 20) { return New-ItemPW -1 'curto' 'O teste foi curto demais para dizer alguma coisa.' 'Deixe rodar por pelo menos meio minuto.' }
  Get-AvaliacaoEstavelPW $am.ToArray() $placa.Tipo
  Get-AvisosPlacaPW $placa
  if ($parou) { New-ItemPW 1 'parado' 'Você terminou o teste antes dos 5 minutos.' 'Um problema que aparece de vez em quando pode ter ficado de fora.' }
}

function ConvertFrom-WifiPW([string[]]$Linhas) {
  # Serve para o Windows em português e em inglês. Em outro idioma, os campos ficam vazios.
  $t = $Linhas -join "`n"
  $sinal = if ($t -match '(?mi)^\s*(?:Sinal|Signal)\s*:\s*(\d+)\s*%') { [int]$Matches[1] } else { -1 }
  $canal = if ($t -match '(?mi)^\s*(?:Canal|Channel)\s*:\s*(\d+)') { [int]$Matches[1] } else { 0 }
  $banda = if ($t -match '(?mi)^\s*(?:Banda|Band)\s*:\s*([\d.,]+)\s*GHz') { $Matches[1].Replace('.', ',') } elseif ($canal -ge 1 -and $canal -le 14) { '2,4' } elseif ($canal -ge 32) { '5' } else { '' }
  [pscustomobject]@{ Sinal = $sinal; Canal = $canal; Banda = $banda }
}

function Get-AvaliacaoWifiPW($W) {
  $det = @("Sinal: $($W.Sinal)%", $(if ($W.Banda) { "Faixa: $($W.Banda) GHz" }), $(if ($W.Canal) { "Canal: $($W.Canal)" }))
  if ($W.Sinal -lt 50) { New-ItemPW 2 'sinal-fraco' 'O sinal do Wi-Fi está fraco.' 'Chegue perto do roteador, tire obstáculos ou use cabo.' $det }
  elseif ($W.Sinal -lt 70) { New-ItemPW 1 'sinal-medio' 'O sinal do Wi-Fi está razoável.' 'Se a internet falhar, chegue mais perto do roteador.' $det }
  else { New-ItemPW 0 'sinal-bom' 'O sinal do Wi-Fi está bom.' '' $det }
  if ($W.Banda -eq '2,4') { New-ItemPW 1 'faixa-24' 'Você está na faixa de 2,4 GHz, a mais disputada pelos vizinhos.' 'Se o roteador tiver uma rede de 5 GHz e o sinal chegar bem, prefira ela.' }
}

function Invoke-WifiPW {
  $wifi = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.NdisPhysicalMedium -eq 9 })
  if (-not $wifi.Count) { return New-ItemPW 0 'sem-wifi' 'Este PC não tem uma placa de Wi-Fi ativa.' '' }
  if (-not @($wifi | Where-Object { $_.Status -eq 'Up' }).Count) { return New-ItemPW 0 'wifi-desligado' 'O Wi-Fi não está conectado agora.' 'Conecte e rode de novo, se quiser medir.' }
  $w = ConvertFrom-WifiPW @(& (Join-Path $PW.Sis 'netsh.exe') wlan show interfaces)
  if ($w.Sinal -lt 0) { return New-ItemPW -1 'wifi-negado' 'O Windows não deixou ler os dados do Wi-Fi.' 'No Windows 11, isso depende da permissão de localização, em Configurações, Privacidade e segurança.' }
  Get-AvaliacaoWifiPW $w
}

function Get-ConexoesPW {
  Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue | Where-Object { $_.RemoteAddress -notmatch '^(127\.|::1$|::ffff:127\.|0\.0\.0\.0$)' }
}

function Invoke-ProgramasRedePW {
  $con = @(Get-ConexoesPW)
  if (-not $con.Count) { return New-ItemPW 0 'nenhum' 'Nenhum programa com conexão aberta agora.' 'Alguns programas usam outro tipo de conexão e podem não aparecer aqui.' }
  $procs = @{}; foreach ($p in Get-Process) { $procs[[int]$p.Id] = $p }
  $linhas = $con | ForEach-Object { $p = $procs[[int]$_.OwningProcess]; [pscustomobject]@{ Nome = $(if ($p) { $p.ProcessName } else { 'programa que já fechou' }); Fora = [string]$_.RemoteAddress } } |
    Group-Object Nome | Sort-Object Count -Descending | ForEach-Object { "$($_.Name): $(Get-QtdPW $_.Count 'conexão' 'conexões') com $(Get-QtdPW @($_.Group.Fora | Select-Object -Unique).Count 'endereço' 'endereços')" }
  New-ItemPW 0 'programas' "$(Get-QtdPW @($linhas).Count 'programa está usando' 'programas estão usando') a internet agora." 'Internet lenta? Feche o que estiver baixando ou enviando arquivo. Não reconhece algum? Use o pack Segurança.' @(Limit-ListaPW @($linhas) 20)
}

function Get-AvaliacaoPlacaPW($P) {
  # Campos: Nome, Cabo, Mbps, Meio (duplex metade), Erros, Pacotes, Data, DaMicrosoft.
  $det = @($(if ($P.Mbps) { "Velocidade do link: $($P.Mbps) Mbps" }), $(if ($P.Data) { "Driver de $($P.Data.ToString('dd/MM/yyyy'))" }), $(if ($P.Erros) { "Pacotes com erro: $($P.Erros)" }))
  $bom = $true
  if ($P.Cabo -and $P.Mbps -gt 0 -and $P.Mbps -le 100) {
    $bom = $false
    $gb = $P.Nome -match '(?i)gigabit|gbe|2\.5g|\b[25]\.?5?gbase'
    New-ItemPW $(if ($gb) { 2 } else { 1 }) 'link-100' "$($P.Nome): o cabo está ligado a $($P.Mbps) Mbps." $(if ($gb) { 'A placa aceita 1000 Mbps. Troque o cabo por um Cat5e ou melhor e teste outra porta do roteador.' } else { 'Se a sua internet passa de 100 Mbps, confira o cabo e a porta do roteador.' }) $det
  }
  if ($P.Cabo -and $P.Meio) { $bom = $false; New-ItemPW 2 'meio-duplex' "$($P.Nome): a placa não consegue enviar e receber ao mesmo tempo." 'Costuma ser cabo ruim ou configuração antiga. Troque o cabo primeiro.' $det }
  if ($P.Pacotes -gt 10000 -and $P.Erros * 1000 -gt $P.Pacotes) { $bom = $false; New-ItemPW 2 'erros' "$($P.Nome): muitos pacotes chegaram com erro." 'Troque o cabo e a porta do roteador.' $det }
  if ($P.Data -and -not $P.DaMicrosoft -and $P.Data -lt (Get-Date).AddYears(-6)) { $bom = $false; New-ItemPW 1 'driver-antigo' "$($P.Nome): o driver tem mais de seis anos." 'Se a rede falha, procure um mais novo no site da marca do PC ou da placa-mãe.' $det }
  if ($bom) { New-ItemPW 0 'placa-ok' "$($P.Nome): nada de errado." '' $det }
}

function Invoke-PlacaPW {
  $up = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
  if (-not $up.Count) { return New-ItemPW 2 'sem-placa' 'Nenhuma placa de rede conectada.' 'Confira o cabo, o Wi-Fi e o modo avião.' }
  foreach ($a in $up) {
    $e = $a | Get-NetAdapterStatistics -ErrorAction SilentlyContinue
    $data = $null; try { if ($a.DriverDate) { $data = [datetime]::ParseExact([string]$a.DriverDate, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture) } } catch { $data = $null }
    Get-AvaliacaoPlacaPW ([pscustomobject]@{
        Nome = [string]$a.InterfaceDescription; Cabo = ($a.NdisPhysicalMedium -ne 9); Mbps = [int64]([double]$a.ReceiveLinkSpeed / 1e6); Meio = ($a.FullDuplex -eq $false)
        Erros = $(if ($e) { [int64]$e.ReceivedPacketErrors + [int64]$e.OutboundPacketErrors } else { 0 })
        Pacotes = $(if ($e) { [int64]$e.ReceivedUnicastPackets + [int64]$e.SentUnicastPackets } else { 0 })
        Data = $data; DaMicrosoft = ([string]$a.DriverProvider -match 'Microsoft')
      })
  }
}

$secaoReset = 'Resetar a rede (muda o Windows)'
$volta = 'O reset não se desfaz sozinho. Antes dele eu guardo a configuração atual, e o botão "Devolver IP e DNS de antes" recupera IP e DNS fixos.'
foreach ($r in @(
  @('7', 'Reset completo da internet', 'Faz de uma vez os passos 8, 9, 10, 12, 13, 14 e 15.', 'A internet cai por alguns segundos. Precisa reiniciar o PC no final.', 'Resolve a maioria dos casos de "conectado, mas sem internet".', 'Apaga IP fixo e proxy. VPN ou programa de rede pode precisar ser configurado de novo.', 'Médio'),
  @('8', 'Limpar o cache de DNS', 'Apaga os endereços de sites que o Windows guardou.', 'O primeiro acesso a cada site fica um instante mais lento.', 'Resolve site que não abre só no seu PC.', 'Nenhum relevante.', 'Baixo'),
  @('9', 'Pegar um endereço novo no roteador', 'Solta o IP atual e pede outro (release e renew).', 'A internet cai por alguns segundos.', 'Resolve conflito de IP e conexão sem endereço.', 'Não muda nada em quem usa IP fixo.', 'Baixo'),
  @('10', 'Limpar as tabelas da rede local', 'Apaga as tabelas ARP e NetBIOS.', 'O Windows monta as tabelas de novo sozinho.', 'Resolve falha para achar outro aparelho na rede.', 'Nenhum relevante.', 'Baixo'),
  @('11', 'Reiniciar a placa de rede', 'Desliga e liga as placas de cabo e Wi-Fi que estão conectadas.', 'A internet cai por alguns segundos.', 'Destrava a placa sem reiniciar o PC.', 'Download e chamada em andamento podem cair.', 'Baixo'),
  @('12', 'Resetar o Winsock', 'Volta ao padrão a peça que os programas usam para acessar a rede.', 'Precisa reiniciar o PC.', 'Resolve estrago deixado por vírus, VPN ou programa mal removido.', 'Antivírus ou VPN que se encaixa na rede pode precisar ser reinstalado.', 'Médio'),
  @('13', 'Resetar o TCP/IP', 'Volta o IPv4 e o IPv6 ao padrão do Windows.', 'Precisa reiniciar o PC.', 'Resolve configuração de rede quebrada.', 'Apaga IP e DNS digitados à mão. Quem usa IP fixo recupera em "Devolver IP e DNS de antes", depois de reiniciar.', 'Médio'),
  @('14', 'Voltar os ajustes do TCP ao padrão', 'Desfaz ajustes de velocidade feitos por programas "otimizadores".', 'Vale para as próximas conexões.', 'Resolve internet lenta depois de otimizador.', 'Perde ajuste que você tenha feito de propósito.', 'Baixo'),
  @('15', 'Tirar o proxy', 'Desliga o proxy do Windows e da sua conta.', 'O navegador passa a sair direto para a internet.', 'Resolve navegador sem internet por proxy esquecido.', 'Se a sua rede exige proxy (escola ou trabalho), a internet para até você pôr de novo.', 'Médio'),
  @('16', 'Voltar o DNS para automático', 'Deixa o roteador escolher o DNS das placas de cabo e Wi-Fi.', 'Vale na hora.', 'Resolve DNS digitado errado ou fora do ar.', 'Perde o DNS que você escolheu.', 'Baixo'),
  @('17', 'Redefinir toda a rede do Windows', 'Remove e instala de novo todas as placas de rede (netcfg -d). É a "Redefinição de rede" do Windows.', 'Fica sem rede até reiniciar. O Wi-Fi pode pedir a senha de novo.', 'É o último recurso quando os outros resets não resolvem.', 'VPN e placa virtual podem precisar ser reinstaladas. A placa pode mudar de nome.', 'Alto'),
  @('18', 'Devolver IP e DNS de antes', 'Aplica o IP e o DNS fixos que eu guardei antes de um reset.', 'A internet cai por um instante.', 'Recupera quem usava IP ou DNS fixo.', 'Só funciona se a placa continua com o mesmo nome. Não devolve proxy.', 'Médio')
)) {
  $script:Itens += @{ Id = $r[0]; Secao = $secaoReset; Titulo = $r[1]; Faz = $r[2]; Impacto = $r[3]; Pros = $r[4]; Contras = $r[5]; Risco = $r[6]; Volta = $volta }
}
$script:Itens[-1].Volta = 'Sim. "Voltar o DNS para automático" desfaz o DNS. "Resetar o TCP/IP" volta o IP para automático.'

# IP e DNS de cada placa, lidos do Windows. O texto do "netsh dump" muda com o idioma
# e não marca o que é fixo, então não serve para devolver.
function Get-CopiaRedePW {
  foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) {
    $ip = Get-NetIPInterface -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
    $chave = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$($a.InterfaceGuid)"
    $dns = (Get-ItemProperty -LiteralPath $chave -ErrorAction SilentlyContinue).NameServer
    [pscustomobject]@{
      Nome = [string]$a.Name
      IpFixo = ([string]$ip.Dhcp -eq 'Disabled')
      Ips = @(Get-NetIPAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '169.254.*' } | ForEach-Object { [pscustomobject]@{ Ip = $_.IPAddress; Prefixo = [int]$_.PrefixLength } })
      Gateway = [string](@(Get-NetRoute -InterfaceIndex $a.ifIndex -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue)[0].NextHop)
      Dns = @("$dns" -split '[ ,]+' | Where-Object { $_ })
    }
  }
}

# Guarda a configuração antes de qualquer reset. Sem cópia, nada é mudado.
function Save-RedePW([string]$Sid) {
  [void][IO.Directory]::CreateDirectory($PW.PastaRelatorios)
  $base = Join-Path $PW.PastaRelatorios ('rede-antes-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
  & "$($PW.Sis)\cmd.exe" /d /c "`"`"$($PW.Sis)\netsh.exe`" interface ipv4 dump > `"$base-ip.txt`"`""
  $falha = 'Não consegui guardar a configuração atual. Nada foi mudado.'
  if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath "$base-ip.txt")) {
    # O netsh escreve o motivo no próprio arquivo de saída.
    $motivo = Get-Content -LiteralPath "$base-ip.txt" -ErrorAction SilentlyContinue | Where-Object { $_.Trim() } | Select-Object -First 1
    throw "$falha Causa: netsh saiu com código $LASTEXITCODE. $motivo"
  }
  try { ConvertTo-Json -InputObject @(Get-CopiaRedePW) -Depth 4 | Set-Content -LiteralPath "$base.json" -Encoding UTF8 -ErrorAction Stop }
  catch { throw (New-Object Exception("$falha Causa: $($_.Exception.Message)", $_.Exception)) }
  $proxy = Get-ItemProperty -LiteralPath "Registry::HKEY_USERS\$Sid\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -ErrorAction SilentlyContinue
  & "$($PW.Sis)\cmd.exe" /d /c "`"`"$($PW.Sis)\ipconfig.exe`" /all > `"$base-info.txt`" && `"$($PW.Sis)\netsh.exe`" winhttp show proxy >> `"$base-info.txt`"`""
  [IO.File]::AppendAllText("$base-info.txt", "Proxy da conta: ligado=$($proxy.ProxyEnable) servidor=$($proxy.ProxyServer) script=$($proxy.AutoConfigURL)`r`n")
  Write-LogPW "Configuração de rede guardada em $base-ip.txt"
}

function Invoke-ComandoRedePW([string]$Exe, [string[]]$Argumentos, [int[]]$Aceitos = @(0)) {
  $ErrorActionPreference = 'Continue'
  [void](& "$($PW.Sis)\$Exe" @Argumentos 2>&1)
  $codigo = $LASTEXITCODE
  Write-LogPW "$Exe $($Argumentos -join ' ') terminou com código $codigo"
  return ($Aceitos -contains $codigo)
}

function Get-PlacasFisicasPW { @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' }) }

function Invoke-PassoRedePW([string]$Passo, [string]$Sid) {
  switch ($Passo) {
    '8' { Invoke-ComandoRedePW 'ipconfig.exe' '/flushdns' }
    '9' { [void](Invoke-ComandoRedePW 'ipconfig.exe' '/release'); Invoke-ComandoRedePW 'ipconfig.exe' '/renew' }
    '10' {
      $a = Invoke-ComandoRedePW 'netsh.exe' 'interface', 'ip', 'delete', 'arpcache'
      $b = Invoke-ComandoRedePW 'nbtstat.exe' '-R'
      $a -and $b
    }
    '11' {
      $placas = @(Get-PlacasFisicasPW)
      foreach ($p in $placas) { Restart-NetAdapter -Name $p.Name -Confirm:$false }
      $placas.Count -gt 0
    }
    '12' { Invoke-ComandoRedePW 'netsh.exe' 'winsock', 'reset' }
    '13' {
      # O Windows protege uma chave e o netsh sai com 1 mesmo tendo resetado o resto.
      $a = Invoke-ComandoRedePW 'netsh.exe' 'int', 'ip', 'reset' 0, 1
      $b = Invoke-ComandoRedePW 'netsh.exe' 'int', 'ipv6', 'reset' 0, 1
      # O reset desliga o DHCP e deixa a placa sem endereço. Religa o automático.
      # netsh sai com 1 quando o DHCP já estava ligado.
      foreach ($p in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) {
        [void](Invoke-ComandoRedePW 'netsh.exe' 'interface', 'ipv4', 'set', 'address', "name=$($p.Name)", 'source=dhcp' 0, 1)
        [void](Invoke-ComandoRedePW 'netsh.exe' 'interface', 'ipv4', 'set', 'dnsservers', "name=$($p.Name)", 'source=dhcp' 0, 1)
      }
      $a -and $b
    }
    '14' { Invoke-ComandoRedePW 'netsh.exe' 'int', 'tcp', 'reset' }
    '15' {
      $ok = Invoke-ComandoRedePW 'netsh.exe' 'winhttp', 'reset', 'proxy'
      $chave = "Registry::HKEY_USERS\$Sid\Software\Microsoft\Windows\CurrentVersion\Internet Settings"
      if (Test-Path -LiteralPath $chave) {
        Set-ItemProperty -LiteralPath $chave -Name ProxyEnable -Value 0 -Type DWord
        Remove-ItemProperty -LiteralPath $chave -Name AutoConfigURL -ErrorAction SilentlyContinue
      }
      $ok
    }
    '16' {
      $placas = @(Get-PlacasFisicasPW)
      foreach ($p in $placas) { Set-DnsClientServerAddress -InterfaceIndex $p.ifIndex -ResetServerAddresses }
      $placas.Count -gt 0
    }
    '17' { Invoke-ComandoRedePW 'netcfg.exe' '-d' }
  }
}

function Invoke-ResetRedePW([string]$Id, [string]$Sid) {
  # Desfazer volta a cópia mais nova. Numa fila, a cópia é uma só, a de antes de tudo.
  if (-not $script:RedeGuardada) { Save-RedePW $Sid; if ($script:NaFila) { $script:RedeGuardada = $true } }
  # A ordem importa: o endereço novo vem por último, depois dos resets.
  $passos = if ($Id -eq '7') { '15', '12', '13', '14', '10', '8', '9' } else { @($Id) }
  $falhas = @(); $relato = @(); $n = 0
  foreach ($passo in $passos) {
    $n++
    $nome = ($script:Itens | Where-Object { $_.Id -eq $passo }).Titulo
    Write-AndamentoPW $n @($passos).Count $nome
    $ok = $false
    try { $ok = [bool](@(Invoke-PassoRedePW $passo $Sid)[-1]) } catch { Write-LogPW "Falha em $nome`: $($_.Exception.Message)" }
    if (-not $ok) { $falhas += $nome }
    $faz = ($script:Itens | Where-Object { $_.Id -eq $passo }).Faz
    $relato += "$(if ($ok) { 'Feito' } else { 'Falhou' }): $nome. $faz"
  }
  $reiniciar = @($passos | Where-Object { $_ -in '12', '13', '17' }).Count -gt 0
  if ($reiniciar) { Request-ReinicioPW }
  if ($falhas.Count) {
    New-ItemPW 2 'reset-parcial' 'Algum passo respondeu com erro' 'Reinicie o PC e teste a internet. Se continuar, mande esta tela em github.com/devchell/pack-windows/issues.' $relato
  } else {
    New-ItemPW 0 'reset-feito' $(if (@($passos).Count -eq 1) { "Feito: $nome" } else { 'Reset feito' }) $(if ($reiniciar) { 'Reinicie o PC para o reset valer.' } else { 'Teste a internet.' }) $relato
  }
}

function Test-Ip4PW([string]$Texto) {
  $ip = $null
  [Net.IPAddress]::TryParse($Texto, [ref]$ip) -and $ip.AddressFamily -eq 'InterNetwork' -and $ip.ToString() -eq $Texto
}

function Restore-RedePW {
  $nomes = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
  $copia = $null; $fixas = @()
  foreach ($f in @(Get-ChildItem -LiteralPath $PW.PastaRelatorios -Filter 'rede-antes-*.json' -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
    $lidas = try { ConvertFrom-Json ([IO.File]::ReadAllText($f.FullName)) } catch { $null }
    $fixas = @(@($lidas) | Where-Object { $_ -and ($_.IpFixo -or @($_.Dns).Count) })
    if ($fixas.Count) { $copia = $f; break }
  }
  if (-not $copia) { New-ItemPW 1 'sem-copia' 'Não há IP nem DNS fixo guardado' 'Nas cópias que eu tenho, tudo já era automático.'; return }
  $feitas = 0; $falhou = $false
  foreach ($p in $fixas) {
    if ($nomes -notcontains $p.Nome) { Write-LogPW "A placa $($p.Nome) da cópia não existe mais"; continue }
    $alvo = "name=$($p.Nome)"
    if ($p.IpFixo) {
      $n = 0
      foreach ($e in @($p.Ips)) {
        if (-not (Test-Ip4PW $e.Ip) -or [int]$e.Prefixo -lt 1 -or [int]$e.Prefixo -gt 32) { continue }
        $bits = ('1' * [int]$e.Prefixo).PadRight(32, '0')
        $mascara = (0, 8, 16, 24 | ForEach-Object { [Convert]::ToInt32($bits.Substring($_, 8), 2) }) -join '.'
        $dados = @("address=$($e.Ip)", "mask=$mascara")
        $argumentos = if ($n -eq 0) { @('interface', 'ipv4', 'set', 'address', $alvo, 'source=static') + $dados } else { @('interface', 'ipv4', 'add', 'address', $alvo) + $dados }
        if ($n -eq 0 -and (Test-Ip4PW $p.Gateway) -and $p.Gateway -ne '0.0.0.0') { $argumentos += "gateway=$($p.Gateway)" }
        if (Invoke-ComandoRedePW 'netsh.exe' $argumentos) { $feitas++ } else { $falhou = $true }
        $n++
      }
    }
    $i = 0
    foreach ($d in @($p.Dns | Where-Object { Test-Ip4PW $_ })) {
      $i++
      $argumentos = if ($i -eq 1) { @('interface', 'ipv4', 'set', 'dnsservers', $alvo, 'source=static', "address=$d", 'validate=no') }
        else { @('interface', 'ipv4', 'add', 'dnsservers', $alvo, "address=$d", "index=$i", 'validate=no') }
      if (Invoke-ComandoRedePW 'netsh.exe' $argumentos) { $feitas++ } else { $falhou = $true }
    }
  }
  if ($feitas -and -not $falhou) { New-ItemPW 0 'rede-devolvida' 'IP e DNS devolvidos' 'Teste a internet.' $copia.Name }
  else { New-ItemPW 2 'devolver-falhou' 'O Windows não aceitou a cópia' 'Abra o arquivo e digite os valores nas propriedades da placa.' $copia.FullName }
}

function Invoke-OpcaoPW($Item, [string]$Sid) {
  switch ($Item.Id) {
    '1' { Invoke-ConexaoPW }
    '2' { Invoke-DnsPW }
    '3' { Invoke-EstavelPW }
    '4' { Invoke-WifiPW }
    '5' { Invoke-ProgramasRedePW }
    '6' { Invoke-PlacaPW } '18' { Restore-RedePW } default { Invoke-ResetRedePW $Item.Id $Sid }
  }
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Invoke-MenuPW $Pasta $Sid $false 'Os botões de "Medir" e de "Olhar o seu PC" não mudam nada. Só os de "Medir" enviam testes curtos para fora; nenhum dado seu vai junto. Os resets pedem confirmação e guardam a configuração atual antes.'
}
