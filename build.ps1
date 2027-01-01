<#
Monta os scripts e os .zip do Pack Windows.
A mesma fonte gera sempre os mesmos bytes: sem data, sem dado deste PC.
Uso: powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
#>
param([string]$Saida = (Join-Path $PSScriptRoot 'dist'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$scripts = @(
  @{ Nome = 'Diagnostico'; Titulo = 'Diagnóstico'; Ascii = 'Diagnostico'; Abrir = 'abrir-comum.txt'; Junto = @('Ponto-de-Restauracao', 'Reparo-do-Windows', 'Limpeza') }
  @{ Nome = 'Ponto-de-Restauracao'; Titulo = 'Ponto de Restauração'; Ascii = 'Ponto de Restauracao'; Abrir = 'abrir-admin.txt'; Junto = @() }
  @{ Nome = 'Limpeza'; Titulo = 'Limpeza'; Ascii = 'Limpeza'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
  @{ Nome = 'Reparo-do-Windows'; Titulo = 'Reparo do Windows'; Ascii = 'Reparo do Windows'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
  @{ Nome = 'Seguranca'; Titulo = 'Segurança'; Ascii = 'Seguranca'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
  @{ Nome = 'Rede'; Titulo = 'Rede'; Ascii = 'Rede'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
  @{ Nome = 'Processos-e-Boot'; Titulo = 'Processos e boot'; Ascii = 'Processos e boot'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
  @{ Nome = 'FPS'; Titulo = 'FPS'; Ascii = 'FPS'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
  @{ Nome = 'Debloat'; Titulo = 'Debloat'; Ascii = 'Debloat'; Abrir = 'abrir-admin.txt'; Junto = @('Ponto-de-Restauracao') }
)
$utf8 = New-Object Text.UTF8Encoding $true
$ler = { param($c) [IO.File]::ReadAllText((Join-Path $PSScriptRoot "src\$c"), $utf8) }
$sha = [Security.Cryptography.SHA256]::Create()
$cfg = ConvertFrom-Json (& $ler 'versoes.json')
if ($cfg.versao -notmatch '^\d+\.\d+\.\d+$') { throw 'Versão inválida em src\versoes.json.' }

$nucleo = (Get-ChildItem (Join-Path $PSScriptRoot 'src\nucleo\*.ps1') | Sort-Object Name | ForEach-Object { & $ler "nucleo\$($_.Name)" }) -join "`n"
foreach ($s in $scripts) {
  $pasta = Join-Path $Saida $s.Nome
  if (Test-Path -LiteralPath $pasta) { Remove-Item -LiteralPath $pasta -Recurse -Force }
  [void](New-Item -ItemType Directory -Path $pasta -Force)
  $bat = & $ler 'lancador\lancador.bat'
  $bat = $bat.Replace('@@ABRIR@@', (& $ler "lancador\$($s.Abrir)").TrimEnd())
  foreach ($alvo in 'win10', 'win11') {
    $t = "# Pack Windows $($cfg.versao): $($s.Titulo) ($alvo). Gerado por build.ps1. Não edite.`nparam([string]`$Pasta, [string]`$Sid)`n" + $nucleo + "`n" + (& $ler "scripts\$($s.Nome)\principal.ps1") + "`nInvoke-PrincipalPW -Pasta `$Pasta -Sid `$Sid`n"
    $t = $t.Replace('@@NOME@@', $s.Nome).Replace('@@TITULO@@', $s.Titulo).Replace('@@VERSAO@@', $cfg.versao).Replace('@@ALVO@@', $alvo)
    # Acento quebrado: acontece se este arquivo perder o BOM.
    if ($t -match "$([char]0xC3)[\u0080-\u00BF]") { throw "$($s.Nome) ${alvo}: acento quebrado. Salve o build.ps1 em UTF-8 com BOM." }
    $erros = $null; [void][Management.Automation.Language.Parser]::ParseInput($t, [ref]$null, [ref]$erros)
    if ($erros) { throw "$($s.Nome) ${alvo}: linha $($erros[0].Extent.StartLineNumber): $($erros[0].Message)" }
    $bytes = $utf8.GetPreamble() + $utf8.GetBytes(($t -replace "`r?`n", "`r`n"))
    [IO.File]::WriteAllBytes((Join-Path $pasta "$($s.Nome)_$alvo.ps1"), $bytes)
    $n = $alvo.Substring(3)
    $bat = $bat.Replace("@@HASH$n@@", [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '')).Replace("@@TAM$n@@", "$($bytes.Length)")
  }
  $bat = $bat.Replace('@@NOME@@', $s.Nome).Replace('@@TITULOASCII@@', $s.Ascii).Replace('@@VERSAO@@', $cfg.versao) -replace "`r?`n", "`r`n"
  if ($bat -match '[^\x00-\x7F]') { throw "O .bat de $($s.Nome) tem acento perto de: $($Matches[0])" }
  if ($bat -match '@@') { throw "Sobrou uma marca no .bat de $($s.Nome)." }
  [IO.File]::WriteAllText((Join-Path $pasta "$($s.Nome).bat"), $bat, [Text.Encoding]::ASCII)
}
$quando = New-Object DateTimeOffset 2026, 1, 1, 0, 0, 0, ([timespan]::Zero)
foreach ($s in $scripts) {
  $zip = Join-Path $Saida "$($s.Nome).zip"
  if ([IO.File]::Exists($zip)) { [IO.File]::Delete($zip) }
  $z = [IO.Compression.ZipFile]::Open($zip, 'Create')
  try {
    foreach ($p in @($s.Nome) + $s.Junto) {
      foreach ($f in (Get-ChildItem -LiteralPath (Join-Path $Saida $p) -File | Sort-Object Name)) {
        $nome = if ($p -eq $s.Nome) { $f.Name } else { "$p/$($f.Name)" }
        $e = $z.CreateEntry($nome, 'Optimal'); $e.LastWriteTime = $quando
        $o = $e.Open(); try { $b = [IO.File]::ReadAllBytes($f.FullName); $o.Write($b, 0, $b.Length) } finally { $o.Close() }
      }
    }
  } finally { $z.Dispose() }
  '{0}  {1}  {2:N0} KB' -f (Get-FileHash -LiteralPath $zip).Hash.Substring(0, 16), "$($s.Nome).zip", ((Get-Item -LiteralPath $zip).Length / 1KB)
}
