# Lista os textos do programa que podem chegar à tela, quebrados por linha e por coluna.
# O teste de idioma usa esta lista para achar texto sem tradução.

function ConvertTo-ModeloPW([string]$t) { $t -replace '\{\d+(,-?\d+)?(:[^{}]*)?\}', '{#}' }

function Get-ModeloPW($n) {
  if ($n -is [Management.Automation.Language.StringConstantExpressionAst]) {
    if ($n.StringConstantType -eq 'BareWord') { return '{#}' }
    return (ConvertTo-ModeloPW $n.Value)
  }
  if ($n -is [Management.Automation.Language.ExpandableStringExpressionAst]) {
    $v = $n.Value
    foreach ($e in $n.NestedExpressions) {
      $t = $e.Extent.Text; $i = $v.IndexOf($t)
      if ($i -ge 0) { $v = $v.Remove($i, $t.Length).Insert($i, '{#}') }
    }
    return (ConvertTo-ModeloPW $v)
  }
  if ($n -is [Management.Automation.Language.BinaryExpressionAst] -and $n.Operator -eq 'Plus') {
    return (Get-ModeloPW $n.Left) + (Get-ModeloPW $n.Right)
  }
  '{#}'
}

function Add-PedacoPW($Lista, [string]$Texto) {
  foreach ($linha in ($Texto -split "`r?`n")) {
    foreach ($p in ($linha -split '\s{2,}|\t')) {
      $p = $p.Trim()
      if (($p -replace '\{#\}', '') -notmatch '\p{L}{2,}') { continue }
      if ($p -match '^(HK(LM|CU|CR|EY)|SOFTWARE\\|SYSTEM\\|[A-Za-z]:\\|%|\\\\|Win32_|MSFT_|Microsoft\.|https?:)') { continue }
      if ($p -match '\\[sdwbSDW]|\(\?|\[\^') { continue }
      # Linha de comando, XML e código não vão para a tela como texto.
      if ($p -match '\.(exe|dll|ps1|txt|log|json|reg)\b.*[>"|]|\{#\}\\|^<|xmlns|\$_|\$\(') { continue }
      if ($p -match '^//|^\^|0x[0-9A-F]{8}\||^(public|private|static|using|return|else|try|catch)\b|^(if|for|foreach) ?\(|^\[DllImport|;$|(?<!\{#)\}$|\{$') { continue }
      if ($p -notmatch '\s' -and $p -cnotmatch '^[(]?(\p{Lu}?\p{Ll}+|\p{Lu}\p{Ll}+(-\p{Ll}+)+)(\.\.\.|[\.\!\?:,\)])?$') { continue }
      $i = 0; $partes = $p -split '\{#\}'; $s = $partes[0]
      for ($k = 1; $k -lt $partes.Count; $k++) { $s += "{$i}" + $partes[$k]; $i++ }
      [void]$Lista.Add($s)
    }
  }
}

function Get-TextosPW([string]$Raiz) {
  $lista = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
  $src = Join-Path $Raiz 'src'
  $ps = @(Get-ChildItem (Join-Path $src 'nucleo\*.ps1')) + @(Get-ChildItem (Join-Path $src 'scripts\*\principal.ps1')) +
    @(Get-Item (Join-Path $src 'app\ponte.ps1'), (Join-Path $src 'app\leitura.ps1'))
  foreach ($f in $ps) {
    $ast = [Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8), [ref]$null, [ref]$null)
    $nos = $ast.FindAll({ param($n)
        $n -is [Management.Automation.Language.StringConstantExpressionAst] -or
        $n -is [Management.Automation.Language.ExpandableStringExpressionAst] -or
        ($n -is [Management.Automation.Language.BinaryExpressionAst] -and $n.Operator -eq 'Plus') }, $true)
    foreach ($n in $nos) {
      $pai = $n.Parent
      if ($pai -is [Management.Automation.Language.BinaryExpressionAst] -and $pai.Operator -eq 'Plus') { continue }
      if ($n -is [Management.Automation.Language.StringConstantExpressionAst] -and $n.StringConstantType -eq 'BareWord') { continue }
      Add-PedacoPW $lista (Get-ModeloPW $n)
    }
  }
  $pular = 'Idioma.cs', 'Teste.cs'
  foreach ($f in Get-ChildItem (Join-Path $src 'app\*.cs') | Where-Object { $pular -notcontains $_.Name }) {
    $codigo = [IO.File]::ReadAllText($f.FullName)
    foreach ($m in [regex]::Matches($codigo, '(?s)//[^\n]*|/\*.*?\*/|@"(?:""|[^"])*"|"(?:\\.|[^"\\\n])*"|''(?:\\.|[^''\\\n])*''')) {
      $v = $m.Value
      if ($v.StartsWith('@"')) { $v = $v.Substring(2, $v.Length - 3).Replace('""', '"') }
      elseif ($v.StartsWith('"')) { $v = $v.Substring(1, $v.Length - 2).Replace('\n', "`n").Replace('\r', '').Replace('\"', '"').Replace('\\', '\') }
      else { continue }
      Add-PedacoPW $lista (ConvertTo-ModeloPW $v)
    }
  }
  $xaml = [IO.File]::ReadAllText((Join-Path $src 'app\App.xaml'))
  foreach ($m in [regex]::Matches($xaml, '(?:Text|Content|ToolTip|AutomationProperties\.Name|Header|Title)="([^"{]+)"')) {
    Add-PedacoPW $lista $m.Groups[1].Value
  }
  , @($lista | Sort-Object)
}
