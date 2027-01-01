# Reparo do Windows: confere arquivos e disco. Só repara o que a conferência apontou.
# Usa apenas as ferramentas do próprio Windows (DISM, SFC e CHKDSK). Nenhuma pasta do sistema é mexida à mão.

# O que esta sessão já descobriu: '' (não conferido), 'limpo', 'defeito', 'semconserto' ou 'incerto'.
$Estado = @{ Arquivos = ''; Loja = ''; Disco = '' }

function Get-ItensReparoPW {
  @(
    @{
      Id = 'ver-arquivos'; Titulo = 'Verificar os arquivos do Windows'
      Faz = 'Procura arquivos do Windows corrompidos e explica o resultado. Não conserta nada.'
      Impacto = 'O PC pode ficar lento enquanto isso. Costuma levar de 5 a 20 minutos.'
      Pros = 'Você descobre se o reparo é necessário antes de mexer em algo.'
      Contras = 'Não encontra defeito em programas nem em drivers de outras empresas.'
      Risco = 'Muito baixo.'; Volta = 'Não precisa, porque nada é alterado.'
    }
    @{
      Id = 'ver-disco'; Titulo = "Verificar o disco do Windows ($env:SystemDrive)"
      Faz = 'Procura erros na organização dos arquivos do disco, com o Windows aberto.'
      Impacto = 'O disco trabalha bastante por alguns minutos. Não reinicia o PC.'
      Pros = 'Mostra se existe erro para corrigir.'
      Contras = 'Não prova que o disco está saudável por dentro. Se achar um erro, o Windows guarda essa anotação e pode corrigir sozinho quando o PC reiniciar.'
      Risco = 'Baixo.'; Volta = 'Não precisa. O script só confere.'
    }
    @{
      Id = 'reparar-arquivos'; Titulo = 'Reparar os arquivos do Windows'
      Faz = 'Troca os arquivos corrompidos do Windows pelos originais e depois confere de novo.'
      Impacto = 'Pode passar de 30 minutos. Pode usar a internet e pedir para reiniciar.'
      Pros = 'Pode resolver erro e travamento causado por arquivo corrompido, sem formatar.'
      Contras = 'Pode falhar se o Windows não encontrar os originais. Um arquivo do sistema que você trocou de propósito volta ao original.'
      Risco = 'Médio.'; Volta = 'Não existe botão de desfazer. Se você criou um ponto de restauração antes, ele volta uma parte.'
    }
    @{
      Id = 'corrigir-disco'; Titulo = "Corrigir erros do disco ($env:SystemDrive)"
      Faz = 'Marca a correção do disco para a próxima vez que o PC ligar.'
      Impacto = 'O próximo início pode demorar. Não desligue o PC no meio.'
      Pros = 'Corrige o erro encontrado na verificação do disco.'
      Contras = 'Um arquivo que já estava danificado pode se perder.'
      Risco = 'Médio.'; Volta = 'Não. Correção de disco não tem como desfazer.'
    }
  )
}

function Get-EventosPW([hashtable]$Filtro, [int]$Max = 2000) {
  # Sem evento é um resultado normal. Qualquer outra falha sobe.
  try { @(Get-WinEvent -FilterHashtable $Filtro -MaxEvents $Max -ErrorAction Stop) }
  catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*' -or $_.FullyQualifiedErrorId -like 'NoMatchingProvidersFound*') { @() } else { throw } }
}

function Show-EsperaPW([string]$Texto, [Diagnostics.Stopwatch]$Relogio, [int]$Pct = -1) {
  # A porcentagem vem do Windows. Quando ele não informa, aparece só o tempo.
  if ([Console]::IsOutputRedirected) { return }
  $tempo = '{0:00}:{1:00}' -f [math]::Floor($Relogio.Elapsed.TotalMinutes), $Relogio.Elapsed.Seconds
  $t = if ($Pct -ge 0) { "  $Texto  $(Get-BarraPW $Pct 100 20)  $Pct%  $tempo" } else { "  $Texto  Tempo: $tempo" }
  if ($t.Length -gt $Largura) { $t = $t.Substring(0, $Largura) }
  Write-PW ("`r" + $t.PadRight($Largura)) 'Destaque' -MesmaLinha
}

function Invoke-DismPW([ValidateSet('ScanHealth', 'RestoreHealth')][string]$Acao, [string]$Texto) {
  $ps = [powershell]::Create()
  try {
    [void]$ps.AddScript({
      param($Acao)
      $p = @{ Online = $true; $Acao = $true; NoRestart = $true; ErrorAction = 'Stop' }
      $r = Repair-WindowsImage @p
      [pscustomobject]@{ Saude = [string]$r.ImageHealthState; Reiniciar = [bool]$r.RestartNeeded }
    }).AddArgument($Acao)
    $t = [Diagnostics.Stopwatch]::StartNew(); $h = $ps.BeginInvoke()
    while (-not $h.AsyncWaitHandle.WaitOne(500)) {
      $n = $ps.Streams.Progress.Count
      Show-EsperaPW $Texto $t $(if ($n) { [math]::Min(100, $ps.Streams.Progress[$n - 1].PercentComplete) } else { -1 })
    }
    $r = @($ps.EndInvoke($h))
    if ($ps.HadErrors -and $ps.Streams.Error.Count) { throw $ps.Streams.Error[0].Exception }
    if ($r.Count) { Show-EsperaPW $Texto $t 100 }
    $r[-1]
  } finally { Write-PW ''; $ps.Dispose() }
}

function Invoke-SfcPW([ValidateSet('/verifyonly', '/scannow')][string]$Modo, [string]$Texto) {
  # O texto e o código de saída do SFC não são confiáveis. Daqui só sai a porcentagem: o resultado vem do registro do Windows.
  $i = New-Object Diagnostics.ProcessStartInfo "$env:windir\System32\sfc.exe", $Modo
  $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true
  $i.StandardOutputEncoding = [Text.Encoding]::Unicode
  # O registro marca só até o segundo. A pausa separa esta passada da anterior.
  Start-Sleep -Milliseconds 1100
  $inicio = Get-Date; $t = [Diagnostics.Stopwatch]::StartNew(); $pct = -1; $resto = ''
  $p = [Diagnostics.Process]::Start($i)
  $buf = New-Object char[] 1024
  $ler = $p.StandardOutput.ReadAsync($buf, 0, $buf.Length)
  while ($true) {
    if ($ler.Wait(500)) {
      if ($ler.Result -eq 0) { break }
      $resto += New-Object string $buf, 0, $ler.Result
      $m = [regex]::Matches($resto, '(\d{1,3})\s*%')
      if ($m.Count) { $pct = [math]::Min(100, [int]$m[$m.Count - 1].Groups[1].Value) }
      if ($resto.Length -gt 200) { $resto = $resto.Substring($resto.Length - 200) }
      $ler = $p.StandardOutput.ReadAsync($buf, 0, $buf.Length)
    }
    Show-EsperaPW $Texto $t $pct
  }
  $p.WaitForExit(); Write-PW ''
  Write-LogPW "sfc $Modo saiu com $($p.ExitCode)"
  Read-CbsPW $inicio
}

function Test-DoisDonosPW([string]$Nome, [string]$Esperado, [string]$Atual, [string]$Loja = "$env:windir\WinSxS") {
  # Dois componentes do Windows podem trazer o mesmo arquivo com conteúdos diferentes (visto no 25H2 em pt-BR: Appx.psd1).
  # Só um cabe na pasta. O outro reclama para sempre, e cada reparo inverte a troca. Na dúvida, a resposta é não: conta como defeito.
  try {
    $copias = foreach ($d in [IO.Directory]::EnumerateDirectories($Loja)) {
      $arq = "$d\$Nome"
      if (-not [IO.File]::Exists($arq) -or [IO.Path]::GetFileName($d) -notmatch '^([^_]+)_(.+)_([^_]+)_(\d+(?:\.\d+){3})_([^_]+)_([^_]+)$') { continue }
      [pscustomobject]@{ Arquivo = $arq; Nome = $Matches[2]; Dono = "$($Matches[1])_$($Matches[2])_$($Matches[5])"; Versao = [version]$Matches[4]; Codigo = (Get-FileHash -LiteralPath $arq -Algorithm SHA256 -ErrorAction Stop).Hash }
    }
    # Cópia antiga do mesmo componente não vale: seria um arquivo desatualizado, e isso é defeito.
    $atuais = @($copias | Group-Object Dono | ForEach-Object { $_.Group | Sort-Object Versao -Descending | Select-Object -First 1 })
    $e = @($atuais | Where-Object { $_.Codigo -eq $Esperado }); $a = @($atuais | Where-Object { $_.Codigo -eq $Atual })
    foreach ($x in $e) { foreach ($y in $a) {
      if ($x.Nome -eq $y.Nome) { continue }
      $ruins = @($x, $y | Where-Object { $g = Get-AuthenticodeSignature -LiteralPath $_.Arquivo -ErrorAction Stop; "$($g.Status)" -ne 'Valid' -or -not $g.IsOSBinary })
      if (-not $ruins.Count) { return $true }
    } }
  } catch { Write-LogPW "Não deu para comparar os donos de ${Nome}: $($_.Exception.GetBaseException().Message)" }
  $false
}

function Read-CbsPW([datetime]$Inicio, [string]$Pasta = "$env:windir\Logs\CBS", [string]$Loja = "$env:windir\WinSxS") {
  # O SFC avisa "violação" até por pasta com dois donos, que não é defeito. Aqui só conta arquivo citado pelo nome.
  $desde = $Inicio.ToString('yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
  $nomes = @{}; $conferiu = $false
  # Reclamação "de dois donos" tem sempre a mesma forma: os dois códigos do arquivo e, depois, a troca pela cópia do Windows.
  # $soltas conta o que foge dessa forma. Uma só já basta para o arquivo ficar como defeito.
  $par = $null; $pares = @{}; $soltas = @{}
  # O registro pode ter sido trocado no meio da conferência. Por isso entram também os antigos mexidos desde o início.
  # O CBS.log entra sempre: ele fica aberto, e a pasta mostra a data dele com atraso. A hora de cada linha é que decide.
  $arqs = @(Get-ChildItem -LiteralPath $Pasta -Filter '*.log' -File -ErrorAction Stop | Where-Object { $_.Name -eq 'CBS.log' -or ($_.Name -like 'CbsPersist_*' -and $_.LastWriteTime -ge $Inicio.AddSeconds(-2)) })
  foreach ($a in $arqs) {
    $fs = New-Object IO.FileStream $a.FullName, 'Open', 'Read', 'ReadWrite, Delete'
    $sr = New-Object IO.StreamReader $fs
    $par = $null
    try {
      while ($null -ne ($l = $sr.ReadLine())) {
        if ($par -and $l -match '^\s*(Expected|Actual): \{l:32 [^}]*b:([0-9a-f]{64})\}') { $par[$Matches[1]] = $Matches[2]; continue }
        $sr1 = $l.IndexOf('[SR]')
        if ($sr1 -lt 0 -and $l.IndexOf('do not match') -lt 0) { continue }
        if ($l.Length -lt 20 -or [string]::CompareOrdinal($l.Substring(0, 19), $desde) -lt 0) { continue }
        if ($sr1 -ge 0) {
          if ($l -match '\[SR\] Verify complete') { $conferiu = $true; continue }
          if ($l -notmatch '\[SR\] (Repair(ing|ed)( corrupted)? file|Cannot|Could not|Unable)') { continue }
        } elseif ($l -notmatch 'Hashes for file member') { continue }
        $n = if ($l -match '[''"]([^''"]+)[''"]') { $Matches[1] } elseif ($l -match ' file (.+?)(;.*| from store.*)?$') { $Matches[1] } else { 'arquivo sem nome no registro' }
        $n = ($n.Trim(' "') -replace '^.*[\\/]').Trim(' "')
        if (-not $n) { continue }
        $k = $n.ToLowerInvariant(); $nomes[$k] = $n
        if ($sr1 -lt 0) { $par = @{ k = $k }; $soltas[$k] += 1 }
        elseif ($par -and $par.k -eq $k -and $par.Expected -and $par.Actual -and $l -match '\[SR\] Repairing file .+ from store\s*$') { $soltas[$k] -= 1; $pares[$k] = @($pares[$k]) + @($par); $par = $null }
        else { $soltas[$k] += 1 }
      }
    } finally { $sr.Dispose() }
  }
  $dois = @(foreach ($k in $pares.Keys) {
    if ($soltas[$k]) { continue }
    $ruins = @($pares[$k] | Where-Object { $_ -and -not (Test-DoisDonosPW $nomes[$k] $_.Expected $_.Actual $Loja) })
    if (-not $ruins.Count) { $k }
  })
  $doisNomes = @($dois | ForEach-Object { $nomes[$_]; $nomes.Remove($_) } | Sort-Object)
  if ($doisNomes.Count) { Write-LogPW "Arquivo com dois donos no Windows, não é defeito: $($doisNomes -join ', ')" }
  [pscustomobject]@{ Conferiu = $conferiu; Nomes = @($nomes.Values | Sort-Object); DoisDonos = $doisNomes }
}

function Test-ReinicioPendentePW { Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending' }

function Test-BateriaPW { [bool]@(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Where-Object { $_.BatteryStatus -eq 1 }).Count }

function Show-ReinicioPW {
  Request-ReinicioPW
  Show-FalhaPW 'O Windows está esperando um reinício.' 'Uma atualização ou um reparo ficou pela metade. Conferir agora pode dar um resultado errado, então parei aqui.' 'Salve o que está aberto, reinicie o PC e abra este script de novo.'
}

function Show-NomesPW([string[]]$Nomes) {
  foreach ($n in @($Nomes | Select-Object -First 10)) { Write-PW "    $n" 'Atencao' }
  if ($Nomes.Count -gt 10) { Write-PW "    e mais $($Nomes.Count - 10). A lista completa está no registro do pack." 'Fraco' }
}

function Show-DoisDonosPW($Resultado) {
  if (-not $Resultado -or -not $Resultado.DoisDonos) { return }
  $n = @($Resultado.DoisDonos)
  Write-ParagrafoPW "O Windows também estranhou $($n -join ', '), mas isso não é defeito. Duas partes do próprio Windows trazem versões diferentes e assinadas do mesmo arquivo, e só uma cabe na pasta." 'Fraco'
}

function Invoke-VerArquivosPW {
  if (Test-ReinicioPendentePW) { Show-ReinicioPW; return }
  if (-not (Read-SimNaoPW 'Começo a conferir?')) { Write-PW '  Certo. Nada foi feito.'; return }
  $Estado.Arquivos = ''; $Estado.Loja = ''
  Write-PW ''
  $loja = 'incerto'; $motivo = ''
  try {
    $d = Invoke-DismPW 'ScanHealth' 'Parte 1 de 2: cópias originais'
    $loja = switch ($d.Saude) { 'Healthy' { 'limpo' } 'Repairable' { 'defeito' } 'NonRepairable' { 'semconserto' } default { 'incerto' } }
  } catch { $motivo = $_.Exception.GetBaseException().Message; Write-LogPW "ScanHealth falhou: $motivo" }
  $arq = $null
  try { $arq = Invoke-SfcPW '/verifyonly' 'Parte 2 de 2: arquivos em uso' } catch { $motivo = $_.Exception.GetBaseException().Message; Write-LogPW "SFC falhou: $motivo" }
  $Estado.Loja = $loja
  $Estado.Arquivos = if (-not $arq) { 'incerto' } elseif ($arq.Nomes.Count) { 'defeito' } elseif ($arq.Conferiu) { 'limpo' } else { 'incerto' }
  Write-LogPW "Arquivos: $($Estado.Arquivos). Originais: $loja. Com defeito: $(if ($arq) { $arq.Nomes -join ', ' })"

  Write-PW ''
  if ($Estado.Arquivos -eq 'defeito') {
    Write-PW "  Encontrei $(Get-QtdPW $arq.Nomes.Count 'arquivo corrompido' 'arquivos corrompidos') no Windows:" 'Ruim'
    Show-NomesPW $arq.Nomes
  }
  Show-DoisDonosPW $arq
  if ($loja -eq 'defeito') { Write-ParagrafoPW 'As cópias originais que o Windows guarda para se consertar têm defeito. O próprio Windows diz que dá para recuperar.' 'Ruim' }
  if ($loja -eq 'defeito' -and $Estado.Arquivos -eq 'incerto') { Write-ParagrafoPW 'Não consegui conferir os arquivos em uso. Pode ter mais defeito do que aparece aqui.' 'Atencao' }
  if ($loja -eq 'semconserto') {
    Show-FalhaPW 'O Windows diz que não consegue mais se consertar sozinho.' 'As cópias originais estão corrompidas demais. Este script não vai tentar.' 'Copie os seus arquivos para outro lugar e peça ajuda em github.com/devchell/pack-windows/issues antes de reinstalar.'
  } elseif ($Estado.Arquivos -eq 'defeito' -or $loja -eq 'defeito') {
    Write-ParagrafoPW "Nada foi alterado. Para reparar agora, responda Sim logo abaixo."
  } elseif ($Estado.Arquivos -eq 'limpo' -and $loja -eq 'limpo') {
    Write-PW '  Nenhum arquivo corrompido encontrado nestes testes.' 'Bom'
    Write-ParagrafoPW 'Se o PC continua com problema, a causa provável é outra. O script de Diagnóstico ajuda a procurar.'
  } else {
    Show-FalhaPW 'Não consegui terminar a conferência.' "O resultado ficou incompleto, então não dá para dizer que está tudo certo. $motivo" 'Reinicie o PC e tente de novo. Se repetir, mande esta tela em github.com/devchell/pack-windows/issues.'
  }
}

function Get-SaudeVolumePW {
  $v = Get-CimInstance -Namespace root/Microsoft/Windows/Storage -ClassName MSFT_Volume -Filter "DriveLetter='$($env:SystemDrive[0])'" -ErrorAction Stop
  $x = [string]$v.CimInstanceProperties['HealthStatus'].Value
  if ($x -in '0', 'Healthy') { 'boa' } elseif ($x) { 'ruim' } else { throw 'O Windows não informou o estado do disco.' }
}

function Invoke-ChkdskPW([string[]]$Argumentos, [string]$Texto, [string]$Resposta) {
  $i = New-Object Diagnostics.ProcessStartInfo "$env:windir\System32\chkdsk.exe", "$env:SystemDrive $($Argumentos -join ' ')"
  $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardInput = $true
  $t = [Diagnostics.Stopwatch]::StartNew()
  $p = [Diagnostics.Process]::Start($i)
  $s = $p.StandardOutput.ReadToEndAsync()
  if ($Resposta) { $p.StandardInput.WriteLine($Resposta) }
  $p.StandardInput.Close()
  while (-not $p.WaitForExit(500)) { Show-EsperaPW $Texto $t }
  [void]$s.Wait(5000); Write-PW ''
  Write-LogPW "chkdsk $($Argumentos -join ' ') saiu com $($p.ExitCode)"
  $p.ExitCode
}

function Invoke-VerDiscoPW {
  if ((Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'").FileSystem -ne 'NTFS') {
    Show-FalhaPW 'Este disco não usa o formato NTFS.' 'Não testei a verificação em outro formato, então parei aqui.' ''; return
  }
  if (-not (Read-SimNaoPW 'Começo a conferir?')) { Write-PW '  Certo. Nada foi feito.'; return }
  $Estado.Disco = 'incerto'; $cod = -1; $saude = ''; $motivo = ''
  Write-PW ''
  try {
    # /forceofflinefix impede qualquer conserto com o Windows aberto: a verificação só anota.
    $cod = Invoke-ChkdskPW '/scan', '/forceofflinefix' 'Conferindo o disco.'
    $saude = Get-SaudeVolumePW
  } catch { $motivo = $_.Exception.GetBaseException().Message }
  if ($saude -eq 'ruim' -or $cod -eq 7) { $Estado.Disco = 'defeito' } elseif ($cod -eq 0 -and $saude -eq 'boa') { $Estado.Disco = 'limpo' }
  Write-LogPW "Disco: $($Estado.Disco). Código $cod, saúde '$saude'. $motivo"
  Write-PW ''
  switch ($Estado.Disco) {
    'limpo' {
      Write-PW '  Nenhum erro de organização encontrado neste disco.' 'Bom'
      Write-ParagrafoPW 'Isso não garante que o disco esteja saudável por dentro. O script de Diagnóstico mostra o que o disco informa sobre a própria saúde.'
    }
    'defeito' {
      Write-PW '  Encontrei erro na organização dos arquivos deste disco.' 'Ruim'
      Write-ParagrafoPW "O script não corrigiu nada. Para marcar a correção, responda Sim logo abaixo."
      Write-ParagrafoPW 'Se você só reiniciar o PC, o Windows pode corrigir por conta própria. Antes de reiniciar, copie para outro lugar o que você não pode perder.' 'Atencao'
    }
    default { Show-FalhaPW 'Não consegui terminar a verificação do disco.' "O resultado ficou incompleto, então não dá para dizer que está tudo certo. Código do Windows: $cod. $motivo" 'Reinicie o PC e tente de novo. Se repetir, mande esta tela em github.com/devchell/pack-windows/issues.' }
  }
}

function Test-PreparoPW([string]$Aviso, [string]$Pergunta) {
  # Perguntas iguais nas duas opções que alteram algo.
  if (Test-BateriaPW) {
    Show-FalhaPW 'O notebook está na bateria.' 'Se a bateria acabar no meio, o Windows pode ficar com defeito. Nada foi alterado.' 'Ligue o carregador e tente de novo.'; return $false
  }
  if ((Get-LivreSistemaPW) -lt 3GB) {
    Show-FalhaPW "O disco $env:SystemDrive tem menos de 3 GB livres." 'Com tão pouco espaço o reparo pode falhar no meio. Nada foi alterado.' 'Libere espaço e tente de novo.'; return $false
  }
  Write-PW ''; Write-ParagrafoPW $Aviso 'Atencao'
  if (-not (Read-SimNaoPW $Pergunta)) { $script:RecusouPW = $true; Write-PW '  Certo. Nada foi alterado.'; return $false }
  $true
}

function Get-MotivoDismPW([Exception]$Erro) {
  $b = $Erro.GetBaseException(); $c = '0x{0:X8}' -f $b.HResult
  if ($b.Message -match '0x[0-9a-fA-F]{8}') { $c = $Matches[0] }
  $t = switch -Regex ($c) {
    '(?i)800f081f' { 'O Windows não encontrou os arquivos originais, nem no PC nem na internet.' }
    '(?i)800f090[67]|80072|8024' { 'O Windows não conseguiu baixar os arquivos originais. Confira a internet e se o Windows Update está ligado.' }
    default { "O Windows respondeu: $($b.Message.Trim())" }
  }
  "$t Código: $c."
}

# O passo do reparo fica em disco. Se o PC reiniciar no meio, o programa continua de onde parou.
function Save-PassoReparoPW([string]$Passo, [int]$Partes) {
  try { Write-ArquivoFirmePW (Join-Path $PW.PastaSegura 'reparo.json') "{""passo"":""$Passo"",""partes"":$Partes}" }
  catch { Write-LogPW "Passo do reparo não foi salvo: $($_.Exception.Message)" }
}

function Clear-PassoReparoPW {
  try { [IO.File]::Delete((Join-Path $PW.PastaSegura 'reparo.json')) } catch { Write-LogPW $_.Exception.Message }
}

function Get-PassoReparoPW {
  try {
    $a = Join-Path $PW.PastaSegura 'reparo.json'
    if (-not [IO.File]::Exists($a) -or -not (Test-PastaSeguraPW $a)) { return }
    # Depois de uma semana o resultado antigo já não vale.
    if (((Get-Date) - [IO.File]::GetLastWriteTime($a)).TotalDays -gt 7) { Clear-PassoReparoPW; return }
    $r = [IO.File]::ReadAllText($a) | ConvertFrom-Json
    if ($r.passo -in 'originais', 'trocar', 'conferir') { $r }
  } catch { Write-LogPW $_.Exception.Message }
}

function Invoke-RetomarReparoPW {
  $r = Get-PassoReparoPW
  if (-not $r) { return }
  Show-TopoPW 3
  Write-PW ''
  $texto = @{
    originais = 'O último reparo parou enquanto recuperava os arquivos originais. Essa parte começa de novo.'
    trocar    = 'O último reparo parou enquanto trocava os arquivos. Os originais já foram recuperados, então continuo da troca.'
    conferir  = 'O reparo trocou os arquivos e só falta conferir o resultado.'
  }[$r.passo]
  Write-ParagrafoPW $texto 'Atencao'
  Invoke-RepararArquivosPW $r
  Wait-EnterPW
}

function Invoke-RepararArquivosPW($Retomar) {
  if (Test-ReinicioPendentePW) { Show-ReinicioPW; return }
  $pergunta = if ($Retomar) { 'Continuar o reparo?' } else { 'Reparar agora?' }
  $script:RecusouPW = $false
  if (-not (Test-PreparoPW 'Não feche a janela nem desligue o PC durante o reparo. A barra pode ficar parada por mais de 10 minutos, e isso é normal.' $pergunta)) {
    if ($Retomar -and $script:RecusouPW) { Clear-PassoReparoPW }
    return
  }
  $nota = @{ acao = 'reparar-arquivos'; titulo = 'Reparo dos arquivos do Windows (sem botão de desfazer)' }
  Add-DiarioPW ($nota + @{ estado = 'inicio' })
  $partes = if ($Retomar) { [int]$Retomar.partes } elseif ($Estado.Loja -eq 'limpo') { 2 } else { 3 }
  $n = $partes - 1; $reiniciar = $false
  Write-PW ''
  if ($partes -eq 3 -and $Retomar.passo -notin 'trocar', 'conferir') {
    Save-PassoReparoPW 'originais' $partes
    try { $d = Invoke-DismPW 'RestoreHealth' "Parte 1 de 3: recuperar originais"; $reiniciar = $d.Reiniciar }
    catch {
      Add-DiarioPW ($nota + @{ estado = 'falhou' })
      Show-FalhaPW 'O reparo parou na primeira parte.' "$(Get-MotivoDismPW $_.Exception) Os arquivos com defeito continuam como estavam." 'Tente de novo mais tarde. Se repetir, mande esta tela em github.com/devchell/pack-windows/issues.'; return
    }
    if ($d.Saude -ne 'Healthy') {
      Add-DiarioPW ($nota + @{ estado = 'falhou' }); Clear-PassoReparoPW
      Show-FalhaPW 'O Windows não conseguiu recuperar os arquivos originais.' 'Parei aqui para não trocar um arquivo ruim por outro.' 'Copie os seus arquivos para outro lugar e mande esta tela em github.com/devchell/pack-windows/issues.'; return
    }
  }
  if ($Retomar.passo -ne 'conferir') {
  Save-PassoReparoPW 'trocar' $partes
  try { $r = Invoke-SfcPW '/scannow' "Parte $n de ${partes}: trocar arquivos" }
  catch {
    Add-DiarioPW ($nota + @{ estado = 'falhou' })
    Show-FalhaPW 'O reparo parou no meio.' $_.Exception.GetBaseException().Message 'Reinicie o PC e use "Verificar os arquivos do Windows" para ver como ficou.'; return
  }
  Write-LogPW "Reparo citou: $($r.Nomes -join ', ')"
  if ($reiniciar -or (Test-ReinicioPendentePW)) {
    Add-DiarioPW ($nota + @{ estado = 'feito' }); $Estado.Arquivos = ''; $Estado.Loja = ''
    Save-PassoReparoPW 'conferir' $partes
    Request-ReinicioPW
    Write-PW ''; Write-PW '  Falta reiniciar para terminar o reparo.' 'Atencao'
    Write-ParagrafoPW 'Salve o que está aberto e reinicie o PC. Ao abrir o Reparo de novo, eu continuo na conferência.'; return
  }
  }
  Save-PassoReparoPW 'conferir' $partes
  $v = $null; try { $v = Invoke-SfcPW '/verifyonly' "Parte $partes de ${partes}: conferir de novo" } catch { Write-LogPW $_.Exception.Message }
  $Estado.Loja = if ($partes -eq 3) { 'limpo' } else { $Estado.Loja }
  if ($v -and $v.Conferiu) { Clear-PassoReparoPW }
  Write-PW ''
  if ($v -and $v.Conferiu -and -not $v.Nomes.Count) {
    $Estado.Arquivos = 'limpo'; Add-DiarioPW ($nota + @{ estado = 'feito' })
    Write-PW '  Reparo concluído. A nova conferência não achou arquivo corrompido.' 'Bom'
    Request-ReinicioPW
    Write-ParagrafoPW 'Reinicie o PC quando puder, para os programas usarem os arquivos novos.'
    Show-DoisDonosPW $v
  } elseif ($v -and $v.Nomes.Count) {
    $Estado.Arquivos = 'defeito'; Add-DiarioPW ($nota + @{ estado = 'falhou' })
    Write-PW '  O Windows ainda aponta defeito nestes arquivos:' 'Ruim'; Show-NomesPW $v.Nomes
    Show-FalhaPW 'O reparo não resolveu tudo.' '' 'Reinicie o PC e use "Verificar os arquivos do Windows". Se continuar, mande esta tela em github.com/devchell/pack-windows/issues.'
  } else {
    $Estado.Arquivos = 'incerto'; Add-DiarioPW ($nota + @{ estado = 'feito' })
    Show-FalhaPW 'O reparo terminou, mas não consegui confirmar o resultado.' '' 'Reinicie o PC e use "Verificar os arquivos do Windows".'
  }
}

function Get-FalhaFisicaPW {
  # Texto do problema, ou nada. Se der erro na leitura, quem chama para.
  $n = [string](Get-Partition -DriveLetter $env:SystemDrive[0] -ErrorAction Stop).DiskNumber
  $todos = @(Get-PhysicalDisk -ErrorAction Stop); $d = @($todos | Where-Object { "$($_.DeviceId)" -eq $n })
  if (-not $d.Count) { $d = $todos }
  if (@($d | Where-Object { "$($_.HealthStatus)" -notin 'Healthy', 'Unknown' }).Count) { return 'O próprio disco avisa que está com problema.' }
  $ev = @(Get-EventosPW @{ LogName = 'System'; ProviderName = 'disk', 'storahci', 'stornvme'; Id = 7; StartTime = (Get-Date).AddDays(-30) })
  # Evento que cita outro disco pelo número (um pendrive, por exemplo) não conta.
  $ev = @($ev | Where-Object { $x = [regex]::Match([string]$_.Properties[0].Value, 'Harddisk(\d+)'); -not $x.Success -or $x.Groups[1].Value -eq $n })
  if ($ev.Count) { return "O Windows registrou trecho ilegível no disco nos últimos 30 dias." }
}

function Test-CorrecaoMarcadaPW {
  $b = @((Get-RegistroPW 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' 'BootExecute').Valor)
  [bool]@($b | Where-Object { $_ -like "*autochk*\??\$env:SystemDrive*" }).Count
}

function Invoke-CorrigirDiscoPW {
  try { $f = Get-FalhaFisicaPW } catch { $f = "Não consegui conferir a saúde do disco: $($_.Exception.Message)" }
  if ($f) {
    Show-FalhaPW 'Não vou marcar a correção.' "$f Forçar uma correção num disco falhando pode piorar a perda de arquivos." 'Copie hoje os seus arquivos para outro lugar. Depois mande esta tela em github.com/devchell/pack-windows/issues.'; return
  }
  if (Test-CorrecaoMarcadaPW) { Request-ReinicioPW; Write-PW ''; Write-PW '  A correção já está marcada. Falta só reiniciar o PC.' 'Atencao'; return }
  if (-not (Test-PreparoPW 'A correção não tem volta. Copie antes o que você não pode perder.' 'Marcar a correção?')) { return }
  $nota = @{ acao = 'corrigir-disco'; titulo = 'Correção do disco marcada para o próximo início (sem volta)' }
  Add-DiarioPW ($nota + @{ estado = 'inicio' })
  # A letra do "sim" muda com o idioma do Windows. Quem confirma é o registro, não o texto da tela.
  $letras = @('S', 'Y', 'O', 'J'); if ((Get-UICulture).TwoLetterISOLanguageName -eq 'en') { $letras = @('Y', 'S', 'O', 'J') }
  foreach ($l in $letras) {
    [void](Invoke-ChkdskPW '/spotfix' 'Marcando a correção.' $l)
    if (Test-CorrecaoMarcadaPW) { break }
  }
  if (-not (Test-CorrecaoMarcadaPW)) {
    Add-DiarioPW ($nota + @{ estado = 'falhou' })
    Show-FalhaPW 'O Windows não aceitou marcar a correção.' 'O disco continua como estava.' 'Mande esta tela em github.com/devchell/pack-windows/issues.'; return
  }
  Add-DiarioPW ($nota + @{ estado = 'feito' }); Write-LogPW 'Correção do disco marcada.'
  Request-ReinicioPW
  Write-PW ''; Write-PW '  Correção marcada.' 'Bom'
  Write-ParagrafoPW 'Salve o que está aberto e reinicie o PC. Ele pode demorar para ligar desta vez, então deixe terminar.'
  Write-ParagrafoPW 'Depois use "Verificar o disco do Windows" para confirmar que o erro sumiu.'
}

function Get-MenuReparoPW {
  # As opções que alteram algo só existem depois que a conferência aponta defeito.
  $itens = Get-ItensReparoPW
  $m = [ordered]@{ '1' = $itens[0]; '2' = $itens[1] }
  if ($Estado.Loja -ne 'semconserto' -and ($Estado.Arquivos -eq 'defeito' -or $Estado.Loja -eq 'defeito')) { $m['3'] = $itens[2] }
  if ($Estado.Disco -eq 'defeito') { $m['4'] = $itens[3] }
  $m
}

function Invoke-ItemReparoPW($Item) {
  Show-TopoPW 3
  Show-OpcaoPW $Item
  switch ($Item.Id) {
    'ver-arquivos' { Invoke-VerArquivosPW }
    'ver-disco' { Invoke-VerDiscoPW }
    'reparar-arquivos' { Invoke-RepararArquivosPW }
    'corrigir-disco' { Invoke-CorrigirDiscoPW }
  }
  # Achou defeito: oferece o conserto aqui mesmo.
  $prox = @{ 'ver-arquivos' = '3'; 'ver-disco' = '4' }[$Item.Id]
  if ($prox) {
    $menu = Get-MenuReparoPW
    if ($menu.Contains($prox)) {
      Write-PW ''
      if (Read-SimNaoPW "$($menu[$prox].Titulo) agora?") { Invoke-ItemReparoPW $menu[$prox]; return }
    }
  }
  Wait-EnterPW
}

# Ver arquivos e ver disco só leem, então rodam em sequência. Os consertos continuam um por um.
function Invoke-FilaReparoPW {
  Show-TopoPW 3
  $menu = Get-MenuReparoPW
  foreach ($id in '1', '2') {
    Show-OpcaoPW $menu[$id]
    switch ($menu[$id].Id) { 'ver-arquivos' { Invoke-VerArquivosPW } 'ver-disco' { Invoke-VerDiscoPW } }
    Write-PW ''
  }
  $menu = Get-MenuReparoPW
  $rodou = $false
  foreach ($id in '3', '4') {
    if ($menu.Contains($id) -and (Read-SimNaoPW "$($menu[$id].Titulo) agora?")) { $rodou = $true; Invoke-ItemReparoPW $menu[$id] }
  }
  if (-not $rodou) { Wait-EnterPW }
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Initialize-TelaPW @('Conferir o Windows', 'Escolher', 'Executar')
  Show-TopoPW 1
  if (-not (Test-AdminPW)) {
    Show-FalhaPW 'Falta a permissão de administrador.' 'Sem ela o Windows não deixa conferir os arquivos do sistema.' 'Abra pelo arquivo .bat e aceite o aviso do Windows.'
    Wait-EnterPW 'Enter para fechar'; return
  }
  $s = Get-SistemaPW
  $motivos = @(Test-ConferenciaPW $s (Read-ColetaPW $Pasta))
  if ($motivos.Count) { Show-FalhaPW 'Parei na conferência.' ($motivos -join ' ') ''; Wait-EnterPW 'Enter para fechar'; return }
  try { Initialize-PastaSeguraPW; $PW.Log = Join-Path $PW.PastaSegura 'pack.log'; Restore-FrequenciaPW }
  catch { Show-FalhaPW 'Parei antes de começar.' $_.Exception.Message ''; Wait-EnterPW 'Enter para fechar'; return }
  Write-LogPW "Início. $(Get-NomeWindowsPW $s)"
  try { Invoke-RetomarReparoPW }
  catch { Show-FalhaPW 'Não consegui continuar o reparo.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
  while ($true) {
    Show-TopoPW 2
    Write-PW "  $(Get-NomeWindowsPW $s)" 'Fraco'
    Write-PW ''
    $menu = Get-MenuReparoPW
    foreach ($k in $menu.Keys) { Write-PW "   $k  $($menu[$k].Titulo)" $(if ($k -in '3', '4') { 'Destaque' } else { 'Texto' }) }
    Write-PW '   0  Sair'
    if ($menu.Count -eq 2) { Write-PW ''; Write-ParagrafoPW 'As opções de reparo aparecem aqui se a conferência achar defeito.' 'Fraco' }
    Set-JuntaPW @('1', '2')
    $r = Read-RespostaPW 'Número:'
    if ($r -in '0', 's', 'sair') { Write-PW ''; Write-PW '  Até mais. Pode fechar a janela.' 'Bom'; return }
    if (@(Get-FilaPW $r @('1', '2')).Count -eq 2) {
      try { Invoke-FilaReparoPW }
      catch { Show-FalhaPW 'Algo deu errado na fila.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
      continue
    }
    if (-not $menu.Contains($r)) { Write-PW '  Digite um dos números do menu.' 'Atencao'; Start-Sleep -Milliseconds 900; continue }
    try { Invoke-ItemReparoPW $menu[$r] }
    catch { Show-FalhaPW 'Algo deu errado nesta opção.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
  }
}
