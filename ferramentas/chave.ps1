# Funções da chave que assina as versões. Usado por nova-chave.ps1, publicar.ps1 e pelos testes.

# A parte pública, no formato que o programa carrega.
function Get-ChavePublicaPW([Security.Cryptography.X509Certificates.X509Certificate2]$Certificado) {
  $p = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($Certificado).ExportParameters($false)
  "<RSAKeyValue><Modulus>$([Convert]::ToBase64String($p.Modulus))</Modulus><Exponent>$([Convert]::ToBase64String($p.Exponent))</Exponent></RSAKeyValue>"
}

function Get-AssinaturaPW([Security.Cryptography.X509Certificates.X509Certificate2]$Certificado, [byte[]]$Dados) {
  $rsa = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($Certificado)
  , $rsa.SignData($Dados, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
}

# O certificado deste PC que combina com a chave pública do projeto.
function Find-ChavePW([string]$Publica) {
  $c = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.HasPrivateKey -and $_.Subject -eq 'CN=Pack Windows - assinatura' -and (Get-ChavePublicaPW $_) -ceq $Publica } | Select-Object -First 1
  if (-not $c) { throw "Não achei a chave privada neste PC. Importe a cópia .pfx de $env:USERPROFILE\PackWindows-Chave com: Import-PfxCertificate -FilePath 'CAMINHO.pfx' -CertStoreLocation Cert:\CurrentUser\My -Exportable -Password (Read-Host 'Senha' -AsSecureString)" }
  $c
}
