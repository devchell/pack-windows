<#
Compila o programa do Pack Windows com o csc.exe que vem no Windows.
Uso: powershell -NoProfile -ExecutionPolicy Bypass -File build-exe.ps1
-SemAdmin gera uma cópia que não pede administrador, só para testar a janela.
#>
param([string]$Saida = (Join-Path $PSScriptRoot 'dist\app'), [switch]$SemAdmin)
$ErrorActionPreference = 'Stop'
$fw = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$sma = [System.Management.Automation.PowerShell].Assembly.Location
$app = Join-Path $PSScriptRoot 'src\app'
[void](New-Item -ItemType Directory -Path $Saida -Force)
$manifesto = Join-Path $app 'app.manifest'
if ($SemAdmin) {
  $copia = Join-Path $Saida 'sem-admin.manifest'
  (Get-Content $manifesto -Raw).Replace('requireAdministrator', 'asInvoker') | Set-Content $copia -Encoding UTF8
  $manifesto = $copia
}
$exe = Join-Path $Saida 'PackWindows.exe'
$recursos = @("/resource:$(Join-Path $app 'App.xaml'),App.xaml", "/resource:$(Join-Path $app 'leitura.ps1'),leitura.ps1")
foreach ($n in Get-ChildItem (Join-Path $PSScriptRoot 'src\nucleo\*.ps1')) { $recursos += "/resource:$($n.FullName),$($n.Name)" }
$recursos += "/resource:$(Join-Path $app 'ponte.ps1'),ponte.ps1"
$recursos += "/resource:$(Join-Path $app 'idioma-en.txt'),idioma-en.txt"
foreach ($c in 'Diagnostico','Reparo-do-Windows','Limpeza','Seguranca','Rede','Processos-e-Boot','FPS','Debloat') { $recursos += "/resource:$(Join-Path $PSScriptRoot "src\scripts\$c\principal.ps1"),$c.ps1" }
# Sem a chave pública o programa compila, mas não procura versão nova.
$chave = Join-Path $app 'chave-publica.xml'
if (Test-Path $chave) { $recursos += "/resource:$chave,chave-publica.xml" }
$refs = "$sma","$fw\System.Xaml.dll","$fw\System.Web.Extensions.dll","$fw\WPF\PresentationFramework.dll","$fw\WPF\PresentationCore.dll","$fw\WPF\WindowsBase.dll","$fw\System.Windows.Forms.dll","$fw\System.IO.Compression.dll" | ForEach-Object { "/r:$_" }
$fontes = 'App.cs','Paginas.cs','Motor.cs','Icones.cs','Animar.cs','Efeitos.cs','Categoria.cs','Cartoes.cs','Registro.cs','Atividade.cs','Config.cs','Atualizacao.cs','Idioma.cs' | ForEach-Object { Join-Path $app $_ }
& "$fw\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /codepage:65001 /warnaserror+ "/out:$exe" "/win32manifest:$manifesto" "/win32icon:$(Join-Path $app 'icone.ico')" $recursos $refs $fontes
if ($LASTEXITCODE) { throw "O csc falhou com o código $LASTEXITCODE." }
'{0}  {1:N0} KB  {2}' -f (Get-FileHash $exe).Hash.Substring(0, 16), ((Get-Item $exe).Length / 1KB), $exe
