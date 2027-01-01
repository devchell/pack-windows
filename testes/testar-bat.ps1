<#
Roda os .bat de verdade, sem administrador, em pastas com nomes difíceis.
Uso: powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar-bat.ps1
Não usa os seus dados: LOCALAPPDATA aponta para uma pasta temporária.
#>
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
$tmp = Join-Path ([IO.Path]::GetTempPath()) "pw-bat-$PID"
# Com a saída redirecionada, o PowerShell escreve na codificação do console.
$oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
$ok = 0; $falhas = @()
function Confere($Nome, [bool]$Certo, $Saida) { if ($Certo) { $script:ok++ } else { $script:falhas += "$Nome`n$Saida" } }
function Invoke-Bat([string]$Bat, [string]$Entrada, [hashtable]$Amb = @{}) {
  $i = New-Object Diagnostics.ProcessStartInfo "$env:SystemRoot\System32\cmd.exe", "/d /s /c `"`"$Bat`"`""
  $i.UseShellExecute = $false; $i.CreateNoWindow = $true
  $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true
  $i.StandardOutputEncoding = $oem
  $i.EnvironmentVariables['LOCALAPPDATA'] = Join-Path $tmp 'dados'
  foreach ($k in $Amb.Keys) { $i.EnvironmentVariables[$k] = $Amb[$k] }
  $p = [Diagnostics.Process]::Start($i)
  $s = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
  $p.StandardInput.Write($Entrada); $p.StandardInput.Close()
  if (-not $p.WaitForExit(60000)) { & "$env:SystemRoot\System32\taskkill.exe" /T /F /PID $p.Id | Out-Null; return [pscustomobject]@{ Cod = -99; Txt = 'passou de 60 s' } }
  [pscustomobject]@{ Cod = $p.ExitCode; Txt = $s.Result + $e.Result }
}
try {
  [void](New-Item -ItemType Directory (Join-Path $tmp 'dados') -Force)
  $dist = Join-Path $tmp 'dist'; & (Join-Path $raiz 'build.ps1') -Saida $dist | Out-Null
  foreach ($nome in 'simples', 'Pasta do João & Cia', "O'Brien (1) 100% [novo] ^x!") {
    $d = Join-Path $tmp $nome
    Copy-Item -LiteralPath (Join-Path $dist 'Diagnostico') $d -Recurse
    $r = Invoke-Bat (Join-Path $d 'Diagnostico.bat') "0`r`n"
    Confere "Diagnóstico abre e fecha em: $nome" ($r.Cod -eq 0 -and $r.Txt -match 'Analisar tudo' -and $r.Txt -match 'Pode fechar a janela') "$($r.Cod) $($r.Txt)"
    $d2 = "$d P"
    Copy-Item -LiteralPath (Join-Path $dist 'Ponto-de-Restauracao') $d2 -Recurse
    $r = Invoke-Bat (Join-Path $d2 'Ponto-de-Restauracao.bat') '' @{ PW_SO_MOSTRAR = '1' }
    $cmd = ($r.Txt -split "`r?`n" | Where-Object { $_ -like 'try {*' }) -join ''
    $erros = $null; [void][Management.Automation.Language.Parser]::ParseInput($cmd, [ref]$null, [ref]$erros)
    Confere "Comando de administrador é válido em: $nome" ($r.Cod -eq 0 -and $cmd -and -not $erros -and $cmd -notmatch '"') "$($r.Cod) $($r.Txt)"
    # O mesmo comando, sem elevar, tem de chegar na tela que pede administrador.
    $i = New-Object Diagnostics.ProcessStartInfo "$PSHOME\powershell.exe", "-NoProfile -Command `"$cmd`""
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.StandardOutputEncoding = $oem
    $i.EnvironmentVariables['LOCALAPPDATA'] = Join-Path $tmp 'dados'
    $p = [Diagnostics.Process]::Start($i); $s = $p.StandardOutput.ReadToEndAsync(); $p.StandardInput.Write("`r`n"); $p.StandardInput.Close(); [void]$p.WaitForExit(30000)
    Confere "Comando de administrador roda em: $nome" ($s.Result -match 'Falta a permissão de administrador') $s.Result
  }
  $d = Join-Path $tmp 'simples'
  $r = Invoke-Bat (Join-Path $d 'Diagnostico.bat') "2`r`n?2`r`n`r`n2,4`r`n0`r`n1`r`n0`r`n0`r`n"
  Confere 'Menu inteiro' ($r.Cod -eq 0 -and $r.Txt -match 'Abrir o relatório completo' -and $r.Txt -match 'Pode fechar a janela' -and $r.Txt -notmatch 'FALHOU-TESTE') "$($r.Cod) $($r.Txt)"
  # Aberto pelo PowerShell 7, o .bat herda a lista de módulos dele. Aqui um módulo falso faz esse papel.
  $falso = Join-Path $tmp 'modulos'; $m = Join-Path $falso 'Microsoft.PowerShell.Security'
  [void](New-Item -ItemType Directory $m -Force)
  [IO.File]::WriteAllText((Join-Path $m 'Microsoft.PowerShell.Security.psm1'), "function Get-ExecutionPolicy { 'AllSigned' }")
  $listas = @{ 'módulo falso' = "$falso;$env:PSModulePath" }
  $ps7 = Get-Command pwsh.exe -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($ps7) { $listas['PowerShell 7 real'] = (& $ps7.Source -NoProfile -Command '$env:PSModulePath') }
  foreach ($k in $listas.Keys) {
    $amb = @{ PSModulePath = $listas[$k]; PW_SO_MOSTRAR = '1' }
    $r7 = Invoke-Bat (Join-Path $d 'Diagnostico.bat') "0`r`n" $amb
    Confere "Diagnóstico abre com a lista de módulos de: $k" ($r7.Cod -eq 0 -and $r7.Txt -match 'Analisar tudo') "$($r7.Cod) $($r7.Txt)"
    $r7 = Invoke-Bat (Join-Path "$d P" 'Ponto-de-Restauracao.bat') "`r`n" $amb
    Confere "Ponto de Restauração abre com a lista de módulos de: $k" ($r7.Cod -eq 0 -and $r7.Txt -match 'try \{') "$($r7.Cod) $($r7.Txt)"
    # A janela de administrador pode herdar a mesma lista.
    $cmd = ($r7.Txt -split "`r?`n" | Where-Object { $_ -like 'try {*' }) -join ''
    $i = New-Object Diagnostics.ProcessStartInfo "$PSHOME\powershell.exe", "-NoProfile -Command `"$cmd`""
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.StandardOutputEncoding = $oem
    $i.EnvironmentVariables['LOCALAPPDATA'] = Join-Path $tmp 'dados'; $i.EnvironmentVariables['PSModulePath'] = $listas[$k]
    $p = [Diagnostics.Process]::Start($i); $s = $p.StandardOutput.ReadToEndAsync(); $p.StandardInput.Write("`r`n"); $p.StandardInput.Close(); [void]$p.WaitForExit(30000)
    Confere "Comando de administrador roda com a lista de módulos de: $k" ($s.Result -match 'Falta a permissão de administrador') $s.Result
  }
  foreach ($n in 'Limpeza', 'Reparo-do-Windows') {
    $dn = Join-Path $tmp "O'Brien & $n"; Copy-Item -LiteralPath (Join-Path $dist $n) $dn -Recurse
    $rn = Invoke-Bat (Join-Path $dn "$n.bat") "`r`n" @{ PSModulePath = "$falso;$env:PSModulePath"; PW_SO_MOSTRAR = '1' }
    $cmd = ($rn.Txt -split "`r?`n" | Where-Object { $_ -like 'try {*' }) -join ''
    $i = New-Object Diagnostics.ProcessStartInfo "$PSHOME\powershell.exe", "-NoProfile -Command `"$cmd`""
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.StandardOutputEncoding = $oem
    $i.EnvironmentVariables['LOCALAPPDATA'] = Join-Path $tmp 'dados'; $i.EnvironmentVariables['PSModulePath'] = "$falso;$env:PSModulePath"
    $p = [Diagnostics.Process]::Start($i); $s = $p.StandardOutput.ReadToEndAsync(); $p.StandardInput.Write("`r`n"); $p.StandardInput.Close(); [void]$p.WaitForExit(30000)
    Confere "$n abre e pede administrador" ($rn.Cod -eq 0 -and $s.Result -match 'Falta a permissão de administrador') "$($rn.Txt) $($s.Result)"
  }
  $longas = @($r.Txt -split "`r?`n" | Where-Object { ($_ -split "`r")[-1].Length -gt 79 })
  Confere 'Nenhuma linha passa da janela' (-not $longas.Count) ($longas -join "`n")
  $rel = @(Get-ChildItem (Join-Path $tmp 'dados\PackWindows\relatorios') -Filter *.txt)
  Confere 'Relatórios salvos' ($rel.Count -ge 1) "$($rel.Count)"
  $ps = Join-Path $d 'Diagnostico_win11.ps1'
  if ([Environment]::OSVersion.Version.Build -lt 22000) { $ps = Join-Path $d 'Diagnostico_win10.ps1' }
  $b = [IO.File]::ReadAllBytes($ps); $orig = $b.Clone(); $b[-3] = $b[-3] -bxor 1; [IO.File]::WriteAllBytes($ps, $b)
  $r = Invoke-Bat (Join-Path $d 'Diagnostico.bat') "`r`n"
  Confere 'Arquivo trocado, mesmo tamanho' ($r.Cod -eq 1 -and $r.Txt -match 'mudou ou veio incompleto' -and $r.Txt -notmatch 'Analisar tudo') "$($r.Cod) $($r.Txt)"
  [IO.File]::WriteAllBytes($ps, $orig[0..99])
  $r = Invoke-Bat (Join-Path $d 'Diagnostico.bat') "`r`n"
  Confere 'Arquivo cortado' ($r.Cod -eq 1 -and $r.Txt -match 'mudou ou veio incompleto') "$($r.Cod) $($r.Txt)"
  [IO.File]::Delete($ps)
  $r = Invoke-Bat (Join-Path $d 'Diagnostico.bat') "`r`n"
  Confere 'Arquivo faltando' ($r.Cod -eq 1 -and $r.Txt -match 'Extrair tudo') "$($r.Cod) $($r.Txt)"
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
"Passaram: $ok. Falharam: $($falhas.Count)."
$falhas | ForEach-Object { " - $_" }
if ($falhas) { exit 1 }
