# FPS: mostra o que está segurando os jogos e liga ajustes do próprio Windows, um por vez e com volta.
$olhar = 'Primeiro, olhe'
$jogo = 'Ajustes do Windows para jogos'
$geral = 'Ajustes do sistema inteiro'
$script:Juntas = @('2','3','4','7','6')
$script:Itens = @(
  @{ Acoes = @('2', '3', '4', '5', '6', '7'); Id = '1'; Secao = $olhar; Titulo = 'Ver o que está segurando os jogos'
     Faz = 'Confere o plano de energia, o Modo de Jogo, a gravação em segundo plano, a taxa do monitor, a memória e o driver de vídeo.'
     Impacto = 'Nenhum. Só lê e leva alguns segundos.'
     Pros = 'Mostra primeiro o que costuma pesar de verdade, como monitor de 144 Hz rodando em 60.'
     Contras = 'Não mede FPS. Para comparar antes e depois, use o contador do próprio jogo.'
     Risco = 'Nenhum. Não muda nada.'
     Volta = 'Não precisa.' }
  (New-ItemGrupoPW '2' 'fps-modo-jogo' $jogo)
  (New-ItemGrupoPW '3' 'fps-gravacao' $jogo)
  $(if ($PW.Alvo -eq 'win11') { New-ItemGrupoPW '4' 'fps-janela' $jogo } else { New-ItemGrupoPW '4' 'fps-segundo-plano' $jogo })
  (New-ItemGrupoPW '5' 'fps-gpu' $jogo)
  (New-ItemGrupoPW '6' 'fps-energia' $geral)
  (New-ItemGrupoPW '7' 'fps-visual' $geral)
  (New-ItemDesfazerPW '8' $geral)
)

$script:PlanoEconomia = 'a1841308-3541-4fab-bc81-f71556f20b4a'
$script:DriverBasico = '(?i)Microsoft Basic|Básico da Microsoft|Vídeo Básico'

# Dados: Plano, NaBateria, ModoJogo, Gravacao, Hz, HzMax, Pentes (Capacidade, Nominal, Atual, Soldado), Placas, MemUsada, Hags
function Get-AvaliacaoFpsPW($D) {
  $basico = @($D.Placas | Where-Object { $_ -match $script:DriverBasico })
  if ($basico.Count) { New-ItemPW 3 'driver-basico' 'O vídeo está com o driver básico do Windows' 'Sem o driver do fabricante, jogo quase não roda. Baixe no site da NVIDIA, da AMD ou da Intel.' $basico }
  elseif (@($D.Placas).Count) { New-ItemPW 0 'driver-ok' 'A placa de vídeo está com driver próprio' '' @($D.Placas) }
  else { New-ItemPW -1 'driver-nao-lido' 'Não consegui ler a placa de vídeo' }

  if ($null -eq $D.Hz -or $D.Hz -le 1) { New-ItemPW -1 'monitor-nao-lido' 'Não consegui ler a taxa do monitor' 'Veja em Configurações, Sistema, Tela, Tela avançada.' }
  elseif ($D.HzMax - $D.Hz -gt 5) { New-ItemPW 2 'monitor-abaixo' "O monitor principal está em $($D.Hz) Hz, e aceita $($D.HzMax) Hz" 'Abra Configurações, Sistema, Tela, Tela avançada e escolha a taxa maior. É de graça e dá para ver na hora.' }
  else { New-ItemPW 0 'monitor-ok' "O monitor principal está na taxa máxima desta resolução ($($D.Hz) Hz)" }

  if ($D.NaBateria) { New-ItemPW 2 'na-bateria' 'O notebook está na bateria' 'Ligue na tomada antes de jogar. Na bateria, processador e placa de vídeo andam mais devagar.' }
  if (-not $D.Plano) { New-ItemPW -1 'energia-nao-lida' 'Não consegui ler o plano de energia' }
  elseif ($D.Plano -eq $script:PlanoEconomia) { New-ItemPW 2 'energia-economia' 'O Windows está no plano de economia de energia' 'Ele segura a velocidade do processador. "Plano de energia de alto desempenho" troca, se o seu PC tiver o plano de alto desempenho.' }
  else { New-ItemPW 0 'energia-ok' 'O plano de energia não é o de economia' }

  $p = @($D.Pentes)
  if (-not $p.Count) { New-ItemPW -1 'memoria-nao-lida' 'Não consegui ler os pentes de memória' }
  else {
    $lento = @($p | Where-Object { $_.Nominal -and $_.Atual -and $_.Atual -lt $_.Nominal * 0.95 })
    if ($lento.Count) { New-ItemPW 1 'memoria-lenta' "A memória está em $($lento[0].Atual) MT/s, e o pente aceita $($lento[0].Nominal)" 'Quem ajusta isso é a BIOS, na opção XMP, EXPO ou DOCP. Se nunca mexeu nela, peça ajuda a quem conhece a sua placa-mãe.' }
    if ($p.Count -eq 1 -and -not $p[0].Soldado) { New-ItemPW 1 'memoria-um-pente' 'Só há um pente de memória' 'Com dois pentes iguais, a memória trabalha em dupla. Em vídeo integrado a diferença costuma ser grande.' }
    if (-not $lento.Count -and ($p.Count -gt 1 -or $p[0].Soldado)) { New-ItemPW 0 'memoria-ok' 'Os pentes de memória não mostram problema' }
  }
  if ($D.MemUsada -ge 85) { New-ItemPW 2 'memoria-cheia' "A memória está $($D.MemUsada)% cheia agora" 'Feche o que não estiver usando antes do jogo. O pacote Processos e boot mostra o que mais pesa.' }

  if ($D.ModoJogo -eq 0) { New-ItemPW 1 'modo-jogo-desligado' 'O Modo de Jogo está desligado' 'Use "Ligar o Modo de Jogo".' }
  else { New-ItemPW 0 'modo-jogo-ok' 'O Modo de Jogo está ligado' }
  if ($D.Gravacao -eq 1) { New-ItemPW 1 'gravacao-ligada' 'O Windows grava os seus jogos o tempo todo, em segundo plano' 'Se você não usa a gravação dos últimos segundos, use "Desligar a gravação em segundo plano".' }
  else { New-ItemPW 0 'gravacao-ok' 'A gravação em segundo plano está desligada' }
  if ($D.Hags -eq 2) { New-ItemPW 0 'hags-ligado' 'O agendamento de GPU por hardware está ligado' 'Só para você saber. Em alguns PCs ajuda, em outros não muda nada.' }
}

function Get-DadosFpsPW([string]$Sid) {
  $ler = { param($Oque, $Bloco) try { & $Bloco } catch { Write-LogPW "FPS: não li $Oque. $($_.Exception.Message)" } }
  $video = @(& $ler 'vídeo' { Get-CimInstance Win32_VideoController })
  $hz = $null; $max = $null
  $v = $video | Where-Object { $_.CurrentRefreshRate -gt 1 -and $_.CurrentHorizontalResolution } | Select-Object -First 1
  if ($v) {
    $hz = [int]$v.CurrentRefreshRate; $max = $hz
    $m = & $ler 'modos do monitor' { Get-CimInstance CIM_VideoControllerResolution | Where-Object { $_.HorizontalResolution -eq $v.CurrentHorizontalResolution -and $_.VerticalResolution -eq $v.CurrentVerticalResolution } | Measure-Object RefreshRate -Maximum }
    if ($m -and $m.Maximum -gt $max) { $max = [int]$m.Maximum }
  }
  $so = & $ler 'memória' { Get-CimInstance Win32_OperatingSystem }
  $gb = "Registry::HKEY_USERS\$Sid\Software\Microsoft"
  @{
    Placas = @($video | Where-Object { $_.PNPDeviceID -like 'PCI\*' } | ForEach-Object { "$($_.Name)" })
    Hz = $hz; HzMax = $max
    Plano = & $ler 'energia' { Get-PlanoAtivoPW }
    NaBateria = [bool]@(& $ler 'bateria' { Get-CimInstance Win32_Battery | Where-Object { $_.BatteryStatus -eq 1 } }).Count
    Pentes = @(& $ler 'pentes' { Get-CimInstance Win32_PhysicalMemory | ForEach-Object { [pscustomobject]@{ Nominal = [int]$_.Speed; Atual = [int]$_.ConfiguredClockSpeed; Soldado = (8, 12 -notcontains $_.FormFactor) } } } | Where-Object { $_ })
    MemUsada = $(if ($so) { [int][math]::Round((1 - $so.FreePhysicalMemory / $so.TotalVisibleMemorySize) * 100) } else { 0 })
    ModoJogo = (Get-RegistroPW "$gb\GameBar" 'AutoGameModeEnabled').Valor
    Gravacao = (Get-RegistroPW "$gb\Windows\CurrentVersion\GameDVR" 'HistoricalCaptureEnabled').Valor
    Hags = (Get-RegistroPW 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode').Valor
  }
}
function Invoke-VerFpsPW([string]$Sid) {
  Show-TopoPW 3
  Write-PW '  Olhando energia, vídeo, monitor e memória...' 'Fraco'
  Get-AvaliacaoFpsPW (Get-DadosFpsPW $Sid)
}

# As placas de verdade: máquina virtual, espelhamento e driver básico ficam de fora.
function Get-PlacasPW { @(Get-CimInstance Win32_VideoController | Where-Object { $_.PNPDeviceID -like 'PCI\*' -and "$($_.Name)" -notmatch $script:DriverBasico } | ForEach-Object { "$($_.Name)" }) }
# Aceita o caminho colado ou arrastado, com ou sem aspas.
function ConvertTo-CaminhoJogoPW([string]$Texto) {
  $t = $Texto.Trim().Trim('"', "'").Trim()
  if (-not (ConvertFrom-AlvoJogoPW $t)) { return $null }
  if (Test-Path -LiteralPath $t -PathType Leaf) { (Get-Item -LiteralPath $t).FullName }
}
function Select-JogosPW($Processos, [string]$Windows) {
  $fora = $Windows.TrimEnd('\') + '\'
  @($Processos | Where-Object { $_.Arquivo -and $_.Janela -and -not $_.Arquivo.StartsWith($fora, 'OrdinalIgnoreCase') -and (ConvertFrom-AlvoJogoPW $_.Arquivo) } |
    Sort-Object Memoria -Descending | Group-Object Arquivo | ForEach-Object { $_.Group[0] } | Sort-Object Nome | Select-Object -First 15)
}
function Get-ComJanelaPW {
  foreach ($p in Get-Process) {
    try { if ($p.MainWindowHandle -ne [IntPtr]::Zero) { [pscustomobject]@{ Nome = $p.ProcessName; Arquivo = [string]$p.Path; Janela = $true; Memoria = [int64]$p.WorkingSet64 } } } catch { }
  }
}
function Invoke-GpuPW([string]$Sid) {
  $placas = @(Get-PlacasPW)
  if ($placas.Count -lt 2) { return New-ItemPW 0 'gpu-uma' 'O seu PC tem uma placa de vídeo só, então não há o que escolher' 'Esta opção serve para PC com placa integrada e placa dedicada ao mesmo tempo.' $placas }
  $L = @(Select-JogosPW (Get-ComJanelaPW) $env:SystemRoot)
  Show-TopoPW 3
  Write-PW '  Placas de vídeo:'
  foreach ($x in $placas) { Write-PW "   $x" 'Fraco' }
  Write-PW ''
  Write-ParagrafoPW 'Escolha o jogo aberto agora, ou arraste o .exe dele para esta janela. O atalho não serve.' 'Texto' 2
  Write-PW ''
  for ($i = 0; $i -lt $L.Count; $i++) { Write-PW "   $($i + 1)  $($L[$i].Nome)"; Write-ParagrafoPW (Hide-NomePW $L[$i].Arquivo) 'Fraco' 6 }
  Write-PW '   0  Voltar'
  $r = "$(Read-RespostaPW 'Número ou caminho do .exe:')".Trim()
  if ($r -eq '0' -or -not $r) { return }
  if ($r -match '^\d+$') { $n = [int64]$r; $c = $(if ($n -le $L.Count) { $L[$n - 1].Arquivo }) } else { $c = ConvertTo-CaminhoJogoPW $r }
  if (-not $c) { return New-ItemPW 2 'gpu-caminho' 'Não achei esse jogo' 'Digite um número da lista ou o caminho completo de um arquivo .exe que existe.' }
  if (-not (Read-SimNaoPW "Abrir $([IO.Path]::GetFileName($c)) sempre na placa de alto desempenho?")) { return }
  Invoke-GrupoPW 'fps-gpu' $Sid @($c)
}
function Invoke-EnergiaPW([string]$Sid) {
  if (@(Get-PlanosPW) -notcontains $script:PlanoAlto) { return New-ItemPW 0 'energia-sem-plano' 'O seu Windows não oferece o plano de alto desempenho' 'É comum em notebook. Lá, use o modo de energia em Configurações, Sistema, Energia, e deixe em Melhor desempenho.' }
  Invoke-GrupoPW 'fps-energia' $Sid
}

function Invoke-OpcaoPW($Item, [string]$Sid) {
  switch ($Item.Id) {
    '1' { Invoke-VerFpsPW $Sid }
    '5' { Invoke-GpuPW $Sid }
    '6' { Invoke-EnergiaPW $Sid }
    '8' { Invoke-DesfazerPW $Sid }
    default { Invoke-GrupoPW $Item.Grupo $Sid }
  }
}
function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Invoke-MenuPW $Pasta $Sid $false 'Mude uma coisa por vez e jogue um pouco. Assim você sabe o que ajudou.'
}
