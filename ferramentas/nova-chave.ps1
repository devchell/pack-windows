<#
Cria a chave que assina as versões do Pack Windows. Rode UMA vez, no seu PC.
Uso: powershell -NoProfile -ExecutionPolicy Bypass -File ferramentas\nova-chave.ps1
A chave privada fica no Windows deste usuário. Uma cópia com senha vai para %USERPROFILE%\PackWindows-Chave.
A parte pública vai para src\app\chave-publica.xml e entra no programa.
#>
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'chave.ps1')
$publica = Join-Path (Split-Path $PSScriptRoot) 'src\app\chave-publica.xml'
if (Test-Path $publica) { throw "Já existe $publica. Trocar a chave obriga todo mundo a baixar o programa de novo na mão. Se for isso mesmo, apague o arquivo e rode outra vez." }

Write-Host 'Escolha uma senha para a cópia de segurança da chave. Guarde em um gerenciador de senhas.'
$senha = Read-Host 'Senha' -AsSecureString
$de_novo = Read-Host 'Repita a senha' -AsSecureString
$texto = { param($s) (New-Object Net.NetworkCredential('', $s)).Password }
if ((& $texto $senha).Length -lt 8) { throw 'Use pelo menos 8 caracteres. Nada foi criado.' }
if ((& $texto $senha) -cne (& $texto $de_novo)) { throw 'As senhas não são iguais. Nada foi criado.' }

$c = New-SelfSignedCertificate -Type Custom -Subject 'CN=Pack Windows - assinatura' -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 -KeyUsage DigitalSignature -KeyExportPolicy Exportable -CertStoreLocation Cert:\CurrentUser\My -NotAfter (Get-Date).AddYears(30)
$pasta = Join-Path $env:USERPROFILE 'PackWindows-Chave'
[void](New-Item -ItemType Directory -Path $pasta -Force)
# Nome com data: uma cópia antiga nunca é apagada.
$copia = Join-Path $pasta ('copia-da-chave-{0:yyyy-MM-dd-HHmm}.pfx' -f (Get-Date))
[void](Export-PfxCertificate -Cert $c -FilePath $copia -Password $senha)
[IO.File]::WriteAllText($publica, (Get-ChavePublicaPW $c))

Write-Host ''
Write-Host "Chave criada. Cópia de segurança: $copia" -ForegroundColor Green
Write-Host 'Leve essa cópia para um pendrive ou outro disco. Sem ela, se este PC morrer, ninguém mais recebe atualização.'
