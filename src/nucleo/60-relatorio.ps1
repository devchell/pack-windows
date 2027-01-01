$script:Gravidades = @{
  3  = @('GRAVE', 'Ruim')
  2  = @('ATENÇÃO', 'Atencao')
  1  = @('AVISO', 'Texto')
  0  = @('OK', 'Bom')
  -1 = @('NÃO VERIFICADO', 'Fraco')
}

function New-AchadoPW([int]$Nivel, [string]$Codigo, [string]$Titulo, [string]$Fazer = '', [string[]]$Detalhes = @()) {
  # Codigo e Nivel vão no texto para compartilhar. Titulo e Detalhes podem ter nome de programa, então não vão.
  [pscustomobject]@{ Nivel = $Nivel; Codigo = $Codigo; Titulo = $Titulo; Fazer = $Fazer; Detalhes = @($Detalhes | Where-Object { $_ }) }
}

function Get-QtdPW([int]$N, [string]$Um, [string]$Varios) { if ($N -eq 1) { "1 $Um" } else { "$N $Varios" } }

function Get-NumeroPW([double]$N) { $N.ToString('0.#', [Globalization.CultureInfo]::GetCultureInfo('pt-BR')) }

function Get-OrdemPW($Achados) { @($Achados | Sort-Object @{ E = { if ($_.Nivel -lt 0) { 0.5 } else { $_.Nivel } } } -Descending) }

function Show-AchadosPW($Achados) {
  foreach ($a in (Get-OrdemPW $Achados)) {
    $g = $Gravidades[$a.Nivel]
    Write-PW ('  ' + $g[0].PadRight(16)) $g[1] -MesmaLinha
    $linhas = @(Split-LinhaPW $a.Titulo ($Largura - 18))
    Write-PW $linhas[0]
    foreach ($l in ($linhas | Select-Object -Skip 1)) { Write-PW ((' ' * 18) + $l) }
    foreach ($d in $a.Detalhes) { foreach ($l in (Split-LinhaPW $d ($Largura - 20))) { Write-PW ((' ' * 20) + $l) 'Fraco' } }
    if ($a.Fazer) { foreach ($l in (Split-LinhaPW "O que fazer: $($a.Fazer)" ($Largura - 18))) { Write-PW ((' ' * 18) + $l) 'Destaque' } }
  }
}

function ConvertTo-RelatorioPW($Achados, [string]$Windows) {
  "Pack Windows $($PW.Versao): $($PW.Titulo)"
  "Data: $(Get-Date -Format 'dd/MM/yyyy HH:mm')"
  "Windows: $Windows"
  ''
  foreach ($a in (Get-OrdemPW $Achados)) {
    "[$($Gravidades[$a.Nivel][0])] $($a.Titulo)  ($($a.Codigo))"
    foreach ($d in $a.Detalhes) { "    $d" }
    if ($a.Fazer) { "    O que fazer: $($a.Fazer)" }
    ''
  }
}

function ConvertTo-CompartilhavelPW($Achados, [hashtable]$Pc) {
  # Lista fechada de campos. Nome do PC, usuário, programas e modelo do computador ficam de fora.
  "Pack Windows $($PW.Versao): $($PW.Titulo)"
  foreach ($c in 'Windows', 'Processador', 'Vídeo', 'Memória') { if ($Pc[$c]) { "${c}: $($Pc[$c])" } }
  foreach ($a in (Get-OrdemPW $Achados)) { if ($a.Nivel -ne 0) { "$($Gravidades[$a.Nivel][0]): $($a.Codigo)" } }
  if (-not @($Achados | Where-Object { $_.Nivel -ne 0 }).Count) { 'Nada encontrado nestes testes.' }
}

function Save-TextoPW([string]$Caminho, [string[]]$Linhas) {
  # Com BOM: o Bloco de Notas antigo abre os acentos certos.
  [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Caminho))
  [IO.File]::WriteAllLines($Caminho, $Linhas, (New-Object Text.UTF8Encoding $true))
}
