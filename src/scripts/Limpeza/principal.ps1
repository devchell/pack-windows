# Limpeza: mostra o que dá para liberar e apaga só o item escolhido.
# A lista de pastas é fixa. O script nunca segue atalho de pasta e nunca apaga a pasta principal.

$PW.LimiteBytes = 30GB
$PW.LimiteArquivos = 200000

# O script tem permissão de administrador e apaga dentro de pastas que qualquer programa da conta pode mudar.
# Por isso o Windows abre o arquivo, diz o endereço real dele, e só então o próprio arquivo aberto é apagado.
$CodigoApagar = @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;
public static class PwArquivo {
  [StructLayout(LayoutKind.Sequential)]
  struct Info {
    public uint Atributos, CriadoL, CriadoH, LidoL, LidoH, MudadoL, MudadoH, Volume, TamanhoH, TamanhoL, Nomes, IdH, IdL;
  }
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern SafeFileHandle CreateFileW(string nome, uint acesso, uint divide, IntPtr seg, uint modo, uint opcoes, IntPtr molde);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern uint GetFinalPathNameByHandleW(SafeFileHandle h, StringBuilder texto, uint tamanho, uint opcoes);
  [DllImport("kernel32.dll", SetLastError = true)]
  static extern bool GetFileInformationByHandle(SafeFileHandle h, out Info info);
  [DllImport("kernel32.dll", SetLastError = true)]
  static extern bool SetFileInformationByHandle(SafeFileHandle h, int classe, ref byte dado, uint tamanho);

  static SafeFileHandle Abrir(string caminho, uint acesso, uint divide) {
    // 0x00200000 abre o próprio link em vez do destino. 0x02000000 permite abrir pasta.
    return CreateFileW(@"\\?\" + caminho, acesso, divide, IntPtr.Zero, 3, 0x02200000, IntPtr.Zero);
  }
  static string Final(SafeFileHandle h) {
    StringBuilder b = new StringBuilder(32768);
    uint n = GetFinalPathNameByHandleW(h, b, 32768, 0);
    return (n == 0 || n >= 32768) ? "" : b.ToString();
  }
  static long Data(uint alto, uint baixo) { return ((long)alto << 32) | baixo; }

  // Endereço real da pasta, ou vazio se ela não existe ou é um link.
  public static string Real(string caminho) {
    using (SafeFileHandle h = Abrir(caminho, 0x80, 7)) {
      Info i;
      if (h.IsInvalid || !GetFileInformationByHandle(h, out i) || (i.Atributos & 0x400) != 0) return "";
      string f = Final(h);
      return f.StartsWith(@"\\?\") ? f.Substring(4) : f;
    }
  }
  // 0 apagou, 1 em uso ou sem permissão, 2 mudou desde a busca, 3 está em outro lugar.
  public static int Apagar(string caminho, long limiteUtc, bool pasta) {
    using (SafeFileHandle h = Abrir(caminho, 0x00010080, 0)) {
      if (h.IsInvalid) return 1;
      if (!String.Equals(Final(h), @"\\?\" + caminho, StringComparison.OrdinalIgnoreCase)) return 3;
      Info i;
      if (!GetFileInformationByHandle(h, out i)) return 1;
      if ((i.Atributos & 0x400) != 0 || ((i.Atributos & 0x10) != 0) != pasta) return 2;
      if (!pasta) {
        if ((i.Atributos & 1) != 0) return 2;
        if (Data(i.CriadoH, i.CriadoL) >= limiteUtc || Data(i.MudadoH, i.MudadoL) >= limiteUtc) return 2;
      }
      byte sim = 1;
      return SetFileInformationByHandle(h, 4, ref sim, 1) ? 0 : 1;
    }
  }
}
'@

function Initialize-ApagarPW {
  if ('PwArquivo' -as [type]) { return }
  # O compilador do Windows usa a pasta temporária. Aqui ele usa uma pasta que só o administrador altera.
  $antes = $env:TMP, $env:TEMP
  try {
    $env:TMP = $env:TEMP = $PW.PastaSegura
    Add-Type -TypeDefinition $CodigoApagar -Language CSharp
  } finally { $env:TMP, $env:TEMP = $antes }
}

function Get-TamanhoPW([double]$Bytes) {
  if ($Bytes -ge 1GB) { "$(Get-NumeroPW ($Bytes / 1GB)) GB" }
  elseif ($Bytes -ge 1MB) { "$(Get-NumeroPW ($Bytes / 1MB)) MB" }
  elseif ($Bytes -gt 0) { "$(Get-NumeroPW ([Math]::Max(1, [Math]::Round($Bytes / 1KB)))) KB" }
  else { '0 KB' }
}

function Initialize-PastasLimpezaPW([string]$Sid) {
  # Os endereços vêm do Windows, e não de variáveis que um programa da conta consegue trocar.
  $PW.Windows = Split-Path $PW.Sis
  $PW.Dados = [Environment]::GetFolderPath('CommonApplicationData')
  $PW.Conta = $null
  if ($Sid -and $Sid -eq (Get-SidPW)) {
    $p = [string](Get-RegistroPW "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$Sid" 'ProfileImagePath').Valor
    $p = $p -replace '^%SystemDrive%', (Split-Path $PW.Windows -Qualifier)
    if ($p -match '^[A-Za-z]:\\[^%]+$') { $PW.Conta = $p.TrimEnd('\') }
  }
}

function Get-InicioSessaoPW {
  # Um programa aberto pode depender de um arquivo antigo que ele mesmo criou. O winlogon nasce com a sessão.
  try {
    $s = (Get-Process -Id $PID).SessionId
    (Get-Process -Name winlogon | Where-Object { $_.SessionId -eq $s } | Select-Object -First 1).StartTime
  } catch { $null }
}

function Get-LimitePW($Item) {
  $l = (Get-Date).AddDays(-$Item.Dias)
  if ($Item.Sessao) {
    $i = Get-InicioSessaoPW
    if ($i -and $i -lt $l) { return $i }
  }
  $l
}

function Get-ItensLimpezaPW {
  $semVolta = 'Não. O arquivo apagado não volta.'
  $wer = 'Microsoft\Windows\WER'
  $outra = 'A permissão de administrador veio de outra conta do Windows. Para não mexer na pasta errada, esta opção fica desligada. Entre na conta de administrador e abra o script por lá.'

  $relatorios = @(
    @{ Raiz = "$($PW.Dados)\$wer\ReportArchive" }
    @{ Raiz = "$($PW.Dados)\$wer\ReportQueue" }
  )
  if ($PW.Conta) {
    $relatorios += @(
      @{ Raiz = "$($PW.Conta)\AppData\Local\$wer\ReportArchive" }
      @{ Raiz = "$($PW.Conta)\AppData\Local\$wer\ReportQueue" }
      @{ Raiz = "$($PW.Conta)\AppData\Local\CrashDumps"; Filtro = '*.dmp' }
    )
  }

  [pscustomobject]@{
    Id = 'temp-conta'; Dias = 7; Sessao = $true
    Titulo = 'Temporários da sua conta'
    Bloqueio = $(if (-not $PW.Conta) { $outra })
    Locais = @($(if ($PW.Conta) { @{ Raiz = "$($PW.Conta)\AppData\Local\Temp" } }))
    Faz = 'Apaga da pasta Temp da sua conta os arquivos criados e alterados há mais de 7 dias.'
    Impacto = 'Libera espaço no disco. Não muda o desempenho.'
    Pros = 'É onde programas e instaladores mais deixam sobras.'
    Contras = 'Se você guardou algo seu nessa pasta, também sai. Programa que deixou uma tarefa pela metade pode ter que recomeçar.'
    Risco = 'Baixo. Arquivo em uso fica onde está.'; Volta = $semVolta
  }
  [pscustomobject]@{
    Id = 'temp-windows'; Dias = 7; Sessao = $true
    Titulo = 'Temporários do Windows'
    Bloqueio = $null
    Locais = @(@{ Raiz = "$($PW.Windows)\Temp" })
    Faz = "Apaga de $($PW.Windows)\Temp os arquivos criados e alterados há mais de 7 dias."
    Impacto = 'Libera espaço no disco. Não muda o desempenho.'
    Pros = 'Remove sobras de instalações e atualizações antigas.'
    Contras = 'Também saem os registros antigos de instaladores. Eles só servem para investigar uma instalação que falhou.'
    Risco = 'Baixo. Arquivo em uso fica onde está.'; Volta = $semVolta
  }
  [pscustomobject]@{
    Id = 'relatorios'; Dias = 30; Sessao = $false
    Titulo = 'Relatórios antigos de erro'
    Bloqueio = $null
    Locais = $relatorios
    Faz = 'Apaga os relatórios de programas que travaram há mais de 30 dias.'
    Impacto = 'Libera espaço no disco. Não muda o desempenho.'
    Pros = 'Os relatórios recentes ficam. São eles que ajudam a achar um problema de agora.'
    Contras = 'Você perde o histórico dos travamentos antigos.'
    Risco = 'Baixo.'; Volta = $semVolta
  }
  [pscustomobject]@{
    Id = 'tela-azul'; Dias = 30; Sessao = $false
    Titulo = 'Arquivo grande de tela azul'
    Bloqueio = $null
    Locais = @(@{ Raiz = $PW.Windows; Filtro = 'MEMORY.DMP'; SoTopo = $true })
    Faz = "Apaga $($PW.Windows)\MEMORY.DMP, a cópia da memória da última tela azul, se ela tiver mais de 30 dias."
    Impacto = 'Pode liberar alguns GB. Muitos PCs não têm esse arquivo.'
    Pros = 'Os arquivos pequenos de cada tela azul ficam guardados. Quase sempre eles bastam para achar a causa.'
    Contras = 'Se alguém ainda está investigando essa tela azul, espere antes de apagar.'
    Risco = 'Baixo.'; Volta = $semVolta
  }
  [pscustomobject]@{
    Id = 'prefetch'; Dias = 7; Sessao = $false
    Titulo = 'Prefetch antigo'
    Bloqueio = $null
    Locais = @(@{ Raiz = "$($PW.Windows)\Prefetch"; Filtro = '*.pf'; SoTopo = $true })
    Faz = 'Apaga os arquivos .pf parados há mais de 7 dias. O Windows usa esses arquivos para abrir programas mais rápido.'
    Impacto = 'Libera pouco espaço. Não muda o desempenho.'
    Pros = 'Tira o que sobrou de programas que você quase não abre. Os dados que o Windows usa para ligar ficam.'
    Contras = 'Um programa parado há mais de uma semana pode demorar um pouco mais na primeira vez que abrir.'
    Risco = 'Baixo.'; Volta = 'Os arquivos apagados não voltam. O Windows cria outros quando você usa os programas.'
  }
}

function Find-AntigosPW($Item, [datetime]$Limite) {
  # Só lê. Entra no resultado o arquivo que foi criado E alterado antes do limite.
  $r = [pscustomobject]@{
    Arquivos = New-Object Collections.Generic.List[string]
    Tamanhos = New-Object Collections.Generic.List[long]
    Pastas = New-Object Collections.Generic.List[string]
    Bytes = [long]0; Estourou = $false; Recusadas = New-Object Collections.Generic.List[string]; SemAcesso = 0
  }
  $utc = $Limite.ToUniversalTime()
  $relogio = [Diagnostics.Stopwatch]::StartNew()
  foreach ($l in $Item.Locais) {
    $raiz = $l.Raiz
    if (-not [IO.Directory]::Exists($raiz)) { continue }
    if ([PwArquivo]::Real($raiz) -ne $raiz) { $r.Recusadas.Add($raiz); continue }
    $filtro = if ($l.Filtro) { $l.Filtro } else { '*' }
    $pilha = New-Object Collections.Generic.Stack[string]
    $pilha.Push($raiz)
    while ($pilha.Count) {
      $pasta = $pilha.Pop()
      try { $itens = (New-Object IO.DirectoryInfo $pasta).GetFileSystemInfos() } catch { $r.SemAcesso++; continue }
      foreach ($i in $itens) {
        $a = [int]$i.Attributes
        if ($a -band 0x400) { continue }
        $antigo = $i.CreationTimeUtc -lt $utc -and $i.LastWriteTimeUtc -lt $utc
        if ($a -band 0x10) {
          if ($l.SoTopo) { continue }
          $pilha.Push($i.FullName)
          # A pasta Low é do próprio Windows, para programas com menos permissão.
          if ($antigo -and -not ($pasta -eq $raiz -and $i.Name -eq 'Low')) { $r.Pastas.Add($i.FullName) }
          continue
        }
        if (-not $antigo -or ($a -band 1) -or $i.Name -notlike $filtro) { continue }
        $r.Arquivos.Add($i.FullName); $r.Tamanhos.Add($i.Length); $r.Bytes += $i.Length
        if ($r.Bytes -gt $PW.LimiteBytes -or $r.Arquivos.Count -gt $PW.LimiteArquivos) { $r.Estourou = $true; return $r }
      }
      if ($relogio.ElapsedMilliseconds -gt 200 -and -not [Console]::IsOutputRedirected) {
        $relogio.Restart()
        Write-PW ("`r" + "  Procurando em $($Item.Titulo): $(Get-QtdPW $r.Arquivos.Count 'arquivo' 'arquivos')".PadRight($Largura)) 'Destaque' -MesmaLinha
      }
    }
  }
  $r
}

function Clear-LinhaPW { if (-not [Console]::IsOutputRedirected) { Write-PW ("`r" + (' ' * $Largura) + "`r") -MesmaLinha } }

function Remove-AntigosPW($Achado, [datetime]$Limite) {
  # Apaga só o que está na lista já mostrada. Cada arquivo passa por nova conferência na hora de sair.
  $r = [pscustomobject]@{ Apagados = 0; Bytes = [long]0; EmUso = 0; Mudaram = 0; Fora = 0; Pastas = 0 }
  $utc = $Limite.ToFileTimeUtc()
  $mexidas = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  $n = $Achado.Arquivos.Count
  $relogio = [Diagnostics.Stopwatch]::StartNew()
  Write-AndamentoPW 0 $n '' 'Apagando'
  for ($i = 0; $i -lt $n; $i++) {
    $c = $Achado.Arquivos[$i]
    switch ([PwArquivo]::Apagar($c, $utc, $false)) {
      0 { $r.Apagados++; $r.Bytes += $Achado.Tamanhos[$i]; [void]$mexidas.Add([IO.Path]::GetDirectoryName($c)) }
      1 { $r.EmUso++ }
      2 { $r.Mudaram++ }
      3 { $r.Fora++ }
    }
    if ($relogio.ElapsedMilliseconds -gt 200) { $relogio.Restart(); Write-AndamentoPW ($i + 1) $n '' 'Apagando' }
  }
  Write-AndamentoPW $n $n '' 'Apagando'
  Write-PW ''
  # Sai só a pasta antiga que ficou vazia por causa desta limpeza. A que já estava vazia continua lá.
  foreach ($p in @($Achado.Pastas | Sort-Object Length -Descending)) {
    if ($mexidas.Contains($p) -and [PwArquivo]::Apagar($p, $utc, $true) -eq 0) {
      $r.Pastas++
      [void]$mexidas.Add([IO.Path]::GetDirectoryName($p))
    }
  }
  $r
}

function Show-EstouroPW {
  Show-FalhaPW 'Tem coisa demais aqui. Parei sem apagar nada.' "Este item passou de $(Get-TamanhoPW $PW.LimiteBytes) ou de $($PW.LimiteArquivos.ToString('N0', [Globalization.CultureInfo]::GetCultureInfo('pt-BR'))) arquivos. Isso não é comum, e pode ter algo seu no meio." 'Abra a pasta e veja o que está ocupando espaço. Na dúvida, mande esta tela em github.com/devchell/pack-windows/issues.'
}

function Show-RecusadasPW($Achado) {
  foreach ($p in $Achado.Recusadas) { Write-ParagrafoPW "Pulei $p porque ela aponta para outro lugar." 'Atencao' }
}

function Show-TamanhosPW($Itens) {
  while ($true) {
  Show-TopoPW 3
  Write-PW '  Quanto dá para liberar' 'Destaque'
  Write-ParagrafoPW 'Aqui eu só olho. Nada é apagado.' 'Fraco'
  Write-PW ''
  Initialize-ApagarPW
  $total = [long]0
  $num = 1
  foreach ($i in $Itens) {
    $num++
    if ($i.Bloqueio) { Write-PW ('  ' + $i.Titulo.PadRight(32) + 'não olhei (outra conta)') 'Fraco'; continue }
    $a = Find-AntigosPW $i (Get-LimitePW $i)
    Clear-LinhaPW
    if ($a.Estourou) { Write-PW ('  ' + $i.Titulo.PadRight(32) + 'acima do limite do script') 'Atencao'; continue }
    $total += $a.Bytes
    Write-PW ("  $num  " + $i.Titulo.PadRight(32) + (Get-TamanhoPW $a.Bytes).PadLeft(10) + '   ' + (Get-QtdPW $a.Arquivos.Count 'arquivo' 'arquivos'))
    Show-RecusadasPW $a
  }
  Write-PW ''
  Write-PW ('  ' + 'Total'.PadRight(32) + (Get-TamanhoPW $total).PadLeft(10)) 'Destaque'
  Write-PW ''
  Write-ParagrafoPW "O disco tem $(Get-TamanhoPW (Get-LivreSistemaPW)) livres agora." 'Fraco'
  Write-PW ''
  Write-ParagrafoPW 'Digite o número de um item para limpar agora, ou 0 para voltar.' 'Destaque'
  $r = Read-RespostaPW 'Número:'
  if ($r -notmatch '^\d+$' -or [int]$r -lt 2 -or [int]$r -gt $num) { return }
  Invoke-ItemLimpezaPW $Itens[[int]$r - 2]
  }
}

function Invoke-ItemLimpezaPW($Item) {
  Show-TopoPW 3
  Show-OpcaoPW $Item
  Write-PW ''
  if ($Item.Bloqueio) { Write-ParagrafoPW $Item.Bloqueio 'Atencao'; Wait-EnterPW; return }

  Initialize-ApagarPW
  $limite = Get-LimitePW $Item
  $a = Find-AntigosPW $Item $limite
  Clear-LinhaPW
  Show-RecusadasPW $a
  if ($a.Estourou) { Show-EstouroPW; Wait-EnterPW; return }
  if (-not $a.Arquivos.Count) { Write-PW '  Não achei nada antigo aqui. Não precisa fazer nada.' 'Bom'; Wait-EnterPW; return }

  Write-PW "  Achei $(Get-QtdPW $a.Arquivos.Count 'arquivo' 'arquivos'), com $(Get-TamanhoPW $a.Bytes)." 'Destaque'
  if ($Item.Sessao -and $limite -lt (Get-Date).AddDays(-$Item.Dias).AddMinutes(-5)) {
    Write-ParagrafoPW "O Windows está ligado há mais de $($Item.Dias) dias. Por segurança, só entra o que é de antes de $($limite.ToString('dd/MM HH:mm')). Reinicie o PC se quiser liberar mais." 'Fraco'
  }
  foreach ($l in $Item.Locais) { Write-PW "    $($l.Raiz)" 'Fraco' }

  Write-PW ''
  Write-PW '  O que sair daqui não tem volta.' 'Atencao'
  if (-not (Read-SimNaoPW 'Apagar?')) { Write-PW '  Certo. Nada foi apagado.'; Wait-EnterPW; return }

  $nota = @{ acao = "limpeza-$($Item.Id)"; titulo = "Limpeza: $($Item.Titulo) (sem volta)" }
  Add-DiarioPW ($nota + @{ estado = 'inicio'; achados = $a.Arquivos.Count })
  $r = Remove-AntigosPW $a $limite
  Add-DiarioPW ($nota + @{ estado = 'feito'; apagados = $r.Apagados; bytes = $r.Bytes; ficaram = $a.Arquivos.Count - $r.Apagados })
  Write-LogPW "$($Item.Titulo): $($r.Apagados) apagados, $($r.Bytes) bytes, $($r.EmUso) em uso, $($r.Mudaram) mudaram, $($r.Fora) em outro lugar, $($r.Pastas) pastas."

  Write-PW ''
  if ($r.Apagados) { Write-PW "  Pronto. $(if ($r.Apagados -eq 1) { 'Saiu' } else { 'Saíram' }) $(Get-QtdPW $r.Apagados 'arquivo' 'arquivos'), com $(Get-TamanhoPW $r.Bytes)." 'Bom' }
  else { Write-PW '  Nenhum arquivo saiu.' 'Atencao' }
  if ($r.EmUso) { Write-ParagrafoPW "$(Get-QtdPW $r.EmUso 'ficou' 'ficaram') porque um programa está usando ou o Windows não deixou." 'Fraco' }
  if ($r.Mudaram) { Write-ParagrafoPW "$(Get-QtdPW $r.Mudaram 'ficou' 'ficaram') porque mudou alguma coisa depois da busca." 'Fraco' }
  if ($r.Fora) { Write-ParagrafoPW "$(Get-QtdPW $r.Fora 'ficou' 'ficaram') porque o endereço real era outro. Isso não é normal: mande esta tela em github.com/devchell/pack-windows/issues." 'Atencao' }
  Write-ParagrafoPW "O disco tem $(Get-TamanhoPW (Get-LivreSistemaPW)) livres agora." 'Fraco'
  Wait-EnterPW
}

# Várias limpezas: conta tudo primeiro, mostra o total e pergunta uma vez antes de apagar.
function Invoke-FilaLimpezaPW($Escolhidos) {
  Show-TopoPW 3
  Initialize-ApagarPW
  $total = @($Escolhidos).Count; $n = 0; $lote = @()
  foreach ($item in $Escolhidos) {
    Write-AndamentoPW $n $total $item.Titulo 'Contando'
    $n++
    Show-OpcaoPW $item
    $limite = Get-LimitePW $item
    $a = Find-AntigosPW $item $limite
    Clear-LinhaPW
    Show-RecusadasPW $a
    if ($a.Estourou) { Show-EstouroPW; continue }
    if (-not $a.Arquivos.Count) { Write-PW '  Não achei nada antigo aqui.'; continue }
    Write-PW "  Achei $(Get-QtdPW $a.Arquivos.Count 'arquivo' 'arquivos'), com $(Get-TamanhoPW $a.Bytes)." 'Destaque'
    if ($item.Sessao -and $limite -lt (Get-Date).AddDays(-$item.Dias).AddMinutes(-5)) {
      Write-ParagrafoPW "O Windows está ligado há mais de $($item.Dias) dias. Por segurança, só entra o que é de antes de $($limite.ToString('dd/MM HH:mm')). Reinicie o PC se quiser liberar mais." 'Fraco'
    }
    foreach ($l in $item.Locais) { Write-PW "    $($l.Raiz)" 'Fraco' }
    $lote += @{ Item = $item; Limite = $limite; Achado = $a }
  }
  if (-not $lote.Count) { Wait-EnterPW; return }
  $arquivos = 0; $bytes = 0
  foreach ($p in $lote) { $arquivos += $p.Achado.Arquivos.Count; $bytes += $p.Achado.Bytes }
  Write-PW ''
  Write-PW "  Ao todo: $(Get-QtdPW $arquivos 'arquivo' 'arquivos'), com $(Get-TamanhoPW $bytes)." 'Destaque'
  Write-PW '  O que sair daqui não tem volta.' 'Atencao'
  if (-not (Read-SimNaoPW 'Apagar?')) { Write-PW '  Certo. Nada foi apagado.'; Wait-EnterPW; return }
  $saiu = 0; $liberado = 0; $ficaram = 0; $n = 0
  foreach ($p in $lote) {
    $item = $p.Item
    Write-AndamentoPW $n $lote.Count $item.Titulo 'Limpando'
    $n++
    $nota = @{ acao = "limpeza-$($item.Id)"; titulo = "Limpeza: $($item.Titulo) (sem volta)" }
    try {
      Add-DiarioPW ($nota + @{ estado = 'inicio'; achados = $p.Achado.Arquivos.Count })
      $r = Remove-AntigosPW $p.Achado $p.Limite
      Add-DiarioPW ($nota + @{ estado = 'feito'; apagados = $r.Apagados; bytes = $r.Bytes; ficaram = $p.Achado.Arquivos.Count - $r.Apagados })
      Write-LogPW "$($item.Titulo): $($r.Apagados) apagados, $($r.Bytes) bytes, $($r.EmUso) em uso, $($r.Mudaram) mudaram, $($r.Fora) em outro lugar, $($r.Pastas) pastas."
      $saiu += $r.Apagados; $liberado += $r.Bytes; $ficaram += $p.Achado.Arquivos.Count - $r.Apagados
    } catch {
      Write-LogPW "Erro em $($item.Titulo): $($_.Exception.Message)"
      Write-PW "  Não terminou: $($item.Titulo). $($_.Exception.Message)" 'Atencao'
    }
  }
  Clear-LinhaPW
  Write-PW "  Pronto. Arquivos apagados: $saiu, com $(Get-TamanhoPW $liberado)." 'Bom'
  if ($ficaram) { Write-ParagrafoPW "Arquivos que ficaram: $ficaram. Estavam em uso, mudaram na hora ou apontavam para outro lugar." 'Fraco' }
  Write-ParagrafoPW "O disco tem $(Get-TamanhoPW (Get-LivreSistemaPW)) livres agora." 'Fraco'
  Wait-EnterPW
}

function Invoke-PrincipalPW([string]$Pasta, [string]$Sid) {
  Initialize-TelaPW @('Conferir o Windows', 'Escolher', 'Executar')
  Show-TopoPW 1
  if (-not (Test-AdminPW)) {
    Show-FalhaPW 'Falta a permissão de administrador.' 'Sem ela o script não limpa as pastas do Windows.' 'Abra pelo arquivo .bat e aceite o aviso do Windows.'
    Wait-EnterPW 'Enter para fechar'; return
  }
  $s = Get-SistemaPW
  $motivos = @(Test-ConferenciaPW $s (Read-ColetaPW $Pasta))
  if ($motivos.Count) { Show-FalhaPW 'Parei na conferência.' ($motivos -join ' ') ''; Wait-EnterPW 'Enter para fechar'; return }
  try {
    Initialize-PastaSeguraPW
    $PW.Log = Join-Path $PW.PastaSegura 'pack.log'
    Restore-FrequenciaPW
    Initialize-PastasLimpezaPW $Sid
  } catch { Show-FalhaPW 'Parei antes de começar.' $_.Exception.Message ''; Wait-EnterPW 'Enter para fechar'; return }
  Write-LogPW "Início. $(Get-NomeWindowsPW $s)"

  while ($true) {
    $itens = @(Get-ItensLimpezaPW)
    Show-TopoPW 2
    Write-PW "  $(Get-NomeWindowsPW $s)" 'Fraco'
    Write-PW ''
    Write-PW '   1  Ver quanto dá para liberar'
    for ($n = 0; $n -lt $itens.Count; $n++) {
      $off = if ($itens[$n].Bloqueio) { ' (desligado: outra conta)' }
      Write-PW "   $($n + 2)  Limpar: $($itens[$n].Titulo)$off"
    }
    Write-PW '   0  Sair'
    Write-PW ''
    Write-ParagrafoPW 'Você vê o que é e o tamanho antes de confirmar.' 'Fraco'
    $juntas = @(for ($n = 0; $n -lt $itens.Count; $n++) { if (-not $itens[$n].Bloqueio) { "$($n + 2)" } })
    Set-JuntaPW $juntas
    $r = Read-RespostaPW 'Número:'
    if ($r -in '0', 's', 'sair') { Write-PW ''; Write-PW '  Até mais. Pode fechar a janela.' 'Bom'; return }
    $fila = @(Get-FilaPW $r $juntas)
    if ($fila.Count -gt 1) {
      try { Invoke-FilaLimpezaPW @($fila | ForEach-Object { $itens[[int]$_ - 2] }) }
      catch { Show-FalhaPW 'Algo deu errado na fila.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
      continue
    }
    try {
      if ($r -eq '1') { Show-TamanhosPW $itens }
      elseif ($r -match '^\d$' -and [int]$r -le $itens.Count + 1) {
        Invoke-ItemLimpezaPW $itens[[int]$r - 2]
      }
    } catch { Show-FalhaPW 'Algo deu errado nesta opção.' $_.Exception.Message 'Mande esta tela em github.com/devchell/pack-windows/issues.'; Wait-EnterPW }
  }
}
