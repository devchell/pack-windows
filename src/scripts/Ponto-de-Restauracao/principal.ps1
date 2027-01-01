function Get-OrigemPontoPW($Ponto) {
  if ($Ponto.Codigo) { return 'Pack Windows' }
  switch ($Ponto.Tipo) {
    0 { 'Instalação de programa' } 1 { 'Remoção de programa' } 6 { 'Restauração anterior' } 7 { 'Automático do Windows' }
    10 { 'Instalação de driver' } 12 { 'Mudança de configuração' } 13 { 'Operação cancelada' }
    default { 'Windows ou outro programa' }
  }
}

function Get-MudancasPontoPW($Ponto, $Diario) {
  # O pack não cria ponto sozinho. Vale a data: o que foi anotado depois do ponto é o que ele desfaz.
  $depois = @($Diario | Where-Object { $_.data -and [datetime]$_.data -ge $Ponto.Data.AddSeconds(-1) })
  $feitas = @($Diario | Where-Object { $_.estado -eq 'feito' } | ForEach-Object { $_.uid })
  # Uma tentativa que o Windows recusou fica 'desfeito' sem nunca ter ficado 'feito'. Ela não é mudança.
  $falhas = @($Diario | Where-Object { $_.estado -eq 'desfeito' -and $feitas -notcontains $_.uid } | ForEach-Object { $_.uid })
  $m = @($depois | Where-Object { $_.uid -and $_.estado -eq 'inicio' -and $falhas -notcontains $_.uid })
  # Limpeza e reparo não têm botão de desfazer. Eles entram pelo título que o próprio script anotou.
  $fixas = @($depois | Where-Object { -not $_.uid -and $_.titulo } | Select-Object -ExpandProperty titulo -Unique)
  if (-not $m.Count -and -not $fixas.Count) { return 'O pack não anotou nenhuma mudança depois deste ponto.' }
  $desf = @($Diario | Where-Object { $_.uid -and $_.estado -eq 'desfeito' } | ForEach-Object { $_.uid })
  foreach ($x in $m) {
    "$(Get-TituloAcaoPW $x)$(if ($desf -contains $x.uid) { ' (já desfeita)' })"
  }
  $fixas
}

function ConvertTo-MomentoPW([string]$Texto, [datetime]$Agora = (Get-Date)) {
  # Aceita: hoje, ontem, 25/12, 25/12/2026, com hora opcional (14:30 ou 14h30). Inválido ou futuro devolve $null.
  $t = $Texto.Trim().ToLower() -replace '\s+(às|as)\s+', ' '
  if ($t -notmatch '^(hoje|ontem|(\d{1,2})[/\-.](\d{1,2})(?:[/\-.](\d{4}|\d{2}))?)(?:\s+(\d{1,2})(?:[:h](\d{2})?)?)?$') { return $null }
  $m = $Matches
  try {
    if ($m[1] -eq 'hoje') { $d = $Agora.Date } elseif ($m[1] -eq 'ontem') { $d = $Agora.Date.AddDays(-1) }
    else {
      $ano = if ($m[4]) { $a = [int]$m[4]; if ($a -lt 100) { 2000 + $a } else { $a } } else { $Agora.Year }
      $d = New-Object datetime $ano, ([int]$m[3]), ([int]$m[2])
      if (-not $m[4] -and $d -gt $Agora) { $d = $d.AddYears(-1) }
    }
    if ($m[5]) {
      $h = [int]$m[5]; $mi = if ($m[6]) { [int]$m[6] } else { 0 }
      if ($h -gt 23 -or $mi -gt 59) { return $null }
      $d = $d.AddHours($h).AddMinutes($mi)
    }
  } catch { return $null }
  if ($d -gt $Agora) { return $null }
  [pscustomobject]@{ Quando = $d; SoData = -not $m[5] }
}

function Get-UltimaAmeacaPW($Diario) {
  # Data da última ameaça que o Defender tratou, pelo histórico dele e pelo diário do pack. $null se não há registro.
  $datas = @()
  try { foreach ($x in @(Get-MpThreatDetection -ErrorAction Stop)) { $datas += @($x.InitialDetectionTime, $x.LastThreatStatusChangeTime | Where-Object { $_ -is [datetime] }) } }
  catch { Write-LogPW "Histórico do Defender não lido: $($_.Exception.Message)" }
  foreach ($x in @($Diario | Where-Object { $_.acao -eq 'ameaca' })) { try { $datas += [datetime]$x.data } catch { Write-LogPW 'Data de ameaça ilegível no diário.' } }
  $datas | Sort-Object -Descending | Select-Object -First 1
}

function Show-AvisoAmeacaPW($Ameaca) {
  if ($Ameaca) { Write-ParagrafoPW "O Defender encontrou uma ameaça em $($Ameaca.ToString('dd/MM/yyyy HH:mm')). Um ponto anterior a isso pode trazer o vírus de volta." 'Atencao' }
}

function Get-RecomendadoPW($Pontos, $Momento, $Ameaca) {
  # O mais novo antes do problema: volta o suficiente e perde o mínimo. Ponto anterior à limpeza de um vírus fica fora.
  $Pontos | Where-Object { $_.Data -lt $Momento.Quando -and (-not $Ameaca -or $_.Data -gt $Ameaca) } | Sort-Object Data, Numero -Descending | Select-Object -First 1
}

function Show-PontoPW($Ponto, $Diario) {
  Write-PW "  $($Ponto.Data.ToString('dd/MM/yyyy HH:mm'))  " 'Destaque' -MesmaLinha
  Write-PW $(if ($Ponto.Nome.Length -gt 55) { $Ponto.Nome.Substring(0, 52) + '...' } else { $Ponto.Nome })
  Write-CampoPW 'Origem' (Get-OrigemPontoPW $Ponto)
  $i = 0
  foreach ($l in @(Get-MudancasPontoPW $Ponto $Diario)) { Write-CampoPW $(if ($i -eq 0) { 'Depois dele' } else { '' }) $l; $i++ }
}

function Show-AvisosRestaurarPW {
  Write-PW ''
  Write-PW '  Antes de restaurar' 'Atencao'
  Write-ParagrafoPW 'Programas, drivers e atualizações instalados depois do ponto podem sumir. Seus documentos, fotos e downloads ficam.' 'Texto' 4
  Write-ParagrafoPW 'Se o disco usa BitLocker, tenha a chave de recuperação à mão. Ela fica na sua conta Microsoft.' 'Texto' 4
  Write-ParagrafoPW 'Não desligue o PC no meio. Em notebook, ligue o carregador.' 'Texto' 4
  Write-ParagrafoPW 'Quando o PC voltar, abra este script mais uma vez. Ele devolve um ajuste do Windows que o ponto guardou.' 'Texto' 4
}

function Invoke-ListarPW {
  $p = @(Get-ListaPontosPW); $d = @(Get-DiarioPW); $v = Get-UltimaAmeacaPW $d
  $pag = 0
  while ($true) {
    Show-TopoPW 3
    if (-not $p.Count) {
      Write-ParagrafoPW 'Este PC não tem nenhum ponto de restauração. Volte e escolha "Criar um ponto agora".' 'Atencao'
      Wait-EnterPW; return
    }
    $total = [math]::Ceiling($p.Count / 5)
    Write-PW "  $(Get-QtdPW $p.Count 'ponto' 'pontos'), do mais novo ao mais antigo. Página $($pag + 1) de $total." 'Fraco'
    Show-AvisoAmeacaPW $v
    Write-PW ''
    foreach ($x in ($p | Select-Object -Skip ($pag * 5) -First 5)) { Show-PontoPW $x $d; Write-PW '' }
    if ($total -eq 1) { Wait-EnterPW; return }
    if ((Read-RespostaPW 'Enter para a próxima página, 0 para voltar:') -in '0', 'v', 'voltar') { return }
    $pag = ($pag + 1) % $total
  }
}

function Invoke-RecomendarPW {
  $p = @(Get-ListaPontosPW)
  Show-TopoPW 3
  while ($true) {
    Write-ParagrafoPW 'Quando o problema começou? O melhor ponto é o último antes disso.'
    Write-ParagrafoPW 'Exemplos: hoje, ontem, 25/12, 25/12 14:30. Se não lembra, digite n. 0 volta.' 'Fraco'
    $r = Read-RespostaPW 'Quando:'
    if ($r -in '0', 'v', 'voltar') { return }
    if ($r -match '^(n|nao|não)( sei| lembro)?$') {
      Write-ParagrafoPW 'Sem a data eu não recomendo nenhum, porque seria chute. Veja a lista e compare com o dia em que o PC ainda estava bom.' 'Atencao'
      Wait-EnterPW; return
    }
    $m = ConvertTo-MomentoPW $r
    if ($m) { break }
    # O aviso fica na tela junto com a nova pergunta. Some só quando a pessoa responde.
    Show-TopoPW 3; Write-PW '  Não entendi a data, ou ela está no futuro.' 'Atencao'; Write-PW ''
  }
  $d = @(Get-DiarioPW); $v = Get-UltimaAmeacaPW $d
  $x = Get-RecomendadoPW $p $m $v
  Write-PW ''
  if (-not $x -and (Get-RecomendadoPW $p $m)) {
    Show-AvisoAmeacaPW $v
    Write-ParagrafoPW 'Todos os pontos de antes do problema são mais antigos que essa ameaça, então não recomendo nenhum. Eles continuam na lista, e a escolha é sua.'
    Write-ParagrafoPW 'Se restaurar um deles, rode a verificação completa do antivírus logo depois.' 'Fraco'
    Wait-EnterPW; return
  }
  if (-not $x) { Write-ParagrafoPW 'Não existe ponto anterior a essa data. Restaurar para um ponto mais novo não resolveria o problema.' 'Atencao'; Wait-EnterPW; return }
  Write-PW '  Recomendado' 'Bom'
  Show-PontoPW $x $d
  if ($m.SoData -and @($p | Where-Object { $_.Data.Date -eq $m.Quando.Date }).Count) {
    Write-PW ''; Write-ParagrafoPW 'Há pontos criados no mesmo dia do problema. Se você lembra a hora, tente de novo com ela.' 'Fraco'
  }
  Write-PW ''
  Write-ParagrafoPW 'Para usar, volte ao menu, abra a Restauração do Sistema e escolha o ponto com essa data e esse nome.'
  Wait-EnterPW
}

function Invoke-CriarPW {
  Show-TopoPW 3
  Show-OpcaoPW ([pscustomobject]@{ Titulo = 'Criar um ponto agora'; Faz = 'Pede ao Windows para guardar o estado atual do sistema e confere se o ponto apareceu na lista.'; Impacto = 'Leva até alguns minutos e usa espaço já reservado no disco.'; Pros = 'Você ganha um caminho de volta antes de mexer em algo.'; Contras = 'Se o espaço reservado encher, o Windows apaga os pontos mais antigos. O ponto não guarda fotos nem documentos.'; Risco = 'Baixo.'; Volta = 'Não precisa. O ponto não muda o funcionamento do PC.' })
  if (-not (Read-SimNaoPW 'Criar o ponto?')) { return }
  if (Request-PontoPW 'criado por você') { Write-ParagrafoPW 'Pronto. Agora você tem para onde voltar.' }
  Wait-EnterPW
}

function Invoke-RestaurarPW {
  Show-TopoPW 3
  Write-ParagrafoPW 'Vou abrir a Restauração do Sistema do próprio Windows. Quem escolhe o ponto e confirma é você.'
  Show-AvisosRestaurarPW
  Write-PW ''
  Show-AvisoAmeacaPW (Get-UltimaAmeacaPW @(Get-DiarioPW))
  Write-ParagrafoPW 'Se o ponto não aparecer, marque "Mostrar mais pontos de restauração" na janela.' 'Fraco'
  if (-not (Read-SimNaoPW 'Abrir agora?')) { return }
  Start-Process (Join-Path $PW.Sis 'rstrui.exe')
  Wait-EnterPW
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Initialize-TelaPW @('Conferir o Windows', 'Escolher', 'Executar')
  Show-TopoPW 1
  if (-not (Test-AdminPW)) { Show-FalhaPW 'Falta a permissão de administrador.' 'Sem ela o Windows não mostra os pontos de restauração.' 'Abra pelo arquivo .bat e aceite o aviso do Windows.'; Wait-EnterPW 'Enter para fechar'; return }
  $s = Get-SistemaPW
  $motivos = @(Test-ConferenciaPW $s (Read-ColetaPW $Pasta))
  if ($motivos.Count) { Show-FalhaPW 'Parei na conferência.' ($motivos -join ' ') ''; Wait-EnterPW 'Enter para fechar'; return }
  try {
    Initialize-PastaSeguraPW
    $PW.Log = Join-Path $PW.PastaSegura 'pack.log'
    Restore-FrequenciaPW
  } catch { Show-FalhaPW 'Parei antes de começar.' $_.Exception.Message ''; Wait-EnterPW 'Enter para fechar'; return }
  Write-LogPW "Início. $(Get-NomeWindowsPW $s)"
  while ($true) {
    Show-TopoPW 2
    Write-PW "  $(Get-NomeWindowsPW $s)" 'Fraco'
    Write-PW ''
    Write-PW "   1  Criar um ponto agora"
    Write-PW '   2  Ver todos os pontos'
    Write-PW '   3  Descobrir qual ponto usar'
    Write-PW "   4  Desfazer algo que o pack mudou"
    Write-PW '   5  Abrir a Restauração do Sistema'
    Write-PW '   0  Sair'
    $r = Read-RespostaPW 'Número:'
    try {
      switch ($r) {
        '1' { Invoke-CriarPW }
        '2' { Invoke-ListarPW }
        '3' { Invoke-RecomendarPW }
        '4' { Invoke-DesfazerPW $Sid }
        '5' { Invoke-RestaurarPW }
      }
    } catch { Show-FalhaPW 'Algo deu errado nesta opção.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
    if ($r -in '0', 's', 'sair') { Write-PW ''; Write-PW '  Até mais. Pode fechar a janela.' 'Bom'; return }
  }
}
