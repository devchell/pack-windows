# Liga os scripts do pack à janela do programa. É carregado depois do script da
# categoria, então as funções daqui substituem as do console.
function Initialize-TelaPW([string[]]$Etapas) { $PW.Etapas = $Etapas; $PW.Vt = $false }

function Write-PW([string]$Texto = '', [string]$Cor = 'Texto', [switch]$MesmaLinha) {
  $PackHost.Escrever($Texto, $Cor, [bool]$MesmaLinha)
}

function Show-TopoPW([int]$Etapa = $PW.Etapa) {
  $PW.Etapa = $Etapa
  $nome = if ($PW.Etapas.Count -and $Etapa -ge 1) { $PW.Etapas[$Etapa - 1] } else { '' }
  $PackHost.Topo($Etapa, @($PW.Etapas).Count, "$nome")
}

function Read-RespostaPW([string]$Pergunta) { ([string]$PackHost.Perguntar($Pergunta)).Trim() }
function Read-SimNaoPW([string]$Pergunta) { $PackHost.SimNao($Pergunta) }
function Wait-EnterPW([string]$Texto = 'Enter para voltar') { $PackHost.Esperar($Texto) }

function Write-AndamentoPW([int]$Feitos, [int]$Total, [string]$Texto, [string]$Rotulo = 'Teste') {
  $PackHost.Andamento($Feitos, $Total, "$Rotulo $Feitos de $Total. $Texto")
}

function Show-EsperaPW([string]$Texto, [Diagnostics.Stopwatch]$Relogio, [int]$Pct = -1) {
  $tempo = '{0:00}:{1:00}' -f [math]::Floor($Relogio.Elapsed.TotalMinutes), $Relogio.Elapsed.Seconds
  $PackHost.Andamento($Pct, 100, "$Texto  $tempo")
}

function Test-TeclaPararPW { $PackHost.Parar() }
function Get-ComoPararPW { 'Clique em Parar' }
function Get-ComoAbrirPW { 'Feche o Pack Windows, abra de novo e aceite o aviso do Windows.' }

function Set-AjudaPW([int]$Numero, $Opcao) {
  $PackHost.Dica("$Numero", "O que faz: $($Opcao.Faz)`nImpacto: $($Opcao.Impacto)`nPrós: $($Opcao.Pros)`nContras: $($Opcao.Contras)`nRisco: $($Opcao.Risco)`nTem volta? $($Opcao.Volta)")
}

# No programa, fichas, resultados e campos viram cartões, e o texto quebra sozinho.
function Write-ParagrafoPW([string]$Texto, [string]$Cor = 'Texto', [int]$Recuo = 2) {
  Write-PW ((' ' * $Recuo) + $Texto) $Cor
}
function Write-CampoPW([string]$Rotulo, [string]$Texto, [string]$Cor = 'Texto', [int]$Recuo = 4) {
  $PackHost.Campo($Rotulo, $Texto, $Cor)
}
function Show-OpcaoPW($Opcao) {
  $PackHost.Ficha("$($Opcao.Titulo)", "$($Opcao.Faz)", "$($Opcao.Pros)", "$($Opcao.Contras)",
    "$($Opcao.Impacto)", "$($Opcao.Risco)", "$($Opcao.Volta)")
}
function Show-AchadosPW($Achados) {
  foreach ($a in (Get-OrdemPW $Achados)) {
    $PackHost.Achado([int]$a.Nivel, "$($a.Titulo)", "$($a.Fazer)", [string[]]@($a.Detalhes | Where-Object { $_ }))
  }
}

# No programa, o conserto é outra página, e não outra janela.
function Start-ConsertoPW($Conserto) {
  Show-TopoPW 4
  Write-PW "  $($Conserto.Menu)" 'Destaque'; Write-PW ''
  Write-PW '  Na outra página:'
  foreach ($p in $Conserto.Passos) { Write-ParagrafoPW $p 'Texto' 4 }
  Write-PW ''
  if (Read-SimNaoPW 'Abrir agora?') { $PackHost.Abrir($Conserto.Pasta) }
}

function Start-CategoriaPW([string]$Nome) {
  $s = Get-SistemaPW
  $pasta = Join-Path $env:LOCALAPPDATA "PackWindows\$Nome"
  $null = New-Item -ItemType Directory -Force -Path $pasta
  [IO.File]::WriteAllLines((Join-Path $pasta 'sistema.ini'), [string[]]@("versao=$($PW.Versao)", "build=$($s.Build)", "alvo=$($s.Alvo)"))
  # A conta de quem está usando a área de trabalho, que pode não ser a do administrador.
  $sid = $null
  try {
    $sessao = (Get-Process -Id $PID).SessionId
    $p = Get-CimInstance Win32_Process -Filter "Name='explorer.exe' AND SessionId=$sessao" -ErrorAction Stop | Select-Object -First 1
    if ($p) { $sid = (Invoke-CimMethod -InputObject $p -MethodName GetOwnerSid -ErrorAction Stop).Sid }
  } catch { }
  if (-not $sid) { $sid = Get-SidPW }
  Invoke-PrincipalPW -Pasta $pasta -Sid $sid
}

function Set-JuntaPW([string[]]$Numeros) { $PackHost.Junta(($Numeros -join ',')) }
function Request-ReinicioPW { $PackHost.PrecisaReiniciar() }
