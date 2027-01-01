$PW.ChaveSR = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
$PW.ChaveSRPolitica = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore'
$PW.MarcaFrequencia = 'PackWindowsFrequenciaAnterior'
$PW.EsperaPonto = 20
$PW.TentativasPonto = 6

function Get-ListaPontosPW {
  # Do mais novo para o mais antigo. CreationTime vem em UTC no formato do WMI.
  @(Get-WmiObject -Namespace 'root\default' -Class SystemRestore -ErrorAction Stop | ForEach-Object {
    [pscustomobject]@{
      Numero = [int64]$_.SequenceNumber
      Nome   = [string]$_.Description
      Tipo   = [int]$_.RestorePointType
      Data   = [Management.ManagementDateTimeConverter]::ToDateTime($_.CreationTime)
      Codigo = if ([string]$_.Description -match '\[(PW-\d{8}-\d{4}-[0-9A-F]{4})\]$') { $Matches[1] } else { $null }
    }
  } | Sort-Object Data, Numero -Descending)
}

function Test-ProtecaoPW {
  # Lista de discos com a Proteção do Sistema ligada. Só administradores leem esta chave.
  $r = Get-RegistroPW 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SPP\Clients' '{09F7EDC5-294E-4180-AF6A-FB0E6A0E9513}'
  $letra = $env:SystemDrive.Substring(0, 1)
  $r.Existe -and @($r.Valor | Where-Object { $_ -match "\($letra(%3A|:)\)" }).Count -gt 0
}

function Enable-ProtecaoPW { Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop }

function Get-LivreSistemaPW { (New-Object IO.DriveInfo $env:SystemDrive).AvailableFreeSpace }

function Invoke-CriacaoPontoPW([string]$Descricao) {
  # Roda à parte para a tela mostrar o tempo. O Windows não informa porcentagem, então não invento uma.
  $ps = [powershell]::Create()
  try {
    [void]$ps.AddScript({ param($d) ([wmiclass]'\\.\root\default:SystemRestore').CreateRestorePoint($d, 12, 100).ReturnValue }).AddArgument($Descricao)
    $h = $ps.BeginInvoke()
    $t = [Diagnostics.Stopwatch]::StartNew()
    while (-not $h.AsyncWaitHandle.WaitOne(500)) {
      if (-not [Console]::IsOutputRedirected) {
        Write-PW ("`r  Criando o ponto de restauração. Tempo: {0:mm\:ss}. Costuma levar menos de 2 minutos." -f $t.Elapsed) 'Destaque' -MesmaLinha
      }
    }
    Write-PW ''
    $r = $ps.EndInvoke($h)
    if ($ps.HadErrors) { throw $ps.Streams.Error[0].Exception }
    [int64]$r[0]
  } finally { $ps.Dispose() }
}

function Restore-FrequenciaPW {
  # Devolve o limite de 24 horas ao valor que o PC tinha. Conserta também uma execução interrompida
  # e a volta a um ponto do pack: o ponto guarda o 0 e, junto dele, a anotação do valor anterior.
  $a = Get-RegistroPW $PW.ChaveSR $PW.MarcaFrequencia
  if (-not $a.Existe) { return }
  $nome = 'SystemRestorePointCreationFrequency'
  $agora = Get-RegistroPW $PW.ChaveSR $nome
  # Só mexe se o valor ainda for o 0 que este script pôs.
  if ($agora.Existe -and $agora.Valor -eq 0) {
    if ($a.Valor -is [int] -and $a.Valor -gt 0) {
      Set-ItemProperty -LiteralPath $PW.ChaveSR -Name $nome -Value $a.Valor -Type DWord
    } else {
      # Sem valor anterior, ou anotação ilegível: volta ao padrão do Windows, que é não ter o valor.
      Remove-ItemProperty -LiteralPath $PW.ChaveSR -Name $nome
    }
  }
  Remove-ItemProperty -LiteralPath $PW.ChaveSR -Name $PW.MarcaFrequencia
}

function New-PontoConfirmadoPW([string]$Motivo) {
  # Só devolve um ponto que apareceu de verdade na lista do Windows. Senão, dá erro.
  Restore-FrequenciaPW
  $codigo = 'PW-{0}-{1:X4}' -f (Get-Date -Format 'yyyyMMdd-HHmm'), (Get-Random -Maximum 65536)
  $antes = @(Get-ListaPontosPW | ForEach-Object { $_.Numero })
  $nome = 'SystemRestorePointCreationFrequency'
  $f = Get-RegistroPW $PW.ChaveSR $nome
  try {
    if (-not ($f.Existe -and $f.Valor -eq 0)) {
      # A anotação vem antes do 0 e fica na mesma chave, para as duas entrarem juntas no ponto.
      if ($f.Existe -and $f.Valor -is [int]) { Set-ItemProperty -LiteralPath $PW.ChaveSR -Name $PW.MarcaFrequencia -Value $f.Valor -Type DWord }
      else { Set-ItemProperty -LiteralPath $PW.ChaveSR -Name $PW.MarcaFrequencia -Value 'ausente' -Type String }
      Set-ItemProperty -LiteralPath $PW.ChaveSR -Name $nome -Value 0 -Type DWord
    }
    # No Windows 11 25H2 o Windows responde que criou e não cria nada enquanto ainda termina o ponto anterior.
    # Vi isso durar quase 50 s. Por isso as tentativas somam cerca de 2 minutos.
    # Quem vale é a lista: sem o código nela, nenhuma tentativa conta.
    foreach ($tentativa in 1..$PW.TentativasPonto) {
      if ($tentativa -gt 1) { Write-PW "  O Windows ainda não registrou o ponto. Tentando de novo ($tentativa de $($PW.TentativasPonto))." 'Atencao' }
      $r = Invoke-CriacaoPontoPW "Pack Windows: $Motivo [$codigo]"
      if ($r -ne 0) { throw ('O Windows recusou a criação do ponto. Código: {0} (0x{0:X}).' -f $r) }
      $limite = (Get-Date).AddSeconds($PW.EsperaPonto)
      do {
        $novo = @(Get-ListaPontosPW | Where-Object { $_.Codigo -eq $codigo -and $antes -notcontains $_.Numero })
        if ($novo.Count) { return $novo[0] }
        Start-Sleep -Milliseconds 1000
      } while ((Get-Date) -lt $limite)
    }
    throw 'O Windows disse que criou o ponto, mas ele não apareceu na lista.'
  } finally { Restore-FrequenciaPW }
}

function Request-PontoPW([string]$Motivo) {
  # Porta única para qualquer alteração. Devolve o ponto confirmado, ou $null depois de explicar o motivo.
  $s = Get-SistemaPW
  if ($s.ModoSeguro) {
    Show-FalhaPW 'O Windows está no modo de segurança.' 'Nele o Windows não cria pontos de restauração. Nada foi alterado.' 'Reinicie o PC normalmente e abra o script de novo.'
    return $null
  }
  if ((Get-RegistroPW $PW.ChaveSRPolitica 'DisableSR').Valor -eq 1) {
    Show-FalhaPW 'A Restauração do Sistema está bloqueada por uma regra deste PC.' 'Isso é comum em PC de escola ou empresa. Também acontece depois de alguns "otimizadores". Nada foi alterado.' 'Se o PC é seu, peça ajuda em github.com/devchell/pack-windows/issues. Se não é, fale com o suporte de TI.'
    return $null
  }
  if ((Get-LivreSistemaPW) -lt 3GB) {
    Show-FalhaPW "O disco $env:SystemDrive tem menos de 3 GB livres." 'Sem espaço, o Windows não guarda o ponto ou apaga os antigos. Nada foi alterado.' 'Libere espaço e tente de novo.'
    return $null
  }
  if (-not (Test-ProtecaoPW)) {
    Write-PW ''
    Write-PW "  A Proteção do Sistema está desligada no disco $env:SystemDrive" 'Atencao'
    Write-ParagrafoPW 'Sem ela o Windows não cria pontos de restauração, e sem ponto este pack não muda nada. Ligar usa uma parte do disco. Os seus arquivos não são tocados.'
    if (-not (Read-SimNaoPW 'Posso ligar?')) { Write-PW '  Certo. Nada foi alterado.'; return $null }
    try { Enable-ProtecaoPW } catch { Write-LogPW $_.Exception.Message }
    if (-not (Test-ProtecaoPW)) {
      Show-FalhaPW 'Não consegui ligar a Proteção do Sistema.' 'Nada mais foi alterado.' 'Abra o menu Iniciar, procure "Criar ponto de restauração" e ligue por lá.'
      return $null
    }
    Add-DiarioPW @{ acao = 'ligar-protecao'; estado = 'feito' }
    Write-PW '  Proteção ligada.' 'Bom'
  }
  try {
    $p = New-PontoConfirmadoPW $Motivo
  } catch {
    Show-FalhaPW 'O ponto de restauração não foi confirmado.' "$($_.Exception.Message) Por isso parei aqui, sem mudar mais nada." 'Reinicie o PC e tente de novo. Se repetir, mande esta tela em github.com/devchell/pack-windows/issues.'
    return $null
  }
  Add-DiarioPW @{ acao = 'criar-ponto'; estado = 'feito'; ponto = $p.Codigo }
  Write-PW "  Ponto criado e confirmado: $($p.Nome)" 'Bom'
  $p
}
