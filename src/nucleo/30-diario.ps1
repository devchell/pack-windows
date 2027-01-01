# Diário das alterações. Fica em ProgramData, onde só administradores escrevem.
function Test-PastaSeguraPW([string]$Pasta) {
  # Um usuário comum consegue criar pastas em ProgramData. Por isso o dono e as permissões são conferidos.
  $i = Get-Item -LiteralPath $Pasta -Force
  if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
  $acl = $i.GetAccessControl()
  if ($PW.DonosAceitos -notcontains $acl.GetOwner([Security.Principal.SecurityIdentifier]).Value) { return $false }
  $escrita = [Security.AccessControl.FileSystemRights]'WriteData, AppendData, WriteExtendedAttributes, WriteAttributes, Delete, DeleteSubdirectoriesAndFiles, ChangePermissions, TakeOwnership'
  foreach ($r in $acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
    if ($r.AccessControlType -eq 'Allow' -and $PW.DonosAceitos -notcontains $r.IdentityReference.Value -and ($r.FileSystemRights -band $escrita)) { return $false }
  }
  $true
}

function Initialize-PastaSeguraPW {
  $p = $PW.PastaSegura
  if (-not [IO.Directory]::Exists($p)) {
    $s = New-Object Security.AccessControl.DirectorySecurity
    $s.SetAccessRuleProtection($true, $false)
    foreach ($sid in $PW.DonosAceitos) {
      $s.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule((New-Object Security.Principal.SecurityIdentifier $sid), 'FullControl', 'ContainerInherit, ObjectInherit', 'None', 'Allow')))
    }
    $s.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule((New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-545'), 'ReadAndExecute', 'ContainerInherit, ObjectInherit', 'None', 'Allow')))
    $s.SetOwner((New-Object Security.Principal.SecurityIdentifier $PW.DonosAceitos[0]))
    [void][IO.Directory]::CreateDirectory($p, $s)
  }
  if (-not (Test-PastaSeguraPW $p)) {
    throw "A pasta $p já existia com permissões que eu não reconheço. Parei antes de mudar qualquer coisa. Peça ajuda em github.com/devchell/pack-windows/issues e mostre esta mensagem."
  }
  foreach ($a in [IO.Directory]::GetFiles($p)) {
    if (-not (Test-PastaSeguraPW $a)) { throw "O arquivo $a tem permissões que eu não reconheço. Parei antes de mudar qualquer coisa." }
  }
}

function Write-ArquivoFirmePW([string]$Caminho, [string]$Texto, [switch]$Somar) {
  # WriteThrough: a linha chega ao disco antes de a alteração começar.
  $modo = if ($Somar) { [IO.FileMode]::Append } else { [IO.FileMode]::Create }
  $f = New-Object IO.FileStream($Caminho, $modo, [IO.FileAccess]::Write, [IO.FileShare]::Read, 4096, [IO.FileOptions]::WriteThrough)
  try { $b = (New-Object Text.UTF8Encoding $false).GetBytes($Texto); $f.Write($b, 0, $b.Length); $f.Flush($true) } finally { $f.Close() }
}

function Add-DiarioPW([hashtable]$Dados) {
  $Dados.data = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')
  $Dados.script = $PW.Nome
  $Dados.versao = $PW.Versao
  Write-LogPW "Alteração no Windows: $(ConvertTo-Json $Dados -Compress -Depth 5)"
  Write-ArquivoFirmePW (Join-Path $PW.PastaSegura 'diario.jsonl') ((ConvertTo-Json $Dados -Compress -Depth 5) + "`r`n") -Somar
}

function Get-DiarioPW {
  $a = Join-Path $PW.PastaSegura 'diario.jsonl'
  if (-not [IO.File]::Exists($a)) { return }
  foreach ($l in [IO.File]::ReadAllLines($a)) {
    if ($l.Trim()) { try { ConvertFrom-Json $l } catch { Write-LogPW 'Linha ilegível no diário, ignorada.' } }
  }
}
