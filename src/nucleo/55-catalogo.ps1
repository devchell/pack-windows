# Tudo o que o pack sabe mudar fora do reparo e da limpeza. Este arquivo vai em todos os scripts,
# para que o Desfazer do pack reverta qualquer item.
function Register-GrupoPW([string]$Id, [hashtable]$Textos, [hashtable[]]$Acoes) {
  $PW.Grupos[$Id] = @{ Textos = $Textos; Ids = @($Acoes | ForEach-Object { $_.Id }) }
  foreach ($a in $Acoes) {
    $x = $Textos.Clone()
    foreach ($k in $a.Keys) { $x[$k] = $a[$k] }
    Register-AcaoPW $x
  }
}
# Item de menu com os textos do grupo.
function New-ItemGrupoPW([string]$Id, [string]$Grupo, [string]$Secao) {
  $i = $PW.Grupos[$Grupo].Textos.Clone()
  $i.Id = $Id; $i.Grupo = $Grupo; $i.Secao = $Secao; $i.Muda = $true
  $i
}

$cv = 'Software\Microsoft\Windows\CurrentVersion'
$bit = { param($e) -not $e.Existe -or $e.Valor -in 0, 1 }

# Inicialização. Alvo: raiz|tipo|nome, como HKCU|Run|Spotify
function ConvertFrom-AlvoInicioPW([string]$Alvo) {
  $p = @($Alvo -split '\|', 3)
  if ($p.Count -ne 3 -or $p[0] -cnotin 'HKLM', 'HKCU' -or $p[1] -cnotin 'Run', 'Run32', 'StartupFolder') { return $null }
  if (-not $p[2].Trim() -or $p[2].Length -gt 260 -or $p[2] -match '[\x00-\x1f]') { return $null }
  @{ Caminho = "$($p[0]):\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\$($p[1])"; Nome = $p[2]; Tipo = 'Binary'; Novo = '03' + ('0' * 22); Titulo = "Não abrir com o Windows: $($p[2] -replace '\.lnk$', '')" }
}
Register-GrupoPW 'iniciar' @{
  Titulo = 'Desligar um programa da inicialização'
  Faz = 'Mostra os programas que abrem junto com o Windows e desliga os que você escolher. É a mesma chave da aba Inicializar do Gerenciador de Tarefas.'
  Impacto = 'O PC liga com menos coisa aberta. Vale a partir da próxima vez que você entrar.'
  Pros = 'Boot mais leve e mais memória livre. O programa continua instalado.'
  Contras = 'Você passa a abrir o programa na mão. Sincronização e avisos dele só voltam quando ele abrir.'
  Risco = 'Baixo para programas comuns. Antivírus, programas de proteção e drivers aparecem com alerta: desligar pode tirar proteção, som ou touchpad.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{
  Id = 'iniciar-programa'
  Resolver = { param($t) ConvertFrom-AlvoInicioPW $t }
  AntesValido = { param($e) -not $e.Existe -or $e.Valor -match '^0[0-9a-f]0{6}[0-9a-f]{16}$' }
  JaEsta = { param($e) $e.Valor -match '^0[13579bdf]' }
})

# FPS
Register-GrupoPW 'fps-modo-jogo' @{
  Titulo = 'Ligar o Modo de Jogo'
  Faz = 'Liga o Modo de Jogo do Windows, que dá prioridade ao jogo e segura tarefas de fundo enquanto você joga.'
  Impacto = 'Ajuda mais em PC com processador fraco ou muita coisa aberta. Em PC folgado pode não mudar nada.'
  Pros = 'É do próprio Windows e só age com jogo aberto.'
  Contras = 'Quem transmite e joga no mesmo PC às vezes vê a gravação engasgar.'
  Risco = 'Baixo.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{ Id = 'fps-modo-jogo'; Caminho = 'HKCU:\Software\Microsoft\GameBar'; Nome = 'AutoGameModeEnabled'; Tipo = 'DWord'; Novo = 1; AntesValido = $bit })

Register-GrupoPW 'fps-gravacao' @{
  Titulo = 'Desligar a gravação em segundo plano'
  Faz = 'Desliga a função que grava o tempo todo para você salvar "os últimos 30 segundos" pela Xbox Game Bar.'
  Impacto = 'Libera placa de vídeo e disco durante o jogo. Só faz diferença se a gravação estava ligada.'
  Pros = 'A Game Bar (Win+G) continua funcionando, inclusive para gravar quando você mandar.'
  Contras = 'Você perde o replay automático da Game Bar. O replay da NVIDIA e o da AMD são outros e não mudam.'
  Risco = 'Baixo.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{ Id = 'fps-gravacao'; Caminho = "HKCU:\$cv\GameDVR"; Nome = 'HistoricalCaptureEnabled'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit })

# As preferências de vídeo ficam em texto, como A=1;B=0; e os outros campos precisam continuar lá.
function Join-CampoPW([string]$Atual, [string]$Campo, [string]$Valor) {
  $p = @($Atual -split ';' | Where-Object { $_ -and $_ -notlike "$Campo=*" }) + "$Campo=$Valor"
  ($p -join ';') + ';'
}
$campos = { param($e) -not $e.Existe -or $e.Valor -match '^([A-Za-z]+=\d+;)*$' }
Register-GrupoPW 'fps-janela' @{
  Titulo = 'Otimizar jogos em janela'
  Faz = 'Liga a "Otimização para jogos em janela" do Windows 11. Jogos DirectX 10 e 11 em janela ou janela sem borda passam a usar o modo mais novo de mostrar a imagem.'
  Impacto = 'Menos atraso entre o mouse e a tela em jogos sem borda. Em tela cheia exclusiva não muda nada.'
  Pros = 'É uma opção oficial do Windows 11.'
  Contras = 'Um jogo antigo pode piscar ou mostrar cores estranhas.'
  Risco = 'Baixo. Se um jogo ficar estranho, desfaça.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{
  Id = 'fps-janela'; Caminho = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'; Nome = 'DirectXUserGlobalSettings'; Tipo = 'String'; Novo = 'SwapEffectUpgradeEnable=1;'
  NovoDe = { param($e) Join-CampoPW ([string]$e.Valor) 'SwapEffectUpgradeEnable' '1' }
  JaEsta = { param($e) ";$($e.Valor)" -match ';SwapEffectUpgradeEnable=1;' }
  AntesValido = $campos
})

function ConvertFrom-AlvoJogoPW([string]$Alvo) {
  if ($Alvo.Length -gt 259 -or $Alvo -notmatch '^[A-Za-z]:\\[^<>:"/|?*\x00-\x1f]+\.exe$') { return $null }
  @{ Caminho = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'; Nome = $Alvo; Tipo = 'String'; Novo = 'GpuPreference=2;'; Titulo = "Placa de vídeo forte: $([IO.Path]::GetFileName($Alvo))" }
}
Register-GrupoPW 'fps-gpu' @{
  Titulo = 'Usar a placa de vídeo forte em um jogo'
  Faz = 'Em PC com duas placas de vídeo, manda o Windows abrir o jogo escolhido na placa de alto desempenho.'
  Impacto = 'Muda muito se o jogo estava abrindo na placa integrada. Se já abria na certa, não muda nada.'
  Pros = 'Vale só para o jogo que você escolher.'
  Contras = 'Em notebook, a bateria acaba mais rápido durante esse jogo.'
  Risco = 'Baixo. Em PC com uma placa só, a opção avisa e não muda nada.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{
  Id = 'fps-gpu'
  Resolver = { param($t) ConvertFrom-AlvoJogoPW $t }
  NovoDe = { param($e) Join-CampoPW ([string]$e.Valor) 'GpuPreference' '2' }
  JaEsta = { param($e) ";$($e.Valor)" -match ';GpuPreference=2;' }
  AntesValido = $campos
})

$script:PlanoAlto = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$guid = '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}'
function Get-PlanosPW {
  @(& (Join-Path $PW.Sis 'powercfg.exe') /list) | ForEach-Object { if ("$_" -match '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}') { $Matches[0].ToLower() } }
}
function Get-PlanoAtivoPW {
  $t = @(& (Join-Path $PW.Sis 'powercfg.exe') /getactivescheme) -join ' '
  if ($t -match '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}') { $Matches[0].ToLower() } else { throw 'Não consegui ler o plano de energia.' }
}
Register-GrupoPW 'fps-energia' @{
  Titulo = 'Plano de energia de alto desempenho'
  Faz = 'Troca o plano de energia do Windows para Alto desempenho. O plano que você usa hoje fica anotado.'
  Impacto = 'O processador demora menos para acelerar. Em desktop moderno o ganho costuma ser pequeno.'
  Pros = 'Ajuda em jogo que dá engasgos curtos por causa da economia de energia.'
  Contras = 'Gasta mais luz e esquenta mais. Em notebook, use só na tomada: a bateria acaba bem mais rápido.'
  Risco = 'Baixo. Se o seu PC não tem esse plano, a opção avisa e não muda nada.'
  Volta = 'Sim. Desfazer volta para o plano que você usava.'
} @(@{
  Id = 'fps-energia'; Tipo = 'Plano'; Novo = $script:PlanoAlto
  Ler = { param($a) [pscustomobject]@{ Existe = $true; Valor = (Get-PlanoAtivoPW); Tipo = 'Plano' } }
  Escrever = {
    param($a, $e)
    if (@(Get-PlanosPW) -notcontains $e.Valor) { throw 'Este plano de energia não existe neste PC.' }
    [void](& (Join-Path $PW.Sis 'powercfg.exe') /setactive $e.Valor)
    if ($LASTEXITCODE) { throw "O Windows recusou a troca do plano (código $LASTEXITCODE)." }
  }
  AntesValido = [scriptblock]::Create("param(`$e) `$e.Existe -and `$e.Valor -match '^$guid`$'")
})

Register-GrupoPW 'fps-visual' @{
  Titulo = 'Desligar transparência e animações'
  Faz = 'Desliga o efeito de vidro das janelas, as animações da barra de tarefas e a animação de minimizar e maximizar.'
  Impacto = 'O Windows responde mais rápido em PC com vídeo integrado ou pouca memória. Dentro do jogo quase não muda.'
  Pros = 'As janelas abrem e fecham na hora.'
  Contras = 'O visual fica mais seco. A animação das janelas só some depois de sair da conta e entrar de novo.'
  Risco = 'Nenhum para arquivos e programas.'
  Volta = 'Sim, na opção de desfazer. Os três itens voltam separados, se você quiser.'
} @(
  @{ Id = 'fps-transparencia'; Titulo = 'Transparência desligada'; Caminho = "HKCU:\$cv\Themes\Personalize"; Nome = 'EnableTransparency'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
  @{ Id = 'fps-anima-barra'; Titulo = 'Animações da barra de tarefas desligadas'; Caminho = "HKCU:\$cv\Explorer\Advanced"; Nome = 'TaskbarAnimations'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
  @{ Id = 'fps-anima-janela'; Titulo = 'Animação de minimizar e maximizar desligada'; Caminho = 'HKCU:\Control Panel\Desktop\WindowMetrics'; Nome = 'MinAnimate'; Tipo = 'String'; Novo = '0'; AntesValido = $bit }
)

Register-GrupoPW 'fps-segundo-plano' @{
  Titulo = 'Impedir aplicativos da Loja em segundo plano'
  Faz = 'Usa a chave do Windows 10 que não deixa aplicativos da Microsoft Store rodarem quando estão fechados.'
  Impacto = 'Libera um pouco de memória e processador.'
  Pros = 'Vale para todos os aplicativos da Loja de uma vez. Programas comuns não mudam.'
  Contras = 'Email, Calendário, Alarmes e outros da Loja param de avisar enquanto estão fechados.'
  Risco = 'Baixo. Não use se você depende do alarme do Windows.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{ Id = 'fps-segundo-plano'; Caminho = "HKCU:\$cv\BackgroundAccessApplications"; Nome = 'GlobalUserDisabled'; Tipo = 'DWord'; Novo = 1; AntesValido = $bit })

# Debloat. Lista fechada: o que não está aqui o pack não remove. A Loja, o Xbox e o Edge ficam de fora.
$script:AppsPW = [ordered]@{
  'Microsoft.BingNews' = 'Notícias'; 'Microsoft.BingWeather' = 'Clima'; 'Microsoft.Getstarted' = 'Dicas'
  'Microsoft.MicrosoftSolitaireCollection' = 'Solitaire'; 'Microsoft.MicrosoftOfficeHub' = 'Atalho do Office (Microsoft 365)'
  'Microsoft.People' = 'Pessoas'; 'Microsoft.WindowsFeedbackHub' = 'Hub de Comentários'; 'Microsoft.WindowsMaps' = 'Mapas'
  'Microsoft.ZuneVideo' = 'Filmes e TV'; 'Microsoft.MixedReality.Portal' = 'Realidade Misturada'
  'Microsoft.Microsoft3DViewer' = 'Visualizador 3D'; 'Microsoft.Print3D' = 'Print 3D'; 'Microsoft.SkypeApp' = 'Skype'
  'Microsoft.Office.OneNote' = 'OneNote da Loja'; 'Microsoft.Todos' = 'Microsoft To Do'; 'Microsoft.PowerAutomateDesktop' = 'Power Automate'
  'Clipchamp.Clipchamp' = 'Clipchamp'; 'MicrosoftTeams' = 'Teams pessoal'; 'MSTeams' = 'Teams'; 'Microsoft.Copilot' = 'Copilot'
  'Microsoft.YourPhone' = 'Vincular ao Celular'; 'MicrosoftCorporationII.MicrosoftFamily' = 'Microsoft Family'
  'Microsoft.549981C3F5F10' = 'Cortana'; 'SpotifyAB.SpotifyMusic' = 'Spotify da Loja'; 'king.com.CandyCrush*' = 'Candy Crush'
  'Facebook.Facebook' = 'Facebook'; 'Disney.37853FC22B2CE' = 'Disney+'; 'BytedancePte.Ltd.TikTok' = 'TikTok'; '4DF9E0F8.Netflix' = 'Netflix'
  'AmazonVideo.PrimeVideo' = 'Prime Video'; '7EE7776C.LinkedInforWindows' = 'LinkedIn'
}
function Get-NomeAppPW([string]$Pacote) { foreach ($k in $script:AppsPW.Keys) { if ($Pacote -like $k) { return $script:AppsPW[$k] } } }
# Alvo: nome da família do pacote, como Microsoft.BingNews_8wekyb3d8bbwe
function ConvertFrom-AlvoAppPW([string]$Alvo) {
  if ($Alvo.Length -gt 120 -or $Alvo -notmatch '^([A-Za-z0-9.\-]+)_[a-z0-9]{13}$') { return $null }
  $p = $Matches[1]; $n = Get-NomeAppPW $p
  if (-not $n) { return $null }
  @{ Nome = $p; Titulo = "Aplicativo removido: $n" }
}
function Get-AppPW($Acao) { @(Get-AppxPackage -Name $Acao.Nome | Where-Object { $_.PackageFamilyName -eq $Acao.Alvo }) }
function Restore-AppPW($Acao) {
  $m = Get-AppxPackage -AllUsers -Name $Acao.Nome | Where-Object { $_.PackageFamilyName -eq $Acao.Alvo -and $_.InstallLocation } |
    ForEach-Object { Join-Path $_.InstallLocation 'AppxManifest.xml' } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -Last 1
  if ($m) { Add-AppxPackage -Register $m -DisableDevelopmentMode; return }
  Start-Process "ms-windows-store://pdp/?PFN=$($Acao.Alvo)"
  throw 'Os arquivos deste aplicativo já saíram do disco. Abri a página dele na Microsoft Store: clique em Instalar. Depois escolha desfazer de novo, e eu confiro.'
}
Register-GrupoPW 'debloat-app' @{
  Titulo = 'Remover aplicativos que vieram com o Windows'
  Faz = 'Mostra os aplicativos de uma lista fechada que estão no seu PC e remove os que você escolher, só da sua conta.'
  Impacto = 'Menu Iniciar mais limpo, um pouco de espaço livre e menos coisa em segundo plano. Não aumenta FPS por si só.'
  Pros = 'Você escolhe um por um. A Loja, o Xbox, o Edge e as peças do sistema nem aparecem na lista.'
  Contras = 'O que o aplicativo guardou neste PC é apagado junto, como o progresso do Solitaire ou o login. Isso não volta.'
  Risco = 'Médio. Confira se você não usa o aplicativo antes de confirmar.'
  Volta = 'O aplicativo volta: na hora se os arquivos ainda estão no disco, ou pela Microsoft Store. Os dados dele não voltam.'
} @(@{
  Id = 'debloat-app'; Tipo = 'App'; Novo = 'removido'; PorUsuario = $true
  Resolver = { param($t) ConvertFrom-AlvoAppPW $t }
  Ler = { param($a) [pscustomobject]@{ Existe = $true; Valor = $(if (@(Get-AppPW $a).Count) { 'instalado' } else { 'removido' }); Tipo = 'App' } }
  Escrever = {
    param($a, $e)
    $p = @(Get-AppPW $a)
    if ($e.Valor -eq 'removido') { $p | Remove-AppxPackage } elseif (-not $p.Count) { Restore-AppPW $a }
  }
  AntesValido = { param($e) $e.Existe -and $e.Valor -cin 'instalado', 'removido' }
})

$cdm = "HKCU:\$cv\ContentDeliveryManager"
Register-GrupoPW 'debloat-sugestoes' @{
  Titulo = 'Desligar sugestões e aplicativos instalados sozinhos'
  Faz = 'Desliga a instalação automática de aplicativos patrocinados e as sugestões no menu Iniciar e nas dicas do Windows.'
  Impacto = 'O Windows para de instalar aplicativos e mostrar propaganda no seu PC sem pedir.'
  Pros = 'O que você já tem instalado continua como está.'
  Contras = 'As dicas de uso do Windows também somem.'
  Risco = 'Nenhum para arquivos e programas. Uma atualização grande do Windows pode ligar de novo.'
  Volta = 'Sim, na opção de desfazer.'
} @(
  @{ Id = 'debloat-sug-1'; Titulo = 'Aplicativos instalados sozinhos: desligado'; Caminho = $cdm; Nome = 'SilentInstalledAppsEnabled'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
  @{ Id = 'debloat-sug-2'; Titulo = 'Sugestões do sistema: desligado'; Caminho = $cdm; Nome = 'SystemPaneSuggestionsEnabled'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
  @{ Id = 'debloat-sug-3'; Titulo = 'Dicas do Windows: desligado'; Caminho = $cdm; Nome = 'SoftLandingEnabled'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
  @{ Id = 'debloat-sug-4'; Titulo = 'Sugestões no menu Iniciar: desligado'; Caminho = $cdm; Nome = 'SubscribedContent-338388Enabled'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
  @{ Id = 'debloat-sug-5'; Titulo = 'Dicas enquanto você usa: desligado'; Caminho = $cdm; Nome = 'SubscribedContent-338389Enabled'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit }
)
$w = @{
  Titulo = 'Desligar os Widgets'
  Faz = 'Tira o painel de notícias e clima da barra de tarefas usando a regra oficial do Windows.'
  Impacto = 'Menos processos do Edge em segundo plano e menos memória usada.'
  Pros = 'Vale para todas as contas do PC.'
  Contras = 'Você perde o clima na barra de tarefas. Nas Configurações, a chave dos Widgets fica travada enquanto isto estiver ligado.'
  Risco = 'Baixo. Vale depois de sair da conta e entrar de novo.'
  Volta = 'Sim, na opção de desfazer.'
}
Register-GrupoPW 'debloat-widgets-win11' $w @(@{ Id = 'debloat-widgets-win11'; Caminho = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Nome = 'AllowNewsAndInterests'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit })
$w = $w.Clone(); $w.Titulo = 'Desligar Notícias e Interesses'
Register-GrupoPW 'debloat-widgets-win10' $w @(@{ Id = 'debloat-widgets-win10'; Caminho = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds'; Nome = 'EnableFeeds'; Tipo = 'DWord'; Novo = 0; AntesValido = $bit })
Register-GrupoPW 'debloat-busca' @{
  Titulo = 'Tirar resultados da internet da busca'
  Faz = 'O menu Iniciar passa a procurar só no seu PC: programas, arquivos e configurações.'
  Impacto = 'A busca responde mais rápido e para de abrir o Bing.'
  Pros = 'O que você digita no menu Iniciar deixa de ir para a internet.'
  Contras = 'Acaba a pesquisa na web pelo menu Iniciar. O navegador continua igual.'
  Risco = 'Baixo. Vale depois de sair da conta e entrar de novo.'
  Volta = 'Sim, na opção de desfazer.'
} @(@{ Id = 'debloat-busca'; Caminho = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'; Nome = 'DisableSearchBoxSuggestions'; Tipo = 'DWord'; Novo = 1; AntesValido = $bit })
