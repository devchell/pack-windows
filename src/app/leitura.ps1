# Leitura do PC e criação de ponto para a janela do Pack Windows.
# Carregado depois de 00-base, 20-sistema, 30-diario e 40-ponto. Cada função devolve um texto JSON.
# Não lê número de série, MAC, IP, rede Wi-Fi nem chave do Windows.
$PW.Nome = 'Programa'
$PW.Versao = '1.2.0'

function Write-PW { param($Texto, $Cor, [switch]$MesmaLinha) Write-LogPW "$Texto".Trim() }

function Get-SeguroPW([scriptblock]$Bloco) { try { & $Bloco } catch { } }

function Get-TamanhoVelhoPW([string]$Pasta, [int]$Dias, [string]$Filtro = '*') {
  # Soma só arquivos mais velhos que o limite. Não entra em atalho de pasta (junction).
  $total = [int64]0
  if (-not [IO.Directory]::Exists($Pasta)) { return $total }
  $limite = (Get-Date).AddDays(-$Dias)
  $fila = New-Object Collections.Generic.Stack[string]
  $fila.Push($Pasta)
  while ($fila.Count) {
    $d = New-Object IO.DirectoryInfo $fila.Pop()
    try {
      foreach ($f in $d.GetFiles($Filtro)) { if ($f.LastWriteTime -lt $limite) { $total += $f.Length } }
      foreach ($s in $d.GetDirectories()) { if (-not ($s.Attributes -band [IO.FileAttributes]::ReparsePoint)) { $fila.Push($s.FullName) } }
    } catch { }
  }
  $total
}

function Get-TemporariosPW {
  $local = [Environment]::GetFolderPath('LocalApplicationData')
  $comum = [Environment]::GetFolderPath('CommonApplicationData')
  $win = $env:SystemRoot
  $t = Get-TamanhoVelhoPW ([IO.Path]::GetTempPath()) 7
  $t += Get-TamanhoVelhoPW "$win\Temp" 7
  foreach ($r in "$comum\Microsoft\Windows\WER", "$local\Microsoft\Windows\WER") {
    foreach ($s in 'ReportArchive', 'ReportQueue') { $t += Get-TamanhoVelhoPW "$r\$s" 30 }
  }
  $dmp = Get-Item -LiteralPath "$win\MEMORY.DMP" -ErrorAction SilentlyContinue
  if ($dmp -and $dmp.LastWriteTime -lt (Get-Date).AddDays(-30)) { $t += $dmp.Length }
  $t += Get-TamanhoVelhoPW "$win\Prefetch" 7 '*.pf'
  $t
}

function Get-QtdInicioPW {
  $total = 0
  $aprovados = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
  $fontes = @(
    @{ Raiz = 'HKCU:'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Marca = 'Run' }
    @{ Raiz = 'HKLM:'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Marca = 'Run' }
    @{ Raiz = 'HKLM:'; Chave = 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Marca = 'Run32' }
  )
  foreach ($f in $fontes) {
    $k = Get-Item -LiteralPath "$($f.Raiz)\$($f.Chave)" -ErrorAction SilentlyContinue
    if (-not $k) { continue }
    foreach ($n in $k.GetValueNames()) {
      if (-not $n) { continue }
      $a = (Get-RegistroPW "$($f.Raiz)\$aprovados\$($f.Marca)" $n).Valor
      if (-not ($a -and ($a[0] % 2))) { $total++ }
    }
  }
  foreach ($p in @(@{ Pasta = 'Startup'; Raiz = 'HKCU:' }, @{ Pasta = 'CommonStartup'; Raiz = 'HKLM:' })) {
    $dir = [Environment]::GetFolderPath($p.Pasta)
    foreach ($i in @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
      $a = (Get-RegistroPW "$($p.Raiz)\$aprovados\StartupFolder" $i.Name).Valor
      if (-not ($a -and ($a[0] % 2))) { $total++ }
    }
  }
  $total
}

function Get-PontoAtualPW {
  # Situação dos pontos de restauração. A lista exige administrador.
  $r = @{ lido = $false; protecao = $false; total = 0; dias = -1; data = ''; nome = ''; lista = @() }
  if (-not (Test-AdminPW)) { return $r }
  try {
    $r.protecao = [bool](Test-ProtecaoPW)
    $l = @(Get-ListaPontosPW)
    $r.lido = $true
    $r.total = $l.Count
    if ($l.Count) {
      $r.data = $l[0].Data.ToString('dd/MM/yyyy HH:mm')
      $r.nome = $l[0].Nome
      $r.dias = [int]((Get-Date).Date - $l[0].Data.Date).TotalDays
      $r.lista = @($l | Select-Object -First 12 | ForEach-Object { @{ nome = $_.Nome; data = $_.Data.ToString('dd/MM/yyyy HH:mm') } })
    }
  } catch { Write-LogPW $_.Exception.Message }
  $r
}

function Get-LeituraPW {
  $s = Get-SistemaPW
  $so = Get-SeguroPW { Get-CimInstance Win32_OperatingSystem -ErrorAction Stop }
  $cpu = Get-SeguroPW { @(Get-CimInstance Win32_Processor -ErrorAction Stop)[0] }
  $gpus = @(Get-SeguroPW { Get-CimInstance Win32_VideoController -ErrorAction Stop | Sort-Object { if ("$($_.PNPDeviceID)" -like 'PCI\*') { 0 } else { 1 } } | ForEach-Object { @{ nome = "$($_.Name)".Trim(); driver = "$($_.DriverVersion)" } } })
  $placa = Get-SeguroPW { Get-CimInstance Win32_BaseBoard -ErrorAction Stop }
  $bios = Get-SeguroPW { Get-CimInstance Win32_BIOS -ErrorAction Stop }
  $pentes = @(Get-SeguroPW {
      Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop | ForEach-Object {
        @{ local = "$($_.DeviceLocator)"; bytes = [int64]$_.Capacity; mhz = [int]$_.ConfiguredClockSpeed; modelo = ("$($_.Manufacturer) $($_.PartNumber)" -replace '\s+', ' ').Trim() }
      } })
  $discos = @(Get-SeguroPW {
      Get-PhysicalDisk -ErrorAction Stop | ForEach-Object { @{ nome = "$($_.FriendlyName)".Trim(); tipo = "$($_.MediaType)"; ligacao = "$($_.BusType)"; bytes = [int64]$_.Size; saude = "$($_.HealthStatus)" } } })
  $volumes = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } |
      ForEach-Object { @{ letra = $_.Name.TrimEnd('\'); livre = [int64]$_.AvailableFreeSpace; total = [int64]$_.TotalSize } })
  $sons = @(Get-SeguroPW { Get-CimInstance Win32_SoundDevice -ErrorAction Stop | ForEach-Object { "$($_.Name)".Trim() } })
  $redes = @(Get-SeguroPW { Get-CimInstance Win32_NetworkAdapter -Filter 'PhysicalAdapter = TRUE' -ErrorAction Stop |
        Where-Object { $_.PNPDeviceID -notlike 'BTH*' } | ForEach-Object { "$($_.Name)".Trim() } })
  $defeitos = @(Get-SeguroPW { Get-CimInstance Win32_PnPEntity -Filter 'ConfigManagerErrorCode <> 0' -ErrorAction Stop |
        Where-Object { $_.ConfigManagerErrorCode -ne 22 } | ForEach-Object { @{ nome = "$($_.Name)"; codigo = [int]$_.ConfigManagerErrorCode } } })
  # Bluetooth e aparelhos portáteis ficam de fora: o nome deles costuma ter o nome da pessoa.
  $drivers = @(Get-SeguroPW { Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop |
        Where-Object { $_.DeviceName -and $_.DriverProviderName -and $_.DriverProviderName -ne 'Microsoft' -and $_.DeviceClass -notin 'BLUETOOTH', 'WPD' } |
        Sort-Object DeviceName, DriverVersion -Unique | ForEach-Object {
          @{ nome = "$($_.DeviceName)"; versao = "$($_.DriverVersion)"; fabricante = "$($_.DriverProviderName)"; data = $(if ($_.DriverDate) { $_.DriverDate.ToString('dd/MM/yyyy') } else { '' }) }
        } })

  $av = @{ defender = $false; dias = -1; outros = @() }
  Get-SeguroPW {
    $av.outros = @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop |
        Where-Object { $_.instanceGuid -ne '{D68DDC3A-831F-4fae-9E44-DA132C1ACF46}' -and ($_.productState -band 0xF000) -eq 0x1000 } | ForEach-Object { "$($_.displayName)" })
  }
  Get-SeguroPW {
    $m = Get-MpComputerStatus -ErrorAction Stop
    $av.defender = [bool]$m.AntivirusEnabled
    $idades = @($m.QuickScanAge, $m.FullScanAge | Where-Object { $null -ne $_ -and [double]$_ -lt 65535 } | Sort-Object)
    if ($idades.Count) { $av.dias = [int]$idades[0] }
  }

  $reiniciar = (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
    (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')

  $dados = [ordered]@{
    formato   = 1
    data      = (Get-Date).ToString('dd/MM/yyyy HH:mm')
    windows   = @{ nome = (Get-NomeWindowsPW $s); edicao = $(if ($so) { ($so.Caption -replace '^Microsoft ', '').Trim() } else { '' }); instalado = $(if ($so) { $so.InstallDate.ToString('dd/MM/yyyy') } else { '' }) }
    cpu       = @{ nome = $(if ($cpu) { ("$($cpu.Name)" -replace '\s+', ' ').Trim() } else { '' }); nucleos = $(if ($cpu) { [int]$cpu.NumberOfCores } else { 0 }); threads = $(if ($cpu) { [int]$cpu.NumberOfLogicalProcessors } else { 0 }) }
    gpus      = $gpus
    placa     = @{ nome = $(if ($placa) { "$($placa.Manufacturer) $($placa.Product)".Trim() } else { '' }); bios = $(if ($bios) { "$($bios.SMBIOSBIOSVersion)" } else { '' }); biosData = $(if ($bios -and $bios.ReleaseDate) { $bios.ReleaseDate.ToString('dd/MM/yyyy') } else { '' }) }
    memoria   = @{ total = $(if ($so) { [int64]$so.TotalVisibleMemorySize * 1024 } else { 0 }); livre = $(if ($so) { [int64]$so.FreePhysicalMemory * 1024 } else { 0 }); pentes = $pentes }
    discos    = $discos
    volumes   = $volumes
    sons      = $sons
    redes     = $redes
    defeitos  = $defeitos
    drivers   = $drivers
    antivirus = $av
    temporarios = [int64](Get-TemporariosPW)
    inicio    = [int](Get-QtdInicioPW)
    reiniciar = [bool]$reiniciar
    sistema   = $env:SystemDrive
    ponto     = (Get-PontoAtualPW)
  }
  $json = ConvertTo-Json $dados -Depth 6 -Compress
  if (Test-AdminPW) {
    try { Initialize-PastaSeguraPW; Write-ArquivoFirmePW (Join-Path $PW.PastaSegura 'leitura.json') $json } catch { Write-LogPW $_.Exception.Message }
  }
  $json
}

function Get-CachePW {
  # Só para mostrar na tela. Nenhuma ação usa estes dados.
  $a = Join-Path $PW.PastaSegura 'leitura.json'
  if ([IO.File]::Exists($a) -and (Test-PastaSeguraPW $PW.PastaSegura) -and (Test-PastaSeguraPW $a)) { [IO.File]::ReadAllText($a) }
}

function New-ResultadoPW([bool]$Ok, [string]$Texto, [bool]$Ligar = $false) {
  ConvertTo-Json @{ ok = $Ok; texto = $Texto; precisaLigar = $Ligar } -Compress
}

function New-PontoAppPW([bool]$PodeLigar) {
  # Só roda quando a pessoa clica em criar o ponto.
  try {
    if (-not (Test-AdminPW)) { return New-ResultadoPW $false 'Abra o programa como administrador para criar o ponto.' }
    $s = Get-SistemaPW
    if ($s.ModoSeguro) { return New-ResultadoPW $false 'No modo de segurança o Windows não cria pontos. Reinicie o PC normalmente.' }
    if ((Get-RegistroPW $PW.ChaveSRPolitica 'DisableSR').Valor -eq 1) { return New-ResultadoPW $false 'Uma regra deste PC bloqueia a Restauração do Sistema. Isso é comum em PC de escola ou empresa.' }
    if ((Get-LivreSistemaPW) -lt 3GB) { return New-ResultadoPW $false "O disco $env:SystemDrive tem menos de 3 GB livres. Libere espaço e tente de novo." }
    Initialize-PastaSeguraPW
    if (-not (Test-ProtecaoPW)) {
      if (-not $PodeLigar) { return New-ResultadoPW $false "A Proteção do Sistema está desligada no disco $env:SystemDrive." $true }
      try { Enable-ProtecaoPW } catch { Write-LogPW $_.Exception.Message }
      if (-not (Test-ProtecaoPW)) { return New-ResultadoPW $false 'Não consegui ligar a Proteção do Sistema. No menu Iniciar, procure "Criar ponto de restauração" e ligue por lá.' }
      Add-DiarioPW @{ acao = 'ligar-protecao'; estado = 'feito' }
    }
    $p = New-PontoConfirmadoPW 'criado por você'
    Add-DiarioPW @{ acao = 'criar-ponto'; estado = 'feito'; ponto = $p.Codigo }
    New-ResultadoPW $true "Ponto criado e confirmado na lista do Windows: $($p.Codigo)."
  } catch {
    New-ResultadoPW $false "O ponto não foi confirmado. $($_.Exception.Message)"
  }
}
