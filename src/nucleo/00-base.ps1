if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
  Write-Host ''
  Write-Host '  Este Windows limita o PowerShell (Constrained Language Mode).'
  Write-Host '  Nada foi alterado. Se o PC é da escola ou da empresa, fale com o suporte de TI.'
  [void](Read-Host '  Enter para fechar')
  return
}
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Só módulos do próprio Windows. Um módulo falso na pasta do usuário não entra aqui.
$env:PSModulePath = Join-Path $PSHOME 'Modules'

$script:PW = @{
  Nome          = '@@NOME@@'
  Titulo        = '@@TITULO@@'
  Versao        = '@@VERSAO@@'
  Alvo          = '@@ALVO@@'
  PastaUsuario  = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'PackWindows'
  PastaSegura   = Join-Path ([Environment]::GetFolderPath('CommonApplicationData')) 'PackWindows'
  Sis           = [Environment]::SystemDirectory
  DonosAceitos  = @('S-1-5-32-544', 'S-1-5-18')
  Entradas      = $null   # fila de respostas, usada só nos testes
  Vt            = $false
  Etapa         = 0
  Etapas        = @()
  Log           = $null
  Catalogo      = @{}
  Grupos        = @{}
  PastaRelatorios = $null
}

function Get-RegistroPW([string]$Caminho, [string]$Nome) {
  # Devolve sempre um objeto. Existe=$false quando a chave ou o valor não existe.
  $r = [pscustomobject]@{ Existe = $false; Valor = $null; Tipo = $null }
  $k = $null
  try { $k = Get-Item -LiteralPath $Caminho -ErrorAction Stop }
  catch [Management.Automation.ItemNotFoundException] { return $r }
  try {
    if ($k.GetValueNames() -contains $Nome) {
      $r.Existe = $true
      $r.Valor = $k.GetValue($Nome, $null, 'DoNotExpandEnvironmentNames')
      $r.Tipo = "$($k.GetValueKind($Nome))"
    }
  } finally { $k.Close() }
  $r
}

function Write-LogPW([string]$Texto) {
  # A janela do Pack Windows define $RegistroPW; no console ela não existe.
  if (Test-Path variable:RegistroPW) { try { $RegistroPW.Programa("$($PW.Nome): $Texto") } catch { } }
  if (-not $PW.Log) { return }
  try { [IO.File]::AppendAllText($PW.Log, "$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')  $Texto`r`n", (New-Object Text.UTF8Encoding $false)) } catch { }
}
