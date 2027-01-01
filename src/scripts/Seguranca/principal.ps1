# Segurança: as opções 1 a 7 só analisam. As opções 8 a 10 chamam o próprio Defender. A 11 tira exclusões, uma por uma.
# Nada aqui apaga arquivo, muda exclusão, hosts, proxy ou DNS, nem desliga proteção.
$script:Trocar = 'Troque as suas senhas usando outro aparelho.'
$script:Itens = @(
  @{ Acoes = @('10', '8'); Id = '1'; Titulo = 'Estado da proteção'; Faz = 'Confere se o antivírus está ligado e atualizado, quando foi a última verificação e o que ele já encontrou.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Mostra na hora se o PC está desprotegido.'; Contras = 'Não procura vírus. Só lê o que o Windows já sabe.'; Risco = 'Muito baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Acoes = @('11', '8', '9'); Id = '2'; Titulo = 'Exclusões suspeitas do Defender'; Faz = 'Lista as pastas, os arquivos e os programas que o Defender foi mandado ignorar.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Minerador costuma criar uma exclusão para se esconder. Aqui ela aparece.'; Contras = 'Programa legítimo também cria exclusão. Confira antes de remover.'; Risco = 'Baixo. O script não remove nenhuma.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Acoes = @('8', '9'); Id = '3'; Titulo = 'O que inicia sozinho'; Faz = 'Olha programas, tarefas, serviços e gatilhos que abrem com o Windows, e confere a assinatura e a pasta de cada um.'; Impacto = 'Uso leve do PC por alguns minutos.'; Pros = 'Quase todo vírus precisa abrir sozinho. Este é o lugar onde ele aparece.'; Contras = 'Programa pequeno e legítimo pode não ter assinatura e entrar na lista.'; Risco = 'Médio, se você apagar algo só por causa do alerta. O script não apaga nada.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Acoes = @('8', '9'); Id = '4'; Titulo = 'Hosts, proxy e DNS'; Faz = 'Procura desvios de sites e de internet nas configurações de rede.'; Impacto = 'Nenhum. Leva segundos.'; Pros = 'Mostra se algo está mandando a sua internet para outro lugar.'; Contras = 'VPN, bloqueador de anúncio e DNS personalizado também aparecem.'; Risco = 'Baixo. O script não muda a rede.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Acoes = @('8', '9'); Id = '5'; Titulo = 'Minerador escondido'; Demora = $true; Faz = 'Você marca o que quer conferir: uso escondido, conexões, programas abertos, início automático e exclusões do Defender. Os programas do próprio Pack Windows ficam de fora.'; Impacto = 'De segundos a poucos minutos. Só o teste de uso leva 13 minutos.'; Pros = 'Procura o minerador por vários caminhos.'; Contras = 'Uma atualização do Windows no meio pode confundir. Um minerador também pode se esconder deste script.'; Risco = 'Baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Acoes = @('8', '9'); Id = '6'; Titulo = 'Busca agressiva sem apagar'; Demora = $true; Faz = 'Manda o Defender verificar Downloads, AppData, Temp, ProgramData e os suspeitos de "O que inicia sozinho". Ele ignora as exclusões de arquivo, abre arquivos compactados e só avisa.'; Impacto = 'Pode demorar bastante e deixar o PC lento. Dá para parar com F.'; Pros = 'Olha onde o vírus costuma ficar, mesmo se ele criou uma exclusão.'; Contras = 'A proteção em tempo real continua ligada e pode agir por conta própria.'; Risco = 'Baixo.'; Volta = 'Não precisa, o script não apaga nada.' }
  @{ Acoes = @('8', '9'); Id = '7'; Titulo = 'Ferramenta de remoção da Microsoft, só leitura'; Demora = $true; Faz = 'Roda a ferramenta que o Windows Update já entrega (mrt.exe) no modo que só detecta.'; Impacto = 'Leva alguns minutos.'; Pros = 'Segunda opinião da própria Microsoft, sem baixar nada.'; Contras = 'Conhece só algumas famílias de vírus. Pode informar à Microsoft o que encontrar.'; Risco = 'Baixo.'; Volta = 'Não precisa, nada é removido.' }
  @{ Id = '8'; Muda = $true; Titulo = 'Verificação rápida ou completa'; Faz = 'Atualiza o Defender e verifica o PC. Você escolhe o tipo.'; Impacto = 'A rápida costuma levar minutos. A completa pode levar horas e deixar o PC lento.'; Pros = 'O Defender encontra e já isola a ameaça.'; Contras = 'Pode isolar crack, cheat ou até um programa legítimo.'; Risco = 'Médio.'; Volta = 'Em parte. O que vai para a quarentena costuma ter volta. O que for removido pode não ter.' }
  @{ Id = '9'; Muda = $true; Titulo = 'Verificação com o Windows desligado'; Faz = 'Reinicia o PC e deixa o Defender verificar antes de o Windows abrir.'; Impacto = 'Reinicia na hora. Leva uns 15 minutos.'; Pros = 'Alcança o vírus que se esconde com o Windows aberto.'; Contras = 'O que não estiver salvo se perde. Com BitLocker, o PC pode pedir a chave de recuperação.'; Risco = 'Médio.'; Volta = 'Em parte. O que vai para a quarentena costuma ter volta. O que for removido pode não ter.' }
  @{ Id = '10'; Muda = $true; Titulo = 'Atualizar só o Defender'; Faz = 'Baixa a lista de vírus mais nova pelo próprio Windows.'; Impacto = 'Leva poucos minutos e usa a internet.'; Pros = 'O Defender passa a conhecer as ameaças recentes.'; Contras = 'Não verifica o PC. Com a lista nova, o Defender pode agir sobre algo que antes não conhecia.'; Risco = 'Baixo.'; Volta = 'Não precisa.' }
  @{ Id = '11'; Muda = $true; Titulo = 'Remover exclusões do Defender'; Faz = 'Mostra cada exclusão e pergunta se você quer tirar. Só sai o que você confirmar.'; Impacto = 'O antivírus volta a olhar o que você tirar da lista.'; Pros = 'Fecha a brecha que vírus e minerador usam para se esconder.'; Contras = 'Se um programa seu precisava da exclusão, o Defender pode bloquear ele.'; Risco = 'Médio. Tire só o que você não reconhece.'; Volta = 'Adicione a exclusão de novo em Segurança do Windows.' }
)

function Get-ProgramaDefenderPW {
  $d = Get-ChildItem -Path (Join-Path $PW.Dados 'Microsoft\Windows Defender\Platform\*\MpCmdRun.exe') -ErrorAction SilentlyContinue | Sort-Object { [version]$_.VersionInfo.FileVersionRaw } -Descending | Select-Object -First 1
  if ($d) { return $d.FullName }
  $x = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
  if (Test-Path -LiteralPath $x) { $x }
}

function Get-OutroAntivirusPW {
  try {
    @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop |
        Where-Object { $_.instanceGuid -ne '{D68DDC3A-831F-4fae-9E44-DA132C1ACF46}' -and ($_.productState -band 0xF000) -eq 0x1000 } | ForEach-Object { "$($_.displayName)" })
  } catch { @() }
}

function Get-DefenderPW {
  $st = $null; $erro = ''
  try { $st = Get-MpComputerStatus -ErrorAction Stop } catch { $erro = $_.Exception.Message }
  [pscustomobject]@{ Status = $st; Erro = $erro; Outros = @(Get-OutroAntivirusPW); Manda = [bool]($st -and $st.AntivirusEnabled -and "$($st.AMRunningMode)" -in '', 'Normal') }
}

function Get-MotivoSemDefenderPW($D) {
  if ($D.Outros.Count) { "Quem protege este PC é o $($D.Outros -join ' e '). O Defender fica parado enquanto ele estiver ativo." }
  else { 'O Defender não está ligado neste PC.' }
}

function Get-AmeacasPW {
  $nomes = @{}
  foreach ($a in @(Get-MpThreat -ErrorAction Stop)) { if ($a) { $nomes["$($a.ThreatID)"] = $a } }
  foreach ($d in @(Get-MpThreatDetection -ErrorAction Stop)) {
    if (-not $d) { continue }
    $a = $nomes["$($d.ThreatID)"]
    $quando = if ($d.LastThreatStatusChangeTime) { $d.LastThreatStatusChangeTime } else { $d.InitialDetectionTime }
    [pscustomobject]@{ Id = "$($d.DetectionID)"; Nome = $(if ($a) { "$($a.ThreatName)" } else { "Ameaça $($d.ThreatID)" }); Quando = [datetime]$quando
      Estado = [int]$d.ThreatStatusID; Ativa = [bool]($a -and $a.IsActive); Onde = @($d.Resources | ForEach-Object { "$_" -replace '^[a-z]+:_?', '' }) }
  }
}

function Get-EstadoAmeacaPW([int]$N) {
  switch ($N) { 1 { 'encontrada' } 2 { 'limpa' } 3 { 'em quarentena' } 4 { 'removida' } 5 { 'permitida por alguém' } 6 { 'bloqueada' } { $_ -ge 100 } { 'o Defender não conseguiu resolver' } default { 'estado desconhecido' } }
}

function Get-TextoAmeacaPW($A) { "$($A.Quando.ToString('dd/MM/yyyy HH:mm'))  $($A.Nome): $(Get-EstadoAmeacaPW $A.Estado)"; @($A.Onde | Select-Object -First 2 | ForEach-Object { "  $_" }) }

# 1. Estado da proteção
function Get-DiasPW($N) { if ($null -eq $N -or [double]$N -ge 65535) { -1 } else { [int]$N } }

function Test-ProtecaoAtivaPW {
  $d = Get-DefenderPW; $s = $d.Status
  if ($d.Outros.Count) { New-ItemPW 1 'antivirus-outro' "Outro antivírus ativo: $($d.Outros -join ', ')" 'Se você não instalou esse programa, investigue. Se instalou, mantenha atualizado.' @('As buscas e a atualização do Defender dependem do Defender e podem não funcionar aqui.') }
  if (-not $s) { New-ItemPW $(if ($d.Outros.Count) { -1 } else { 3 }) 'defender-sem-resposta' 'O Defender não respondeu' 'Abra Segurança do Windows e veja se a proteção está ligada.' @($d.Erro); return }
  if ($d.Manda) {
    New-ItemPW 0 'defender-ligado' 'Defender ligado'
    if ($s.RealTimeProtectionEnabled) { New-ItemPW 0 'tempo-real-ligado' 'Proteção em tempo real ligada' }
    else { New-ItemPW 3 'tempo-real-desligado' 'Proteção em tempo real desligada' 'Abra Segurança do Windows, Proteção contra vírus e ameaças, e ligue a proteção em tempo real.' }
    if (-not $s.BehaviorMonitorEnabled -or -not $s.IoavProtectionEnabled) { New-ItemPW 2 'defender-parcial' 'Parte da proteção do Defender está desligada' 'Abra Segurança do Windows e siga os avisos amarelos.' @($(if (-not $s.BehaviorMonitorEnabled) { 'Vigilância de comportamento: desligada' }), $(if (-not $s.IoavProtectionEnabled) { 'Verificação de downloads: desligada' })) }
    if (-not $s.IsTamperProtected) { New-ItemPW 2 'violacao-desligada' 'Proteção contra violações desligada' 'Ligue em Segurança do Windows. Ela impede que um vírus desligue o antivírus.' }
    $i = Get-DiasPW $s.AntivirusSignatureAge
    if ($i -lt 0) { New-ItemPW 3 'lista-ausente' 'O Defender está sem a lista de vírus' 'Rode "Atualizar só o Defender".' }
    elseif ($i -gt 7) { New-ItemPW 2 'lista-velha' "Lista de vírus com $i dias" 'Rode "Atualizar só o Defender".' }
    else { New-ItemPW 0 'lista-nova' "Lista de vírus atualizada ($(if ($i) { "há $(Get-QtdPW $i 'dia' 'dias')" } else { 'hoje' }))" }
    $dias = @((Get-DiasPW $s.QuickScanAge), (Get-DiasPW $s.FullScanAge) | Where-Object { $_ -ge 0 } | Sort-Object)
    if (-not $dias.Count) { New-ItemPW 2 'sem-verificacao' 'O Defender ainda não fez nenhuma verificação' 'Rode "Verificação rápida ou completa".' }
    elseif ($dias[0] -gt 30) { New-ItemPW 1 'verificacao-velha' "Última verificação há $($dias[0]) dias" 'Rode "Verificação rápida ou completa".' }
    else { New-ItemPW 0 'verificacao-recente' "Última verificação: $(if ($dias[0]) { "há $(Get-QtdPW $dias[0] 'dia' 'dias')" } else { 'hoje' })" }
  } elseif (-not $d.Outros.Count) { New-ItemPW 3 'sem-antivirus' 'Nenhum antivírus ativo foi encontrado' 'Abra Segurança do Windows e ligue a proteção.' }
  foreach ($p in @(@('HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender', 'DisableAntiSpyware'), @('HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection', 'DisableRealtimeMonitoring'))) {
    if ([string](Get-RegistroPW $p[0] $p[1]).Valor -eq '1') { New-ItemPW 3 'defender-bloqueado' 'Uma regra do Windows manda desligar o Defender' 'Se ninguém da casa ou da empresa fez isso, é sinal forte de vírus ou de programa que mexeu na proteção. Use "Verificação com o Windows desligado".' @("$($p[0])\$($p[1]) = 1") }
  }
  try {
    $am = @(Get-AmeacasPW | Sort-Object Quando -Descending)
    $vivas = @($am | Where-Object { $_.Ativa -or $_.Estado -in 1, 5 -or $_.Estado -ge 100 }); $velhas = @($am | Where-Object { $vivas -notcontains $_ })
    if ($vivas.Count) { New-ItemPW 3 'ameaca-ativa' "$(Get-QtdPW $vivas.Count 'ameaça sem solução' 'ameaças sem solução')" "Use "Verificação rápida ou completa". Se continuar, use "Verificação com o Windows desligado". $Trocar" @($vivas | Select-Object -First 6 | ForEach-Object { Get-TextoAmeacaPW $_ }) }
    if ($velhas.Count) { New-ItemPW 2 'ameaca-resolvida' "$(Get-QtdPW $velhas.Count 'ameaça já tratada' 'ameaças já tratadas') pelo Defender" "Veja se você reconhece. Se não reconhecer, troque as suas senhas usando outro aparelho." @($velhas | Select-Object -First 6 | ForEach-Object { Get-TextoAmeacaPW $_ }) }
    if (-not $am.Count) { New-ItemPW 0 'sem-ameaca' 'Nenhuma ameaça no histórico do Defender' }
  } catch { New-ItemPW -1 'historico' 'Não consegui ler o histórico do Defender' '' @($_.Exception.Message) }
  $off = @(Get-DiarioPW | Where-Object { $_.acao -eq 'offline' }) | Select-Object -Last 1
  if ($off) {
    $log = Get-Item -LiteralPath (Join-Path $PW.Windows 'Microsoft Antimalware\Support\msssWrapper.log') -ErrorAction SilentlyContinue
    if ($log -and $log.LastWriteTime -ge ([datetime]$off.data).AddMinutes(-5)) { New-ItemPW 0 'offline-rodou' "A verificação pedida em $(([datetime]$off.data).ToString('dd/MM/yyyy HH:mm')) rodou com o Windows desligado" }
    else { New-ItemPW -1 'offline-sem-prova' "Você pediu a verificação com o Windows desligado em $(([datetime]$off.data).ToString('dd/MM/yyyy HH:mm')), mas não achei prova de que ela rodou" 'Veja o Histórico de proteção na Segurança do Windows.' }
  }
}

# 2. Exclusões
function Get-NivelExclusaoPW([string]$Tipo, [string]$Valor) {
  if ($Tipo -eq 'Extensão') { return $(if ($Valor.TrimStart('*', '.') -match '^(exe|dll|ps1|bat|cmd|vbs|js|scr|sys|com)$') { 3 } else { 1 }) }
  if ($Tipo -eq 'Programa') { if ((($Valor -split '[\\/]')[-1]) -match '^(powershell|pwsh|cmd|wscript|cscript|mshta|rundll32|regsvr32|svchost|explorer)(\.exe)?$') { return 3 } }
  elseif ($Tipo -ne 'Pasta ou arquivo') { return 1 }
  $v = (Expand-CaminhoPW $Valor) -replace '[\\/]+(\*(\.\*)?)?$', ''
  $w = [regex]::Escape($PW.Windows); $u = [regex]::Escape((Split-Path $PW.Windows -Qualifier) + '\Users')
  if ($v -match '^[A-Za-z]:$' -or $v -match '^\*' -or $v -match "^$w(\\System32|\\SysWOW64|\\Temp)?$" -or $v -match "^$u(\\[^\\]+)?$" -or $v -match "^$u\\[^\\]+\\AppData(\\(Local|Roaming|LocalLow)(\\Temp)?)?$" -or $v -match '^[A-Za-z]:\\(ProgramData|Program Files( \(x86\))?)$') { return 3 }
  if ($v -match "^$u\\[^\\]+\\(AppData|Downloads)(\\|$)" -or $v -match '^[A-Za-z]:\\ProgramData\\' -or $v -match "^$w\\" -or $v -match '\\Temp\\') { return 2 }
  1
}

function Test-ExclusoesPW {
  $lista = New-Object Collections.ArrayList
  try {
    $p = Get-MpPreference -ErrorAction Stop
    foreach ($t in @(@('Pasta ou arquivo', $p.ExclusionPath), @('Programa', $p.ExclusionProcess), @('Extensão', $p.ExclusionExtension), @('Endereço de rede', $p.ExclusionIpAddress))) { foreach ($v in @($t[1])) { if ($v) { [void]$lista.Add(@($t[0], "$v")) } } }
    if (@($lista | Where-Object { $_[1] -like 'N/A:*' }).Count) { New-ItemPW -1 'exclusoes' 'O Windows não deixou ler as exclusões' 'Abra de novo pelo arquivo .bat e aceite o aviso do Windows.'; return }
    $permitidas = @(for ($i = 0; $i -lt @($p.ThreatIDDefaultAction_Actions).Count; $i++) { if ([int]@($p.ThreatIDDefaultAction_Actions)[$i] -eq 6) { "Ameaça número $(@($p.ThreatIDDefaultAction_Ids)[$i])" } })
    if ($permitidas.Count) { New-ItemPW 2 'ameaca-permitida' 'O Defender foi mandado permitir uma ameaça' 'Veja em Segurança do Windows, Histórico de proteção, Ameaças permitidas.' $permitidas }
  } catch { New-ItemPW -1 'exclusoes' 'Não consegui ler as exclusões do Defender' '' @($_.Exception.Message); return }
  $base = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Exclusions'
  foreach ($t in @(@('Pasta ou arquivo', 'Paths'), @('Programa', 'Processes'), @('Extensão', 'Extensions'))) { foreach ($v in @(Get-ValoresPW "$base\$($t[1])")) { if ($v.Nome -and -not @($lista | Where-Object { $_[1] -eq $v.Nome }).Count) { [void]$lista.Add(@($t[0], $v.Nome)) } } }
  if (-not $lista.Count) { New-ItemPW 0 'sem-exclusao' 'O Defender não tem nenhuma exclusão'; return }
  $txt = @{ 3 = @('exclusao-larga', 'Exclusão que abre a porta para vírus', 'Se você não criou, use "Remover exclusões do Defender". Depois rode "Busca agressiva sem apagar".'); 2 = @('exclusao-suspeita', 'Exclusão em lugar que vírus costuma usar', 'Se não for de um programa que você instalou, use "Remover exclusões do Defender".'); 1 = @('exclusao-comum', 'Outras exclusões', 'Confira se você reconhece.') }
  foreach ($n in 3, 2, 1) {
    $x = @($lista | Where-Object { (Get-NivelExclusaoPW $_[0] $_[1]) -eq $n })
    if ($x.Count) { New-ItemPW $n $txt[$n][0] "$($txt[$n][1]) ($($x.Count))" $txt[$n][2] @(Limit-ListaPW @($x | ForEach-Object { "$($_[0]): $($_[1])" })) }
  }
}

function Get-ExclusoesPW {
  $p = Get-MpPreference -ErrorAction Stop
  foreach ($t in @(@('ExclusionPath', 'Pasta ou arquivo'), @('ExclusionProcess', 'Programa'), @('ExclusionExtension', 'Extensão'), @('ExclusionIpAddress', 'Endereço de rede'))) {
    foreach ($v in @($p.($t[0]))) { if ($v -and $v -notlike 'N/A:*') { [pscustomobject]@{ Parametro = $t[0]; Tipo = $t[1]; Valor = [string]$v } } }
  }
}

function Invoke-RemoverExclusoesPW {
  try { $lista = @(Get-ExclusoesPW) }
  catch { return New-ItemPW -1 'exclusoes' 'Não consegui ler as exclusões do Defender' '' @($_.Exception.Message) }
  if (-not $lista.Count) { return New-ItemPW 0 'sem-exclusao' 'Não há exclusão para remover.' }
  $tirou = @(); $ficou = @(); $falhou = @()
  foreach ($e in $lista) {
    $nome = "$($e.Tipo): $($e.Valor)"
    if (-not (Read-SimNaoPW "Remover esta exclusão? $nome")) { $ficou += $nome; continue }
    $param = @{ $e.Parametro = $e.Valor; ErrorAction = 'Stop' }
    try {
      Remove-MpPreference @param
      if (@(Get-ExclusoesPW | Where-Object { $_.Parametro -eq $e.Parametro -and $_.Valor -eq $e.Valor }).Count) { throw 'O Windows manteve a exclusão.' }
      $tirou += $nome; Write-LogPW "Exclusão removida. $nome"
    } catch { $falhou += "$nome. $($_.Exception.Message)"; Write-LogPW "Não removi a exclusão $nome`: $($_.Exception.Message)" }
  }
  if ($falhou.Count) { New-ItemPW 2 'exclusao-nao-saiu' 'O Windows não deixou tirar tudo' 'Pode ser uma regra de empresa ou a Proteção contra adulteração. Mande esta tela em github.com/devchell/pack-windows/issues.' $falhou }
  if ($tirou.Count) { New-ItemPW 0 'exclusao-removida' "$(Get-QtdPW $tirou.Count 'exclusão removida' 'exclusões removidas')" 'Agora rode "Busca agressiva sem apagar" para o Defender olhar o que estava escondido.' $tirou }
  if ($ficou.Count) { New-ItemPW 0 'exclusao-mantida' "$(Get-QtdPW $ficou.Count 'exclusão mantida' 'exclusões mantidas') por sua escolha" '' $ficou }
}

# 3. O que inicia sozinho
function Get-NivelTextoPW([string]$Programa, [string]$Texto) {
  if ($Texto -match '(?i)(^|\s)[-/]e(c|nc\w*|ncodedcommand)?\s+["'']?[A-Za-z0-9+/=]{24,}' -or $Texto -match '(?i)frombase64string|\biex\b|invoke-expression|downloadstring|downloadfile') { return 3, 'Comando disfarçado ou que baixa e executa' }
  if ($Texto -match '(?i)https?://' -and $Programa -match '(?i)^(powershell|pwsh|mshta|regsvr32|rundll32|wscript|cscript|cmd|certutil|bitsadmin)$') { return 3, 'Comando do Windows abrindo um endereço da internet' }
  if ($Texto -match '(?i)stratum\+(tcp|ssl)|xmrig|--donate-level|randomx|nicehash') { return 3, 'Comando com termos de mineração' }
  if ($Texto -match '(?i)\s[-/]w(in\w*)?\s+h(id\w*)?(\s|$)') { return 2, 'Comando que abre com a janela escondida' }
  0, ''
}

function Get-AvaliacaoPW([string]$Comando) {
  # Devolve o nível, o motivo e o arquivo que importa.
  $x = Get-ArquivoComandoPW $Comando
  $arq = $x.Arquivo; $nome = ($arq -split '[\\/]')[-1] -replace '\.\w{2,4}$', ''
  $r = { param($n, $m, $a) [pscustomobject]@{ Nivel = $n; Motivo = $m; Arquivo = $a } }
  $t = Get-NivelTextoPW $nome (' ' + $x.Argumentos)
  if ($nome -match '(?i)^(powershell|pwsh|cmd|wscript|cscript|mshta|rundll32|regsvr32|conhost|forfiles)$' -and (Get-LugarPW $arq) -eq 'windows') {
    if ($t[0] -eq 3) { return & $r 3 $t[1] $arq }
    $alvo = if ($x.Argumentos -match '"([A-Za-z]:\\[^"]+?\.\w{2,4})"') { $Matches[1] } elseif ($x.Argumentos -match '([A-Za-z]:\\[^",]+?\.\w{2,4})(?=[\s",]|$)') { $Matches[1] }
    if ($alvo) {
      $d = Get-AvaliacaoArquivoPW $alvo
      if ($d.Nivel -ge $t[0]) { return $d }
    }
    return & $r $t[0] $t[1] $(if ($alvo) { $alvo } else { $arq })
  }
  $d = Get-AvaliacaoArquivoPW $arq
  if ($t[0] -gt $d.Nivel) { return & $r $t[0] $t[1] $arq }
  $d
}

function Get-AvaliacaoArquivoPW([string]$Arq) {
  $r = { param($n, $m) [pscustomobject]@{ Nivel = $n; Motivo = $m; Arquivo = $Arq } }
  if (-not (Test-ArquivoPW $Arq)) { return & $r 1 'Entrada que aponta para um arquivo que não existe mais' }
  $lugar = Get-LugarPW $Arq; $nome = [IO.Path]::GetFileNameWithoutExtension($Arq)
  if ($lugar -ne 'windows' -and $nome -match '(?i)^(svchost|csrss|lsass|services|winlogon|smss|explorer|taskhostw|dwm|conhost|spoolsv|wininit|RuntimeBroker|sihost|ctfmon|rundll32|taskmgr)$') { return & $r 3 'Nome de programa do Windows fora da pasta do Windows' }
  if ([IO.Path]::GetExtension($Arq) -match '(?i)^\.(bat|cmd|vbs|vbe|js|jse|wsf|hta|ps1|py)$') {
    if ($lugar -eq 'temp') { return & $r 3 'Script que abre sozinho de uma pasta temporária' }
    if ($lugar -eq 'usuario') { return & $r 2 'Script que abre sozinho de uma pasta de usuário' }
    return & $r $(if ($lugar -eq 'windows') { 0 } else { 1 }) 'Script que abre sozinho'
  }
  $s = Get-AssinaturaPW $Arq
  switch ($s.Estado) {
    'Valid' { if ($lugar -eq 'temp') { return & $r 2 'Programa assinado, mas em pasta temporária' }; return & $r 0 '' }
    'HashMismatch' { return & $r 3 'Arquivo modificado depois de assinado' }
    'SemLeitura' { return & $r -1 'Arquivo que não consegui ler' }
    'NotTrusted' { return & $r 2 'Assinatura em que o Windows não confia' }
  }
  if ($lugar -eq 'temp') { return & $r 3 'Programa sem assinatura em pasta temporária' }
  if ($lugar -eq 'usuario') { return & $r 2 'Programa sem assinatura em pasta de usuário' }
  if ($lugar -eq 'windows') { return & $r 2 'Arquivo sem assinatura dentro da pasta do Windows' }
  & $r 1 'Programa sem assinatura'
}

function Get-EntradasInicioPW([string]$Sid) {
  $n = { param($o, $nome, $c, $min = 0, $m = '') [pscustomobject]@{ Origem = $o; Nome = "$nome"; Comando = "$c"; Minimo = $min; Motivo = $m } }
  $hku = "Registry::HKEY_USERS\$Sid"; $cv = 'Microsoft\Windows\CurrentVersion'
  foreach ($b in "HKLM:\SOFTWARE\$cv", "HKLM:\SOFTWARE\WOW6432Node\$cv", "$hku\SOFTWARE\$cv") {
    foreach ($s in 'Run', 'RunOnce', 'Policies\Explorer\Run') { foreach ($v in @(Get-ValoresPW "$b\$s")) { if ("$($v.Valor)") { & $n 'Registro' $v.Nome $v.Valor } } }
  }
  $pastas = @((Join-Path $PW.Dados 'Microsoft\Windows\Start Menu\Programs\StartUp')); if ($PW.Conta) { $pastas += Join-Path $PW.Conta 'AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup' }
  $sh = New-Object -ComObject WScript.Shell
  foreach ($f in @(Get-ChildItem -LiteralPath $pastas -File -Force -ErrorAction SilentlyContinue | Where-Object Name -ne 'desktop.ini')) {
    $c = "`"$($f.FullName)`""
    if ($f.Extension -eq '.lnk') { $l = $sh.CreateShortcut($f.FullName); if (-not $l.TargetPath) { continue }; $c = "`"$($l.TargetPath)`" $($l.Arguments)" }
    & $n 'Pasta Inicializar' $f.Name $c
  }
  foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon', "$hku\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon") {
    $v = "$((Get-RegistroPW $k 'Shell').Valor)"; if ($v -and $v.Trim() -notmatch '(?i)^(%SystemRoot%\\|C:\\Windows\\)?explorer\.exe$') { & $n 'Entrada do Windows' 'Shell' $v 3 'Troca o programa que abre a área de trabalho' }
    $v = "$((Get-RegistroPW $k 'Userinit').Valor)"
    foreach ($p in ($v -split ',' | Where-Object { $_.Trim() })) { if ((Expand-CaminhoPW $p.Trim()) -notmatch '(?i)^([A-Z]:\\Windows\\system32\\)?userinit(\.exe)?$') { & $n 'Entrada do Windows' 'Userinit' $p.Trim() 3 'Programa extra que abre junto com o login' } }
  }
  foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Windows') {
    $v = "$((Get-RegistroPW $k 'AppInit_DLLs').Valor)".Trim(); if ($v -and "$((Get-RegistroPW $k 'LoadAppInit_DLLs').Valor)" -eq '1') { & $n 'Registro' 'AppInit_DLLs' $v 2 'Arquivo carregado dentro de todos os programas' }
  }
  foreach ($t in @(@('Image File Execution Options', 'Debugger'), @('SilentProcessExit', 'MonitorProcess'))) {
    foreach ($k in @(Get-ChildItem -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\$($t[0])" -ErrorAction SilentlyContinue)) {
      $v = "$($k.GetValue($t[1]))"; if (-not $v) { continue }
      $acesso = $k.PSChildName -match '(?i)^(sethc|utilman|osk|magnify|narrator|displayswitch|atbroker)\.exe$'
      & $n 'Registro' "$($k.PSChildName) ($($t[1]))" $v $(if ($acesso) { 3 } else { 2 }) $(if ($acesso) { 'Tecla de acessibilidade trocada por outro programa' } else { 'Um programa abre no lugar de outro' })
    }
  }
  foreach ($s in @(Get-CimInstance Win32_Service -Filter "StartMode='Auto'")) {
    if (-not $s.PathName) { continue }
    if ($s.PathName -match '(?i)\\svchost\.exe') {
      foreach ($k in "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)\Parameters", "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)") { $d = "$((Get-RegistroPW $k 'ServiceDll').Valor)"; if ($d) { & $n 'Serviço' $s.DisplayName "`"$d`""; break } }
      if ($s.PathName -notmatch ('(?i)^"?' + [regex]::Escape("$($PW.Sis)\svchost.exe"))) { & $n 'Serviço' $s.DisplayName $s.PathName }
    } else { & $n 'Serviço' $s.DisplayName $s.PathName }
  }
  foreach ($t in @(Get-ScheduledTask | Where-Object { "$($_.State)" -ne 'Disabled' })) { foreach ($a in @($t.Actions)) { if ($a.CimClass.CimClassName -eq 'MSFT_TaskExecAction' -and $a.Execute) { & $n 'Tarefa agendada' ($t.TaskPath + $t.TaskName) ("`"$($a.Execute.Trim('"'))`" $($a.Arguments)") } } }
  foreach ($ns in 'root/subscription', 'root/default') {
    foreach ($w in @(Get-CimInstance -Namespace $ns -ClassName CommandLineEventConsumer -ErrorAction SilentlyContinue)) { & $n 'Gatilho WMI' $w.Name $(if ($w.CommandLineTemplate) { $w.CommandLineTemplate } else { $w.ExecutablePath }) 2 'Gatilho escondido do Windows que abre um programa' }
    foreach ($w in @(Get-CimInstance -Namespace $ns -ClassName ActiveScriptEventConsumer -ErrorAction SilentlyContinue)) { & $n 'Gatilho WMI' $w.Name "$($w.ScriptFileName) $($w.ScriptText)" 3 'Gatilho escondido do Windows que roda um script' }
  }
}

function Test-InicioPW([string]$Sid) {
  Write-PW '  Lendo a lista do Windows...' 'Fraco'
  $e = @(Get-EntradasInicioPW $Sid); $i = 0; $sus = @{}
  $r = foreach ($x in $e) {
    $i++; Write-AndamentoPW $i $e.Count 'Conferindo a assinatura' 'Entradas'
    $a = Get-AvaliacaoPW $x.Comando
    $nivel = $a.Nivel; $m = $a.Motivo
    if ($x.Minimo -gt $nivel) { $nivel = $x.Minimo; $m = $x.Motivo }
    if ($nivel -ge 2 -and (Test-ArquivoPW $a.Arquivo) -and -not (Get-AssinaturaPW $a.Arquivo).Microsoft) { $sus[$a.Arquivo] = 1 }
    [pscustomobject]@{ Nivel = $nivel; Motivo = $m; Texto = "$($x.Origem), $($x.Nome): $(if ($nivel -ge 2 -and $x.Comando.Length -le 160) { $x.Comando } else { $a.Arquivo })" }
  }
  Write-PW ''
  $PW.Suspeitos = @($sus.Keys)
  $cod = @{ 3 = 'inicio-grave'; 2 = 'inicio-suspeito'; 1 = 'inicio-aviso'; -1 = 'inicio-sem-leitura' }
  $faz = @{ 3 = 'Não apague. Rode "Busca agressiva sem apagar", que já inclui esses arquivos. Se não souber o que é, peça ajuda em github.com/devchell/pack-windows/issues.'; 2 = 'Veja se é de um programa que você instalou. Na dúvida, rode "Busca agressiva sem apagar".'; 1 = 'Em geral não é problema.'; -1 = '' }
  foreach ($g in @($r | Where-Object Nivel -ne 0 | Group-Object Motivo)) { $n = [int]($g.Group | Measure-Object Nivel -Maximum).Maximum; New-ItemPW $n $cod[$n] "$($g.Name) ($($g.Count))" $faz[$n] @(Limit-ListaPW @($g.Group | ForEach-Object Texto | Select-Object -Unique)) }
  $ok = @($r | Where-Object Nivel -eq 0).Count
  New-ItemPW 0 'inicio-ok' "$ok de $($e.Count) entradas têm assinatura válida ou são do Windows"
  New-ItemPW -1 'drivers' 'Esta busca não olha drivers' 'Para isso, use "Verificação com o Windows desligado".'
}

# 4. Hosts, proxy e DNS
$script:SitesDeProtecao = '(?i)(^|[.])((virustotal|malwarebytes|kaspersky|avast|avg|eset|bitdefender|sophos|mcafee|norton|symantec|trendmicro|drweb|f-secure|hybrid-analysis|emsisoft)[.][a-z.]+|windowsupdate[.]com|update[.]microsoft[.]com|wdcp[.]microsoft[.]com|smartscreen(-prod)?[.]microsoft[.]com|www[.]microsoft[.]com)$'
$script:DnsConhecidos = @('8.8.8.8', '8.8.4.4', '1.1.1.1', '1.1.1.2', '1.1.1.3', '1.0.0.1', '1.0.0.2', '1.0.0.3', '9.9.9.9', '149.112.112.112', '208.67.222.222', '208.67.220.220', '94.140.14.14', '94.140.15.15', '76.76.2.0', '76.76.10.0',
  '2001:4860:4860::8888', '2001:4860:4860::8844', '2606:4700:4700::1111', '2606:4700:4700::1001', '2620:fe::fe', '2620:fe::9')

function Test-EnderecoCasaPW([string]$Ip) { $Ip -match '(?i)^(10[.]|192[.]168[.]|172[.](1[6-9]|2\d|3[01])[.]|169[.]254[.]|127[.]|::1$|f[cd][0-9a-f]{2}:|fe[89ab][0-9a-f]:|fec0:)' }

function Get-LeituraHostsPW([string[]]$Linhas) {
  # Separa o bloqueio (site apontado para lugar nenhum) do desvio (site apontado para outro endereço).
  $bloqueios = 0; $protecao = @(); $desvios = @()
  foreach ($l in $Linhas) {
    $p = @(("$l" -replace '#.*$').Trim() -split '\s+' | Where-Object { $_ })
    if ($p.Count -lt 2) { continue }
    $nada = $p[0] -match '(?i)^(0[.]0[.]0[.]0|127[.]\d+[.]\d+[.]\d+|::1?|255[.]255[.]255[.]255|fe80::1(%.*)?|ff0[02]::.*)$'
    foreach ($h in $p[1..($p.Count - 1)]) {
      if ($nada -and $h -match '(?i)^(localhost(\..*)?|local|broadcasthost|ip6-.*|0[.]0[.]0[.]0)$') { continue }
      if ($h -match $script:SitesDeProtecao) { $protecao += "$h -> $($p[0])" }
      elseif ($nada) { $bloqueios++ }
      elseif (-not (Test-EnderecoCasaPW $p[0])) { $desvios += "$h -> $($p[0])" }
    }
  }
  [pscustomobject]@{ Bloqueios = $bloqueios; Protecao = $protecao; Desvios = $desvios }
}

function Test-HostsPW {
  $padrao = Join-Path $PW.Sis 'drivers\etc'
  $reg = "$((Get-RegistroPW 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' 'DataBasePath').Valor)"
  $pasta = if ($reg) { [Environment]::ExpandEnvironmentVariables($reg).TrimEnd('\') } else { $padrao }
  if ($pasta -ne $padrao) { New-ItemPW 3 'hosts-pasta' 'O Windows lê o arquivo hosts de outra pasta' 'Não é o normal. Rode "Busca agressiva sem apagar" e peça ajuda em github.com/devchell/pack-windows/issues.' @($pasta) }
  $arq = Join-Path $pasta 'hosts'
  if (-not (Test-ArquivoPW $arq)) { New-ItemPW 0 'hosts-ok' 'Não existe arquivo hosts, então nenhum site é desviado por ele'; return }
  $h = Get-LeituraHostsPW @([IO.File]::ReadAllLines($arq))
  if ($h.Protecao.Count) { New-ItemPW 3 'hosts-protecao' 'O arquivo hosts mexe com sites de antivírus ou de atualização' 'Vírus faz isso para impedir a atualização. Rode "Busca agressiva sem apagar" e peça ajuda em github.com/devchell/pack-windows/issues.' @(Limit-ListaPW $h.Protecao) }
  if ($h.Desvios.Count) { New-ItemPW 2 'hosts-desvio' "O arquivo hosts manda $(Get-QtdPW $h.Desvios.Count 'site' 'sites') para outro endereço" 'Se você não colocou isso, peça ajuda em github.com/devchell/pack-windows/issues antes de entrar em contas nesses sites.' @(Limit-ListaPW $h.Desvios) }
  if ($h.Bloqueios) { New-ItemPW 1 'hosts-bloqueio' "O arquivo hosts bloqueia $(Get-QtdPW $h.Bloqueios 'site' 'sites')" 'Bloqueador de anúncio faz isso. Só importa se algum site não abre.' }
  if (-not ($h.Protecao.Count + $h.Desvios.Count + $h.Bloqueios)) { New-ItemPW 0 'hosts-ok' 'O arquivo hosts não manda nenhum site para fora da sua rede' }
}

function Get-ProxyWinHttpPW($B) {
  # Formato: opções no byte 8, tamanho do endereço no 12, endereço a partir do 16.
  if ($B -isnot [byte[]] -or $B.Length -lt 17 -or -not ($B[8] -band 2)) { return '' }
  $n = [BitConverter]::ToInt32($B, 12)
  if ($n -gt 0 -and 16 + $n -le $B.Length) { [Text.Encoding]::ASCII.GetString($B, 16, $n) } else { '' }
}

function Test-ProxyPW([string]$Sid) {
  $faz = 'VPN, bloqueador e rede de empresa usam isso. Se você não usa nada parecido, peça ajuda em github.com/devchell/pack-windows/issues.'
  $n = 0; $cv = 'Software\Microsoft\Windows\CurrentVersion\Internet Settings'
  if (Test-Path -LiteralPath "Registry::HKEY_USERS\$Sid") {
    $k = "Registry::HKEY_USERS\$Sid\$cv"
    $end = "$((Get-RegistroPW $k 'ProxyServer').Valor)"
    if ("$((Get-RegistroPW $k 'ProxyEnable').Valor)" -eq '1' -and $end) { $n++; New-ItemPW 2 'proxy-usuario' 'A sua internet passa por um proxy' $faz @($end) }
    $auto = "$((Get-RegistroPW $k 'AutoConfigURL').Valor)"
    if ($auto) { $n++; New-ItemPW 2 'proxy-automatico' 'Um endereço decide por onde a sua internet passa' $faz @($auto) }
  } else { $n++; New-ItemPW -1 'proxy-sem-leitura' 'Não consegui ler o proxy da sua conta' }
  $w = Get-ProxyWinHttpPW (Get-RegistroPW "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\Connections" 'WinHttpSettings').Valor
  if ($w) { $n++; New-ItemPW 2 'proxy-windows' 'Os serviços do Windows passam por um proxy' $faz @($w) }
  if (-not $n) { New-ItemPW 0 'proxy-ok' 'Nenhum proxy ligado' }
}

function Get-DnsSuspeitoPW([string[]]$Servidores) {
  @($Servidores | Where-Object { $_ -and $_ -notin $script:DnsConhecidos -and $_ -notmatch '^45[.]90[.](28|30)[.]' -and -not (Test-EnderecoCasaPW $_) })
}

function Test-DnsPW {
  $ruins = @(); $vistos = @()
  foreach ($a in @(Get-NetAdapter -ErrorAction Stop | Where-Object { "$($_.Status)" -eq 'Up' })) {
    $vistos += @(Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ErrorAction SilentlyContinue | ForEach-Object ServerAddresses)
    foreach ($p in 'Tcpip', 'Tcpip6') {
      $fixo = "$((Get-RegistroPW "HKLM:\SYSTEM\CurrentControlSet\Services\$p\Parameters\Interfaces\$($a.InterfaceGuid)" 'NameServer').Valor)"
      foreach ($x in (Get-DnsSuspeitoPW ($fixo -split '[,\s]+'))) { $ruins += "$($a.Name): $x" }
    }
  }
  if ($ruins.Count) { New-ItemPW 2 'dns-desconhecido' 'Alguém fixou um DNS que eu não conheço' 'Programas de VPN e de DNS fazem isso. Se você não colocou, volte o DNS para automático nas configurações de rede.' @(Limit-ListaPW $ruins) }
  elseif ($vistos.Count) { New-ItemPW 0 'dns-ok' 'O DNS é automático ou de um serviço conhecido' '' @(@($vistos | Select-Object -Unique) -join ', ') }
  else { New-ItemPW -1 'dns-sem-rede' 'Não achei nenhuma conexão ligada para ver o DNS' }
}

function Test-DesviosPW([string]$Sid) {
  foreach ($t in @(@('hosts', { Test-HostsPW }), @('proxy', { Test-ProxyPW $Sid }), @('DNS', { Test-DnsPW }))) {
    try { & $t[1] } catch { Write-LogPW "$($t[0]): $($_.Exception.Message)"; New-ItemPW -1 'rede-sem-leitura' "Não consegui ler esta parte: $($t[0])" }
  }
}

# 5. Minerador escondido
function Get-AmostraPW {
  $cpu = Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation -Filter "Name='_Total'"
  $nucleos = [Environment]::ProcessorCount; $procs = @{}
  foreach ($p in @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter 'PercentProcessorTime>0 AND IDProcess>0')) {
    $procs["$($p.IDProcess)"] = @{ Nome = "$($p.Name)" -replace '#\d+$'; Cpu = [math]::Min([double]100, [double]$p.PercentProcessorTime / $nucleos); Gpu = 0.0 }
  }
  # A placa tem vários motores. Vale o mais ocupado, como no Gerenciador de Tarefas.
  $tipos = @{}; $porPid = @{}
  foreach ($g in @(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction SilentlyContinue)) {
    $u = [double]$g.UtilizationPercentage
    if (-not $u -or $g.Name -notmatch '^pid_(\d+)_.*engtype_(.+)$') { continue }
    $id = $Matches[1]; $tipos[$Matches[2]] += $u; $porPid["$id|$($Matches[2])"] += $u
  }
  foreach ($k in $porPid.Keys) {
    $id = ($k -split '\|')[0]
    if (-not $procs.ContainsKey($id)) { $n = (Get-Process -Id $id -ErrorAction SilentlyContinue).ProcessName; $procs[$id] = @{ Nome = $(if ($n) { $n } else { "processo $id" }); Cpu = 0.0; Gpu = 0.0 } }
    $procs[$id].Gpu = [math]::Max([double]$procs[$id].Gpu, [math]::Min([double]100, [double]$porPid[$k]))
  }
  # Interrupção e DPC contam no total, mas não entram em nenhum processo.
  @{ Cpu = [double]$cpu.PercentProcessorTime; Sistema = [double]$cpu.PercentInterruptTime + [double]$cpu.PercentDPCTime; Gpu = [math]::Min([double]100, [double]($tipos.Values | Measure-Object -Maximum).Maximum); Procs = $procs }
}

function Get-MediaPW($Amostras, [scriptblock]$Valor) { if (-not @($Amostras).Count) { return 0.0 }; [double](@($Amostras) | ForEach-Object $Valor | Measure-Object -Average).Average }

function Get-UsoProcessosPW($Fechado, $Aberto) {
  # Compara cada processo com o Gerenciador fechado e aberto. Quem some conta como zero.
  $Fechado = @($Fechado); $Aberto = @($Aberto); $fim = @($Fechado | Select-Object -Last 24)
  $ids = @{}
  foreach ($a in $Fechado) { foreach ($k in $a.Procs.Keys) { if ($k -ne "$PID" -and $a.Procs[$k].Nome -ne 'Taskmgr') { $ids[$k] = $a.Procs[$k].Nome } } }
  foreach ($k in $ids.Keys) {
    foreach ($m in 'Cpu', 'Gpu') {
      $v = { if ($_.Procs.ContainsKey($k)) { $_.Procs[$k][$m] } else { 0.0 } }
      $f = Get-MediaPW $Fechado $v
      if ($f -lt 15) { continue }
      [pscustomobject]@{ Id = $k; Nome = $ids[$k]; Medida = $m; Fechado = $f; Fim = Get-MediaPW $fim $v; Aberto = Get-MediaPW $Aberto $v }
    }
  }
}

function Get-RankingPW($Fechado, $Aberto) {
  # Soma os processos de mesmo nome. Um navegador aparece uma vez só, com o total.
  foreach ($m in 'Cpu', 'Gpu') {
    $nomes = @(@($Fechado) + @($Aberto) | ForEach-Object { foreach ($k in $_.Procs.Keys) { if ($k -ne "$PID") { $_.Procs[$k].Nome } } } | Where-Object { $_ -and $_ -ne 'Taskmgr' } | Sort-Object -Unique)
    foreach ($nome in $nomes) {
      $v = { $t = 0.0; foreach ($k in $_.Procs.Keys) { if ($k -ne "$PID" -and $_.Procs[$k].Nome -eq $nome) { $t += [double]$_.Procs[$k][$m] } }; [math]::Min([double]100, $t) }
      $f = Get-MediaPW $Fechado $v; $a = Get-MediaPW $Aberto $v
      if ($f -ge 5) { [pscustomobject]@{ Nome = $nome; Medida = $m; Fechado = $f; Aberto = $a } }
    }
  }
}

function Get-ExplicacaoPW([string]$Nome) {
  switch -Regex ($Nome) {
    '^(chrome|msedge|firefox|brave|opera|vivaldi)$' { return 'É o seu navegador. Vídeo, anúncio e muitas abas abertas gastam assim.' }
    '^msedgewebview2$' { return 'É a tela de um aplicativo que funciona como site, como o Teams ou os Widgets.' }
    '^(MsMpEng|NisSrv|MpDefenderCoreService)$' { return 'É o antivírus do Windows verificando arquivos. Ele para sozinho quando termina.' }
    '^(TiWorker|TrustedInstaller|wuauclt|MoUsoCoreWorker|usoclient)$' { return 'É o Windows instalando ou procurando atualização.' }
    '^(SearchIndexer|SearchProtocolHost|SearchFilterHost)$' { return 'É o Windows organizando a busca de arquivos.' }
    '^(CompatTelRunner|DeviceCensus)$' { return 'É a coleta de dados de uso do Windows. A categoria de debloat desliga essa tarefa.' }
    '^dwm$' { return 'É a parte do Windows que desenha as janelas na tela.' }
    '^WmiPrvSE$' { return 'É o Windows respondendo às medições, inclusive às deste teste.' }
    '^(svchost|System|Registry|services|lsass|csrss)$' { return 'É uma peça do próprio Windows.' }
    '^explorer$' { return 'É a área de trabalho e as pastas do Windows.' }
    '^(OneDrive|Dropbox|GoogleDriveFS)$' { return 'É a sincronização de arquivos com a nuvem.' }
    '^(Discord|Teams|ms-teams|WhatsApp|Telegram|Slack|Zoom)$' { return 'É um programa de conversa. Chamada, vídeo e animações gastam assim.' }
    '^(nvcontainer|NVDisplay.Container|RadeonSoftware|AMDRSServ)$' { return 'É o programa da placa de vídeo.' }
    '^audiodg$' { return 'É o som do Windows.' }
    default { return 'Não conheço esse programa pelo nome. A pasta do arquivo costuma dizer de quem ele é.' }
  }
}

function Get-FichaDeNomePW([string]$Nome, [hashtable]$Fichas) {
  @($Fichas.Values | Where-Object { $_.Nome -eq $Nome -and $_.Arquivo }) | Select-Object -First 1
}

function Get-LinhaUsoPW($P, [hashtable]$Fichas, [bool]$TemAberto = $true) {
  $uso = "$([math]::Round($P.Fechado))%"
  if ($TemAberto) { $uso = "de $uso para $([math]::Round($P.Aberto))% com o Gerenciador aberto" } else { $uso = "$uso em média" }
  "$($P.Nome): $uso. $(Get-ExplicacaoPW $P.Nome)"
  $x = Get-FichaDeNomePW $P.Nome $Fichas
  if ($x) {
    $quem = if (-not $x.Assinado) { 'sem assinatura digital' } elseif ($x.Empresa) { "assinado, de $($x.Empresa)" } else { 'assinado' }
    "   Arquivo ($quem): $($x.Arquivo)"
  }
}

function Get-VereditoMineradorPW($Fechado, $Aberto, [hashtable]$Fichas = @{}) {
  # Só conta. Não lê o PC, então dá para testar com números prontos.
  $Fechado = @($Fechado | Where-Object { $_ }); $Aberto = @($Aberto | Where-Object { $_ })
  $rot = @{ Cpu = 'processador'; Gpu = 'placa de vídeo' }
  if ($Fechado.Count -lt 12) { return New-ItemPW -1 'minerador-curto' 'A medição parou cedo demais para dizer alguma coisa' 'Rode de novo e deixe terminar.' }
  $temAberto = $Aberto.Count -ge 12; $n = 0
  foreach ($k in $Fichas.Keys) { if ($Fichas[$k].Termos) { $n++; New-ItemPW 3 'minerador-comando' "$($Fichas[$k].Nome) usa termos de mineração" 'Use "Busca agressiva sem apagar" e depois "Verificação rápida ou completa". Se foi você que instalou o minerador, ignore.' @($Fichas[$k].Arquivo) } }
  foreach ($p in @(Get-UsoProcessosPW $Fechado $Aberto)) {
    $x = $Fichas[$p.Id]; if ($x -and $x.Termos) { continue }
    $conta = "Uso médio de $($rot[$p.Medida]): $([math]::Round($p.Fechado))% com o Gerenciador fechado e $([math]::Round($p.Aberto))% com ele aberto."
    $det = @($conta, $(if ($x) { $x.Arquivo }))
    if ($temAberto -and $p.Fim -ge 15 -and $p.Aberto -le 0.3 * $p.Fechado) {
      $nivel = if (-not $x -or -not $x.Assinado) { 3 } elseif ($x.Microsoft) { 1 } else { 2 }
      $faz = if ($nivel -eq 1) { 'É um programa da Microsoft, com assinatura válida. Manutenção e atualização do Windows começam e param assim. Não precisa fazer nada.' } else { 'Use "Busca agressiva sem apagar" e depois "Verificação rápida ou completa". Peça ajuda em github.com/devchell/pack-windows/issues antes de apagar.' }
      $n++; New-ItemPW $nivel 'minerador-foge' "$($p.Nome) parou quando o Gerenciador de Tarefas abriu" $faz $det
    } elseif ($p.Fechado -ge 25 -and (-not $temAberto -or $p.Aberto -ge 25)) {
      $nivel = if ($x -and $x.Microsoft) { 1 } else { 2 }
      $n++; New-ItemPW $nivel 'uso-alto' "$($p.Nome) usou muito o PC o tempo todo" 'Se você não estava usando esse programa, veja o que ele é.' $det
    }
  }
  $todos = @(Get-RankingPW $Fechado $Aberto)
  foreach ($m in 'Cpu', 'Gpu') {
    $f = Get-MediaPW $Fechado { $_[$m] }; $a = Get-MediaPW $Aberto { $_[$m] }
    $desta = @($todos | Where-Object { $_.Medida -eq $m })
    $caiu = $temAberto -and $f -ge 25 -and $a -le 0.4 * $f
    # O cartao verde "Tudo certo" nao pode listar um programa suspeito.
    if ($desta.Count) {
      $nivelLista = if ($n -gt 0 -or $caiu) { 1 } else { 0 }
      New-ItemPW $nivelLista "programas-$($m.ToLower())" "Quem mais usou o $($rot[$m]) durante o teste" '' @(@($desta | Sort-Object Fechado -Descending | Select-Object -First 5) | ForEach-Object { Get-LinhaUsoPW $_ $Fichas $temAberto })
    }
    if (-not $caiu) { continue }
    $n++
    $cairam = @($desta | Where-Object { $_.Fechado - $_.Aberto -ge 3 } | Sort-Object { $_.Aberto - $_.Fechado })
    $explicado = 0.0; foreach ($c in $cairam) { $explicado += $c.Fechado - $c.Aberto }
    $titulo = "O uso de $($rot[$m]) caiu de $([math]::Round($f))% para $([math]::Round($a))% quando o Gerenciador abriu"
    if ($explicado -lt 0.5 * ($f - $a)) {
      New-ItemPW 1 'uso-caiu' $titulo 'Nenhum programa sozinho responde por essa queda. O mais provável são tarefas curtas do Windows que acabaram antes da segunda parte. Nenhum programa para remover.' @(@($cairam | Select-Object -First 5) | ForEach-Object { Get-LinhaUsoPW $_ $Fichas })
      continue
    }
    $maior = $cairam[0]; $x = Get-FichaDeNomePW $maior.Nome $Fichas
    if ($x -and -not $x.Assinado) {
      $nivel = 2; $faz = "A maior parte foi $($maior.Nome), que não tem assinatura digital. Se você não reconhece esse programa, use `"Busca agressiva sem apagar`" e peça ajuda em github.com/devchell/pack-windows/issues antes de apagar."
    } else {
      $nivel = 1; $faz = "A maior parte foi $($maior.Nome). $(Get-ExplicacaoPW $maior.Nome) Não tem cara de minerador. Para deixar o PC mais leve, feche esse programa quando não estiver usando."
    }
    New-ItemPW $nivel 'uso-caiu' $titulo $faz @(@($cairam | Select-Object -First 5) | ForEach-Object { Get-LinhaUsoPW $_ $Fichas })
  }
  $sobra = Get-MediaPW $Fechado { $s = 0.0; foreach ($q in $_.Procs.Values) { $s += $q.Cpu }; [math]::Max([double]0, [double]($_.Cpu - $_.Sistema - $s)) }
  if ($sobra -ge 20) { $n++; New-ItemPW 2 'uso-sem-dono' "Cerca de $([math]::Round($sobra))% do processador foi usado sem nenhum programa assumir" 'O mais comum é ser um driver, como o de rede, de som ou da placa de vídeo. Atualize os drivers. Para descartar algo escondido, use "Verificação com o Windows desligado".' }
  if (-not $temAberto) { New-ItemPW -1 'minerador-sem-comparar' 'Não deu para comparar com o Gerenciador de Tarefas aberto' 'Rode de novo e deixe os 13 minutos passarem.' }
  elseif (-not $n) { New-ItemPW 0 'minerador-ok' 'Nenhum programa parou quando o Gerenciador de Tarefas abriu' '' @("Processador parado: $([math]::Round((Get-MediaPW $Fechado { $_.Cpu })))% em média.") }
}

function Get-FichaPW([string]$Id, [string]$Nome) {
  $p = Get-CimInstance Win32_Process -Filter "ProcessId=$Id" -ErrorAction SilentlyContinue
  $arq = "$($p.ExecutablePath)"
  if (-not $arq) {
    # Processo protegido (o antivírus, por exemplo) não informa o arquivo. O serviço dele informa.
    $srv = Get-CimInstance Win32_Service -Filter "ProcessId=$Id" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ("$($srv.PathName)" -match '^\s*"([^"]+)"|^\s*(.+?\.exe)(\s|$)') { $arq = "$($Matches[1])$($Matches[2])" }
  }
  $s = if ($arq) { Get-AssinaturaPW $arq }
  @{ Nome = $Nome; Arquivo = $arq; Assinado = [bool]($s -and $s.Estado -eq 'Valid'); Microsoft = [bool]($s -and $s.Microsoft)
    Empresa = $(if ($arq) { "$((Get-Item -LiteralPath $arq -ErrorAction SilentlyContinue).VersionInfo.CompanyName)".Trim() })
    Termos = "$arq $($p.CommandLine)" -match '(?i)stratum\+(tcp|ssl)|xmrig|--donate-level|randomx|nicehash' }
}

function Measure-UsoPW([int]$Segundos, [string]$Texto, [hashtable]$Fichas) {
  $l = New-Object Collections.ArrayList; $t = [Diagnostics.Stopwatch]::StartNew(); $parar = $false
  while (-not $parar -and $t.Elapsed.TotalSeconds -lt $Segundos) {
    $prox = $t.Elapsed.TotalSeconds + 5
    $a = Get-AmostraPW; [void]$l.Add($a)
    foreach ($k in @($a.Procs.Keys)) { if (-not $Fichas.ContainsKey($k) -and $k -ne "$PID" -and [math]::Max($a.Procs[$k].Cpu, $a.Procs[$k].Gpu) -ge 5) { $Fichas[$k] = Get-FichaPW $k $a.Procs[$k].Nome } }
    do {
      Show-EsperaPW $Texto $t ([math]::Min(100, [int](100 * $t.Elapsed.TotalSeconds / $Segundos)))
      if (Test-TeclaPararPW) { $parar = $true; break }
      Start-Sleep -Milliseconds 400
    } while ($t.Elapsed.TotalSeconds -lt $prox -and $t.Elapsed.TotalSeconds -lt $Segundos)
  }
  Write-PW ''
  , $l.ToArray()
}

function Invoke-MineradorPW([int]$Fechado = 600, [int]$Aberto = 180) {
  while (Get-Process -Name Taskmgr -ErrorAction SilentlyContinue) {
    Write-PW '  O Gerenciador de Tarefas está aberto. Feche a janela dele para começar.' 'Atencao'
    if (-not (Read-SimNaoPW 'Já fechou?')) { return }
  }
  Write-ParagrafoPW "Não mexa no PC durante o teste. A janela do Gerenciador de Tarefas vai abrir sozinha na segunda parte. $(Get-ComoPararPW) para terminar antes." 'Fraco'
  Write-PW ''
  $fichas = @{}
  [void](Get-AmostraPW)   # A primeira leitura dos contadores não vale.
  Start-Sleep -Seconds 2
  $f = Measure-UsoPW $Fechado 'Gerenciador fechado' $fichas
  $a = @()
  if ($f.Count -ge 12) {
    Start-Process (Join-Path $PW.Sis 'Taskmgr.exe')
    $t = [Diagnostics.Stopwatch]::StartNew(); $tm = $null
    while (-not $tm -and $t.Elapsed.TotalSeconds -lt 10) { Start-Sleep -Milliseconds 500; $tm = @(Get-Process -Name Taskmgr -ErrorAction SilentlyContinue) | Where-Object { $_ } }
    if ($tm) {
      # Dá um tempo para o Gerenciador assentar: ele mesmo gasta processador ao abrir.
      Start-Sleep -Seconds 5
      try { $a = Measure-UsoPW $Aberto 'Gerenciador aberto' $fichas }
      finally { foreach ($p in @(Get-Process -Name Taskmgr -ErrorAction SilentlyContinue)) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } }
    }
  }
  Write-LogPW "Minerador: $($f.Count) leituras com o Gerenciador fechado, $($a.Count) com ele aberto."
  Get-VereditoMineradorPW $f $a $fichas
  if (-not @($f | Where-Object { $_.Gpu -gt 0 }).Count) { New-ItemPW -1 'sem-placa' 'A placa de vídeo não mostrou nenhum uso' 'Se o PC tem placa de vídeo, o Windows pode não ter esse contador. A parte do processador vale.' }
}

# 6. Busca agressiva sem apagar
function Get-PastasBuscaPW([string]$Sid) {
  $l = @()
  if ($PW.Conta) {
    $d = "$((Get-RegistroPW "Registry::HKEY_USERS\$Sid\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" '{374DE290-123F-4565-9164-39C4925E467B}').Valor)"
    $l += if ($d) { Expand-CaminhoPW $d } else { Join-Path $PW.Conta 'Downloads' }
    $l += Join-Path $PW.Conta 'AppData'
  }
  $l += Join-Path $PW.Windows 'Temp'; $l += $PW.Dados
  $l = @($l | Where-Object { $_ -match '^[A-Za-z]:\\[^\\]' -and (Test-Path -LiteralPath $_ -PathType Container) } | ForEach-Object { $_.TrimEnd('\') } | Select-Object -Unique)
  $l
  # Suspeito da opção 3 que já está dentro de uma dessas pastas não entra duas vezes.
  foreach ($s in @($PW.Suspeitos | Select-Object -First 100)) { if ($s -and (Test-ArquivoPW $s) -and -not @($l | Where-Object { $s.StartsWith("$_\", 'OrdinalIgnoreCase') }).Count) { $s } }
}

function Get-LeituraBuscaPW([string]$Texto) {
  $nome = ''; $r = [ordered]@{}
  foreach ($l in ($Texto -split "`r?`n")) {
    if ($l -match '^\s*Threat\s*:\s*(\S.*?)\s*$') { $nome = $Matches[1]; if (-not $r.Contains($nome)) { $r[$nome] = @() } }
    elseif ($nome -and $l -match '^\s*(file|containerfile)\s*:\s*(.+?)\s*$') { $r[$nome] = @($r[$nome]) + $Matches[2] }
  }
  foreach ($k in $r.Keys) { [pscustomobject]@{ Nome = $k; Onde = @($r[$k] | Select-Object -Unique) } }
}

function Invoke-ProgramaPW([string]$Programa, [string]$Argumentos, [string]$Texto, [scriptblock]$AoParar) {
  $i = New-Object Diagnostics.ProcessStartInfo $Programa, $Argumentos
  $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true
  $p = [Diagnostics.Process]::Start($i); $t = [Diagnostics.Stopwatch]::StartNew(); $parado = $false
  try {
    $s = $p.StandardOutput.ReadToEndAsync()
    while (-not $p.WaitForExit(500)) { Show-EsperaPW $Texto $t; if (-not $parado -and (Test-TeclaPararPW)) { $parado = $true; & $AoParar $p } }
    $p.WaitForExit()
    [pscustomobject]@{ Codigo = $p.ExitCode; Saida = $s.Result; Parado = $parado }
  } finally { Write-PW ''; $p.Dispose() }
}

function Invoke-BuscaPW([string]$Sid) {
  $d = Get-DefenderPW; $mp = Get-ProgramaDefenderPW
  if (-not $d.Manda -or -not $mp) { return New-ItemPW -1 'busca-sem-defender' 'A busca não rodou' "$(Get-MotivoSemDefenderPW $d) Use a verificação do antivírus que está ativo." }
  $l = @(Get-PastasBuscaPW $Sid); $achou = @{}; $falhou = @(); $lidas = 0; $parou = $false; $i = 0
  Write-ParagrafoPW "$(Get-ComoPararPW) para parar antes e ver o que já foi visto." 'Fraco'
  foreach ($c in $l) {
    $i++; Write-PW ''; Write-ParagrafoPW "$i de $($l.Count): $(Hide-NomePW $c)"
    $r = Invoke-ProgramaPW $mp "-Scan -ScanType 3 -File `"$c`" -DisableRemediation" 'Verificando' { Start-Process $mp -ArgumentList '-Scan -Cancel' -WindowStyle Hidden }
    $t = @(Get-LeituraBuscaPW $r.Saida)
    Write-LogPW "Busca $i de $($l.Count): código $($r.Codigo), $($t.Count) ameaças."
    foreach ($x in $t) { $achou[$x.Nome] = @($achou[$x.Nome]) + $x.Onde }
    if ($r.Parado) { $parou = $true; break }
    if ($r.Codigo -ne 0 -and -not $t.Count) { $falhou += $c } else { $lidas++ }
  }
  foreach ($k in $achou.Keys) { New-ItemPW 3 'busca-ameaca' "O Defender reconheceu: $k" "Nada foi apagado. Rode "Verificação rápida ou completa" para o Defender tratar. $($script:Trocar)" @(Limit-ListaPW @($achou[$k] | Where-Object { $_ } | Select-Object -Unique) 6) }
  if ($falhou.Count) { New-ItemPW -1 'busca-falhou' "O Defender não terminou em $(Get-QtdPW $falhou.Count 'lugar' 'lugares')" 'Tente de novo. Se repetir, use "Verificação rápida ou completa".' $falhou }
  if ($parou) { New-ItemPW -1 'busca-parada' "Você parou a busca: $lidas de $($l.Count) lugares vistos" 'O resultado vale só para essa parte.' }
  if (-not $achou.Count -and $lidas) { New-ItemPW 0 'busca-ok' "O Defender não reconheceu nada em $(Get-QtdPW $lidas 'lugar' 'lugares')" '' @($l | Where-Object { $_ -notin $falhou } | Select-Object -First $lidas) }
}

# 7. Ferramenta da Microsoft
function Get-LeituraMsrtPW([int]$Codigo) {
  switch ($Codigo) {
    0 { New-ItemPW 0 'msrt-ok' 'A ferramenta da Microsoft não encontrou nada' '' @('Ela só procura as famílias de vírus mais comuns.') }
    { $_ -in 6, 7 } { New-ItemPW 3 'msrt-ameaca' 'A ferramenta da Microsoft encontrou uma ameaça' "Nada foi apagado. Rode "Verificação rápida ou completa" para o Defender tratar. $($script:Trocar)" @('O nome está em Windows\debug\mrt.log.') }
    { $_ -ge 8 -and $_ -le 13 } { New-ItemPW 3 'msrt-ameaca' 'A ferramenta da Microsoft encontrou e tratou uma ameaça' "Rode "Verificação rápida ou completa" para conferir. $($script:Trocar)" @('Os detalhes estão em Windows\debug\mrt.log.') }
    default { New-ItemPW -1 'msrt-falhou' "A ferramenta da Microsoft não terminou (código $Codigo)" 'Rode o Windows Update e tente de novo.' }
  }
}

function Invoke-MsrtPW {
  $m = Join-Path $PW.Sis 'MRT.exe'
  if (-not (Test-ArquivoPW $m)) { return New-ItemPW -1 'msrt-falta' 'Este PC não tem a ferramenta da Microsoft' 'Ela chega pelo Windows Update, uma vez por mês. Use "Busca agressiva sem apagar" ou "Verificação rápida ou completa".' }
  if (-not (Get-AssinaturaPW $m).Microsoft) { return New-ItemPW 3 'msrt-falsa' 'O arquivo MRT.exe deste PC não tem a assinatura da Microsoft' 'Não abri o arquivo. Rode "Busca agressiva sem apagar" e peça ajuda em github.com/devchell/pack-windows/issues.' @($m) }
  Write-ParagrafoPW "$(Get-ComoPararPW) para parar antes." 'Fraco'
  $r = Invoke-ProgramaPW $m '/Q /N' 'Verificando' { param($p) try { $p.Kill() } catch { Write-LogPW $_.Exception.Message } }
  Write-LogPW "MRT: código $($r.Codigo)."
  if ($r.Parado) { New-ItemPW -1 'msrt-parada' 'Você parou a ferramenta antes do fim' } else { Get-LeituraMsrtPW $r.Codigo }
}

# 10. Atualizar o Defender
function Get-VersaoListaPW { try { "$((Get-MpComputerStatus -ErrorAction Stop).AntivirusSignatureVersion)" } catch { '' } }

function Update-ListaPW {
  # Devolve o erro em texto, ou vazio se deu certo.
  # A atualização pode reiniciar o próprio Defender e cortar a chamada, por isso tenta duas vezes.
  foreach ($espera in 0, 30) {
    $texto = if ($espera) { 'Tentando atualizar de novo' } else { 'Atualizando a lista de vírus' }
    try { [void](Invoke-EsperandoPW { Start-Sleep -Seconds $Dado; Update-MpSignature -ErrorAction Stop } $espera $texto); return '' }
    catch { $erro = $_.Exception.Message; Write-LogPW "Atualização do Defender: $erro" }
  }
  $erro
}

function Invoke-AtualizarPW {
  $d = Get-DefenderPW
  if (-not $d.Manda) { New-ItemPW -1 'atualizar-sem-defender' 'Não dá para atualizar o Defender agora' '' @(Get-MotivoSemDefenderPW $d); return }
  Add-DiarioPW @{ acao = 'atualizar-defender'; titulo = 'Atualização da lista de vírus do Defender'; estado = 'inicio' }
  $antes = Get-VersaoListaPW; $erro = Update-ListaPW; $depois = Get-VersaoListaPW
  Add-DiarioPW @{ acao = 'atualizar-defender'; titulo = 'Atualização da lista de vírus do Defender'; estado = $(if ($erro) { 'falhou' } else { 'feito' }) }
  if ($erro) { New-ItemPW 2 'lista-falhou' 'O Defender não conseguiu atualizar a lista de vírus' 'Confira a internet e tente de novo. Se continuar, abra o Windows Update.' @($erro) }
  elseif ($antes -eq $depois) { New-ItemPW 0 'lista-igual' 'A lista de vírus já era a mais nova' '' @("Versão $depois") }
  else { New-ItemPW 0 'lista-atualizada' 'Lista de vírus atualizada' '' @("Antes: $antes", "Agora: $depois") }
}

# 8. Verificação rápida ou completa
function Get-ResultadoVerificacaoPW($Novas, [string]$Tipo, $Antigas) {
  $novas = @($Novas | Where-Object { $_ }); $antigas = @($Antigas | Where-Object { $_ })
  if (-not $novas.Count -and -not $antigas.Count) { return New-ItemPW 0 'verificacao-ok' "A verificação $Tipo do Defender não encontrou nada" }
  $abertas = @($novas | Where-Object { $_.Ativa -or $_.Estado -in 0, 1, 5 -or $_.Estado -ge 100 }); $tratadas = @($novas | Where-Object { $abertas -notcontains $_ })
  if ($abertas.Count) { New-ItemPW 3 'verificacao-pendente' "$(Get-QtdPW $abertas.Count 'ameaça encontrada e ainda não tratada' 'ameaças encontradas e ainda não tratadas')" "Abra Segurança do Windows e escolha o que fazer. Se ela voltar, use "Verificação com o Windows desligado". $($script:Trocar)" @($abertas | Select-Object -First 10 | ForEach-Object { Get-TextoAmeacaPW $_ }) }
  if ($tratadas.Count) { New-ItemPW 3 'verificacao-tratada' "O Defender encontrou e tratou $(Get-QtdPW $tratadas.Count 'ameaça' 'ameaças')" "Rode a verificação de novo para conferir. $($script:Trocar)" @($tratadas | Select-Object -First 10 | ForEach-Object { Get-TextoAmeacaPW $_ }) }
  if ($antigas.Count) { New-ItemPW 3 'verificacao-antiga' "O histórico do Defender ainda tem $(Get-QtdPW $antigas.Count 'ameaça sem solução' 'ameaças sem solução')" "Abra Segurança do Windows e escolha o que fazer. Se continuar, use "Verificação com o Windows desligado". $($script:Trocar)" @($antigas | Select-Object -First 10 | ForEach-Object { Get-TextoAmeacaPW $_ }) }
}

function Invoke-VerificacaoPW {
  $d = Get-DefenderPW
  if (-not $d.Manda) { New-ItemPW -1 'verificacao-sem-defender' 'Não dá para usar o Defender agora' '' @(Get-MotivoSemDefenderPW $d); return }
  Write-PW ''
  Write-PW '   1  Rápida: os lugares onde vírus costuma ficar. Quase sempre leva minutos.'
  Write-PW '   2  Completa: todos os arquivos. Pode levar horas e deixar o PC lento.'
  Write-PW '   0  Voltar'
  $r = Read-RespostaPW 'Número:'
  if ($r -notin '1', '2') { return }
  $tipo = if ($r -eq '1') { 'rápida' } else { 'completa' }
  Write-PW ''
  Write-ParagrafoPW 'Se achar algo, o Defender pode bloquear, isolar ou remover o arquivo. Isso vale também para crack, cheat e programa legítimo que ele confunda com vírus.' 'Atencao'
  Write-ParagrafoPW 'Da quarentena quase sempre dá para recuperar em Segurança do Windows. Arquivo removido pode não voltar.' 'Atencao'
  if (-not (Read-SimNaoPW "Começar a verificação ${tipo}?")) { return }
  $titulo = "Verificação $tipo do Defender"
  Add-DiarioPW @{ acao = 'verificacao'; titulo = $titulo; estado = 'inicio' }
  $falta = Update-ListaPW
  $antes = @{}; foreach ($a in @(Get-AmeacasPW)) { $antes[$a.Id] = $a.Quando }
  Write-ParagrafoPW "$(Get-ComoPararPW) para parar antes. O que o Defender já tiver tratado continua tratado." 'Fraco'
  $parado = $false; $erro = ''; $codigo = ''
  try {
    $parado = (Invoke-EsperandoPW { Start-MpScan -ScanType $Dado -ErrorAction Stop } $(if ($r -eq '1') { 'QuickScan' } else { 'FullScan' }) "Verificação $tipo" {
        $m = Get-ProgramaDefenderPW
        if ($m) { Write-PW ''; Write-PW '  Parando...' 'Fraco'; Start-Process $m -ArgumentList '-Scan -Cancel' -WindowStyle Hidden -Wait }
      }).Parado
  } catch { $erro = $_.Exception.Message; $codigo = "$($_.Exception.MessageId)" }
  $todas = @(Get-AmeacasPW)
  $novas = @($todas | Where-Object { -not $antes.ContainsKey($_.Id) -or $_.Quando -gt $antes[$_.Id] })
  $ids = @($novas | ForEach-Object { $_.Id })
  $antigas = @($todas | Where-Object { $ids -notcontains $_.Id -and ($_.Ativa -or $_.Estado -in 1, 5 -or $_.Estado -ge 100) })
  Add-DiarioPW @{ acao = 'verificacao'; titulo = $titulo; estado = $(if ($erro) { 'falhou' } elseif ($parado) { 'parado' } else { 'feito' }) }
  $achadas = @($novas) + @($antigas)
  if ($achadas.Count) { Add-DiarioPW @{ acao = 'ameaca'; titulo = "Ameaça encontrada: $(($achadas.Nome | Select-Object -Unique -First 3) -join ', ')" } }
  Write-LogPW "$titulo. Ameaças novas: $($novas.Count). Parada: $parado. $erro"
  if ($falta) { New-ItemPW 2 'lista-falhou' 'A verificação usou a lista de vírus antiga' 'Confira a internet, use "Atualizar só o Defender" e depois repita esta.' @($falta) }
  if ($novas.Count) { Get-ResultadoVerificacaoPW $novas $tipo $antigas }
  # 0x8050111c: o Defender recusa porque já há uma verificação, quase sempre a automática dele.
  if ($codigo -match '0x8050111c') { New-ItemPW -1 'verificacao-em-andamento' 'O Defender já está fazendo uma verificação' 'Espere terminar e rode de novo. Pode levar uns 30 minutos.' }
  elseif ($erro) { New-ItemPW -1 'verificacao-falhou' 'O Defender não terminou a verificação' 'Reinicie o PC e tente de novo.' @($erro) }
  elseif ($parado) { New-ItemPW -1 'verificacao-parada' 'Você parou a verificação antes do fim' }
  elseif (-not $novas.Count) { Get-ResultadoVerificacaoPW @() $tipo $antigas }
}

# 9. Verificação com o Windows desligado
function Test-RecuperacaoLigadaPW([string]$Texto) { $Texto -match '(?i)GLOBALROOT\\device\\' }

function Get-BitLockerPW {
  # 0 desligado, 1 ligado, 2 não deu para saber. Do ID da chave sai só o começo, que é o que a tela azul mostra.
  try {
    $v = @(Get-CimInstance -Namespace 'root\cimv2\security\microsoftvolumeencryption' -ClassName Win32_EncryptableVolume -Filter "DriveLetter='$(Split-Path $PW.Windows -Qualifier)'" -ErrorAction Stop)
    if (-not $v.Count) { return [pscustomobject]@{ Estado = 2; Chave = '' } }
    $e = [int]$v[0].ProtectionStatus; $id = ''
    if ($e -eq 1) { $id = "$(@((Invoke-CimMethod -InputObject $v[0] -MethodName GetKeyProtectors -Arguments @{ KeyProtectorType = [uint32]3 } -ErrorAction Stop).VolumeKeyProtectorID)[0])".Trim('{', '}') }
    [pscustomobject]@{ Estado = $e; Chave = $(if ($id.Length -ge 8) { $id.Substring(0, 8) } else { '' }) }
  } catch { Write-LogPW "BitLocker: $($_.Exception.Message)"; [pscustomobject]@{ Estado = 2; Chave = '' } }
}

function Get-ImpedimentoOfflinePW($D, [bool]$Arm, [bool]$Recuperacao, [int]$BitLocker) {
  if ($Arm) { return 'O Windows não oferece esta verificação em PC com processador ARM.' }
  if (-not $D.Manda) { return Get-MotivoSemDefenderPW $D }
  if (-not $Recuperacao) { return 'O ambiente de recuperação do Windows está desligado. Sem ele, o PC só reinicia e a verificação não roda.' }
  if ($BitLocker -notin 0, 1) { return 'Não consegui saber se o disco tem BitLocker. Sem essa resposta eu não reinicio o PC.' }
}

function Invoke-OfflinePW {
  $d = Get-DefenderPW
  $arm = [int](Get-CimInstance Win32_Processor | Select-Object -First 1).Architecture -eq 12
  $re = Test-RecuperacaoLigadaPW ((& (Join-Path $PW.Sis 'reagentc.exe') /info) -join "`n")
  $b = Get-BitLockerPW
  $nao = Get-ImpedimentoOfflinePW $d $arm $re $b.Estado
  if ($nao) { New-ItemPW -1 'offline-impedida' 'Esta verificação não pode rodar neste PC agora' 'Use "Verificação rápida ou completa".' @($nao); return }
  if ($b.Estado -eq 1) {
    Write-PW ''
    Write-ParagrafoPW 'O disco deste PC tem BitLocker. Ao reiniciar, o Windows pode pedir a chave de recuperação, de 48 números. Sem ela você não entra no PC.' 'Ruim'
    if ($b.Chave) { Write-ParagrafoPW "A chave certa é a que tem o ID começando com $($b.Chave)." 'Destaque' }
    Write-ParagrafoPW 'Procure em account.microsoft.com/devices/recoverykey, usando o celular. Anote no papel ou deixe aberta no celular.' 'Texto'
    if (-not (Read-SimNaoPW 'Você está com essa chave na mão agora?')) { Write-PW ''; Write-ParagrafoPW 'Então paro aqui. Nada foi mudado. Volte quando estiver com a chave.' 'Bom'; Wait-EnterPW; return }
  }
  $falta = Update-ListaPW
  if ($falta) { Write-ParagrafoPW 'Não consegui atualizar a lista de vírus. A verificação vai usar a que já está no PC.' 'Atencao' }
  Write-PW ''
  Write-ParagrafoPW 'O PC reinicia assim que você confirmar. Salve tudo e feche os programas antes: o que não estiver salvo se perde.' 'Ruim'
  Write-ParagrafoPW 'A verificação leva uns 15 minutos numa tela azul e o Windows volta sozinho. Não desligue o PC. No notebook, ligue o carregador.' 'Atencao'
  Write-ParagrafoPW 'O Defender pode remover o que encontrar. Depois, abra o Pack de novo e use "Estado da proteção" para ver o resultado.' 'Atencao'
  if ((Read-RespostaPW 'Digite REINICIAR para começar, ou Enter para voltar:') -ne 'REINICIAR') { return }
  Add-DiarioPW @{ acao = 'offline'; titulo = 'Verificação do Defender com o Windows desligado'; estado = 'pedido' }
  Write-LogPW 'Verificação offline pedida.'
  try { Start-MpWDOScan -ErrorAction Stop }
  catch { New-ItemPW -1 'offline-falhou' 'O Defender não aceitou o pedido' 'O PC não vai reiniciar por causa deste script. Use "Verificação rápida ou completa".' @($_.Exception.Message); return }
  $t = [Diagnostics.Stopwatch]::StartNew()
  while ($t.Elapsed.TotalSeconds -lt 120) { Show-EsperaPW 'O PC vai reiniciar' $t; Start-Sleep -Milliseconds 500 }
  Write-PW ''
  New-ItemPW 2 'offline-sem-reiniciar' 'O PC ainda não reiniciou' 'Salve tudo e reinicie pelo menu Iniciar. Depois use "Estado da proteção" para ver se a verificação aconteceu.'
}

# Resultado
function Show-ResultadoSegurancaPW($Achados, $Item) {
  $arq = Join-Path $PW.PastaSegura "relatorios\seguranca-$($Item.Id)-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
  Save-TextoPW $arq (@("Opção $($Item.Id): $($Item.Titulo)", '') + @(ConvertTo-RelatorioPW $Achados (Get-NomeWindowsPW (Get-SistemaPW))))
  $acoes = @($Item.Acoes | ForEach-Object { $id = $_; $script:Itens | Where-Object { $_.Id -eq $id } })
  while ($true) {
    Show-TopoPW 3
    Write-PW "  $($Item.Titulo)" 'Destaque'; Write-PW ''
    Show-AchadosPW $Achados
    Write-PW ''
    $g = @($Achados | Where-Object Nivel -eq 3).Count; $m = @($Achados | Where-Object Nivel -eq 2).Count; $x = @($Achados | Where-Object Nivel -eq -1).Count
    if ($g) { Write-ParagrafoPW "$(Get-QtdPW $g 'item grave' 'itens graves'). Comece pelo primeiro da lista." 'Ruim' }
    elseif ($m) { Write-ParagrafoPW "$(Get-QtdPW $m 'item' 'itens') para olhar com calma. Suspeito não quer dizer vírus: leia o motivo antes de mexer." 'Atencao' }
    elseif ($x -lt @($Achados).Count) { Write-ParagrafoPW 'Nada encontrado nestes testes. Isso não garante que o PC esteja sem vírus.' 'Bom' }
    if ($x) { Write-ParagrafoPW "$(Get-QtdPW $x 'item não pôde ser verificado' 'itens não puderam ser verificados')." 'Fraco' }
    Write-PW ''
    foreach ($a in $acoes) { Write-PW "  $($a.Id.PadLeft(2))  $($a.Titulo)" 'Destaque' }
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

# Outras formas de achar minerador. Todas só leem.
$script:Buscas = @(
  @{ Id = 'uso'; Titulo = 'Uso escondido (13 minutos)'; Faz = 'Mede processador e placa de vídeo com o Gerenciador de Tarefas fechado e depois aberto.'; Impacto = 'Leva 13 minutos. Deixe o PC parado.'; Pros = 'Pega o minerador que para quando você vai olhar.'; Contras = 'Uma atualização do Windows no meio pode confundir.'; Risco = 'Baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Id = 'rede'; Titulo = 'Conexões com servidores de mineração'; Faz = 'Olha se algum programa está conectado nas portas mais usadas por mineração.'; Impacto = 'Leva segundos.'; Pros = 'Mostra o programa que está falando com o servidor.'; Contras = 'Minerador que usa a porta 443 passa despercebido.'; Risco = 'Muito baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Id = 'comando'; Titulo = 'Comandos dos programas abertos'; Faz = 'Lê o comando que abriu cada programa e procura termos de mineração e comandos disfarçados.'; Impacto = 'Leva segundos.'; Pros = 'Pega o minerador que se esconde com outro nome.'; Contras = 'Só olha o que está aberto agora.'; Risco = 'Muito baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Id = 'arquivo'; Titulo = 'Arquivos dos programas abertos'; Faz = 'Confere assinatura, pasta e nome do arquivo de cada programa aberto.'; Impacto = 'Leva um ou dois minutos.'; Pros = 'Acha programa que finge ser do Windows.'; Contras = 'Programa pequeno e legítimo pode não ter assinatura.'; Risco = 'Muito baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Id = 'inicio'; Titulo = 'O que inicia sozinho'; Faz = 'Olha chaves de início, pasta Inicializar, tarefas, serviços e gatilhos WMI.'; Impacto = 'Uso leve por alguns minutos.'; Pros = 'Minerador precisa voltar depois que o PC reinicia.'; Contras = 'Programa legítimo sem assinatura também aparece.'; Risco = 'Muito baixo.'; Volta = 'Não precisa, nada é alterado.' }
  @{ Id = 'exclusao'; Titulo = 'Exclusões do Defender'; Faz = 'Lista o que o antivírus foi mandado ignorar.'; Impacto = 'Leva segundos.'; Pros = 'Minerador costuma criar uma exclusão para se esconder.'; Contras = 'Programa legítimo também cria exclusão.'; Risco = 'Muito baixo.'; Volta = 'Não precisa, nada é alterado.' }
)

function Get-ProcessosPW {
  @(Get-CimInstance Win32_Process -ErrorAction Stop | ForEach-Object { [pscustomobject]@{ Id = [int]$_.ProcessId; Pai = [int]$_.ParentProcessId; Nome = "$($_.Name)"; Arquivo = "$($_.ExecutablePath)"; Comando = "$($_.CommandLine)" } })
}

function Get-ProprioPW($Procs, [int]$Raiz = $PID) {
  # O Pack Windows e tudo que ele abriu.
  $ids = @{ $Raiz = $true }
  do {
    $mais = @($Procs | Where-Object { $ids.ContainsKey($_.Pai) -and -not $ids.ContainsKey($_.Id) -and $_.Id -gt 4 })
    foreach ($p in $mais) { $ids[$p.Id] = $true }
  } while ($mais.Count)
  $ids
}

function Test-ComandosPW($Procs) {
  $graves = @(); $atencao = @()
  foreach ($p in $Procs) {
    if (-not $p.Comando) { continue }
    $argumentos = $p.Comando -replace '^\s*("[^"]*"|\S+)', ''
    $nome = $p.Nome -replace '\.exe$', ''
    if ("$($p.Nome) $argumentos" -match '(?i)stratum\+(tcp|ssl)|xmrig|--donate-level|randomx|nicehash') { $graves += "$($p.Nome) (PID $($p.Id)). $($p.Arquivo)"; continue }
    $n = Get-NivelTextoPW $nome $argumentos
    if ($n[0] -ge 2 -and $nome -match '(?i)^(powershell|pwsh|cmd|wscript|cscript|mshta|rundll32|regsvr32)$') { $atencao += "$($p.Nome) (PID $($p.Id)). $($n[1])" }
  }
  if ($graves.Count) { New-ItemPW 3 'minerador-comando' "Programa aberto com comando de mineração ($($graves.Count))" 'Se você não minera de propósito, rode "Busca agressiva sem apagar".' @(Limit-ListaPW $graves) }
  if ($atencao.Count) { New-ItemPW 2 'comando-suspeito' "Comando do Windows disfarçado ou escondido ($($atencao.Count))" 'Alguns programas fazem isso sem maldade. Confira se você reconhece.' @(Limit-ListaPW $atencao) }
  if (-not ($graves.Count + $atencao.Count)) { New-ItemPW 0 'comando-ok' 'Nenhum programa aberto com comando de mineração' }
}

function Test-ProgramasAbertosPW($Procs) {
  $graves = @(); $atencao = @(); $vistos = @{}
  foreach ($p in $Procs) {
    if (-not $p.Arquivo -or $vistos.ContainsKey($p.Arquivo)) { continue }
    $vistos[$p.Arquivo] = $true
    $a = Get-AvaliacaoArquivoPW $p.Arquivo
    if ($a.Nivel -ge 3) { $graves += "$($p.Arquivo). $($a.Motivo)" } elseif ($a.Nivel -eq 2) { $atencao += "$($p.Arquivo). $($a.Motivo)" }
  }
  if ($graves.Count) { New-ItemPW 3 'processo-grave' "Programa aberto muito suspeito ($($graves.Count))" 'Rode "Busca agressiva sem apagar".' @(Limit-ListaPW $graves) }
  if ($atencao.Count) { New-ItemPW 2 'processo-suspeito' "Programa aberto para conferir ($($atencao.Count))" 'Se você instalou, está tudo bem.' @(Limit-ListaPW $atencao) }
  if (-not ($graves.Count + $atencao.Count)) { New-ItemPW 0 'processo-ok' "Os programas abertos passaram na conferência ($($vistos.Count) arquivos)" }
}

function Test-RedeMineracaoPW($Procs) {
  $portas = 3333, 4444, 5555, 7777, 8888, 9999, 14433, 14444, 45560, 45700
  try { $conexoes = @(Get-NetTCPConnection -State Established -ErrorAction Stop | Where-Object { $portas -contains $_.RemotePort -and $_.RemoteAddress -notmatch '^(127\.|::1$)' }) }
  catch { return New-ItemPW -1 'rede' 'Não consegui ler as conexões' '' @($_.Exception.Message) }
  $graves = @(); $avisos = @()
  foreach ($c in $conexoes) {
    $p = $Procs | Where-Object { $_.Id -eq [int]$c.OwningProcess } | Select-Object -First 1
    if (-not $p) { continue }
    $linha = "$($p.Nome) (PID $($p.Id)) em $($c.RemoteAddress), porta $($c.RemotePort)"
    if ($p.Arquivo -and (Get-AvaliacaoArquivoPW $p.Arquivo).Nivel -ge 2) { $graves += "$linha. $($p.Arquivo)" } else { $avisos += $linha }
  }
  if ($graves.Count) { New-ItemPW 3 'minerador-rede' "Programa suspeito conectado em porta de mineração ($($graves.Count))" 'Rode "Busca agressiva sem apagar".' @(Limit-ListaPW $graves) }
  if ($avisos.Count) { New-ItemPW 1 'porta-mineracao' "Conexão em porta que a mineração usa ($($avisos.Count))" 'Outros programas também usam essas portas. Confira se você reconhece.' @(Limit-ListaPW $avisos) }
  if (-not ($graves.Count + $avisos.Count)) { New-ItemPW 0 'rede-ok' 'Nenhuma conexão nas portas comuns de mineração' }
}

function Select-BuscaMineradorPW {
  while ($true) {
    Write-PW ''
    for ($i = 0; $i -lt $script:Buscas.Count; $i++) {
      Write-PW "   $($i + 1)  $($script:Buscas[$i].Titulo)"
      Set-AjudaPW ($i + 1) $script:Buscas[$i]
    }
    Write-ParagrafoPW 'Pode juntar: 1,3 ou 2-4. 0 volta.' 'Fraco'
    $r = Read-RespostaPW 'Testes:'
    if ($r -in '0', 'v', 'voltar') { return , @() }
    $e = @(ConvertTo-EscolhasPW $r $script:Buscas.Count | ForEach-Object { $_ })
    if ($e.Count) { return , @($e | ForEach-Object { $script:Buscas[$_ - 1].Id }) }
    Write-PW '  Digite os números, por exemplo 1,3.' 'Atencao'
  }
}

function Invoke-BuscaMineradorPW([string]$Sid) {
  $ids = @(Select-BuscaMineradorPW | ForEach-Object { $_ })
  if (-not $ids.Count) { return }
  if (@($ids | Where-Object { $_ -in 'rede', 'comando', 'arquivo' }).Count) {
    try {
      $todos = @(Get-ProcessosPW)
      $proprios = Get-ProprioPW $todos
      $fora = @($todos | Where-Object { -not $proprios.ContainsKey($_.Id) })
      $meus = @($todos | Where-Object { $proprios.ContainsKey($_.Id) })
      New-ItemPW 0 'processo-do-pack' "Programas do próprio Pack Windows, fora da busca ($($meus.Count))" '' @($meus | ForEach-Object { "$($_.Nome) (PID $($_.Id))" })
      if ($ids -contains 'rede') { Write-PW '  Olhando as conexões...' 'Fraco'; Test-RedeMineracaoPW $fora }
      if ($ids -contains 'comando') { Write-PW '  Lendo os comandos...' 'Fraco'; Test-ComandosPW $fora }
      if ($ids -contains 'arquivo') { Write-PW '  Conferindo os arquivos...' 'Fraco'; Test-ProgramasAbertosPW $fora }
    } catch { New-ItemPW -1 'processos' 'Não consegui listar os programas abertos' '' @($_.Exception.Message) }
  }
  if ($ids -contains 'inicio') { Write-PW '  Olhando o que inicia sozinho...' 'Fraco'; Test-InicioPW $Sid }
  if ($ids -contains 'exclusao') { Write-PW '  Lendo as exclusões...' 'Fraco'; Test-ExclusoesPW }
  # Por último: é demorado, e as outras buscas gastariam processador durante a medição.
  if ($ids -contains 'uso') { Invoke-MineradorPW }
}

function Invoke-OpcaoPW($Item, [string]$Sid) {
  switch ($Item.Id) {
    '1' { Test-ProtecaoAtivaPW }
    '2' { Test-ExclusoesPW }
    '3' { Test-InicioPW $Sid }
    '4' { Test-DesviosPW $Sid }
    '5' { Invoke-BuscaMineradorPW $Sid }
    '6' { Invoke-BuscaPW $Sid }
    '7' { Invoke-MsrtPW }
    '8' { Invoke-VerificacaoPW }
    '9' { Invoke-OfflinePW }
    '10' { Invoke-AtualizarPW }
    '11' { Invoke-RemoverExclusoesPW }
  }
}

# Só entram na fila as opções que apenas leem ou atualizam o Defender.
function Invoke-FilaSegurancaPW($Escolhidos, [string]$Sid) {
  $n = @($Escolhidos).Count
  Show-TopoPW 3
  foreach ($i in $Escolhidos) { Show-OpcaoPW $i }
  if (-not (Read-SimNaoPW "Rodar as $n, uma depois da outra?")) { return }
  $achados = @(); $feitos = 0
  foreach ($i in $Escolhidos) {
    Write-PW ''
    Write-AndamentoPW $feitos $n $i.Titulo 'Item'
    Write-LogPW "Opção $($i.Id) (fila)."
    try { $achados += @(Invoke-OpcaoPW $i $Sid | Where-Object { $_ }) }
    catch {
      Write-LogPW "Erro na opção $($i.Id): $($_.Exception.Message)"
      $achados += New-ItemPW 2 "erro-$($i.Id)" "Não terminou: $($i.Titulo)" 'Mande esta tela em github.com/devchell/pack-windows/issues.' @("Por quê: $($_.Exception.Message)")
    }
    $feitos++
  }
  Write-AndamentoPW $n $n 'Pronto' 'Item'
  if ($achados.Count) { [void](Show-ResultadoSegurancaPW $achados @{ Id = 'fila'; Titulo = "Fila de $n opções"; Acoes = @() }) }
  else { Wait-EnterPW }
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Initialize-TelaPW @('Conferir o Windows', 'Escolher', 'Executar'); Show-TopoPW 1
  if (-not (Test-AdminPW)) { Show-FalhaPW 'Falta a permissão de administrador.' 'Sem ela, o Windows esconde parte do que precisa ser olhado.' 'Abra pelo arquivo .bat e aceite o aviso do Windows.'; Wait-EnterPW 'Enter para fechar'; return }
  $s = Get-SistemaPW
  $motivos = @(Test-ConferenciaPW $s (Read-ColetaPW $Pasta))
  if ($motivos.Count) { Show-FalhaPW 'Parei na conferência.' ($motivos -join ' ') ''; Wait-EnterPW 'Enter para fechar'; return }
  try {
    if ($Sid -notmatch '^S-1-(5-21|12-1)-[\d-]+$') { throw 'Não consegui saber qual conta do Windows está em uso. Abra pelo arquivo .bat.' }
    Initialize-PastaSeguraPW; $PW.Log = Join-Path $PW.PastaSegura 'pack.log'; Restore-FrequenciaPW; Initialize-ContaPW $Sid
  } catch { Show-FalhaPW 'Parei antes de começar.' $_.Exception.Message ''; Wait-EnterPW 'Enter para fechar'; return }
  Write-LogPW "Início. $(Get-NomeWindowsPW $s)"
  while ($true) {
    Show-TopoPW 2
    Write-PW "  $(Get-NomeWindowsPW $s)" 'Fraco'
    Write-PW ''
    Write-PW '  Só analisam' 'Destaque'
    foreach ($i in $script:Itens) {
      if ($i.Id -eq '8') { Write-PW ''; Write-PW '  O Defender pode agir' 'Destaque' }
      Write-PW "  $($i.Id.PadLeft(2))  $($i.Titulo)" 'Texto'
    }
    Write-PW ''
    Write-PW '   0  Sair'
    $juntas = @('1', '2', '3', '4', '6', '7', '10')
    Set-JuntaPW $juntas
    $r = Read-RespostaPW 'Número:'
    if ($r -in '0', 's', 'sair') { Write-PW ''; Write-PW '  Até mais. Pode fechar a janela.' 'Bom'; return }
    $fila = @(Get-FilaPW $r $juntas)
    if ($fila.Count -gt 1) {
      try { Invoke-FilaSegurancaPW @($fila | ForEach-Object { $id = $_; $script:Itens | Where-Object { $_.Id -eq $id } | Select-Object -First 1 }) $Sid }
      catch { Show-FalhaPW 'Algo deu errado na fila.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
      continue
    }
    $i = $script:Itens | Where-Object { $_.Id -eq $r } | Select-Object -First 1
    if (-not $i) { Write-PW '  Digite um dos números do menu.' 'Atencao'; Start-Sleep -Milliseconds 900; continue }
    while ($i) {
      $atual = $i; $i = $null
      Show-TopoPW 3
      try {
        Show-OpcaoPW $atual
        if (-not (Read-SimNaoPW 'Continuar?')) { break }
        Write-PW ''
        Write-LogPW "Opção $($atual.Id)."
        $achados = @(Invoke-OpcaoPW $atual $Sid | Where-Object { $_ })
        if ($achados.Count) {
          $prox = Show-ResultadoSegurancaPW $achados $atual
          if ($prox) { $i = $script:Itens | Where-Object { $_.Id -eq $prox } | Select-Object -First 1 }
        }
      } catch { Show-FalhaPW 'Algo deu errado nesta opção.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
    }
  }
}
