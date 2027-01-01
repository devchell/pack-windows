function Get-SistemaPW {
  # ProductName não entra: no Windows 11 ele ainda diz "Windows 10".
  $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
  $build = 0
  [void][int]::TryParse([string](Get-RegistroPW $cv 'CurrentBuild').Valor, [ref]$build)
  $tipo = [string](Get-RegistroPW $cv 'InstallationType').Valor
  $alvo = if ($tipo -ne 'Client' -or $build -lt 10240) { 'nenhum' } elseif ($build -ge 22000) { 'win11' } else { 'win10' }
  [pscustomobject]@{
    Build      = $build
    Revisao    = (Get-RegistroPW $cv 'UBR').Valor
    Lancamento = [string](Get-RegistroPW $cv 'DisplayVersion').Valor
    Edicao     = [string](Get-RegistroPW $cv 'EditionID').Valor
    Tipo       = $tipo
    Alvo       = $alvo
    ModoSeguro = (Get-RegistroPW 'HKLM:\SYSTEM\CurrentControlSet\Control\SafeBoot\Option' 'OptionValue').Existe
  }
}

function Get-NomeWindowsPW($Sistema) {
  $n = switch ($Sistema.Alvo) { 'win11' { 'Windows 11' } 'win10' { 'Windows 10' } default { 'Windows não atendido' } }
  "$n $($Sistema.Lancamento) (build $($Sistema.Build).$($Sistema.Revisao))"
}

function Read-ColetaPW([string]$Pasta) {
  # Dados que o .bat salvou. São só um palpite: o script confere tudo de novo.
  $r = @{}
  if (-not $Pasta) { return $r }
  $a = Join-Path $Pasta 'sistema.ini'
  if (-not [IO.File]::Exists($a)) { return $r }
  foreach ($l in [IO.File]::ReadAllLines($a)) {
    if ($l -match '^(build|tipo|alvo|versao)=([\w.\-]{1,40})\s*$') { $r[$Matches[1]] = $Matches[2] }
  }
  $r
}

function Test-ConferenciaPW($Sistema, $Coleta) {
  # Devolve a lista de motivos para parar. Lista vazia = segunda conferência passou.
  if ($Sistema.Alvo -eq 'nenhum') { 'Este pack atende só o Windows 10 e o Windows 11 de casa ou trabalho. Windows Server e versões antigas ficam de fora.'; return }
  if ($Sistema.Alvo -ne $PW.Alvo) { "Este arquivo é para outra versão do Windows. O seu PC tem o $(Get-NomeWindowsPW $Sistema)." }
  if ($Coleta.Count -eq 0) { 'Não achei os dados que o arquivo .bat salva. Abra o script pelo .bat, não pelo .ps1.'; return }
  if ($Coleta['build'] -ne "$($Sistema.Build)" -or $Coleta['alvo'] -ne $Sistema.Alvo) { 'O que o .bat leu não bate com o que eu li agora. Abra o .bat de novo.' }
  if ($Coleta['versao'] -ne $PW.Versao) { 'O .bat e o .ps1 são de versões diferentes. Baixe o .zip de novo e extraia em uma pasta nova.' }
}

function Test-AdminPW {
  $i = [Security.Principal.WindowsIdentity]::GetCurrent()
  ([Security.Principal.WindowsPrincipal]$i).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-SidPW { [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }
