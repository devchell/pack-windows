# Testes do núcleo. Não precisa de administrador e não toca no sistema:
# usa uma pasta temporária, a chave HKCU:\Software\PackWindowsTeste e funções falsas no lugar do WMI.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File testes\testar.ps1
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
$tmp = Join-Path $env:TEMP "PackWindowsTeste-$PID"
$chave = 'HKCU:\Software\PackWindowsTeste'
$script:ok = 0; $script:falhas = @()

function Confere([string]$Nome, $Real, $Esperado) {
  if ("$Real" -ceq "$Esperado") { $script:ok++ } else { $script:falhas += "$Nome`n     esperado: $Esperado`n     veio:     $Real" }
}
function ConfereErro([string]$Nome, [scriptblock]$Bloco, [string]$Trecho) {
  $m = '(sem erro)'
  try { [void](& $Bloco) } catch { $m = $_.Exception.Message }
  Confere $Nome ($m -like "*$Trecho*") $true
  if ($m -notlike "*$Trecho*") { $script:falhas += "     mensagem: $m" }
}
function Carregar([string]$Script) {
  # Tira só a última linha, a que abre o menu. O resto é igual ao arquivo entregue.
  $a = Join-Path $raiz "dist-teste\a\$Script\$($Script)_win11.ps1"
  $l = [IO.File]::ReadAllLines($a) | Where-Object { $_ -notmatch '^Invoke-PrincipalPW ' }
  $d = Join-Path $tmp "$Script.ps1"
  [IO.File]::WriteAllLines($d, $l, (New-Object Text.UTF8Encoding $true))
  $d
}

[void][IO.Directory]::CreateDirectory($tmp)
& (Join-Path $raiz 'build.ps1') -Saida (Join-Path $raiz 'dist-teste\a') | Out-Null
& (Join-Path $raiz 'build.ps1') -Saida (Join-Path $raiz 'dist-teste\b') | Out-Null

# --- Build ---
foreach ($z in 'Diagnostico.zip', 'Limpeza.zip', 'Ponto-de-Restauracao.zip', 'Reparo-do-Windows.zip', 'Seguranca.zip', 'Rede.zip', 'Processos-e-Boot.zip', 'FPS.zip', 'Debloat.zip') {
  $h = 'a', 'b' | ForEach-Object { (Get-FileHash (Join-Path $raiz "dist-teste\$_\$z")).Hash }
  Confere "Build repetido gera o mesmo $z" ($h[0] -eq $h[1]) $true
}

. (Carregar 'Ponto-de-Restauracao')
$PW.PastaSegura = Join-Path $tmp 'segura'
$PW.DonosAceitos = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
$PW.ChaveSR = "$chave\SR"; $PW.ChaveSRPolitica = "$chave\Politica"
$PW.EsperaPonto = 2
$PW.Entradas = New-Object Collections.Queue
$freq = 'SystemRestorePointCreationFrequency'
function Responder { foreach ($a in $args) { $PW.Entradas.Enqueue($a) } }
# A tela não aparece. O texto fica em $script:tela para os testes que conferem frases.
$script:tela = ''
function Write-Host($Texto, [switch]$NoNewline, $ForegroundColor) { $script:tela += "$Texto " }

try {
  if (Test-Path $chave) { Remove-Item $chave -Recurse }
  [void](New-Item "$chave\SR" -Force); [void](New-Item "$chave\Politica" -Force)

  # --- Barra ---
  foreach ($c in @(0, 0), @(1, 9), @(2, 18), @(3, 28)) {
    $b = Get-BarraPW $c[0] 3
    Confere "Barra em $($c[0]) de 3" "$($b.Length) $($b.Split([char]0x2588).Count - 1)" "28 $($c[1])"
  }

  # --- Entradas ---
  foreach ($c in @(@('1', '1'), @('1,3', '1 3'), @('3 1 1', '1 3'), @('2-4', '2 3 4'), @('2 a 4', '2 3 4'), @('9', ''), @('0', ''), @('4-2', ''), @('1,x', ''), @('', ''), @('1; calc', ''), @('99999999999', ''))) {
    Confere "Escolhas '$($c[0])'" ((ConvertTo-EscolhasPW $c[0] 5) -join ' ') $c[1]
  }
  Confere 'Escolha vazia tem Count 0' (ConvertTo-EscolhasPW 'x' 5).Count 0
  Confere 'Escolha única tem Count 1' (ConvertTo-EscolhasPW '2' 5).Count 1
  $PW.Entradas.Clear(); Responder 'talvez' 'SIM'; Confere 'Sim depois de inválido' (Read-SimNaoPW 'x') $true
  Responder 'NÃO'; Confere 'Não com acento' (Read-SimNaoPW 'x') $false

  # --- Datas e recomendação ---
  $ag = [datetime]'2026-12-28T15:00:00'
  foreach ($c in @(@('hoje', '2026-12-28 00:00'), @('Ontem', '2026-12-27 00:00'), @('25/12', '2026-12-25 00:00'), @('25/12 14:30', '2026-12-25 14:30'), @('25/12 às 14h30', '2026-12-25 14:30'), @('25/12/26 9h', '2026-12-25 09:00'), @('30/12', '2025-12-30 00:00'), @('30/12/2026', ''), @('31/02', ''), @('hoje 25:00', ''), @('hoje 16:00', ''), @('abc', ''))) {
    $m = ConvertTo-MomentoPW $c[0] $ag
    Confere "Data '$($c[0])'" $(if ($m) { $m.Quando.ToString('yyyy-MM-dd HH:mm') } else { '' }) $c[1]
  }
  Confere 'Data sem hora marca SoData' (ConvertTo-MomentoPW '25/12' $ag).SoData $true
  Confere 'Data com hora não marca SoData' (ConvertTo-MomentoPW '25/12 10h' $ag).SoData $false
  $pts = 1..4 | ForEach-Object { [pscustomobject]@{ Numero = $_; Data = [datetime]"2026-12-2$($_)T12:00"; Codigo = $null; Nome = "p$_"; Tipo = 0 } }
  Confere 'Recomenda o último antes' (Get-RecomendadoPW $pts (ConvertTo-MomentoPW '23/12' $ag)).Numero 2
  Confere 'Hora muda a recomendação' (Get-RecomendadoPW $pts (ConvertTo-MomentoPW '23/12 13:00' $ag)).Numero 3
  Confere 'Nada antes, nada recomendado' ($null -eq (Get-RecomendadoPW $pts (ConvertTo-MomentoPW '20/12' $ag))) $true
  $dv = [datetime]'2026-12-22T18:00:00'; $m23 = ConvertTo-MomentoPW '24/12' $ag
  Confere 'Com ameaça, recomenda ponto depois dela' (Get-RecomendadoPW $pts $m23 $dv).Numero 3
  Confere 'Ameaça mais nova que todos os pontos: nenhum' ($null -eq (Get-RecomendadoPW $pts $m23 ([datetime]'2026-12-27'))) $true
  Confere 'Sem ameaça, nada muda' (Get-RecomendadoPW $pts $m23 $null).Numero 3
  function Get-MpThreatDetection { throw 'sem Defender' }
  Confere 'Defender com erro e diário vazio: sem data' ($null -eq (Get-UltimaAmeacaPW @())) $true
  Confere 'Defender com erro: vale o diário' (Get-UltimaAmeacaPW @([pscustomobject]@{ acao = 'ameaca'; data = '2026-12-20T10:00:00' }, [pscustomobject]@{ acao = 'verificacao'; data = '2026-12-26T10:00:00' })) ([datetime]'2026-12-20T10:00:00')
  function Get-MpThreatDetection { [pscustomobject]@{ InitialDetectionTime = [datetime]'2026-12-21T09:00:00'; LastThreatStatusChangeTime = $null }; [pscustomobject]@{ InitialDetectionTime = [datetime]'2026-12-21T10:00:00'; LastThreatStatusChangeTime = [datetime]'2026-12-23T10:00:00' } }
  Confere 'Vale a data mais nova do Defender' (Get-UltimaAmeacaPW @([pscustomobject]@{ acao = 'ameaca'; data = 'lixo' })) ([datetime]'2026-12-23T10:00:00')
  Remove-Item function:\Get-MpThreatDetection

  # --- Pasta segura ---
  Initialize-PastaSeguraPW
  Confere 'Pasta nova passa' (Test-PastaSeguraPW $PW.PastaSegura) $true
  $ruim = Join-Path $tmp 'ruim'; [void][IO.Directory]::CreateDirectory($ruim)
  $acl = (Get-Item $ruim).GetAccessControl()
  $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule((New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-545'), 'Modify', 'Allow')))
  (Get-Item $ruim).SetAccessControl($acl)
  $boa = $PW.PastaSegura; $PW.PastaSegura = $ruim
  ConfereErro 'Pasta aberta a outros é recusada' { Initialize-PastaSeguraPW } 'permissões que eu não reconheço'
  # Junção e destino nascem dentro da pasta boa e herdam as permissões dela: só a checagem de junção pode recusar.
  $lig = Join-Path $boa 'ligacao'; [void][IO.Directory]::CreateDirectory("$boa\alvo"); [void](cmd /c mklink /J "$lig" "$boa\alvo")
  Confere 'Destino da junção é aceito' (Test-PastaSeguraPW "$boa\alvo") $true
  Confere 'Junção é recusada' (Test-PastaSeguraPW $lig) $false
  [IO.Directory]::Delete($lig); [IO.Directory]::Delete("$boa\alvo")
  $PW.PastaSegura = $boa

  # --- Limite de 24 horas ---
  $marca = 'PackWindowsFrequenciaAnterior'
  function LerFreq { $r = Get-RegistroPW $PW.ChaveSR $freq; if ($r.Existe) { $r.Valor } else { 'ausente' } }
  $script:lista = @(); $script:visto = $null; $script:retorno = 0; $script:aparece = $true; $script:chamadas = 0; $script:engole = 0
  function Get-ListaPontosPW { $script:lista }
  function Invoke-CriacaoPontoPW([string]$Descricao) {
    $script:chamadas++; $script:visto = LerFreq; $script:foto = Get-RegistroPW $PW.ChaveSR $marca
    if ($script:retorno -lt 0) { throw 'RPC' }
    if ($script:aparece -and $script:retorno -eq 0 -and $script:chamadas -gt $script:engole) {
      [void]($Descricao -match '\[(PW-[^\]]+)\]$')
      $script:lista = @([pscustomobject]@{ Numero = 100 + $script:lista.Count; Nome = $Descricao; Tipo = 12; Data = (Get-Date); Codigo = $Matches[1] }) + $script:lista
    }
    $script:retorno
  }
  $p = New-PontoConfirmadoPW 'teste'
  Confere 'Ponto confirmado tem código' ($p.Codigo -match '^PW-\d{8}-\d{4}-[0-9A-F]{4}$') $true
  Confere 'Limite vira 0 durante a criação' $script:visto 0
  Confere 'Limite ausente volta a ausente' (LerFreq) 'ausente'
  Set-ItemProperty $PW.ChaveSR $freq 60 -Type DWord
  [void](New-PontoConfirmadoPW 'teste'); Confere 'Limite 60 volta a 60' (LerFreq) 60
  $script:retorno = 1058; ConfereErro 'Código de erro para' { New-PontoConfirmadoPW 't' } '1058'; Confere 'Limite volta após recusa' (LerFreq) 60
  $script:retorno = -1; ConfereErro 'Exceção para' { New-PontoConfirmadoPW 't' } 'RPC'; Confere 'Limite volta após exceção' (LerFreq) 60
  Confere 'Recusa e exceção não tentam de novo' $script:chamadas 4
  $script:chamadas = 0; $script:retorno = 0; $script:aparece = $false; ConfereErro 'Ponto que não aparece para' { New-PontoConfirmadoPW 't' } 'não apareceu'; Confere 'Limite volta após sumiço' (LerFreq) 60; Confere 'Ponto que não aparece: seis tentativas e para' $script:chamadas 6
  $script:aparece = $true
  # Visto uma vez no Windows 11 25H2: o Windows responde 0 e não cria nada. A segunda tentativa resolve.
  $script:chamadas = 0; $script:engole = 1; $antes = $script:lista.Count
  $p = try { New-PontoConfirmadoPW 't' } catch { $null }
  Confere 'Primeira criação engolida: a segunda é confirmada' "$($p.Codigo -match '^PW-') $($script:chamadas) $($script:lista.Count - $antes)" 'True 2 1'
  Confere 'Segunda tentativa também usa o limite 0' $script:visto 0; Confere 'Limite volta após a segunda tentativa' (LerFreq) 60
  # Visto no Windows 11 25H2: pontos pedidos em sequência são ignorados enquanto o anterior não termina (até ~50 s).
  $script:chamadas = 0; $script:engole = 4; $antes = $script:lista.Count
  $p = try { New-PontoConfirmadoPW 't' } catch { $null }
  Confere 'Quatro criações ignoradas: a quinta é confirmada' "$($p.Codigo -match '^PW-') $($script:chamadas) $($script:lista.Count - $antes)" 'True 5 1'
  $script:chamadas = 0; $script:engole = 0; [void](New-PontoConfirmadoPW 't'); Confere 'Ponto que aparece: uma tentativa só' $script:chamadas 1
  # O ponto guarda o registro como ele estava durante a criação. Quem volta a esse ponto recebe o 0 de volta.
  function VoltarAoPonto { Set-ItemProperty $PW.ChaveSR $freq $script:visto -Type DWord; if ($script:foto.Existe) { Set-ItemProperty $PW.ChaveSR $marca $script:foto.Valor } }
  [void](New-PontoConfirmadoPW 't'); Confere 'Anotação some depois da criação' (Get-RegistroPW $PW.ChaveSR $marca).Existe $false
  VoltarAoPonto; Restore-FrequenciaPW; Confere 'Depois de restaurar: 60 volta' (LerFreq) 60
  Confere 'Depois de restaurar: anotação some' (Get-RegistroPW $PW.ChaveSR $marca).Existe $false
  Remove-ItemProperty $PW.ChaveSR $freq; [void](New-PontoConfirmadoPW 't')
  VoltarAoPonto; Restore-FrequenciaPW; Confere 'Depois de restaurar: ausente volta a ausente' (LerFreq) 'ausente'
  Set-ItemProperty $PW.ChaveSR $marca 'lixo'; Set-ItemProperty $PW.ChaveSR $freq 0 -Type DWord
  Restore-FrequenciaPW; Confere 'Anotação ilegível: volta ao padrão' (LerFreq) 'ausente'
  Set-ItemProperty $PW.ChaveSR $marca 60; Set-ItemProperty $PW.ChaveSR $freq 30 -Type DWord
  Restore-FrequenciaPW; Confere 'Valor mudado por outro fica' (LerFreq) 30
  Set-ItemProperty $PW.ChaveSR $freq 0
  Restore-FrequenciaPW; Confere 'Zero sem anotação não é do pack: fica' (LerFreq) 0
  [void](New-PontoConfirmadoPW 't'); Confere 'Quem já tinha 0 continua com 0' (LerFreq) 0

  # --- Porta única ---
  $script:prot = $true; function Test-ProtecaoPW { $script:prot }
  $script:liga = $true; function Enable-ProtecaoPW { $script:prot = $script:liga }
  $script:livre = 50GB; function Get-LivreSistemaPW { $script:livre }
  $PW.Entradas.Clear()
  Confere 'Caminho normal dá ponto' ([bool](Request-PontoPW 't').Codigo) $true
  $n = $script:lista.Count
  $script:livre = 2GB; Confere 'Disco cheio bloqueia' ($null -eq (Request-PontoPW 't')) $true; $script:livre = 50GB
  Set-ItemProperty $PW.ChaveSRPolitica DisableSR 1 -Type DWord; Confere 'Regra da empresa bloqueia' ($null -eq (Request-PontoPW 't')) $true; Remove-ItemProperty $PW.ChaveSRPolitica DisableSR
  $script:prot = $false; Responder 'n'; Confere 'Proteção recusada bloqueia' ($null -eq (Request-PontoPW 't')) $true
  $script:liga = $false; Responder 's'; Confere 'Proteção que não liga bloqueia' ($null -eq (Request-PontoPW 't')) $true
  Confere 'Nenhum bloqueio criou ponto' $script:lista.Count $n
  $script:liga = $true; Responder 's'; Confere 'Proteção ligada com permissão' ([bool](Request-PontoPW 't').Codigo) $true
  $script:retorno = 5; Confere 'Falha do Windows não devolve ponto' ($null -eq (Request-PontoPW 't')) $true; $script:retorno = 0

  # --- Ações ---
  $def = @{ Id = 'x'; Titulo = 'Teste'; Faz = '.'; Impacto = '.'; Pros = '.'; Contras = '.'; Risco = '.'; Volta = '.'; Caminho = "$chave\Acao"; Nome = 'V'; Tipo = 'DWord'; Novo = 5; AntesValido = { param($e) -not $e.Existe -or $e.Valor -in 1, 2, 5 } }
  Register-AcaoPW $def
  ConfereErro 'Ação incompleta é recusada' { Register-AcaoPW @{ Id = 'y' } } 'sem o campo'
  $sid = Get-SidPW; $p = [pscustomobject]@{ Codigo = 'PW-T'; Data = (Get-Date).AddSeconds(-5) }
  function LerV { $r = Get-RegistroPW "$chave\Acao" 'V'; if ($r.Existe) { $r.Valor } else { 'ausente' } }
  ConfereErro 'Fora do catálogo' { Invoke-AcaoPW 'z' $sid } 'fora do catálogo'
  ConfereErro 'Outra conta' { Invoke-AcaoPW 'x' 'S-1-5-21-1' } 'outra conta'
  Confere 'Nada mudou até aqui' (LerV) 'ausente'
  Confere 'Aplica' (Invoke-AcaoPW 'x' $sid) 'feito'; Confere 'Valor novo' (LerV) 5
  Confere 'Repetir não faz nada' (Invoke-AcaoPW 'x' $sid) 'ja-estava'
  $ab = @(Get-AcoesAbertasPW); Confere 'Uma alteração aberta' $ab.Count 1
  Confere 'Lista mostra a mudança do ponto' (Get-MudancasPontoPW $p @(Get-DiarioPW)) 'Teste'
  Undo-AcaoPW $ab[0] $sid; Confere 'Desfaz para ausente' (LerV) 'ausente'
  Confere 'Nada aberto depois' @(Get-AcoesAbertasPW).Count 0
  Confere 'Lista mostra desfeita' (Get-MudancasPontoPW $p @(Get-DiarioPW)) 'Teste (já desfeita)'
  Confere 'Ponto mais novo que as mudanças não lista nada' (Get-MudancasPontoPW ([pscustomobject]@{ Data = (Get-Date).AddHours(1) }) @(Get-DiarioPW)) 'O pack não anotou nenhuma mudança depois deste ponto.'
  Set-ItemProperty "$chave\Acao" V 2 -Type DWord
  [void](Invoke-AcaoPW 'x' $sid); Undo-AcaoPW @(Get-AcoesAbertasPW)[0] $sid; Confere 'Desfaz para 2' (LerV) 2
  Set-ItemProperty "$chave\Acao" V 77; ConfereErro 'Valor desconhecido fica' { Invoke-AcaoPW 'x' $sid } 'não é um dos'; Confere 'Continua 77' (LerV) 77
  Set-ItemProperty "$chave\Acao" V 1; [void](Invoke-AcaoPW 'x' $sid); Set-ItemProperty "$chave\Acao" V 9
  $r = @(Get-AcoesAbertasPW)[0]; ConfereErro 'Outro programa mudou' { Undo-AcaoPW $r $sid } 'Outro programa'; Confere 'Continua 9' (LerV) 9
  Set-ItemProperty "$chave\Acao" V 5
  $f = $r.PSObject.Copy(); $f.antes = [pscustomobject]@{ existe = $true; valor = 666 }; ConfereErro 'Diário adulterado' { Undo-AcaoPW $f $sid } 'não é válido'
  $f = $r.PSObject.Copy(); $f.acao = 'inventada'; ConfereErro 'Ação do futuro' { Undo-AcaoPW $f $sid } 'versão mais nova'
  [IO.File]::AppendAllText((Join-Path $PW.PastaSegura 'diario.jsonl'), '{"uid":"cort'); Confere 'Linha cortada não derruba' @(Get-AcoesAbertasPW).Count 1
  # Menu Desfazer inteiro, com respostas prontas.
  [IO.File]::AppendAllText((Join-Path $PW.PastaSegura 'diario.jsonl'), "`r`n")
  $PW.Entradas.Clear(); Responder '1' 's' ''; Invoke-DesfazerPW $sid; Confere 'Menu Desfazer volta a 1' (LerV) 1
  # Listagem de 7 pontos em duas páginas.
  $script:lista = 1..7 | ForEach-Object { [pscustomobject]@{ Numero = $_; Data = (Get-Date).AddDays(-$_); Codigo = $null; Nome = "Ponto $_"; Tipo = $_ } }
  Responder '' '0'; Invoke-ListarPW; Confere 'Listar consome as duas respostas' $PW.Entradas.Count 0
  $script:lista = @(); Responder ''; Invoke-ListarPW; Confere 'Lista vazia não quebra' $PW.Entradas.Count 0
  $script:tela = ''; Responder ''; Invoke-ListarPW
  Confere 'Lista vazia sugere criar um ponto' ($script:tela -match 'Criar um\s+ponto\s+agora') $true
  $script:lista = $pts; Responder 'xyz' 'hoje' ''; Invoke-RecomendarPW; Confere 'Recomendar repete após erro' $PW.Entradas.Count 0

  # --- Conferência ---
  $s = [pscustomobject]@{ Alvo = 'win11'; Build = 26300; Lancamento = ''; Revisao = 1 }
  $bom = @{ build = '26300'; alvo = 'win11'; versao = $PW.Versao }
  Confere 'Conferência boa passa' @(Test-ConferenciaPW $s $bom).Count 0
  Confere 'Sem coleta para' @(Test-ConferenciaPW $s @{}).Count 1
  Confere 'Versão trocada para' @(Test-ConferenciaPW $s @{ build = '26300'; alvo = 'win11'; versao = '9' }).Count 1
  $s.Alvo = 'win10'; Confere 'Windows trocado para' (@(Test-ConferenciaPW $s $bom).Count -gt 0) $true
  $s.Alvo = 'nenhum'; Confere 'Server para' @(Test-ConferenciaPW $s $bom).Count 1

  # --- Relatório ---
  $ach = @((New-AchadoPW 0 'D0' 'tudo certo'), (New-AchadoPW -1 'D9' 'não li'), (New-AchadoPW 3 'D3' 'Programa C:\Users\Fulano\x.exe' 'faça' @('PC-DO-FULANO')), (New-AchadoPW 1 'D1' 'aviso'))
  Confere 'Ordem por gravidade' ((Get-OrdemPW $ach | ForEach-Object { $_.Codigo }) -join ' ') 'D3 D1 D9 D0'
  $c = (ConvertTo-CompartilhavelPW $ach @{ Windows = 'W'; Usuario = 'Fulano'; Nome = 'PC-DO-FULANO' }) -join "`n"
  Confere 'Texto para compartilhar sem dados pessoais' ($c -match 'Fulano|Users|Programa') $false
  $ct = $PW.Conta; $nc = $PW.NomeConta; $PW.Conta = 'C:\Users\Teste'; $PW.NomeConta = 'Teste'
  Confere 'Nome comum não estraga o texto' (Hide-NomePW 'respondeu bem durante este teste') 'respondeu bem durante este teste'
  Confere 'Nome comum some do caminho e da conta' (Hide-NomePW 'C:\Users\Teste\a.exe de PC\Teste') '%USERPROFILE%\a.exe de PC\(usuário)'
  $PW.Conta = 'C:\Users\Fulano'; $PW.NomeConta = 'Fulano'
  Confere 'Nome próprio some também solto' (Hide-NomePW 'conta fulano') 'conta (usuário)'
  $PW.Conta = $ct; $PW.NomeConta = $nc
  Confere 'Texto para compartilhar tem o código' ($c -match 'GRAVE: D3') $true
  Confere 'Linhas cabem na tela' (@(Split-LinhaPW ('palavra ' * 60) 74 | Where-Object { $_.Length -gt 74 }).Count) 0

  # --- Mensagens de erro ---
  $pc = $env:COMPUTERNAME
  $sujo = "falha em \\$pc\x de 192.168.0.15 e fe80::1c2a:9bff:fe10:22 mac AA-BB-CC-11-22-33 sid S-1-5-21-111-222-333-1001 às 12:34:56 build 10.0.26300"
  Confere 'Copiar erro esconde PC, IP, MAC e SID' (Hide-DadosPW $sujo) 'falha em \\(este PC)\x de (IP) e (IP) mac (MAC) sid (SID) às 12:34:56 build 10.0.26300'

  function Pegar([scriptblock]$Bloco) { try { & $Bloco } catch { return $_ } }
  $mod = Join-Path $tmp 'mods\QuebradoPW'; [void][IO.Directory]::CreateDirectory($mod)
  Set-Content "$mod\QuebradoPW.psd1" "@{ ModuleVersion = '1.0'; RootModule = 'QuebradoPW.psm1'; FunctionsToExport = @('Get-QuebradoPW') }"
  Set-Content "$mod\QuebradoPW.psm1" "throw 'quebrado'"
  $caminhos = $env:PSModulePath; $env:PSModulePath = (Join-Path $tmp 'mods') + ";$caminhos"
  $err = Pegar { Get-QuebradoPW }
  $env:PSModulePath = $caminhos
  Confere 'Módulo que não carrega tem código próprio' (Get-ExplicacaoPW $err).Codigo 'PW-MODULO'
  Confere 'Causa embrulhada continua reconhecida' (Get-ExplicacaoPW (Pegar { throw (New-Object Exception('fora', $err.Exception)) })).Codigo 'PW-MODULO'
  Confere 'Acesso negado' (Get-ExplicacaoPW (Pegar { throw (New-Object UnauthorizedAccessException) })).Codigo 'PW-ACESSO'
  Confere 'Arquivo em uso' (Get-ExplicacaoPW (Pegar { throw (New-Object IO.IOException('x', -2147024864)) })).Codigo 'PW-EM-USO'
  Confere 'Disco cheio' (Get-ExplicacaoPW (Pegar { throw (New-Object IO.IOException('x', -2147024784)) })).Codigo 'PW-ESPACO'
  Confere 'Sem internet' (Get-ExplicacaoPW (Pegar { throw 'DISM falhou: 0x800f0954' })).Codigo 'PW-INTERNET'
  Confere 'Ferramenta ausente' (Get-ExplicacaoPW (Pegar { Nao-ExisteEsteComandoPW })).Codigo 'PW-FERRAMENTA'
  Confere 'Erro desconhecido' (Get-ExplicacaoPW (Pegar { throw 'algo novo' })).Codigo 'PW-GERAL'
  $a = New-ErroPW 'nao-mudou' 'Não mudei: x' (Pegar { throw (New-Object UnauthorizedAccessException('negado em 10.0.0.9')) })
  Confere 'Cartão de erro: o que fazer' ([bool]$a.Fazer) $true
  Confere 'Cartão de erro: duas linhas' $a.Detalhes.Count 2
  Confere 'Cartão de erro: detalhe técnico com código e sem IP' ($a.Detalhes[1] -like 'Detalhe técnico (PW-ACESSO): negado em (IP)*') $true

  # --- Erros do Windows, com eventos inventados ---
  . (Carregar 'Diagnostico')
  function Ev([string]$Prov, [int]$Id, [string[]]$Campos) {
    [pscustomobject]@{ ProviderName = $Prov; Id = $Id; TimeCreated = Get-Date; Properties = @($Campos | ForEach-Object { [pscustomobject]@{ Value = $_ } }) }
  }
  $scm = 'Service Control Manager'
  $script:evSis = @((Ev $scm 7009 '30000', 'Alfa'), (Ev $scm 7000 'Alfa', '%%1053'), (Ev $scm 7009 '30000', 'Beta'), (Ev $scm 7023 'Mapas', '%%1'))
  $script:evApp = @((Ev 'Application Error' 1000 'Explorer.EXE', '1', '0', 'x.dll'), (Ev 'Application Error' 1000 'jogo.exe', '1', '0', 'x.dll'))
  function Get-EventosPW($Filtro, $Max) { if ($Filtro.LogName -eq 'System') { $script:evSis } else { $script:evApp } }
  $e = @(Test-ErrosPW)
  $serv = @($e | Where-Object Codigo -eq 'ERRO-SERVICO')
  Confere 'Falha com 7009 e 7000 conta uma vez' (@($serv | Where-Object { $_.Titulo -match 'Alfa' -and $_.Titulo -match ' 1 vez ' }).Count) 1
  Confere '7009 sozinho não some' (@($serv | Where-Object { $_.Titulo -match 'Beta' }).Count) 1
  Confere 'Outros erros de serviço aparecem' ((($e | ForEach-Object { "$($_.Titulo) $($_.Detalhes)" }) -join ' ') -match '7023\): 1 vez') $true
  Confere 'Explorer não recebe conselho de reinstalar' (@($e | Where-Object { $_.Titulo -match '^explorer' })[0].Fazer -match 'loja') $false
  Confere 'Programa de terceiro recebe conselho de reinstalar' (@($e | Where-Object { $_.Titulo -match '^jogo' })[0].Fazer -match 'loja') $true
  function New-Caso($Codigo, $Titulo) { New-AchadoPW 2 $Codigo $Titulo 'x' @() }
  Confere 'Sem conserto quando é só desligamento' (Get-ConsertosPW @((New-Caso 'DESLIGOU-SEM-AVISO' 'x'), (New-Caso 'APP-FECHOU' 'jogo.exe fechou'))).Count 0
  $c = Get-ConsertosPW @((New-Caso 'ERRO-ATUALIZACAO' 'x'), (New-Caso 'APP-FECHOU' 'explorer.exe fechou'), (New-Caso 'ESPACO-SISTEMA' 'x'))
  Confere 'Conserto do Windows e do espaço' (($c | ForEach-Object { $_.Pasta }) -join ' ') 'Reparo-do-Windows Limpeza'
  Confere 'Explorer sozinho leva ao reparo' (Get-ConsertosPW @(New-Caso 'APP-FECHOU' 'explorer.exe fechou'))[0].Pasta 'Reparo-do-Windows'
  Confere 'Disco com defeito ensina a opção 2' ((Get-ConsertosPW @(New-Caso 'ERRO-ARQUIVOS-DISCO' 'x'))[0].Passos[0] -match 'Verificar o disco do Windows') $true
  Confere 'Processador limitado e falta de memória têm conserto' (((Get-ConsertosPW @((New-Caso 'CPU-LIMITADA' 'x'), (New-Caso 'JOGO-RAM' 'x'))) | ForEach-Object { $_.Pasta }) -join ' ') 'FPS Processos-e-Boot'
  Confere 'Número com vírgula' (Get-NumeroPW 534.94) '534,9'
  Confere 'Singular' (Get-QtdPW 1 'item' 'itens') '1 item'
  Confere 'Plural' (Get-QtdPW 0 'item' 'itens') '0 itens'
  $am = 1..12 | ForEach-Object { [pscustomobject]@{ Cpu = 40.5; Vel = 100; Lim = 100; Ram = 8192; Commit = 40; Disco = 5; Gpu = 80; Nv = $false; GTemp = $null; GUso = $null; GMot = 0; Vram = $null; VramTotal = $null } }
  Confere 'Medição sem gargalo' ((ConvertTo-AchadosMedicaoPW $am @{} | ForEach-Object { $_.Codigo }) -join ' ') 'JOGO JOGO-MEDIAS'
  $am | ForEach-Object { $_.Ram = 500 }
  Confere 'Medição acha falta de RAM' ((ConvertTo-AchadosMedicaoPW $am @{} | ForEach-Object { $_.Codigo }) -join ' ') 'JOGO-RAM JOGO-MEDIAS'
  function Get-JogosAbertosPW { Get-Process -Id $PID }
  function Get-AmostraPW { $am[0] }
  function Show-ResultadoPW($A) { $script:vistos = @($A) }
  $PW.Entradas = New-Object Collections.Queue; $PW.Entradas.Enqueue('1')
  Invoke-MedicaoPW -Segundos 1
  Confere 'Medição vai do menu ao resultado' $script:vistos[0].Codigo 'JOGO-POUCO-TEMPO'
  Confere 'Título com acento certo' $PW.Titulo 'Diagnóstico'
  # Limpeza: tudo dentro da pasta de teste.
  . (Carregar 'Limpeza')
  $lz = Join-Path $tmp 'limpeza'
  $PW.Windows = "$lz\Windows"; $PW.Dados = "$lz\Dados"; $PW.Conta = "$lz\Conta"
  $PW.PastaSegura = "$lz\Segura"
  $fora = "$lz\Fora"
  foreach ($d in "$lz\Windows\Temp\velha\funda", "$lz\Windows\Temp\ja-vazia", "$lz\Windows\Temp\Low", "$lz\Windows\Prefetch\ReadyBoot", "$lz\Windows\Minidump", "$lz\Dados\Microsoft\Windows\WER\ReportArchive\r1", "$lz\Conta\AppData\Local\Temp", "$lz\Conta\AppData\Local\CrashDumps", "$lz\Segura", $fora) { [void](New-Item $d -ItemType Directory -Force) }
  function Velho([string]$C, [int]$Dias = 60) { [IO.File]::WriteAllText($C, 'x' * 100); [IO.File]::SetCreationTime($C, (Get-Date).AddDays(-$Dias)); [IO.File]::SetLastWriteTime($C, (Get-Date).AddDays(-$Dias)) }
  $wt = "$lz\Windows\Temp"
  foreach ($c in "$wt\a.tmp", "$wt\velha\b.tmp", "$wt\velha\funda\c.tmp", "$wt\Low\d.tmp", "$wt\so-leitura.tmp", "$wt\em-uso.tmp", "$wt\[colchete].tmp", "$fora\documento.txt", "$lz\Windows\MEMORY.DMP", "$lz\Windows\outro.dmp", "$lz\Windows\Minidump\mini.dmp", "$lz\Windows\Prefetch\VELHO.EXE-1.pf", "$lz\Windows\Prefetch\Layout.ini", "$lz\Windows\Prefetch\AgGlobal.db", "$lz\Windows\Prefetch\ReadyBoot\x.pf", "$lz\Dados\Microsoft\Windows\WER\ReportArchive\r1\Report.wer", "$lz\Conta\AppData\Local\CrashDumps\jogo.dmp", "$lz\Conta\AppData\Local\CrashDumps\meu.txt", "$lz\Conta\AppData\Local\Temp\e.tmp") { Velho $c }
  (Get-Item -LiteralPath "$wt\so-leitura.tmp").IsReadOnly = $true
  [IO.File]::WriteAllText("$wt\novo.tmp", 'x')
  Velho "$wt\copiado-ontem.tmp"; [IO.File]::SetCreationTime("$wt\copiado-ontem.tmp", (Get-Date).AddDays(-1))
  Velho "$wt\alterado-ontem.tmp"; [IO.File]::SetLastWriteTime("$wt\alterado-ontem.tmp", (Get-Date).AddDays(-1))
  Velho "$lz\Windows\Prefetch\NOVO.EXE-2.pf" 3
  [void](New-Item "$wt\atalho" -ItemType Junction -Value $fora)
  foreach ($d in "$wt\velha\funda", "$wt\velha", "$wt\ja-vazia", "$wt\Low") { [IO.Directory]::SetCreationTime($d, (Get-Date).AddDays(-60)); [IO.Directory]::SetLastWriteTime($d, (Get-Date).AddDays(-60)) }
  function Get-InicioSessaoPW { (Get-Date).AddHours(-2) }
  Initialize-ApagarPW
  $li = @(Get-ItensLimpezaPW)
  Confere 'Limpeza tem 5 itens' (($li | ForEach-Object { $_.Id }) -join ' ') 'temp-conta temp-windows relatorios tela-azul prefetch'
  Confere 'Nenhum item cita pasta proibida' (@($li | ForEach-Object { $_.Locais.Raiz } | Where-Object { $_ -match 'SoftwareDistribution|WinSxS|Downloads|Recycle|Windows\.old|DeliveryOptimization|D3DSCache|DXCache' }).Count) 0
  function Achar([string]$Id) { $i = $li | Where-Object Id -eq $Id; Find-AntigosPW $i (Get-LimitePW $i) }
  function Nomes($A) { ($A.Arquivos | ForEach-Object { [IO.Path]::GetFileName($_) } | Sort-Object) -join ' ' }
  $a = Achar 'temp-windows'
  Confere 'Acha só os antigos, sem seguir atalho' (Nomes $a) '[colchete].tmp a.tmp b.tmp c.tmp d.tmp em-uso.tmp'
  Confere 'Prefetch: só .pf parado há mais de 7 dias' (Nomes (Achar 'prefetch')) 'VELHO.EXE-1.pf'
  Confere 'Tela azul: só o MEMORY.DMP' (Nomes (Achar 'tela-azul')) 'MEMORY.DMP'
  Confere 'Relatórios: pastas certas e só .dmp' (Nomes (Achar 'relatorios')) 'jogo.dmp Report.wer'
  Confere 'Temporários da conta' (Nomes (Achar 'temp-conta')) 'e.tmp'
  $lim = (Get-Date).AddDays(-7); $ft = $lim.ToFileTimeUtc()
  Confere 'Real recusa atalho de pasta' ([PwArquivo]::Real("$wt\atalho")) ''
  Confere 'Caminho por dentro do atalho é recusado' ([PwArquivo]::Apagar("$wt\atalho\documento.txt", $ft, $false)) 3
  Confere 'Arquivo recente é recusado na hora' ([PwArquivo]::Apagar("$wt\novo.tmp", $ft, $false)) 2
  Confere 'Só leitura é recusado na hora' ([PwArquivo]::Apagar("$wt\so-leitura.tmp", $ft, $false)) 2
  Confere 'Pasta cheia não sai' ([PwArquivo]::Apagar("$wt\velha", $ft, $true)) 1
  $trava = [IO.File]::Open("$wt\em-uso.tmp", 'Open', 'Read', 'ReadWrite')
  Velho "$wt\some.tmp"; $a = Achar 'temp-windows'; [IO.File]::SetLastWriteTime("$wt\some.tmp", (Get-Date))
  $r = Remove-AntigosPW $a $lim
  $trava.Close()
  Confere 'Conta certa: apagados, em uso, mudaram' "$($r.Apagados) $($r.EmUso) $($r.Mudaram) $($r.Fora) $($r.Bytes)" '5 1 1 0 500'
  Confere 'O documento fora da pasta continua' (Test-Path "$fora\documento.txt") $true
  Confere 'O que ficou na pasta' ((Get-ChildItem -LiteralPath $wt -Force | Sort-Object Name | ForEach-Object Name) -join ' ') 'alterado-ontem.tmp atalho copiado-ontem.tmp em-uso.tmp ja-vazia Low novo.tmp so-leitura.tmp some.tmp'
  Confere 'Pastas que esvaziaram saem' $r.Pastas 2
  # Raiz trocada por atalho
  [IO.Directory]::Delete("$lz\Conta\AppData\Local\CrashDumps", $true); [void](New-Item "$lz\Conta\AppData\Local\CrashDumps" -ItemType Junction -Value $fora)
  Velho "$fora\seu.dmp"
  $a = Achar 'relatorios'
  Confere 'Pasta principal trocada por atalho é pulada' "$($a.Recusadas.Count) $(Nomes $a)" '1 Report.wer'
  $PW.LimiteArquivos = 0; Confere 'Limite de arquivos para a busca' (Achar 'prefetch').Estourou $true; $PW.LimiteArquivos = 200000
  $PW.LimiteBytes = 50; Confere 'Limite de tamanho para a busca' (Achar 'prefetch').Estourou $true; $PW.LimiteBytes = 30GB
  # Caminho completo do item. Request-PontoPW de mentira: se alguém chamar, o teste vê
  function Get-LivreSistemaPW { 2GB }
  $script:criou = 0; function Request-PontoPW { $script:criou++ }
  function Add-DiarioPW($E) { $script:dia += @($E) }; $script:dia = @()
  $pf = $li | Where-Object Id -eq 'prefetch'; $pfv = "$lz\Windows\Prefetch\VELHO.EXE-1.pf"
  $PW.Entradas = New-Object Collections.Queue; Responder 'n' ''; Invoke-ItemLimpezaPW $pf
  Confere 'Responder não: nada sai' "$(Test-Path $pfv) $($script:dia.Count)" 'True 0'
  $script:tela = ''; Responder 's' ''; Invoke-ItemLimpezaPW $pf
  Confere 'Sai, fica no diário e não cria ponto' "$(Test-Path $pfv) $(($script:dia | ForEach-Object { $_.estado }) -join ',') $($script:criou)" 'False inicio,feito 0'
  Confere 'A tela avisa que não tem volta' ($script:tela -match 'não tem volta') $true
  Confere 'Sobram Layout, banco e ReadyBoot' ((Get-ChildItem "$lz\Windows\Prefetch" | Sort-Object Name | ForEach-Object Name) -join ' ') 'AgGlobal.db Layout.ini NOVO.EXE-2.pf ReadyBoot'
  Initialize-PastasLimpezaPW 'S-1-5-21-1-1-1-9999'
  Confere 'Outra conta: temporários desligados' ([bool]@(Get-ItensLimpezaPW)[0].Bloqueio) $true
  Initialize-PastasLimpezaPW (Get-SidPW)
  Confere 'Mesma conta: pasta certa' ("$($PW.Conta)\AppData\Local" -eq [Environment]::GetFolderPath('LocalApplicationData')) $true
  [IO.Directory]::Delete("$lz\Windows\Temp\atalho"); [IO.Directory]::Delete("$lz\Conta\AppData\Local\CrashDumps")
  (Get-Item -LiteralPath "$wt\so-leitura.tmp").IsReadOnly = $false
  # ---- Reparo: leitura do registro do Windows com arquivos de mentira ----
  . (Carregar 'Reparo-do-Windows')
  $cb = Join-Path $tmp 'cbs'; [void](New-Item -ItemType Directory $cb)
  function Registro([string]$Arq, [string[]]$Linhas) { [IO.File]::WriteAllLines("$cb\$Arq", $Linhas) }
  $ini = (Get-Date).AddMinutes(-5); $h = (Get-Date).AddMinutes(-2).ToString('yyyy-MM-dd HH:mm:ss'); $velho = $ini.AddHours(-1).ToString('yyyy-MM-dd HH:mm:ss')
  $fim = "$h, Info                  CSI    0000012a [SR] Verify complete"
  Registro 'CBS.log' "$h, Info                  CSI    00000129 Warning: Overlap: Directory \??\C:\Windows\system32\drivers\pt-BR\ is owned twice", $fim
  $r = Read-CbsPW $ini $cb; Confere 'Aviso de pasta com dois donos não é defeito' "$($r.Conferiu) $($r.Nomes.Count)" 'True 0'
  Registro 'CBS.log' "$h, Info                  CSI    00000129 Hashes for file member [l:11]'charmap.exe' do not match.", "$h, Info                  CSI    00000130 [SR] Repairing file \??\C:\Windows\System32\\charmap.exe from store", "$h, Info                  CSI    00000131 [SR] Cannot repair member file [l:12]'eudcedit.exe' of Microsoft-Windows-EUDCEdit, version 10.0", "$h, Info                  CSI    00000133 [SR] Could not reproject corrupted file \??\C:\Windows\System32\\eudcedit.exe; source file in store is also corrupted", "$h, Info                  CSI    00000132 [SR] Cannot repair member file [l:7]`"abc.dll`" of X, version 10.0", $fim
  Confere 'Nomes certos e sem repetir' ((Read-CbsPW $ini $cb).Nomes -join ' ') 'abc.dll charmap.exe eudcedit.exe'
  # No Windows real a pasta mostra a data do CBS.log com atraso, porque ele fica aberto.
  (Get-Item "$cb\CBS.log").LastWriteTime = $ini.AddHours(-1)
  Confere 'CBS.log com data atrasada na pasta ainda conta' ((Read-CbsPW $ini $cb).Nomes.Count) 3
  Registro 'CBS.log' "$velho, Info                  CSI    00000129 Hashes for file member [l:11]'charmap.exe' do not match.", "$velho, Info                  CSI    0000012a [SR] Verify complete"
  $r = Read-CbsPW $ini $cb; Confere 'Linha de conferência antiga não conta' "$($r.Conferiu) $($r.Nomes.Count)" 'False 0'
  Registro 'CbsPersist_1.log' "$h, Info                  CSI    00000129 Hashes for file member [l:5]'x.dll' do not match."; Registro 'CBS.log' $fim
  $r = Read-CbsPW $ini $cb; Confere 'Registro trocado no meio da conferência' "$($r.Conferiu) $($r.Nomes -join ' ')" 'True x.dll'
  # ---- Reparo: o mesmo arquivo com dois donos no Windows (visto no 25H2 em pt-BR com o Appx.psd1) ----
  $ws = Join-Path $tmp 'winsxs'
  function Dono([string]$Pasta, [string]$Texto, [string]$Arq = 'Appx.psd1') { [void](New-Item -ItemType Directory "$ws\$Pasta" -Force); [IO.File]::WriteAllText("$ws\$Pasta\$Arq", $Texto); (Get-FileHash -LiteralPath "$ws\$Pasta\$Arq" -Algorithm SHA256).Hash.ToLowerInvariant() }
  function Troca([string]$E, [string]$A, [string]$Arq = 'Appx.psd1') { "$h, Info                  CSI    000001af Hashes for file member [l:9]'$Arq' do not match."; " Expected: {l:32 ml:33 b:$E}."; " Actual: {l:32 b:$A}."; "$h, Info                  CSI    000001b0 [SR] Repairing file \??\C:\WINDOWS\System32\pt-BR\\$Arq from store" }
  function Ler { $r = Read-CbsPW $ini $cb $ws; "$($r.Conferiu) defeito=$($r.Nomes -join ' ') dois=$($r.DoisDonos -join ' ')" }
  $script:assina = 'Valid'; function Get-AuthenticodeSignature($LiteralPath) { [pscustomobject]@{ Status = $script:assina; IsOSBinary = $true } }
  $dA = Dono 'amd64_ms.a..ands.core.resources_31bf_10.0.26100.5074_pt-br_7592' 'dono A'
  $dB = Dono 'msil_ms.a...commands.resources_31bf_10.0.26100.5074_pt-br_2116' 'dono B'
  $dV = Dono 'amd64_ms.a..ands.core.resources_31bf_10.0.26100.1_pt-br_1111' 'dono A antigo'
  $dE = Dono 'amd64_ms.a..ands.core.resources_31bf_10.0.26100.5074_en-us_3333' 'dono A em ingles'
  $dW = Dono 'msil_ms.a...commands.resources_31bf_10.0.26100.1_pt-br_4444' 'dono B antigo'
  Registro 'CbsPersist_1.log' ''
  Registro 'CBS.log' ((Troca $dA $dB) + $fim); Confere 'Dois donos: não é defeito' (Ler) 'True defeito= dois=Appx.psd1'
  Registro 'CBS.log' ((Troca $dB $dA) + $fim); Confere 'Dois donos, no sentido contrário' (Ler) 'True defeito= dois=Appx.psd1'
  Registro 'CBS.log' ((Troca $dB $dA) + (Troca $dB $dA) + $fim); Confere 'Dois donos citados duas vezes' (Ler) 'True defeito= dois=Appx.psd1'
  Registro 'CBS.log' ((Troca $dA ('0' * 64)) + $fim); Confere 'Conteúdo desconhecido é defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' ((Troca $dA $dB) + (Troca $dA ('0' * 64)) + $fim); Confere 'Um caso bom não esconde um ruim' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' ((Troca $dA $dV) + $fim); Confere 'Versão antiga do mesmo dono é defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' ((Troca $dA $dW) + $fim); Confere 'Versão antiga do outro dono é defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' ((Troca $dA $dE) + $fim); Confere 'Outro idioma do mesmo dono é defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' (@(Troca $dA $dB)[0..2] + $fim); Confere 'Sem a linha do arquivo, fica como defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' (@(Troca $dA $dB)[0, 3] + $fim); Confere 'Sem os dois códigos, fica como defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' ((Troca $dA $dB) + "$h, Info                  CSI    00000131 [SR] Cannot repair member file [l:9]'Appx.psd1' of X, version 10.0" + $fim); Confere 'Windows não consegue reparar: é defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Registro 'CBS.log' ((Troca $dA $dB) + "$h, Info                  CSI    00000131 [SR] Cannot repair member file [l:12]'eudcedit.exe' of X, version 10.0" + $fim); Confere 'Dois donos ao lado de um defeito de verdade' (Ler) 'True defeito=eudcedit.exe dois=Appx.psd1'
  $script:assina = 'NotSigned'; Registro 'CBS.log' ((Troca $dA $dB) + $fim); Confere 'Sem assinatura válida é defeito' (Ler) 'True defeito=Appx.psd1 dois='
  function Get-AuthenticodeSignature($LiteralPath) { throw 'sem leitura' }; Confere 'Assinatura ilegível: fica como defeito' (Ler) 'True defeito=Appx.psd1 dois='
  Remove-Item function:Get-AuthenticodeSignature
  # ---- Reparo: caminhos do menu, com as ferramentas do Windows trocadas por respostas prontas ----
  $sr = @{ Sfc = @(); Dism = @(); Chk = @(); Pend = $false; Bat = $false; Livre = 50GB; Ponto = $true; Fis = ''; Saude = 'boa'; Marcada = $false; Aceita = 'Y'; Cod = 0 }
  $chamou = New-Object Collections.ArrayList
  function Sfc([bool]$C, [string[]]$N = @()) { [pscustomobject]@{ Conferiu = $C; Nomes = @($N | Where-Object { $_ }) } }
  function Invoke-SfcPW($Modo, $Texto) { [void]$chamou.Add("sfc$Modo"); $x, $sr.Sfc = $sr.Sfc; if ($x -is [string]) { throw $x }; $x }
  function Invoke-DismPW($Acao, $Texto) { [void]$chamou.Add($Acao); $x, $sr.Dism = $sr.Dism; if ($x -like 'erro*') { throw $x }; [pscustomobject]@{ Saude = $x; Reiniciar = $false } }
  function Invoke-ChkdskPW($Argumentos, $Texto, $Resposta) { [void]$chamou.Add("chkdsk $Argumentos $Resposta".Trim()); if ($Resposta -ceq $sr.Aceita) { $sr.Marcada = $true }; $sr.Cod }
  function Get-SaudeVolumePW { if ($sr.Saude) { $sr.Saude } else { throw 'sem resposta' } }
  function Test-CorrecaoMarcadaPW { $sr.Marcada }
  function Get-FalhaFisicaPW { if ($sr.Fis -eq 'erro') { throw 'sem leitura' }; $sr.Fis }
  function Test-BateriaPW { $sr.Bat }
  function Test-ReinicioPendentePW { $sr.Pend }
  function Get-LivreSistemaPW { $sr.Livre }
  function Request-PontoPW($Motivo) { [void]$chamou.Add('ponto'); if ($sr.Ponto) { [pscustomobject]@{ Codigo = 'PW-T'; Nome = 'PW-T' } } }
  function Add-DiarioPW($E) { $script:dia += @($E) }
  function Request-ReinicioPW { $script:pediu = $true }
  $ir = Get-ItensReparoPW
  function Item([int]$N, [string[]]$Resp) { $chamou.Clear(); $script:dia = @(); $script:tela = ''; $PW.Entradas = New-Object Collections.Queue; Responder @Resp; Invoke-ItemReparoPW $ir[$N - 1] }
  function Menu { (Get-MenuReparoPW).Keys -join '' }
  function Est { "$($Estado.Arquivos)/$($Estado.Loja)/$($Estado.Disco)" }
  function Dia { ($script:dia | ForEach-Object { $_.estado }) -join ',' }
  Confere 'Cada opção tem os sete textos' @($ir | Where-Object { $o = $_; @('Titulo', 'Faz', 'Impacto', 'Pros', 'Contras', 'Risco', 'Volta' | Where-Object { -not $o[$_] }).Count }).Count 0
  Confere 'Reparo escondido no começo' (Menu) '12'
  $sr.Dism = @('Healthy'); $sr.Sfc = @((Sfc $true)); Item 1 's', ''
  Confere 'Conferência limpa' "$(Est) $(Menu) $($chamou -join ' ')" 'limpo/limpo/ 12 ScanHealth sfc/verifyonly'
  Confere 'Não promete PC limpo' ($script:tela -match 'nestes testes' -and $script:tela -notmatch 'PC (está )?limpo') $true
  $dois = Sfc $true; $dois | Add-Member DoisDonos @('Appx.psd1'); $sr.Dism = @('Healthy'); $sr.Sfc = @($dois); Item 1 's', ''
  Confere 'Dois donos: a tela explica e o reparo não aparece' "$(Est) $(Menu) $($script:tela -match 'Appx\.psd1') $($script:tela -match 'corrompidos? no Windows:')" 'limpo/limpo/ 12 True False'
  $sr.Dism = @('Healthy'); $sr.Sfc = @((Sfc $true 'charmap.exe')); Item 1 's', 'n', ''
  Confere 'Arquivo corrompido libera a opção 3' "$(Est) $(Menu) $($script:tela -match 'charmap.exe')" 'defeito/limpo/ 123 True'
  $sr.Sfc = @((Sfc $true 'charmap.exe'), (Sfc $true)); Item 3 's', ''
  Confere 'Reparo roda sem criar ponto e confere depois' "$($chamou -join ' ') $(Dia) $(Menu)" 'sfc/scannow sfc/verifyonly inicio,feito 12'
  $Estado.Arquivos = 'defeito'; $Estado.Loja = 'defeito'; $sr.Dism = @('Healthy'); $sr.Sfc = @((Sfc $true), (Sfc $true)); Item 3 's', ''
  Confere 'Originais com defeito: DISM antes do SFC' "$($chamou -join ' ')" 'RestoreHealth sfc/scannow sfc/verifyonly'
  $Estado.Arquivos = 'defeito'; $Estado.Loja = 'defeito'; $sr.Dism = @('erro 0x800f081f'); Item 3 's', ''
  Confere 'DISM sem originais: para e explica' "$($chamou -join ' ') $(Dia) $($script:tela -match 'não encontrou os arquivos originais')" 'RestoreHealth inicio,falhou True'
  $sr.Dism = @('Repairable'); Item 3 's', ''; Confere 'DISM não recuperou: não roda o SFC' ($chamou -join ' ') 'RestoreHealth'
  Item 3 'n', ''; Confere 'Responder não: nada é reparado' "$($chamou.Count)" '0'
  $sr.Bat = $true; Item 3 ''; Confere 'Na bateria: não repara' $chamou.Count 0; $sr.Bat = $false
  $sr.Livre = 2GB; Item 3 ''; Confere 'Disco cheio: não repara' $chamou.Count 0; $sr.Livre = 50GB
  $script:pediu = $false; $sr.Pend = $true; Item 3 ''; Confere 'Reinício pendente pede o botão' $script:pediu $true; Confere 'Reinício pendente: não repara' $chamou.Count 0; Item 1 'n', ''; Confere 'Reinício pendente: não confere' $chamou.Count 0; $sr.Pend = $false
  $sr.Dism = @('NonRepairable'); $sr.Sfc = @((Sfc $true 'a.dll')); Item 1 's', ''
  Confere 'Sem conserto: opção 3 não aparece' "$(Menu) $($script:tela -match 'responda Sim')" '12 False'
  # Retomada: o passo fica em disco e sobrevive ao fechamento do programa.
  $pastaAntes = $PW.PastaSegura; $donosAntes = $PW.DonosAceitos
  $PW.PastaSegura = Join-Path $tmp 'retomada'; $PW.DonosAceitos = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value); Initialize-PastaSeguraPW
  function Passo { "$((Get-PassoReparoPW).passo)" }
  function Retoma([string[]]$Resp) { $chamou.Clear(); $script:dia = @(); $script:tela = ''; $PW.Entradas = New-Object Collections.Queue; Responder @Resp; Invoke-RetomarReparoPW }
  Clear-PassoReparoPW; Retoma ''; Confere 'Sem reparo pela metade: não pergunta' "$($chamou.Count) $(Passo)" '0 '
  $Estado.Arquivos = 'defeito'; $Estado.Loja = 'defeito'; $sr.Dism = @('erro 0x800f081f'); Item 3 's', ''; Confere 'Reparo interrompido fica salvo' (Passo) 'originais'
  Save-PassoReparoPW 'trocar' 3; $sr.Sfc = @((Sfc $true 'charmap.exe'), (Sfc $true)); Retoma 's', ''
  Confere 'Retoma da troca sem repetir o DISM' "$($chamou -join ' ') $(Passo)" 'sfc/scannow sfc/verifyonly '
  Save-PassoReparoPW 'conferir' 3; $sr.Sfc = @((Sfc $true)); Retoma 's', ''; Confere 'Depois de reiniciar só confere' "$($chamou -join ' ') $(Passo)" 'sfc/verifyonly '
  Save-PassoReparoPW 'trocar' 3; Retoma 'n', ''; Confere 'Não continuar apaga o passo' "$($chamou.Count) $(Passo)" '0 '
  Save-PassoReparoPW 'conferir' 3; $sr.Pend = $true; Retoma ''; Confere 'Reinício pendente guarda o passo' "$($chamou.Count) $(Passo)" '0 conferir'; $sr.Pend = $false
  Clear-PassoReparoPW; $PW.PastaSegura = $pastaAntes; $PW.DonosAceitos = $donosAntes
  $sr.Dism = @('erro x'); $sr.Sfc = @((Sfc $false)); Item 1 's', ''
  Confere 'Conferência incompleta não vira limpo' "$(Est) $($script:tela -match 'Não consegui terminar')" 'incerto/incerto/ True'
  $sr.Dism = @('Repairable'); $sr.Sfc = @((Sfc $false)); Item 1 's', 'n', ''
  Confere 'Originais com defeito e arquivos sem conferir: a tela avisa' ($script:tela -match 'Não consegui conferir os arquivos em uso') $true
  $Estado.Arquivos = 'incerto'; $Estado.Loja = 'incerto'
  Item 2 's', ''; Confere 'Disco sem erro' "$(Est) $(Menu) $($chamou -join ' ')" 'incerto/incerto/limpo 12 chkdsk /scan /forceofflinefix'
  $sr.Cod = 7; $sr.Saude = 'ruim'; Item 2 's', 'n', ''; Confere 'Erro no disco libera a opção 4' (Menu) '124'
  $sr.Cod = 3; $sr.Saude = ''; Item 2 's', ''; Confere 'Verificação do disco que falhou não vira limpo' "$($Estado.Disco) $(Menu)" 'incerto 12'
  $sr.Cod = 3; $sr.Aceita = 'J'; Item 4 's', ''
  Confere 'Marca a correção em outro idioma' "$($chamou[-1]) $(Dia)" 'chkdsk /spotfix J inicio,feito'
  Confere 'Correção marcada pede o botão de reiniciar' $script:pediu $true
  $script:pediu = $false; Item 4 ''; Confere 'Já marcada: não marca de novo, só pede o reinício' "$($chamou.Count) $script:pediu" '0 True'; $sr.Marcada = $false
  $sr.Aceita = '-'; Item 4 's', ''; Confere 'Windows recusou marcar' "$(Dia) $($script:tela -match 'não aceitou')" 'inicio,falhou True'
  foreach ($f in 'O próprio disco avisa.', 'erro') { $sr.Fis = $f; Item 4 ''; Confere "Disco falhando ($f): não corrige" $chamou.Count 0 }; $sr.Fis = ''

  # Segurança. Nenhum teste daqui chama o Defender de verdade nem reinicia o PC.
  . (Carregar 'Seguranca')
  $PW.PastaSegura = Join-Path $tmp 'segura'; $PW.DonosAceitos = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value); $PW.Entradas = New-Object Collections.Queue
  $PW.Windows = 'C:\Windows'; $PW.Dados = 'C:\ProgramData'; $PW.Conta = 'C:\Users\Fulano'; $PW.NomeConta = 'Fulano'
  function Codigos($L) { (@($L) | Where-Object { $_ } | ForEach-Object { "$($_.Codigo):$($_.Nivel)" }) -join ' ' }

  Confere 'Onze opções' (($script:Itens | ForEach-Object { $_.Id }) -join ',') '1,2,3,4,5,6,7,8,9,10,11'
  Confere 'Toda opção tem os sete textos' @($script:Itens | Where-Object { $i = $_; @('Titulo', 'Faz', 'Impacto', 'Pros', 'Contras', 'Risco', 'Volta' | Where-Object { -not $i[$_] }).Count }).Count 0
  Confere 'Só 8 a 11 podem mudar algo' (($script:Itens | Where-Object { $_.Muda } | ForEach-Object { $_.Id }) -join ',') '8,9,10,11'

  # Leitura do estado
  Confere 'Nunca verificou (número máximo)' (Get-DiasPW ([uint32]::MaxValue)) -1
  Confere 'Nunca verificou (vazio)' (Get-DiasPW $null) -1
  Confere 'Três dias' (Get-DiasPW 3) 3
  foreach ($x in @(
      @('Pasta ou arquivo', 'C:\', 3), @('Pasta ou arquivo', 'C:', 3), @('Pasta ou arquivo', 'C:\Users\Fulano\AppData\Local\Temp', 3), @('Pasta ou arquivo', '%TEMP%', 3),
      @('Pasta ou arquivo', 'C:\Users\Fulano\AppData\Roaming\Coisa', 2), @('Pasta ou arquivo', 'C:\ProgramData\Coisa', 2), @('Pasta ou arquivo', 'D:\Jogos\Coisa', 1), @('Pasta ou arquivo', 'C:\Program Files\Coisa', 1),
      @('Extensão', 'exe', 3), @('Extensão', '.ps1', 3), @('Extensão', 'iso', 1), @('Programa', 'powershell.exe', 3), @('Programa', 'C:\Jogos\jogo.exe', 1))) {
    Confere "Exclusão $($x[0]) $($x[1])" (Get-NivelExclusaoPW $x[0] $x[1]) $x[2]
  }

  # Comandos que abrem com o Windows
  $not = Get-ArquivoComandoPW '"C:\Windows\System32\notepad.exe" /x y'
  Confere 'Caminho com aspas' "$($not.Arquivo)|$($not.Argumentos)" 'C:\Windows\System32\notepad.exe|/x y'
  Confere 'Caminho de serviço' (Get-ArquivoComandoPW '\SystemRoot\System32\notepad.exe').Arquivo 'C:\Windows\System32\notepad.exe'
  Confere 'Nome sem pasta' (Get-ArquivoComandoPW 'notepad.exe').Arquivo.ToLower() 'c:\windows\system32\notepad.exe'
  Confere 'Programa do Windows passa' (Get-AvaliacaoPW 'C:\Windows\System32\notepad.exe').Nivel 0
  Confere 'Comando codificado é grave' (Get-AvaliacaoPW "powershell.exe -enc $('QQBB' * 10)").Nivel 3
  Confere 'Janela escondida é atenção' (Get-AvaliacaoPW 'powershell.exe -w hidden -c Get-Date').Nivel 2
  Confere 'Arquivo que sumiu é aviso' (Get-AvaliacaoPW 'C:\Nao\Existe\x.exe').Nivel 1
  $falso = Join-Path $tmp 'svchost.exe'; [IO.File]::WriteAllText($falso, 'x')
  Confere 'svchost fora do Windows é grave' (Get-AvaliacaoPW "`"$falso`"").Nivel 3
  $semAss = Join-Path $tmp 'coisa.exe'; [IO.File]::WriteAllText($semAss, 'x')
  Confere 'Sem assinatura em pasta temporária é grave' ((Get-AvaliacaoPW "`"$semAss`"").Nivel -ge 2) $true

  # Hosts, proxy e DNS
  $h = Get-LeituraHostsPW @('# 1.2.3.4 comentario', '127.0.0.1 localhost', '::1 localhost', '0.0.0.0 anuncio.exemplo', '127.0.0.1 a.exemplo b.exemplo', '8.8.4.4 banco.exemplo', '192.168.0.10 nas.exemplo', '')
  Confere 'Bloqueios do hosts' $h.Bloqueios 3
  Confere 'Desvio do hosts' (@($h.Desvios) -join ',') 'banco.exemplo -> 8.8.4.4'
  Confere 'Site de proteção no hosts' (@((Get-LeituraHostsPW @('0.0.0.0 www.microsoft.com', '0.0.0.0 update.microsoft.com', '0.0.0.0 www.virustotal.com')).Protecao).Count -ge 1) $true
  $semProxy = [byte[]](0x46, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  $txtP = [Text.Encoding]::ASCII.GetBytes('10.0.0.9:8080'); $comProxy = [byte[]](@(0x46, 0, 0, 0, 0, 0, 0, 0, 3, 0, 0, 0, $txtP.Length, 0, 0, 0) + $txtP + @(0, 0, 0, 0))
  Confere 'WinHTTP sem proxy' (Get-ProxyWinHttpPW $semProxy) ''
  Confere 'WinHTTP com proxy' (Get-ProxyWinHttpPW $comProxy) '10.0.0.9:8080'
  Confere 'DNS conhecido e roteador passam' @(Get-DnsSuspeitoPW @('1.1.1.1', '8.8.8.8', '192.168.0.1')).Count 0
  Confere 'DNS desconhecido aparece' (@(Get-DnsSuspeitoPW @('203.0.113.7', '1.1.1.1')) -join ',') '203.0.113.7'

  # Minerador: amostras de mentira
  function Amostras([int]$N, [double]$Cpu, [hashtable]$Procs) { for ($k = 0; $k -lt $N; $k++) { @{ Cpu = $Cpu; Gpu = 0; Procs = $Procs } } }
  $P1 = @{ 9001 = @{ Nome = 'coisa'; Cpu = 60; Gpu = 0 } }; $P0 = @{ 9001 = @{ Nome = 'coisa'; Cpu = 1; Gpu = 0 } }
  $fSem = @{ 9001 = @{ Nome = 'coisa'; Arquivo = 'C:\x\coisa.exe'; Assinado = $false; Microsoft = $false; Termos = $false } }
  $fMs = @{ 9001 = @{ Nome = 'coisa'; Arquivo = 'C:\x\coisa.exe'; Assinado = $true; Microsoft = $true; Termos = $false } }
  $fTer = @{ 9001 = @{ Nome = 'coisa'; Arquivo = 'C:\x\coisa.exe'; Assinado = $false; Microsoft = $false; Termos = $true } }
  $fe = @(Amostras 60 62 $P1); $ab = @(Amostras 40 3 $P0); $abAlto = @(Amostras 40 62 $P1); $quieto = @(Amostras 60 2 $P0)
  Confere 'Uso some com o Gerenciador aberto' ((Codigos (Get-VereditoMineradorPW $fe $ab $fSem)) -match 'minerador-foge:3') $true
  Confere 'Programa da Microsoft que para é só aviso' ((Codigos (Get-VereditoMineradorPW $fe $ab $fMs)) -match 'minerador-foge:1') $true
  Confere 'Uso alto o tempo todo é atenção' ((Codigos (Get-VereditoMineradorPW $fe $abAlto $fSem)) -match 'uso-alto:2') $true
  Confere 'Comando de mineração é grave' ((Codigos (Get-VereditoMineradorPW $fe $abAlto $fTer)) -match 'minerador-comando:3') $true
  Confere 'PC parado passa' (Codigos (Get-VereditoMineradorPW $quieto $ab $fSem)) 'minerador-ok:0'
  $cheio = @(Amostras 30 60 @{ '7' = @{ Nome = 'chrome'; Cpu = 40; Gpu = 0 } }); $leve = @(Amostras 20 8 @{ '7' = @{ Nome = 'chrome'; Cpu = 6; Gpu = 0 } })
  $queda = @(Get-VereditoMineradorPW $cheio $leve @{})
  Confere 'Queda de uso aponta o programa' ("$(($queda | Where-Object { $_.Codigo -eq 'uso-caiu' }).Fazer)" -match 'chrome') $true
  Confere 'Relatório lista quem usou' ([bool]($queda | Where-Object { $_.Codigo -eq 'programas-cpu' })) $true
  Confere 'Poucas amostras não dão veredito' (Codigos (Get-VereditoMineradorPW @(Amostras 5 62 $P1) $ab $fSem)) 'minerador-curto:-1'
  $irq = @(Amostras 60 40 $P0 | ForEach-Object { $_.Sistema = 30; $_ }); $poucoIrq = @(Amostras 60 40 $P0 | ForEach-Object { $_.Sistema = 5; $_ })
  Confere 'Interrupções do Windows não são uso sem dono' ((Codigos (Get-VereditoMineradorPW $irq $ab $fSem)) -match 'uso-sem-dono') $false
  Confere 'Sobra além das interrupções ainda aparece' ((Codigos (Get-VereditoMineradorPW $poucoIrq $ab $fSem)) -match 'uso-sem-dono:2') $true
  $procs = @(
    [pscustomobject]@{ Id = 100; Pai = 4; Nome = 'PackWindows.exe'; Arquivo = 'C:\x\PackWindows.exe'; Comando = 'PackWindows.exe' }
    [pscustomobject]@{ Id = 101; Pai = 100; Nome = 'MpCmdRun.exe'; Arquivo = ''; Comando = '' }
    [pscustomobject]@{ Id = 200; Pai = 4; Nome = 'svc.exe'; Arquivo = 'C:\t\svc.exe'; Comando = 'svc.exe -o stratum+tcp://pool:3333' }
  )
  $meus = Get-ProprioPW $procs 100
  Confere 'Pack e o que ele abriu ficam de fora' "$($meus.ContainsKey(100)) $($meus.ContainsKey(101)) $($meus.ContainsKey(200))" 'True True False'
  Confere 'Comando de mineração em programa aberto' ((Codigos (Test-ComandosPW @($procs[2]))) -match 'minerador-comando') $true
  Confere 'Programa comum passa nos comandos' ((Codigos (Test-ComandosPW @($procs[0]))) -match 'comando-ok') $true
  $rede = & { function Get-NetTCPConnection($State, $ErrorAction) { [pscustomobject]@{ RemotePort = 3333; RemoteAddress = '203.0.113.5'; OwningProcess = 200 } }; function Get-AvaliacaoArquivoPW($a) { [pscustomobject]@{ Nivel = 3; Motivo = 'x' } }; Test-RedeMineracaoPW $procs }
  Confere 'Programa suspeito em porta de mineração é grave' ((Codigos $rede) -match 'minerador-rede') $true
  $marcadas = & { function Read-RespostaPW($p) { '2,3' }; Select-BuscaMineradorPW }
  Confere 'Dá para marcar mais de uma busca' (@($marcadas | ForEach-Object { $_ }) -join ',') 'rede,comando'
  Confere 'A amostra soma interrupção e DPC' (& { function Get-CimInstance($Classe, $Filter, $ErrorAction) { if ($Classe -like '*ProcessorInformation') { [pscustomobject]@{ PercentProcessorTime = 50; PercentInterruptTime = 12; PercentDPCTime = 3 } } }; (Get-AmostraPW).Sistema }) 15
  # O antivírus é protegido: o processo não informa o arquivo, só o serviço dele informa.
  $fichaP = & { function Get-CimInstance($Classe, $Filter, $ErrorAction) { if ($Classe -eq 'Win32_Service') { [pscustomobject]@{ PathName = '"C:\Def\MsMpEng.exe" -x' } } else { [pscustomobject]@{ ExecutablePath = $null; CommandLine = $null } } }; function Get-AssinaturaPW($a) { [pscustomobject]@{ Estado = 'Valid'; Microsoft = $true } }; Get-FichaPW '8' 'MsMpEng' }
  Confere 'Processo protegido acha o arquivo pelo serviço' "$($fichaP.Arquivo)|$($fichaP.Microsoft)" 'C:\Def\MsMpEng.exe|True'

  # Saída do Defender e da ferramenta da Microsoft
  $sai = "Scan starting...`r`nThreat                  : Virus:DOS/Teste`r`nResources               : 2 total`r`n    containerfile       : C:\t\a.zip`r`n    file                : C:\t\a.zip->x.com`r`n    file                : C:\t\a.zip->x.com`r`n"
  $lb = @(Get-LeituraBuscaPW $sai)
  Confere 'Busca lê nome e lugares' "$($lb.Count)|$($lb[0].Nome)|$(@($lb[0].Onde).Count)" '1|Virus:DOS/Teste|2'
  Confere 'Busca sem ameaça' @(Get-LeituraBuscaPW 'Scan finished.').Count 0

  # Parar. "MpCmdRun -Scan -Cancel" não vale para verificação personalizada: só encerrando o processo.
  & {
    $script:mortes = 0
    function Get-DefenderPW { [pscustomobject]@{ Manda = $true } }
    function Get-ProgramaDefenderPW { 'C:\mp.exe' }
    function Get-PastasBuscaPW($Sid) { 'C:\a', 'C:\b' }
    function Start-Process { }
    function Invoke-ProgramaPW($Programa, $Argumentos, $Texto, $AoParar) {
      $p = New-Object psobject; $p | Add-Member ScriptMethod Kill { $script:mortes++ }
      & $AoParar $p
      [pscustomobject]@{ Codigo = -1; Saida = ''; Parado = $true }
    }
    [void](Invoke-BuscaPW 'S-1-5-21-0')
    Confere 'Parar na busca encerra o processo do Defender' $script:mortes 1
  }
  & {
    $script:abriu = 0
    function Get-AmostraPW { [pscustomobject]@{ Procs = @{} } }
    function Start-Sleep { }
    function Start-Process { $script:abriu++ }
    function Get-Process { }
    function Get-VereditoMineradorPW { }
    function Test-TeclaPararPW { $true }
    [void](Measure-UsoPW 5 'x' @{})
    Confere 'Medição parada avisa quem chamou' $PW.Parou $true
    function Measure-UsoPW { $PW.Parou = $true; , @(1..20) }
    [void](Invoke-MineradorPW)
    Confere 'Parar na 1a parte não abre o Gerenciador de Tarefas' $script:abriu 0
  }
  Confere 'Códigos da ferramenta da Microsoft' ((0, 6, 7, 9, 2 | ForEach-Object { Codigos (Get-LeituraMsrtPW $_) }) -join ' ') 'msrt-ok:0 msrt-ameaca:3 msrt-ameaca:3 msrt-ameaca:3 msrt-falhou:-1'
  function Ameaca($E, $A) { [pscustomobject]@{ Id = 'x'; Nome = 'Teste'; Quando = [datetime]'2026-12-28'; Estado = $E; Ativa = $A; Onde = @('C:\t\x') } }
  Confere 'Verificação limpa' (Codigos (Get-ResultadoVerificacaoPW @() 'rápida')) 'verificacao-ok:0'
  Confere 'Nada novo com ameaça antiga sem solução' (Codigos (Get-ResultadoVerificacaoPW @() 'rápida' @((Ameaca 1 $false)))) 'verificacao-antiga:3'
  Confere 'Nova tratada e antiga pendente' (Codigos (Get-ResultadoVerificacaoPW @(Ameaca 3 $false) 'rápida' @((Ameaca 103 $false)))) 'verificacao-tratada:3 verificacao-antiga:3'
  Confere 'Ameaça em quarentena' (Codigos (Get-ResultadoVerificacaoPW @(Ameaca 3 $false) 'rápida')) 'verificacao-tratada:3'
  Confere 'Ameaça pendente e tratada' (Codigos (Get-ResultadoVerificacaoPW @((Ameaca 1 $true), (Ameaca 4 $false)) 'rápida')) 'verificacao-pendente:3 verificacao-tratada:3'
  Confere 'Tratamento que falhou fica pendente' (Codigos (Get-ResultadoVerificacaoPW @(Ameaca 102 $false) 'rápida')) 'verificacao-pendente:3'

  # Offline: impedimentos
  $bom = [pscustomobject]@{ Status = $null; Erro = ''; Outros = @(); Manda = $true }; $ruim = [pscustomobject]@{ Status = $null; Erro = 'x'; Outros = @(); Manda = $false }
  Confere 'WinRE ligado' (Test-RecuperacaoLigadaPW 'Local: \\?\GLOBALROOT\device\harddisk0\partition4\Recovery\WindowsRE') $true
  Confere 'WinRE desligado' (Test-RecuperacaoLigadaPW 'Windows RE status: Disabled') $false
  Confere 'Offline liberado' ($null -eq (Get-ImpedimentoOfflinePW $bom $false $true 1)) $true
  Confere 'Offline barrado em ARM' ((Get-ImpedimentoOfflinePW $bom $true $true 0) -match 'ARM') $true
  Confere 'Offline barrado sem Defender' ([bool](Get-ImpedimentoOfflinePW $ruim $false $true 0)) $true
  Confere 'Offline barrado sem WinRE' ((Get-ImpedimentoOfflinePW $bom $false $false 0) -match 'recuperação') $true
  Confere 'Offline barrado sem saber do BitLocker' ((Get-ImpedimentoOfflinePW $bom $false $true 2) -match 'BitLocker') $true

  # Fluxos que podem mudar algo, com tudo que toca o Windows trocado por imitação
  $sg = @{ Ponto = $true; Defender = $bom; Bit = 0; Lista = ''; Novas = @(); Erro = ''; Parado = $false }
  function Get-DefenderPW { $sg.Defender }
  function Get-ProgramaDefenderPW { '' }
  function Request-PontoPW($Motivo) { $script:chamou += 'ponto'; if ($sg.Ponto) { [pscustomobject]@{ Codigo = '[PW-T]'; Nome = 'teste' } } }
  function Get-ListaPontosPW { [pscustomobject]@{ Codigo = '[PW-T]'; Nome = 'teste' } }
  function Add-DiarioPW($E) { $script:dia += @($E) }
  function Get-VersaoListaPW { 'v1' }
  # A atualização pode reiniciar o próprio Defender no meio e derrubar a chamada
  function Invoke-EsperandoPW($Bloco, $Dado, $Texto, $AoParar) { $script:tent++; if ($script:tent -le $script:quebras) { throw 'chamada cortada' }; [pscustomobject]@{ Saida = $null; Parado = $false } }
  $script:tent = 0; $script:quebras = 1
  Confere 'Atualizar: falha uma vez, tenta de novo' "$(Update-ListaPW)|$($script:tent)" '|2'
  $script:tent = 0; $script:quebras = 9
  Confere 'Atualizar: falha duas vezes, devolve o erro' "$(Update-ListaPW)|$($script:tent)" 'chamada cortada|2'
  function Update-ListaPW { $script:chamou += 'lista'; $sg.Lista }
  function Get-AmeacasPW { if ($script:chamou -contains 'scan') { $sg.Novas } }
  function Invoke-EsperandoPW($Bloco, $Dado, $Texto, $AoParar) { $script:chamou += 'scan'; if ($sg.Erro) { throw $sg.Erro }; [pscustomobject]@{ Saida = $null; Parado = $sg.Parado } }
  function Get-BitLockerPW { [pscustomobject]@{ Estado = $sg.Bit; Chave = 'ABCD1234' } }
  function Test-RecuperacaoLigadaPW { $true }
  function Start-MpWDOScan { $script:chamou += 'offline'; throw 'imitação' }
  function Passo([scriptblock]$B) { $script:chamou = @(); $script:dia = @(); $script:tela = ''; $PW.Entradas.Clear(); $PW.PontoDaVez = $null; Responder @Resp; Codigos (& $B) }

  $sg.Ponto = $true
  $Resp = @(); Confere 'Opção 10 com ponto' "$(Passo { Invoke-AtualizarPW })|$($script:chamou -join ',')|$(Dia)" 'lista-igual:0|lista|inicio,feito'
  $sg.Lista = 'sem internet'
  Confere 'Opção 10 sem internet' "$(Passo { Invoke-AtualizarPW })|$(Dia)" 'lista-falhou:2|inicio,falhou'
  $sg.Lista = ''
  $Resp = @('0'); Confere 'Opção 8: voltar' "$(Passo { Invoke-VerificacaoPW })|$($script:chamou -join ',')" '|'
  $Resp = @('1', 'n'); Confere 'Opção 8: não' "$(Passo { Invoke-VerificacaoPW })|$($script:chamou -join ',')" '|'
  $Resp = @('1', 's'); Confere 'Opção 8 limpa' "$(Passo { Invoke-VerificacaoPW })|$($script:chamou -join ',')|$(Dia)" 'verificacao-ok:0|lista,scan|inicio,feito'
  $sg.Novas = @(Ameaca 3 $false)
  Confere 'Opção 8 com ameaça' (Passo { Invoke-VerificacaoPW }) 'verificacao-tratada:3'
  Confere 'Ameaça vai para o diário' @($script:dia | Where-Object { $_.acao -eq 'ameaca' }).Count 1
  $sg.Novas = @(); $sg.Erro = 'falhou'
  Confere 'Opção 8 com erro' "$(Passo { Invoke-VerificacaoPW })|$(Dia)" 'verificacao-falhou:-1|inicio,falhou'
  $ocupado = New-Object Exception 'ocupado'; $ocupado | Add-Member NoteProperty MessageId 'HRESULT 0x8050111c'; $sg.Erro = $ocupado
  Confere 'Opção 8 com outra verificação rodando' "$(Passo { Invoke-VerificacaoPW })|$(Dia)" 'verificacao-em-andamento:-1|inicio,falhou'
  $sg.Erro = ''; $sg.Parado = $true
  Confere 'Opção 8 parada' "$(Passo { Invoke-VerificacaoPW })|$(Dia)" 'verificacao-parada:-1|inicio,parado'
  $sg.Parado = $false
  $Resp = @('nao'); Confere 'Offline com palavra errada não reinicia' "$(Passo { Invoke-OfflinePW })|$($script:chamou -join ',')|$(Dia)" '|lista|'
  $sg.Bit = 1
  $Resp = @('n', ''); Confere 'Offline sem a chave para antes de tudo' "$(Passo { Invoke-OfflinePW })|$($script:chamou -join ',')" '|'
  Confere 'Offline mostra o ID da chave' ($script:tela -match 'ABCD1234') $true
  $Resp = @('s', 'REINICIAR'); Confere 'Offline com chave e palavra certa' "$(Passo { Invoke-OfflinePW })|$($script:chamou -join ',')|$(Dia)" 'offline-falhou:-1|lista,offline|pedido'
  $sg.Bit = 2
  $Resp = @(); Confere 'Offline com BitLocker desconhecido para' "$(Passo { Invoke-OfflinePW })|$($script:chamou -join ',')" 'offline-impedida:-1|'
  $sg.Defender = $ruim
  Confere 'Sem Defender, 8 e 10 não rodam' "$(Passo { Invoke-VerificacaoPW; Invoke-AtualizarPW })|$($script:chamou -join ',')" 'verificacao-sem-defender:-1 atualizar-sem-defender:-1|'
  # ---------- Rede ----------
  function Iniciar-Bloco($Nome) {
    $PW.PastaSegura = Join-Path $tmp 'segura'; $PW.DonosAceitos = @([Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
    $PW.Entradas = New-Object Collections.Queue; $PW.Windows = 'C:\Windows'; $PW.Dados = 'C:\ProgramData'; $PW.Conta = 'C:\Users\Fulano'; $PW.NomeConta = 'Fulano'
    Confere "${Nome}: toda opção tem os sete textos e a seção" @($script:Itens | Where-Object { -not $_.Direto } | Where-Object { $i = $_; @('Secao', 'Titulo', 'Faz', 'Impacto', 'Pros', 'Contras', 'Risco', 'Volta' | Where-Object { -not $i[$_] }).Count }).Count 0
    Confere "${Nome}: números do menu em ordem" (@($script:Itens | ForEach-Object { $_.Id }) -join '') (-join (1..@($script:Itens).Count))
  }
  function Codigos($L) { (@($L) | Where-Object { $_ } | ForEach-Object { "$($_.Codigo):$($_.Nivel)" }) -join ' ' }
  . (Carregar 'Rede'); Iniciar-Bloco 'Rede'

  & {
    $PW.PastaRelatorios = Join-Path $tmp 'rede'
    function Get-CopiaRedePW { throw 'motivo de teste' }
    ConfereErro 'Cópia da rede que falha diz a causa' { Save-RedePW 'S-1-5-18' } 'Causa: motivo de teste'
  }
  function Ping([int[]]$T) { Get-ResumoPingPW $T }
  $r = Ping @(10, 20, -1, 10)
  Confere 'Resumo do ping' "$($r.Total) $($r.Perdidos) $($r.Perda) $($r.Media) $($r.Variacao) $($r.Pior)" '4 1 25 13 10 20'
  $r = Ping @(-1, -1); Confere 'Ping sem resposta' "$($r.Perda) $($r.Media)" '100 -1'
  $bom = Ping @(2, 2, 2); $net = Ping @(20, 21, 20); $nada = Ping @(-1, -1, -1)
  Confere 'Conexão boa' (Codigos (Get-AvaliacaoConexaoPW $bom $net 'cabo')) 'ok:0'
  Confere 'Conexão sem internet' (Codigos (Get-AvaliacaoConexaoPW $bom $nada 'cabo')) 'sem-internet:3'
  Confere 'Conexão sem rede' (Codigos (Get-AvaliacaoConexaoPW $nada $nada 'cabo')) 'sem-rede:3'
  Confere 'Roteador mudo não é defeito' (Codigos (Get-AvaliacaoConexaoPW $nada $net 'cabo')) 'roteador-mudo:-1 ok:0'
  Confere 'Problema em casa' (Codigos (Get-AvaliacaoConexaoPW (Ping @(2, -1, 2)) (Ping @(20, -1, 20)) 'wifi')) 'casa:2'
  Confere 'Perda fora de casa' (Codigos (Get-AvaliacaoConexaoPW $bom (Ping @(20, -1, 20)) 'cabo')) 'perda:2'
  Confere 'Oscilação' (Codigos (Get-AvaliacaoConexaoPW $bom (Ping @(20, 90, 20)) 'cabo')) 'variacao:2'
  Confere 'Internet lenta' (Codigos (Get-AvaliacaoConexaoPW $bom (Ping @(120, 121, 120)) 'cabo')) 'lento:1'
  Confere 'Aviso de VPN e Wi-Fi' "$(Codigos (Get-AvisosPlacaPW @{ Tipo = 'virtual'; Nome = 'X' })) $(Codigos (Get-AvisosPlacaPW @{ Tipo = 'wifi'; Nome = 'X' }))" 'vpn:1 wifi:1'
  Confere 'Mediana' "$(Get-MedianaPW @(3, 1, 2)) $(Get-MedianaPW @(1, 2, 3, 4)) $(Get-MedianaPW @())" '2 2.5 -1'
  function Dns($Nome, $Atual, [double]$Tempo, $Falhas = 0) { [pscustomobject]@{ Nome = $Nome; Atual = $Atual; Tempo = $Tempo; Falhas = $Falhas; Total = 10 } }
  Confere 'DNS bom' (Codigos (Get-AvaliacaoDnsPW @((Dns 'a' $true 15), (Dns 'b' $false 10)))) 'dns-ok:0'
  Confere 'DNS lento' (Codigos (Get-AvaliacaoDnsPW @((Dns 'a' $true 60), (Dns 'b' $false 10)))) 'dns-lento:1'
  Confere 'DNS com falha' (Codigos (Get-AvaliacaoDnsPW @((Dns 'a' $true 15 3), (Dns 'b' $false 10)))) 'dns-falha:2'
  Confere 'DNS mudo' (Codigos (Get-AvaliacaoDnsPW @((Dns 'a' $true -1 10), (Dns 'b' $false 10)))) 'dns-mudo:2'
  Confere 'Nenhum DNS' (Codigos (Get-AvaliacaoDnsPW @((Dns 'a' $true -1 10), (Dns 'b' $false -1 10)))) 'dns-nada:3'
  Confere 'DNS desconhecido' (Codigos (Get-AvaliacaoDnsPW @(, (Dns 'b' $false 10)))) 'dns-sem-atual:-1'
  function Amostras([int[]]$I, $R) { $h = Get-Date; for ($k = 0; $k -lt $I.Count; $k++) { [pscustomobject]@{ Hora = $h.AddSeconds($k); I = $I[$k]; R = $(if ($R) { $R[$k] }) } } }
  $caiu = @(20, 20, -1, -1, -1, 20, 20)
  Confere 'Estável' (Codigos (Get-AvaliacaoEstavelPW @(Amostras @(20, 20, 20) @(2, 2, 2)) 'cabo')) 'ok:0'
  Confere 'Queda fora' (Codigos (Get-AvaliacaoEstavelPW @(Amostras $caiu @(2, 2, 2, 2, 2, 2, 2)) 'cabo')) 'quedas-fora:2'
  Confere 'Queda em casa' (Codigos (Get-AvaliacaoEstavelPW @(Amostras $caiu @(2, 2, -1, -1, -1, 2, 2)) 'wifi')) 'quedas-casa:2 casa:2'
  Confere 'Queda com roteador mudo' (Codigos (Get-AvaliacaoEstavelPW @(Amostras $caiu $null) 'cabo')) 'quedas:2 roteador-mudo:-1'
  $longo = @(Get-AvaliacaoEstavelPW @(Amostras @(20, 20, 20) @(2, 2, 2)) 'cabo')
  Confere 'Opção 3 não manda rodar a opção 3' (@($longo | Where-Object { $_.Fazer -match 'Medir a estabilidade' }).Count) 0
  # A opção 3 inteira, sem rede: pega erro que só aparece ao juntar as amostras.
  & {
    function Get-PlacaUsoPW { [pscustomobject]@{ Nome = 'Placa'; Tipo = 'cabo'; Roteador = '10.0.0.1' } }
    function Test-SoPortaPW { $false }
    function Test-PingPW { 2 }
    function Test-ForaPW { 20 }
    function Test-TeclaPararPW { $false }
    function Start-Sleep { }
    function Show-EsperaPW { }
    function Write-ParagrafoPW { }
    function Write-PW { }
    $r = try { Codigos (Invoke-EstavelPW 1) } catch { "erro: $($_.Exception.Message)" }
    Confere 'Opção 3 chega ao resultado' $r 'ok:0'
  }
  # Reset do TCP/IP: a placa precisa voltar para o automático, senão fica sem rede.
  & {
    $cmd = New-Object Collections.ArrayList
    function Invoke-ComandoRedePW($Exe, $Argumentos, $Aceitos) { [void]$cmd.Add(($Argumentos -join ' ')); $true }
    function Get-NetAdapter { [pscustomobject]@{ Name = 'Wi-Fi 2'; ifIndex = 7; Status = 'Disconnected' } }
    $ok = Invoke-PassoRedePW '13' 'sid'
    Confere 'Reset TCP/IP religa o DHCP' "$ok|$($cmd -join ';')" 'True|int ip reset;int ipv6 reset;interface ipv4 set address name=Wi-Fi 2 source=dhcp;interface ipv4 set dnsservers name=Wi-Fi 2 source=dhcp'
  }
  # A cópia guarda IP e DNS fixos pelos dados do Windows, não pelo texto do netsh.
  & {
    function Get-NetAdapter { [pscustomobject]@{ Name = 'Ethernet'; ifIndex = 3; InterfaceGuid = '{G}' } }
    function Get-NetIPInterface { [pscustomobject]@{ Dhcp = 'Disabled' } }
    function Get-NetIPAddress { [pscustomobject]@{ IPAddress = '192.168.0.50'; PrefixLength = 24 }; [pscustomobject]@{ IPAddress = '169.254.1.1'; PrefixLength = 16 } }
    function Get-NetRoute { [pscustomobject]@{ NextHop = '192.168.0.1' } }
    function Get-ItemProperty { [pscustomobject]@{ NameServer = '1.1.1.1,8.8.8.8' } }
    $c = @(Get-CopiaRedePW)[0]
    Confere 'Cópia da rede com IP fixo' "$($c.Nome)|$($c.IpFixo)|$(@($c.Ips).Count)|$($c.Ips[0].Ip)/$($c.Ips[0].Prefixo)|$($c.Gateway)|$($c.Dns -join ' ')" 'Ethernet|True|1|192.168.0.50/24|192.168.0.1|1.1.1.1 8.8.8.8'
  }
  # A opção 18 devolve a cópia mais nova que tem valor fixo.
  & {
    $antes = $PW.PastaRelatorios; $PW.PastaRelatorios = Join-Path $tmp 'rede18'
    [void][IO.Directory]::CreateDirectory($PW.PastaRelatorios)
    $cmd = New-Object Collections.ArrayList; $item = New-Object Collections.ArrayList
    function Invoke-ComandoRedePW($Exe, $Argumentos, $Aceitos) { [void]$cmd.Add(($Argumentos -join ' ')); $true }
    function Get-NetAdapter { [pscustomobject]@{ Name = 'Ethernet'; ifIndex = 3 } }
    function New-ItemPW($Nivel, $Codigo) { [void]$item.Add("${Codigo}:$Nivel") }
    Restore-RedePW
    Confere 'Opção 18 sem cópia' "$($cmd.Count)|$($item -join ',')" '0|sem-copia:1'
    $item.Clear()
    Set-Content -LiteralPath (Join-Path $PW.PastaRelatorios 'rede-antes-20260101-000000.json') -Encoding UTF8 -Value '[{"Nome":"Ethernet","IpFixo":true,"Ips":[{"Ip":"192.168.0.50","Prefixo":24}],"Gateway":"192.168.0.1","Dns":["1.1.1.1","8.8.8.8"]},{"Nome":"Sumiu","IpFixo":true,"Ips":[{"Ip":"10.0.0.2","Prefixo":8}],"Gateway":"","Dns":[]}]'
    Set-Content -LiteralPath (Join-Path $PW.PastaRelatorios 'rede-antes-20260102-000000.json') -Encoding UTF8 -Value '[{"Nome":"Ethernet","IpFixo":false,"Ips":[],"Gateway":"","Dns":[]}]'
    Restore-RedePW
    Confere 'Opção 18 devolve IP e DNS' ($cmd -join ';') 'interface ipv4 set address name=Ethernet source=static address=192.168.0.50 mask=255.255.255.0 gateway=192.168.0.1;interface ipv4 set dnsservers name=Ethernet source=static address=1.1.1.1 validate=no;interface ipv4 add dnsservers name=Ethernet address=8.8.8.8 index=2 validate=no'
    Confere 'Opção 18 avisa que devolveu' ($item -join ',') 'rede-devolvida:0'
    $PW.PastaRelatorios = $antes
  }
  # Desfazer mostra o nome do que voltou, não só o número da lista.
  & {
    function Show-TopoPW { }
    function Get-AcoesAbertasPW { [pscustomobject]@{ data = '2026-01-01T10:00:00' } }
    function Get-TituloAcaoPW { 'Não abrir com o Windows: Pesado' }
    function Read-RespostaPW { '1' }
    function Read-SimNaoPW { $true }
    function Request-PontoPW { $true }
    function Undo-AcaoPW { }
    function Wait-EnterPW { }
    $saida = New-Object Collections.ArrayList
    function Write-PW($Texto) { [void]$saida.Add("$Texto") }
    Invoke-DesfazerPW 'sid'
    Confere 'Desfazer diz o que voltou' $saida[-1] '  Desfeito: Não abrir com o Windows: Pesado'
  }
  # Na lista do Desfazer, o item 10 começa a data na mesma coluna do item 1.
  & {
    function Show-TopoPW { }
    function Get-AcoesAbertasPW { 1..10 | ForEach-Object { [pscustomobject]@{ data = '2026-01-01T10:00:00' } } }
    function Get-TituloAcaoPW { 'x' }
    function Read-RespostaPW { '0' }
    $saida = New-Object Collections.ArrayList
    function Write-PW($Texto) { [void]$saida.Add("$Texto") }
    Invoke-DesfazerPW 'sid'
    Confere 'Lista do Desfazer alinhada' $saida[9].IndexOf('01/01') $saida[0].IndexOf('01/01')
    Confere 'Desfazer: o item 10 vira botão no programa' (@($saida | Where-Object { $_ -match '^\s{2,6}\d{1,2}\s{2,}\S' }).Count) 11
  }
  $w = ConvertFrom-WifiPW @('    Banda                  : 5 GHz', '    Canal                  : 44', '    Sinal                 : 83% ')
  Confere 'Wi-Fi em português' "$($w.Sinal) $($w.Canal) $($w.Banda) $(Codigos (Get-AvaliacaoWifiPW $w))" '83 44 5 sinal-bom:0'
  $w = ConvertFrom-WifiPW @('    Channel                : 6', '    Signal                 : 45%')
  Confere 'Wi-Fi em inglês' "$($w.Sinal) $($w.Banda) $(Codigos (Get-AvaliacaoWifiPW $w))" '45 2,4 sinal-fraco:2 faixa-24:1'
  Confere 'Wi-Fi em outro idioma' "$((ConvertFrom-WifiPW @('x : y')).Sinal)" '-1'
  $placa = @{ Nome = 'Realtek Gigabit'; Cabo = $true; Mbps = 1000; Meio = $false; Erros = 0; Pacotes = 50000; Data = (Get-Date).AddYears(-1); DaMicrosoft = $false }
  function Placa($Muda) { $p = $placa.Clone(); foreach ($k in $Muda.Keys) { $p[$k] = $Muda[$k] }; Codigos (Get-AvaliacaoPlacaPW ([pscustomobject]$p)) }
  Confere 'Placa boa' (Placa @{}) 'placa-ok:0'
  Confere 'Placa a 100 Mbps' "$(Placa @{ Mbps = 100 }) $(Placa @{ Mbps = 100; Nome = 'Placa' })" 'link-100:2 link-100:1'
  Confere 'Placa com erros e driver antigo' (Placa @{ Meio = $true; Erros = 900; Data = (Get-Date).AddYears(-9) }) 'meio-duplex:2 erros:2 driver-antigo:1'
  Confere 'Data antiga do driver da Microsoft não conta' (Placa @{ Data = (Get-Date).AddYears(-19); DaMicrosoft = $true }) 'placa-ok:0'

  # ---------- Processos e boot ----------
  . (Carregar 'Processos-e-Boot'); Iniciar-Bloco 'Processos'
  function Codigos($L) { (@($L) | Where-Object { $_ } | ForEach-Object { "$($_.Codigo):$($_.Nivel)" }) -join ' ' }
  function Proc($Id, $Nome, $Cpu, $Mem) { [pscustomobject]@{ Id = $Id; Nome = $Nome; Cpu = $Cpu; Memoria = $Mem } }
  $p = @(Get-PesoPW @((Proc 1 'a' 0 100MB), (Proc 2 'a' 0 50MB), (Proc 3 'b' 5 10MB)) @((Proc 1 'a' 10 100MB), (Proc 2 'a' 10 50MB), (Proc 3 'b' 5 10MB)) 10 4) | Sort-Object Nome
  Confere 'Peso soma os processos do mesmo programa' "$($p[0].Nome) $($p[0].Processos) $($p[0].Cpu) $($p[0].Memoria / 1MB)|$($p[1].Cpu)" 'a 2 50 150|0'
  Confere 'Peso alto' (Codigos (Get-AvaliacaoPesoPW $p 90)) 'cpu-alta:1 memoria-cheia:2'
  Confere 'Peso médio e baixo' "$(Codigos (Get-AvaliacaoPesoPW @($p[1]) 75)) $(Codigos (Get-AvaliacaoPesoPW @($p[1]) 40))" 'cpu-ok:0 memoria-alta:1 cpu-ok:0 memoria-ok:0'
  Confere 'Protegidos' ((@(@('svchost', 'C:\Windows\System32\svchost.exe'), @('Discord', 'C:\Users\Fulano\AppData\Local\Discord\Discord.exe'), @('avp', 'C:\Program Files\Kaspersky\avp.exe'), @('RtkAudUService', 'C:\Program Files\Realtek\RtkAudUService64.exe'), @('chrome', 'C:\Program Files\Google\Chrome\Application\chrome.exe'), @('Spotify', '')) | ForEach-Object { [int](Test-ProtegidoPW $_[0] $_[1]) }) -join '') '101100'
  function Aberto($Id, $Nome, $Arq, $Sessao = 1, $Janela = $true) { [pscustomobject]@{ Id = $Id; Nome = $Nome; Arquivo = $Arq; Sessao = $Sessao; Janela = $Janela; Inicio = Get-Date; Memoria = 10MB * $Id; Descricao = '' } }
  $f = @(Select-FechaveisPW @((Aberto 1 'Discord' 'C:\D\Discord.exe'), (Aberto 2 'Discord' 'C:\D\Discord.exe'), (Aberto 3 'explorer' 'C:\Windows\explorer.exe'), (Aberto 4 'outro' 'C:\D\o.exe' 0), (Aberto 5 'meu' 'C:\D\m.exe'), (Aberto 6 'sem' '')) 1 @(5))
  Confere 'Fecháveis: só programa seu, desta sessão e fora do pack' "$($f.Count) $($f[0].Nome) $($f[0].Membros.Count) $($f[0].Memoria / 1MB)" '1 Discord 2 30'
  Confere 'Ancestrais têm este processo' ($PID -in @(Get-AncestraisPW)) $true
  $x = Start-Process "$env:windir\System32\PING.EXE" '-n 60 127.0.0.1' -WindowStyle Hidden -PassThru; Start-Sleep -Milliseconds 400
  $g = [pscustomobject]@{ Nome = 'ping'; Membros = @([pscustomobject]@{ Id = $x.Id; Inicio = $x.StartTime }); Janela = $false }
  $velho = [pscustomobject]@{ Nome = 'ping'; Membros = @([pscustomobject]@{ Id = $x.Id; Inicio = $x.StartTime.AddMinutes(-5) }); Janela = $false }
  Confere 'Número reaproveitado por outro programa não conta' "$(@(Get-VivosPW $g).Count) $(@(Get-VivosPW $velho).Count)" '1 0'
  [void](Stop-ProgramaPW $velho); Confere 'E não é encerrado' $x.HasExited $false
  [void](Stop-ProgramaPW $g); [void]$x.WaitForExit(3000); Confere 'O escolhido é encerrado' $x.HasExited $true
  $ra = "$chave\inicio\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"; [void](New-Item $ra -Force)
  Set-ItemProperty $ra 'Ligado' ([byte[]](2, 0, 0, 0)); Set-ItemProperty $ra 'Desligado' ([byte[]](3, 0, 0, 0)); Set-ItemProperty $ra 'App [x]' ([byte[]](3, 0, 0, 0))
  Confere 'Início ligado e desligado' ((@('Ligado', 'Desligado', 'App [x]', 'SemRegistro') | ForEach-Object { [int](Test-InicioLigadoPW "$chave\inicio" 'Run' $_) }) -join '') '1001'
  function Ini($Nome, $Ligado = $true, $Arq = 'C:\D\a.exe') { New-EntradaInicioPW "HKCU|Run|$Nome" $Nome $Arq $Ligado }
  Confere 'Início limpo' (Codigos (Get-AvaliacaoInicioPW @())) 'inicio-limpo:0'
$frio = @(Proc 1 'a' 10 50); $quente = @(Proc 1 'a' 10.3 50)
Confere 'Uso baixo não vira zero' ([string]((Get-PesoPW $frio $quente 10 4).Cpu -gt 0)) 'True'
Confere 'Protegido tem alerta' ((Get-AlertaPW 'MsMpEng' 'C:\D\MsMpEng.exe').Cor + ' ' + (Get-AlertaPW 'RtkAudUService64' 'C:\D\a.exe').Cor) 'Ruim Atencao'
Confere 'Protegido aparece por último' ((@(Select-FechaveisPW @((Aberto 1 'nvcontainer' 'C:\D\nvcontainer.exe'), (Aberto 2 'jogo' 'C:\D\jogo.exe')) 1 @()) | ForEach-Object { "$($_.Nome)=$($_.Protegido)" }) -join ' ') 'jogo=False nvcontainer=True'
  Confere 'Início com poucos' (Codigos (Get-AvaliacaoInicioPW @((Ini 'a'), (Ini 'b' $false), (Ini 'SecurityHealth')))) 'inicio-poucos:0 inicio-protegidos:0 inicio-desligados:0'
  Confere 'Início com muitos' (Codigos (Get-AvaliacaoInicioPW @(1..7 | ForEach-Object { Ini "p$_" }))) 'inicio-muitos:1'
  function Boot($S) { [pscustomobject]@{ Data = Get-Date; Principal = $S; Depois = 5 } }
  Confere 'Inicialização' ((@(20, 45, 90) | ForEach-Object { Codigos (Get-AvaliacaoBootPW @(Boot $_) @() 'SSD' 1 $false) }) -join ' ') 'boot-ok:0 boot-medio:1 boot-lento:2'
  Confere 'Inicialização: resto' (Codigos (Get-AvaliacaoBootPW @() @([pscustomobject]@{ Nome = 'x.exe'; Segundos = 9 }) 'HDD' 9 $true)) 'boot-sem-registro:-1 boot-culpados:1 boot-hdd:1 sem-reiniciar:1'
  # ---------- Catálogo das fases 4 e 5 ----------
  function Reg($Nome, $Alvo = '') { Get-AcaoPW $Nome $Alvo }
  ConfereErro 'Alvo de início inválido' { Get-AcaoPW 'iniciar-programa' 'HKLM|Outro|x' } 'não é válido'
  ConfereErro 'Alvo de app inválido' { Get-AcaoPW 'debloat-app' '..\x' } 'não é válido'
  $a = Reg 'iniciar-programa' 'HKCU|Run|App [x]'
  Confere 'Ação de início' "$($a.Nome)|$($a.Tipo)|$($a.Novo)|$($a.Caminho -like '*StartupApproved\Run')" "App [x]|Binary|03$('0' * 22)|True"
  $n = "$chave\alvo"; [void](New-Item $n -Force)
  Register-AcaoPW @{ Id = 'teste-binario'; Titulo = 'Teste binário'; AntesValido = { param($v) $true }; Faz = 'x'; Impacto = 'x'; Pros = 'x'; Contras = 'x'; Risco = 'x'; Volta = 'x'; Caminho = $n; Nome = 'App [x]'; Tipo = 'Binary'; Novo = '0300' }
  $a = Get-AcaoPW 'teste-binario'
  $antes = Get-EstadoAcaoPW $a; Confere 'Estado antes: não existe' $antes.Existe $false
  Set-EstadoAcaoPW $a @{ Existe = $true; Valor = '0300'; Tipo = 'Binary' }
  $agora = Get-EstadoAcaoPW $a; Confere 'Valor binário gravado' "$($agora.Valor) $(@((Get-ItemProperty -LiteralPath $n).'App [x]').Count)" '0300 2'
  Set-ItemProperty -LiteralPath $n 'App x' 1
  Set-EstadoAcaoPW $a $antes
  Confere 'Desfazer apaga só o nome exato, mesmo com colchetes' "$((Get-EstadoAcaoPW $a).Existe) $((Get-ItemProperty -LiteralPath $n).'App x')" 'False 1'
  $semTexto = @($PW.Grupos.Keys | Where-Object { $g = $PW.Grupos[$_]; @('Titulo', 'Faz', 'Impacto', 'Pros', 'Contras', 'Risco', 'Volta' | Where-Object { -not $g.Textos[$_] }).Count -or -not $g.Ids })
  Confere 'Todo grupo tem os textos e as ações' ($semTexto -join ',') ''
  # O cartão que aparece depois de aplicar precisa vir com o texto do grupo.
  Register-GrupoPW 'teste-cartao' @{ Titulo = 'Grupo'; Faz = 'F'; Impacto = 'I'; Pros = 'P'; Contras = 'C'; Risco = 'R'; Volta = 'V' } @(@{ Id = 'teste-cartao-um'; Titulo = 'Um'; Caminho = "$chave\cartao"; Nome = 'V'; Tipo = 'DWord'; Novo = 5; AntesValido = { $true } })
  $script:cartao = ''
  & { function Invoke-AcaoPW { }; function New-ItemPW($n, $tipo, $titulo, $fazer, $detalhes) { if ($tipo -eq 'explicacao') { $script:cartao = (@($titulo) + @($detalhes)) -join '|' } }; Invoke-GrupoPW 'teste-cartao' (Get-SidPW) }
  Confere 'Cartão depois de aplicar' $script:cartao 'O que foi feito: Grupo|O que é: F|O que muda para você: I|O lado ruim: C'
  $PW.Grupos.Remove('teste-cartao')
  # ---------- FPS ----------
  . (Carregar 'FPS'); Iniciar-Bloco 'FPS'
  function Codigos($L) { (@($L) | Where-Object { $_ } | ForEach-Object { "$($_.Codigo):$($_.Nivel)" }) -join ' ' }
  function Pc($Troca = @{}) {
    $d = @{ Placas = @('NVIDIA GeForce RTX 3060'); Hz = 144; HzMax = 144; Plano = '381b4222-f694-41f0-9685-ff5bb260df2e'; NaBateria = $false; MemUsada = 40; ModoJogo = $null; Gravacao = $null; Hags = $null
      Pentes = @([pscustomobject]@{ Nominal = 3200; Atual = 3200; Soldado = $false }, [pscustomobject]@{ Nominal = 3200; Atual = 3200; Soldado = $false }) }
    foreach ($k in $Troca.Keys) { $d[$k] = $Troca[$k] }; $d }
  Confere 'FPS tudo certo' (Codigos (Get-AvaliacaoFpsPW (Pc))) 'driver-ok:0 monitor-ok:0 energia-ok:0 memoria-ok:0 modo-jogo-ok:0 gravacao-ok:0'
  Confere 'FPS tudo ruim' (Codigos (Get-AvaliacaoFpsPW (Pc @{ Placas = @('Microsoft Basic Display Adapter'); Hz = 60; NaBateria = $true; Plano = 'a1841308-3541-4fab-bc81-f71556f20b4a'; MemUsada = 90; ModoJogo = 0; Gravacao = 1; Hags = 2; Pentes = @([pscustomobject]@{ Nominal = 3200; Atual = 2133; Soldado = $false }) }))) 'driver-basico:3 monitor-abaixo:2 na-bateria:2 energia-economia:2 memoria-lenta:1 memoria-um-pente:1 memoria-cheia:2 modo-jogo-desligado:1 gravacao-ligada:1 hags-ligado:0'
  Confere 'FPS sem leitura' (Codigos (Get-AvaliacaoFpsPW (Pc @{ Placas = @(); Hz = $null; Plano = $null; Pentes = @() }))) 'driver-nao-lido:-1 monitor-nao-lido:-1 energia-nao-lida:-1 memoria-nao-lida:-1 modo-jogo-ok:0 gravacao-ok:0'
  Confere 'Memória soldada não pede segundo pente' (Codigos (Get-AvaliacaoFpsPW (Pc @{ Pentes = @([pscustomobject]@{ Nominal = 6400; Atual = 6400; Soldado = $true }) }))) 'driver-ok:0 monitor-ok:0 energia-ok:0 memoria-ok:0 modo-jogo-ok:0 gravacao-ok:0'
  & { function Get-CimInstance { throw 'WMI parado' }; function Get-PlanoAtivoPW { throw 'sem plano' }
    $x = Get-DadosFpsPW (Get-SidPW)
    Confere 'WMI parado não inventa bateria, placa ou pente' "$($x.NaBateria) $($x.Placas.Count) $($x.Pentes.Count) $($x.MemUsada) $($null -eq $x.Plano)" 'False 0 0 0 True' }
  $x = Get-DadosFpsPW (Get-SidPW)
  Confere 'Dados reais do PC' "$($x.Plano -match '^[0-9a-f-]{36}$') $($x.MemUsada -gt 0 -and $x.MemUsada -le 100) $($x.Hz -le $x.HzMax)" 'True True True'
  $jogo = Join-Path $tmp 'meu [jogo].exe'; [IO.File]::WriteAllText($jogo, 'x')
  Confere 'Caminho do jogo com aspas e colchetes' (ConvertTo-CaminhoJogoPW " `"$jogo`" ") (Get-Item -LiteralPath $jogo).FullName
  Confere 'Caminho do jogo que não serve' "[$(ConvertTo-CaminhoJogoPW 'C:\nao\existe.exe')][$(ConvertTo-CaminhoJogoPW 'jogo.lnk')][$(ConvertTo-CaminhoJogoPW '\\servidor\a.exe')][$(ConvertTo-CaminhoJogoPW '')]" '[][][][]'
  function Jan($Nome, $Arq, $Mem = 1, $Janela = $true) { [pscustomobject]@{ Nome = $Nome; Arquivo = $Arq; Janela = $Janela; Memoria = $Mem } }
  Confere 'Jogos abertos: fora do Windows, com janela, sem repetir' ((@(Select-JogosPW @((Jan 'b' 'C:\J\b.exe'), (Jan 'a' 'C:\J\a.exe' 5), (Jan 'a' 'C:\J\a.exe' 9), (Jan 'explorer' 'C:\Windows\explorer.exe'), (Jan 'c' 'C:\J\c.exe' 1 $false), (Jan 'd' '')) 'C:\Windows') | ForEach-Object { "$($_.Nome)$($_.Memoria)" }) -join ' ') 'a9 b1'
  & { function Get-PlacasPW { 'Uma placa' }; Confere 'GPU única não pergunta nada' (Codigos (Invoke-GpuPW 'S-1-5-21-1')) 'gpu-uma:0' }
  & { function Get-PlacasPW { 'Uma', 'Outra' }; function Get-ComJanelaPW { Jan 'a' 'C:\J\a.exe' }; function Invoke-GrupoPW($g, $s, $a) { $script:pedido = "$g|$($a -join ',')" }
    $script:pedido = ''; Responder '9'; Confere 'GPU número fora da lista' (Codigos (Invoke-GpuPW 'S-1-5-21-1')) 'gpu-caminho:2'
    Responder '0'; Confere 'GPU voltar' "$(Codigos (Invoke-GpuPW 'S-1-5-21-1'))$script:pedido" ''
    Responder '1' 'n'; Confere 'GPU recusada não muda' "$(Codigos (Invoke-GpuPW 'S-1-5-21-1'))$script:pedido" ''
    Responder '1' 's'; [void](Invoke-GpuPW 'S-1-5-21-1'); Confere 'GPU escolhida' $script:pedido 'fps-gpu|C:\J\a.exe' }
  & { function Get-PlanosPW { '381b4222-f694-41f0-9685-ff5bb260df2e' }; Confere 'Sem alto desempenho não cria plano' (Codigos (Invoke-EnergiaPW 'S-1-5-21-1')) 'energia-sem-plano:0' }

  # ---------- Debloat ----------
  . (Carregar 'Debloat'); Iniciar-Bloco 'Debloat'
  function Codigos($L) { (@($L) | Where-Object { $_ } | ForEach-Object { "$($_.Codigo):$($_.Nivel)" }) -join ' ' }
  function Pac($Nome, $Fixo = $false, $Base = $false) { [pscustomobject]@{ Name = $Nome; PackageFamilyName = "${Nome}_8wekyb3d8bbwe"; NonRemovable = $Fixo; IsFramework = $Base } }
  $protegidos = 'Microsoft.WindowsStore', 'Microsoft.GamingApp', 'Microsoft.XboxGamingOverlay', 'Microsoft.XboxIdentityProvider', 'Microsoft.Xbox.TCUI', 'Microsoft.MicrosoftEdge.Stable', 'Microsoft.VCLibs.140.00', 'Microsoft.NET.Native.Runtime.2.2', 'Microsoft.UI.Xaml.2.8', 'Microsoft.WindowsAppRuntime.1.6', 'Microsoft.DesktopAppInstaller', 'Microsoft.SecHealthUI', 'Microsoft.Windows.Photos', 'Microsoft.WindowsCalculator', 'Microsoft.WindowsNotepad', 'Microsoft.WindowsTerminal', 'Microsoft.HEVCVideoExtension', 'Microsoft.Win32WebViewHost', 'Microsoft.Windows.ShellExperienceHost', 'Microsoft.StorePurchaseApp', 'MicrosoftWindows.Client.CBS', 'NVIDIACorp.NVIDIAControlPanel', 'RealtekSemiconductorCorp.RealtekAudioControl'
  Confere 'Nada essencial entra na lista de remoção' (@(Select-RemoviveisPW @($protegidos | ForEach-Object { Pac $_ })) | ForEach-Object { $_.Alvo }) $null
  $um = @($script:AppsPW.Keys)[0] -replace '\*', ''; $dois = @($script:AppsPW.Keys)[1] -replace '\*', ''
  $r = @(Select-RemoviveisPW @((Pac $um), (Pac $um), (Pac $dois $true), (Pac 'Qualquer.Outro')))
  Confere 'Lista: conhecido, sem repetir, sem o que o Windows prende' "$($r.Count) $($r[0].Alvo)" "1 ${um}_8wekyb3d8bbwe"
  Confere 'Debloat avaliação' (Codigos (Get-AvaliacaoDebloatPW @(@{ Nome = 'a' }, @{ Nome = 'b' }) @(@{ Codigo = 'x'; Titulo = 'X'; Opcao = 3; Ligado = $true }, @{ Codigo = 'y'; Titulo = 'Y'; Opcao = 4; Ligado = $false }, @{ Codigo = 'z'; Titulo = 'Z'; Opcao = 5; Ligado = $null }))) 'apps:1 x-ligado:1 y-desligado:0 z-nao-lido:-1'
  # Widgets ausentes: o PC não tem o pacote, então não há o que desligar
  $alvoAntes = $PW.Alvo; $PW.Alvo = 'win11'
  function Get-AppxPackage { @() }
  Confere 'Widgets sem o pacote' "$(Test-WidgetsLigadoPW 'x') $(Codigos (Invoke-WidgetsPW @{ Grupo = 'x' } 'S-1-5-21-1'))" 'False widgets-ausentes:0'
  function Get-AppxPackage { throw 'sem acesso' }
  Confere 'Widgets sem resposta conta como instalado' "$(Test-WidgetsExistemPW)" 'True'
  Remove-Item Function:Get-AppxPackage; $PW.Alvo = $alvoAntes
  Confere 'Debloat sem aplicativos' (Codigos (Get-AvaliacaoDebloatPW @() @())) 'apps-nada:0'
  Confere 'Outra conta não lista nem remove' "$(Codigos (Invoke-VerDebloatPW 'S-1-5-21-1')) $(Codigos (Invoke-RemoverAppsPW 'S-1-5-21-1'))" 'outra-conta:-1 outra-conta:-1'
  Confere 'Leitura dos ajustes neste PC' (@('debloat-sugestoes', "debloat-widgets-$($PW.Alvo)", 'debloat-busca' | ForEach-Object { (Test-GrupoLigadoPW $_) -is [bool] }) -join ' ') 'True True True'
  Confere 'Grupo que não existe não vira resposta' ($null -eq (Test-GrupoLigadoPW 'nao-existe')) $true
  & { function Get-RemoviveisPW { [pscustomobject]@{ Nome = 'Um'; Alvo = 'A.Um_8wekyb3d8bbwe' }; [pscustomobject]@{ Nome = 'Dois'; Alvo = 'A.Dois_8wekyb3d8bbwe' } }; function Invoke-GrupoPW($g, $s, $a) { $script:pedido = "$g|$($a -join ',')" }
    $script:pedido = ''; Responder '0'; [void](Invoke-RemoverAppsPW (Get-SidPW)); Responder '1-2' 'n'; [void](Invoke-RemoverAppsPW (Get-SidPW)); Confere 'Sem confirmar, nada sai' $script:pedido ''
    Responder '2' 's'; [void](Invoke-RemoverAppsPW (Get-SidPW)); Confere 'Só o escolhido sai' $script:pedido 'debloat-app|A.Dois_8wekyb3d8bbwe' }

  # Menu principal de quem usa o Invoke-MenuPW: desenha todas as opções e sai no 0.
  foreach ($nome in 'Rede', 'Processos-e-Boot', 'FPS', 'Debloat') {
    & {
      . (Carregar $nome)
      function Show-TopoPW { }
      function Get-SistemaPW { @{} }
      function Test-ConferenciaPW { }
      function Read-ColetaPW { }
      function Get-NomeWindowsPW { 'Windows 11' }
      function Initialize-ContaPW { }
      function Get-SidPW { 'S-1-5-21-1' }
      function Write-LogPW { }
      function Read-RespostaPW { '0' }
      $script:tela = ''; $erro = ''
      try { Invoke-MenuPW (Join-Path $tmp $nome) '' $true } catch { $erro = $_.Exception.Message }
      $faltam = @($script:Itens | Where-Object { -not $script:tela.Contains($_.Titulo) }).Count
      Confere "Menu de $nome abre com todas as opções" "$erro|$faltam|$($script:tela.Contains('Até mais'))" '|0|True'
    }
  }
} finally {
  Remove-Item $chave -Recurse -ErrorAction SilentlyContinue
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item function:Write-Host
}
Microsoft.PowerShell.Utility\Write-Host "Passaram: $script:ok. Falharam: $(@($script:falhas | Where-Object { $_ -notlike '     mensagem*' }).Count)."
$script:falhas | ForEach-Object { Microsoft.PowerShell.Utility\Write-Host " - $_" }
if ($script:falhas) { exit 1 }
