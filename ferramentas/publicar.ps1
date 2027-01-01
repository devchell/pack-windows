<#
Publica a versão que está em src\versoes.json: release assinada no GitHub e card do Discord.
Antes: escreva docs\dev\notas-VERSAO.md, faça o commit e o push.
Uso: powershell -NoProfile -ExecutionPolicy Bypass -File ferramentas\publicar.ps1
Rodar outra vez é seguro. Se a release já existe, ele só refaz o card com o .exe publicado.
O card usa o script cujo caminho está em docs\dev\discord.txt. Sem esse arquivo, o Discord é pulado.
#>
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
Set-Location $raiz
. (Join-Path $PSScriptRoot 'chave.ps1')
function Rodar([scriptblock]$Comando) { & $Comando; if ($LASTEXITCODE) { throw "Falhou: $Comando" } }

$repo = 'devchell/pack-windows'
$versao = (Get-Content (Join-Path $raiz 'src\versoes.json') -Raw | ConvertFrom-Json).versao
$notas = Join-Path $raiz "docs\dev\notas-$versao.md"
$arquivoChave = Join-Path $raiz 'src\app\chave-publica.xml'
$saida = Join-Path $raiz 'dist\final'
$exe = Join-Path $saida 'PackWindows.exe'

if (-not (Test-Path $arquivoChave)) { throw 'Falta a chave. Rode antes: ferramentas\nova-chave.ps1' }
if (-not (Test-Path $notas)) { throw "Falta $notas." }
if (git status --porcelain) { throw 'Há mudanças sem commit. Faça o commit e o push antes.' }
Rodar { git fetch --quiet origin }
$commit = git rev-parse HEAD
if ($commit -ne (git rev-parse origin/main)) { throw 'O commit daqui não é o que está no GitHub. Faça o push (ou o pull) antes.' }
$release = @(Rodar { gh release list --repo $repo --limit 100 --json 'tagName,isDraft' } | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.tagName -eq "v$versao" }
if ($release.isDraft) { throw "Há um rascunho da v$versao no GitHub. Apague o rascunho e rode outra vez." }

if (-not $release) {
  $publica = [IO.File]::ReadAllText($arquivoChave)
  $certificado = Find-ChavePW $publica
  Write-Host "Vai publicar a versão $versao no GitHub e no Discord."
  if ((Read-Host 'Digite sim para continuar') -ne 'sim') { throw 'Cancelado. Nada foi publicado.' }

  & (Join-Path $raiz 'build-exe.ps1') -Saida $saida
  $feita = [Reflection.AssemblyName]::GetAssemblyName($exe).Version.ToString(3)
  if ($feita -ne $versao) { throw "O .exe saiu como $feita, mas src\versoes.json diz $versao. Ajuste src\app\App.cs e src\app\app.manifest." }

  # Assina e confere com o mesmo código que o programa usa para aceitar a atualização.
  $bytes = [IO.File]::ReadAllBytes($exe)
  $assinatura = Get-AssinaturaPW $certificado $bytes
  Add-Type -Path (Join-Path $raiz 'src\app\Atualizacao.cs') -ReferencedAssemblies 'System.Web.Extensions'
  if (-not [Atualizacao]::Assinado($bytes, $assinatura, $publica)) { throw 'A assinatura não confere. Nada foi publicado.' }
  [IO.File]::WriteAllBytes("$exe.sig", $assinatura)

  $sha = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
  $corpo = Join-Path $saida "notas-$versao.md"
  [IO.File]::WriteAllText($corpo, [IO.File]::ReadAllText($notas).TrimEnd() + "`n`nSHA256: ``$sha```n")
  Rodar { gh release create "v$versao" $exe "$exe.sig" --repo $repo --target $commit --title "Pack Windows $versao" --notes-file $corpo }
} else {
  Write-Host "A v$versao já está no GitHub. Vou só atualizar o card."
  [void](New-Item -ItemType Directory -Path $saida -Force)
  Rodar { gh release download "v$versao" --repo $repo --pattern PackWindows.exe --dir $saida --clobber }
}

$local = Join-Path $raiz 'docs\dev\discord.txt'
if (Test-Path $local) {
  $script = (Get-Content $local -Raw -Encoding UTF8).Trim()
  $python = Join-Path (Split-Path (Split-Path $script)) '.venv\Scripts\python.exe'
  if (-not (Test-Path $python)) { $python = 'python' }
  Rodar { & $python $script --atualizar $versao }
} else {
  Write-Host 'Discord pulado: falta docs\dev\discord.txt.'
}
Write-Host "Versão $versao publicada." -ForegroundColor Green
