# Testes do atualizador. Sem internet, sem janela e sem tocar no repositório de certificados:
# usa chaves criadas só na memória e executáveis falsos numa pasta temporária.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar-atualizador.ps1
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
$tmp = Join-Path $env:TEMP "PackAtualizador-$PID"
$script:ok = 0; $script:falhas = @()
function Confere([string]$Nome, $Real, $Esperado) {
  if ("$Real" -ceq "$Esperado") { $script:ok++ } else { $script:falhas += "$Nome`n     esperado: $Esperado`n     veio:     $Real" }
}
function ConfereErro([string]$Nome, [scriptblock]$Bloco, [string]$Trecho) {
  $m = '(sem erro)'
  try { [void](& $Bloco) } catch { $m = $_.Exception.Message }
  Confere $Nome $(if ($m -like "*$Trecho*") { 'sim' } else { $m }) 'sim'
}

Add-Type -Path (Join-Path $raiz 'src\app\Atualizacao.cs') -ReferencedAssemblies 'System.Web.Extensions'
. (Join-Path $raiz 'ferramentas\chave.ps1')

function Novo-CertificadoTeste {
  $rsa = New-Object Security.Cryptography.RSACng 3072
  $pedido = New-Object Security.Cryptography.X509Certificates.CertificateRequest('CN=teste', $rsa, [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
  $pedido.CreateSelfSigned([DateTimeOffset]::Now.AddDays(-1), [DateTimeOffset]::Now.AddDays(1))
}
function Novo-Falso([string]$Versao, [string]$Classe) {
  $a = Join-Path $tmp "$Classe.exe"
  Add-Type -OutputAssembly $a -OutputType ConsoleApplication -TypeDefinition "[assembly: System.Reflection.AssemblyVersion(`"$Versao`")] public static class $Classe { public static void Main() { } }"
  , [IO.File]::ReadAllBytes($a)
}
function Novo-Instalado {
  $pasta = Join-Path $tmp ([IO.Path]::GetRandomFileName())
  [void][IO.Directory]::CreateDirectory($pasta)
  $e = Join-Path $pasta 'PackWindows.exe'
  [IO.File]::WriteAllBytes($e, $v1)
  $e
}
function Igual([string]$Arquivo, [byte[]]$Bytes) { [Convert]::ToBase64String([IO.File]::ReadAllBytes($Arquivo)) -ceq [Convert]::ToBase64String($Bytes) }
function Sobras([string]$Exe) { @(Get-ChildItem (Split-Path $Exe) | Where-Object { $_.Name -ne 'PackWindows.exe' }).Count }

[void][IO.Directory]::CreateDirectory($tmp)
try {
  $cert = Novo-CertificadoTeste
  $publica = Get-ChavePublicaPW $cert
  $v1 = Novo-Falso '1.2.0.0' 'FalsoUm'
  $v2 = Novo-Falso '1.3.0.0' 'FalsoDois'
  $atual = [version]'1.2.0.0'

  # --- Assinatura ---
  $sig2 = Get-AssinaturaPW $cert $v2
  Confere 'Assinatura do script de publicação é aceita' ([Atualizacao]::Assinado($v2, $sig2, $publica)) $true
  $mexido = [byte[]]$v2.Clone(); $mexido[200] = $mexido[200] -bxor 1
  Confere 'Arquivo mexido é recusado' ([Atualizacao]::Assinado($mexido, $sig2, $publica)) $false
  Confere 'Assinatura de outra chave é recusada' ([Atualizacao]::Assinado($v2, (Get-AssinaturaPW (Novo-CertificadoTeste) $v2), $publica)) $false
  Confere 'Assinatura quebrada é recusada' ([Atualizacao]::Assinado($v2, [byte[]](1, 2, 3), $publica)) $false

  # --- Resposta do GitHub ---
  $json = '{"tag_name":"v1.3.0","assets":[{"name":"PackWindows.exe","browser_download_url":"https://exemplo/PackWindows.exe"},{"name":"PackWindows.exe.sig","browser_download_url":"https://exemplo/PackWindows.exe.sig"}]}'
  Confere 'Lê versão e endereços' ([Atualizacao]::Lancamento($json) -join ' ') '1.3.0 https://exemplo/PackWindows.exe https://exemplo/PackWindows.exe.sig'
  Confere 'Release sem assinatura é ignorada' ($null -eq [Atualizacao]::Lancamento(($json -replace 'exe\.sig","browser', 'txt","browser'))) $true
  Confere 'Endereço sem https é ignorado' ($null -eq [Atualizacao]::Lancamento(($json -replace 'https://exemplo/PackWindows\.exe"', 'http://exemplo/PackWindows.exe"'))) $true
  Confere 'Resposta estranha é ignorada' ($null -eq [Atualizacao]::Lancamento('{"message":"Not Found"}')) $true

  Confere '1.2.1 é mais nova que 1.2.0.0' ([Atualizacao]::MaisNova([version]'1.2.1', $atual)) $true
  Confere '1.2.0 não é mais nova que 1.2.0.0' ([Atualizacao]::MaisNova([version]'1.2.0', $atual)) $false
  Confere '1.1.2 não é mais nova que 1.2.0.0' ([Atualizacao]::MaisNova([version]'1.1.2', $atual)) $false
  ConfereErro 'Não baixa sem https' { [Atualizacao]::Baixar('http://exemplo/x', 10) } 'https'

  # --- Troca do executável ---
  $exe = Novo-Instalado
  $script:travado = 'não chamou'
  [Atualizacao]::Trocar($exe, $v2, $sig2, $publica, $atual, [Action[string]] {
      param($caminho)
      try { [IO.File]::WriteAllBytes($caminho, [byte[]](0)); $script:travado = 'deixou escrever' } catch { $script:travado = 'travado' }
      [Atualizacao]::Abrir($caminho)
    })
  Confere 'O arquivo fica travado enquanto abre' $script:travado 'travado'
  Confere 'Troca instala a versão nova' (Igual $exe $v2) $true
  Confere 'A versão anterior fica como .old' (Igual "$exe.old" $v1) $true
  Start-Sleep -Milliseconds 500
  [Atualizacao]::LimparAntigo($exe)
  Confere 'A limpeza apaga o .old' (Sobras $exe) 0

  $nada = [Action[string]] { param($c) $script:abriu = $true }
  $script:abriu = $false
  $exe = Novo-Instalado
  ConfereErro 'Assinatura errada não instala' { [Atualizacao]::Trocar($exe, $mexido, $sig2, $publica, $atual, $nada) } 'assinatura'
  Confere 'Assinatura errada mantém o programa' "$(Igual $exe $v1) $(Sobras $exe) $script:abriu" 'True 0 False'

  $exe = Novo-Instalado
  ConfereErro 'Versão igual assinada não instala' { [Atualizacao]::Trocar($exe, $v1, (Get-AssinaturaPW $cert $v1), $publica, $atual, $nada) } 'mais novo'
  Confere 'Versão igual mantém o programa' "$(Igual $exe $v1) $(Sobras $exe) $script:abriu" 'True 0 False'

  $exe = Novo-Instalado
  ConfereErro 'Falha ao abrir é avisada' { [Atualizacao]::Trocar($exe, $v2, $sig2, $publica, $atual, [Action[string]] { param($c) throw 'bloqueado pelo Windows' }) } 'bloqueado'
  Confere 'Falha ao abrir desfaz a troca' "$(Igual $exe $v1) $(Sobras $exe)" 'True 0'
} finally {
  Start-Sleep -Milliseconds 500
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host "Passaram: $script:ok. Falharam: $($script:falhas.Count)."
$script:falhas | ForEach-Object { Write-Host " - $_" }
if ($script:falhas) { exit 1 }
