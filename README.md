<p align="center">
  <img src="docs/design/logo/pack-windows.png" width="128" alt="Logo do Pack Windows">
</p>

<h1 align="center">Pack Windows</h1>

<p align="center">Diagnóstico, reparo, limpeza, segurança e ajustes para Windows 10 e 11, em um programa só.</p>

<p align="center"><b>Português</b> | <a href="README.en.md">English</a></p>

<p align="center">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=flat-square" alt="Windows 10 e 11">
  <img src="https://img.shields.io/badge/vers%C3%A3o-1.2.0-2b2b2b?style=flat-square" alt="Versão 1.2.0">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licen%C3%A7a-Apache%202.0%20%2B%20Commons%20Clause-2e7d32?style=flat-square" alt="Licença Apache 2.0 com Commons Clause"></a>
</p>

![Tela Início do Pack Windows](docs/prints/inicio.png)

> **Baixe o programa somente em [github.com/devchell/pack-windows](https://github.com/devchell/pack-windows/releases).**
> O autor não responde por arquivos de outros lugares.
> Uso gratuito. A [licença](LICENSE) não permite vender o programa.

Apareceu um erro? Veja [Erros e soluções](docs/FAQ.md).

## Sumário

- [O que o programa faz](#o-que-o-programa-faz)
- [Baixar e abrir](#baixar-e-abrir)
- [Antes de usar](#antes-de-usar)
- [Como usar](#como-usar)
- [Telas](#telas)
  - [Início](#início)
  - [Meu PC](#meu-pc)
  - [Restauração](#restauração)
  - [Diagnóstico](#diagnóstico)
  - [Reparo](#reparo)
  - [Limpeza](#limpeza)
  - [Segurança](#segurança)
  - [Rede](#rede)
  - [Processos e boot](#processos-e-boot)
  - [FPS](#fps)
  - [Debloat](#debloat)
  - [Configurações](#configurações)
- [Erros e soluções](docs/FAQ.md)
- [Arquivos que o programa cria](#arquivos-que-o-programa-cria)
- [Privacidade e uso da rede](#privacidade-e-uso-da-rede)
- [Como o código está organizado](#como-o-código-está-organizado)
- [Compilar e testar](#compilar-e-testar)
- [O que foi testado](#o-que-foi-testado)
- [Licença](#licença)
- [Cópias falsas e falhas de segurança](#cópias-falsas-e-falhas-de-segurança)
- [Créditos e marcas](#créditos-e-marcas)

## O que o programa faz

O Pack Windows é um programa de um arquivo só: `PackWindows.exe`.
Ele usa ferramentas que já existem no Windows, como o DISM, o SFC e o Microsoft Defender.
Você escolhe cada ação. O programa explica a ação antes de executar.

| Tela | Para que serve | Muda o PC? | Código |
| --- | --- | --- | --- |
| [Início](#início) | Mostra o que pede atenção | Só com o seu clique | [Paginas.cs](src/app/Paginas.cs) |
| [Meu PC](#meu-pc) | Mostra as peças, os discos e os drivers | Não | [leitura.ps1](src/app/leitura.ps1) |
| [Restauração](#restauração) | Cria ponto de restauração e abre a restauração do Windows | Sim | [40-ponto.ps1](src/nucleo/40-ponto.ps1) |
| [Diagnóstico](#diagnóstico) | Procura erros, falhas e sinais de defeito | Não | [Diagnostico](src/scripts/Diagnostico/principal.ps1) |
| [Reparo](#reparo) | Verifica e repara arquivos e disco do Windows | Sim | [Reparo-do-Windows](src/scripts/Reparo-do-Windows/principal.ps1) |
| [Limpeza](#limpeza) | Apaga arquivos temporários antigos | Sim | [Limpeza](src/scripts/Limpeza/principal.ps1) |
| [Segurança](#segurança) | Procura sinais de vírus e de minerador | Algumas opções | [Seguranca](src/scripts/Seguranca/principal.ps1) |
| [Rede](#rede) | Analisa a conexão e reseta a rede | Algumas opções | [Rede](src/scripts/Rede/principal.ps1) |
| [Processos e boot](#processos-e-boot) | Fecha programas e ajusta a inicialização | Algumas opções | [Processos-e-Boot](src/scripts/Processos-e-Boot/principal.ps1) |
| [FPS](#fps) | Ajusta o Windows para jogos | Algumas opções | [FPS](src/scripts/FPS/principal.ps1) |
| [Debloat](#debloat) | Remove aplicativos que vieram com o Windows | Algumas opções | [Debloat](src/scripts/Debloat/principal.ps1) |
| [Configurações](#configurações) | Tema, efeitos, janela e relatórios | Só o próprio programa | [Config.cs](src/app/Config.cs) |

## Baixar e abrir

**Você precisa de:**

- Windows 10 ou Windows 11 de uso comum (casa ou trabalho).
- Uma conta com permissão de administrador.

O programa não aceita Windows Server nem versões anteriores ao Windows 10.
Você não precisa instalar nada. O programa usa o .NET Framework do próprio Windows.

**Passos:**

1. Abra a página de [versões](https://github.com/devchell/pack-windows/releases).
2. Baixe o arquivo `PackWindows.exe`.
3. Abra o PowerShell na pasta do arquivo.
4. Calcule o código do arquivo:

```powershell
Get-FileHash .\PackWindows.exe -Algorithm SHA256
```

5. Compare o resultado com o SHA256 da página da versão.
6. Se os dois forem iguais, abra o programa.
7. Se forem diferentes, apague o arquivo e não abra.

**Avisos do Windows:**

O arquivo não tem assinatura digital. Por isso o Windows mostra dois avisos.

- **SmartScreen** mostra "O Windows protegeu o computador". Clique em **Mais informações**. Clique em **Executar assim mesmo**. Faça isso só se o SHA256 conferir.
- **Controle de Conta de Usuário** diz que o fornecedor é desconhecido. Clique em **Sim** para abrir.

O programa pede administrador porque reparos e resets mudam o Windows.

Da versão 1.2.0 em diante, o programa avisa quando sai uma versão nova. Ele pergunta antes de baixar.

## Antes de usar

- Salve o que está aberto.
- Faça backup dos arquivos importantes.
- Crie um ponto de restauração antes de um reparo ou de um reset. Use a tela [Restauração](#restauração).
- O programa nunca cria um ponto de restauração sozinho.
- Leia o cartão de cada opção até o fim.
- Em um PC da escola ou da empresa, peça autorização ao responsável.

Um ponto de restauração volta arquivos do Windows e programas. Ele não substitui um backup.

## Como usar

1. Abra o `PackWindows.exe`.
2. Escolha uma tela no menu da esquerda.
3. Confira a versão do Windows que a tela mostra.
4. Clique em uma opção.
5. Leia o cartão.
6. Clique em **Sim** para executar. Clique em **Não** para voltar.
7. Espere a barra chegar a 100%.
8. Leia o relatório.

**O que o cartão mostra:**

| Campo | O que responde |
| --- | --- |
| Faz | O que a opção executa |
| O que melhora | O ganho esperado |
| Ponto de atenção | O que pode dar errado |
| No dia a dia | O que você vai notar depois |
| Risco | Nenhum, muito baixo, baixo, médio ou alto |
| Dá para desfazer? | Como voltar atrás, se houver como |

**Telas com várias escolhas:**

Algumas telas pedem **Marque um ou mais**.

- Clique no **?** para ler a ajuda de um item.
- Marque os itens.
- Clique em **Confirmar marcadas**.
- Clique em **Voltar** para sair sem executar.

**Várias ações de uma vez:**

Algumas ações podem rodar em sequência, com um só pedido.

1. Procure o grupo **Pode marcar várias**.
2. Marque a caixa no topo de cada ação.
3. Clique em **Executar marcadas**.
4. Clique em **Sim**.
5. Leia o relatório. Ele mostra um cartão por resultado.

Regras da fila:

- As ações rodam uma depois da outra. Elas não rodam ao mesmo tempo.
- O programa decide a ordem. O número na caixa mostra a ordem.
- A ação sem caixa roda só sozinha.

| Tela | Nº que você pode marcar | Nº que roda só sozinha |
| --- | --- | --- |
| Reparo | 1 e 2 | 3 e 4 |
| Limpeza | As opções **Limpar** que estão disponíveis | 1 |
| Segurança | 1, 2, 3, 4, 6, 7 e 10 | 5, 8, 9 e 11 |
| Rede | 1 a 6 e 8 a 16 | 7, 17 e 18 |
| Processos e boot | 1, 3 e 5 | 2, 4 e 6 |
| FPS | 2, 3, 4, 6 e 7 | 1, 5 e 8 |
| Debloat | 3, 4 e 5 | 1, 2 e 6 |

**Durante a execução:**

- A barra mostra a porcentagem.
- O registro mostra o que o programa está fazendo.
- Se não chegar sinal por alguns minutos, o programa avisa.
- O botão **Parar** aparece só nas medições que aceitam parar.

**Janela:**

- Aperte **F11** para tela cheia. Aperte **Esc** para sair.
- O rodapé do menu tem o botão de tema, **Configurações** e **Recolher menu**.
- O botão de tema alterna entre **Sistema**, **Claro** e **Escuro**.

**Tabelas deste documento:**

- Os botões do programa não mostram número.
- A coluna **Nº** serve só para localizar a linha neste texto.

## Telas

### Início

![Início no tema claro](docs/prints/inicio.png)
![Início no tema escuro](docs/prints/inicio-escuro.png)

A tela mostra o estado do PC quando você abre o programa.

- No topo: **Nada pedindo atenção** ou **N coisas pedem atenção**.
- Números: tamanho dos temporários, programas na inicialização e dias sem verificação de vírus.
- Cartões: processador, placa de vídeo, memória e disco C:.
- **Analisar de novo** refaz a leitura.
- **Desfazer alterações** abre a tela Restauração.

**Lista "Para resolver":**

Cada linha tem o botão **Ignorar** e o botão **Executar** ou **Ver**.

| Aviso | Quando aparece |
| --- | --- |
| Ponto de restauração | Não há ponto, ou o último tem mais de 7 dias |
| Aparelho com erro | O Windows marca um aparelho com erro |
| Reinício pendente | Uma atualização espera o reinício |
| Reparo pela metade | Um reparo parou antes do fim |
| Verificação de vírus | A última verificação tem mais de 7 dias |
| Arquivos temporários | Há 512 MB ou mais |
| Inicialização | Há 8 programas ou mais |

O botão de reinício pede confirmação antes. Salve o trabalho antes de aceitar.
**Mostrar de novo**, na tela Configurações, traz de volta um aviso ignorado.

Código: [src/app/Paginas.cs](src/app/Paginas.cs)

### Meu PC

![Meu PC com as peças e os discos](docs/prints/meupc.png)

A tela só lê. Ela não muda nada.

- Sistema: Windows, edição e data de instalação.
- Processador e placa-mãe.
- Vídeo e memória.
- Discos: tamanho, tipo, conexão, saúde e espaço livre.
- Som e rede.
- Aparelhos com erro, com o código do erro.
- Drivers instalados que não são da Microsoft.

**Botões:**

- **Copiar tudo** copia o texto da tela. O texto não inclui número de série, IP nem chave do Windows.
- **Ler de novo** refaz a leitura.

Código: [src/app/leitura.ps1](src/app/leitura.ps1) e [src/app/Paginas.cs](src/app/Paginas.cs)

### Restauração

![Tela de pontos de restauração](docs/prints/restauracao.png)

- A lista **Pontos neste PC** mostra os pontos que existem.
- A tela mostra há quantos dias você criou o último.
- **Criar ponto agora** cria um ponto. Se já existe um ponto, o botão mostra **Criar outro agora**.
- O cartão **Voltar o PC para antes** tem o botão **Abrir a restauração do Windows**.
- Esse botão abre a ferramenta do próprio Windows.

Quando você volta o PC para um ponto:

- Seus documentos continuam.
- Programas instalados depois do ponto saem.

O ponto só é criado quando você clica. O programa nunca apaga pontos.

Código: [src/app/Paginas.cs](src/app/Paginas.cs) e [src/nucleo/40-ponto.ps1](src/nucleo/40-ponto.ps1)

### Diagnóstico

![Opções do Diagnóstico](docs/prints/diagnostico.png)

Todas as opções só leem. O risco é nenhum.

A tela abre com quatro botões:

- **Analisar tudo (recomendado, até 1 minuto)** faz os cinco testes de uma vez.
- **Escolher os testes** deixa você marcar só os que quer.
- **Medir o PC durante o uso** acompanha o PC enquanto você trabalha ou joga.
- **Abrir os relatórios antigos** mostra os relatórios salvos.

Os testes e a medição:

| Teste | O que faz | Observação |
| --- | --- | --- |
| Erros do Windows e de programas | Agrupa os erros que o Windows registrou | Nem todo erro é um problema |
| Discos: saúde, erros e espaço | Mostra saúde, falhas de leitura e espaço livre | Um disco pode falhar sem aviso |
| Vídeo, drivers e peças | Mostra falhas do driver de vídeo e aparelhos com problema | Aponta o suspeito, mas não testa a peça |
| Tela azul, desligamento e calor | Olha os últimos 30 dias | Queda de energia parece defeito na fonte |
| O que mudou há pouco tempo | Lista programas e atualizações recentes | Alguns programas não informam a data |
| Medir o PC durante o uso | Anota uso, velocidade e temperatura a cada 4 segundos, por até 15 minutos | A temperatura aparece só em placa NVIDIA |

Para medir uma lentidão, deixe o programa lento aberto e use o PC.

![Relatório do Diagnóstico](docs/prints/diagnostico-relatorio.png)

O relatório separa os achados em cartões **Atenção** e **Aviso**, com **O que fazer** em cada um.
No fim aparecem os botões que fazem sentido para o resultado:

- **Arrumar o Windows**, **Liberar espaço no disco**, **Ajustar o plano de energia** ou **Fechar programas pesados** levam à tela certa.
- **Abrir o relatório completo** abre o arquivo do relatório.

Código: [src/scripts/Diagnostico/principal.ps1](src/scripts/Diagnostico/principal.ps1)

### Reparo

![Opções do Reparo](docs/prints/reparo.png)

A tela abre com dois botões de verificação. Os botões de conserto só aparecem se a verificação achar um defeito.

| Opção | O que faz | Risco | Desfazer |
| --- | --- | --- | --- |
| Verificar os arquivos do Windows | Procura arquivos corrompidos. Não corrige | Muito baixo | Não muda nada |
| Verificar o disco do Windows (C:) | Confere a organização dos arquivos com o Windows aberto | Baixo | Pode corrigir no próximo reinício |
| Reparar os arquivos do Windows | Troca arquivos corrompidos pelos originais e confere de novo | Médio | Não há botão. Um ponto de restauração volta parte |
| Corrigir erros do disco (C:) | Marca a correção para o próximo reinício | Médio | Não há |

**Atenção:**

- O reparo não conserta drivers nem programas de outras empresas.
- O reparo volta um arquivo do Windows que você trocou de propósito.
- Na correção do disco, um arquivo danificado pode se perder. Faça backup antes.
- A verificação do disco não prova que a peça está saudável.

**Reparo interrompido:**

O programa anota o passo em que está. Se o PC reiniciar no meio, a tela Início avisa.
Clique no aviso para continuar do passo em que parou.

**Reinício:**

Quando o reparo precisa de reinício, aparece o cartão **Falta reiniciar o PC para terminar**.
O botão **Reiniciar o PC** reinicia o computador. Salve o trabalho antes.

Código: [src/scripts/Reparo-do-Windows/principal.ps1](src/scripts/Reparo-do-Windows/principal.ps1)

### Limpeza

![Opções da Limpeza](docs/prints/limpeza.png)

O programa mostra o que vai apagar e o tamanho. Ele apaga só depois do seu **Sim**.
Um arquivo apagado não volta.

| Item | Apaga | Observação |
| --- | --- | --- |
| Temporários da sua conta | Arquivos com mais de 7 dias | Arquivos seus nessa pasta também saem. Arquivos em uso ficam |
| Temporários do Windows | Arquivos com mais de 7 dias em `Windows\Temp` | Registros antigos de instalação também saem |
| Relatórios antigos de erro | Relatórios com mais de 30 dias | Guarde-os se você investiga uma falha |
| Arquivo grande de tela azul | `MEMORY.DMP` com mais de 30 dias | Pode liberar alguns GB. Muitos PCs não têm o arquivo |
| Prefetch antigo | Arquivos `.pf` parados há mais de 7 dias | O Windows cria de novo. A primeira abertura fica mais lenta |

A Limpeza **não** toca em Documentos, Downloads, Lixeira nem dados do navegador.

![Medição do espaço que a limpeza libera](docs/prints/limpeza-medir.png)

**Ver quanto dá para liberar** mede o espaço e não apaga nada.

![Confirmação antes de apagar](docs/prints/limpeza-confirmar.png)

Código: [src/scripts/Limpeza/principal.ps1](src/scripts/Limpeza/principal.ps1)

### Segurança

![Opções da Segurança](docs/prints/seguranca.png)

O Pack Windows não é um antivírus. As verificações usam o Microsoft Defender.
Um item "suspeito" não prova que há vírus.

| Nº | Opção | O que faz | Muda o PC? | Risco |
| --- | --- | --- | --- | --- |
| 1 | Estado da proteção | Mostra o antivírus, a atualização, a última verificação e os achados | Não | Nenhum |
| 2 | Exclusões suspeitas do Defender | Lista o que o Defender ignora. Programas legítimos também criam exclusões | Não | Nenhum |
| 3 | O que inicia sozinho | Lista programas, tarefas, serviços e gatilhos, com assinatura e pasta | Não | Nenhum |
| 4 | Hosts, proxy e DNS | Mostra desvios de conexão. VPN e bloqueador de anúncio aparecem aqui | Não | Nenhum |
| 5 | Minerador escondido | Procura sinais de minerador (veja abaixo) | Não | Nenhum |
| 6 | Busca agressiva sem apagar | O Defender verifica as pastas mais usadas por vírus e só avisa | Não apaga | Baixo |
| 7 | Ferramenta de remoção da Microsoft, só leitura | Executa o MRT em modo só de leitura. Cobre poucas famílias de vírus | Não | Nenhum |
| 8 | Verificação rápida ou completa | Atualiza o Defender e verifica | Pode colocar em quarentena | Médio |
| 9 | Verificação com o Windows desligado | Reinicia o PC e verifica antes do Windows abrir | Sim | Médio |
| 10 | Atualizar só o Defender | Baixa as definições novas. Não verifica | Sim | Baixo |
| 11 | Remover exclusões do Defender | Mostra cada exclusão e pergunta | Sim | Médio |

Os grupos na tela:

- **Só analisam:** opções 1 a 7.
- **O Defender pode agir:** opções 8 a 11.

**Cuidados:**

- A opção 6 abre arquivos compactados. A proteção em tempo real pode agir durante a busca.
- A opção 7 pode enviar um relatório à Microsoft.
- Na opção 8, o Defender pode colocar em quarentena um programa pirata ou uma ferramenta legítima. A quarentena permite restaurar parte.
- Na opção 9, salve tudo antes. O BitLocker pode pedir a chave de recuperação.
- Na opção 11, você pode criar a exclusão de novo no app Segurança do Windows.

![Escolha das buscas de minerador](docs/prints/seguranca-minerador.png)

**Buscas de minerador.** Marque uma ou mais:

| Busca | O que olha |
| --- | --- |
| Uso escondido | Mede processador e placa de vídeo com o Gerenciador de Tarefas fechado e depois aberto. Leva cerca de 13 minutos |
| Conexões com servidores de mineração | Portas mais usadas por mineradores. Um minerador na porta 443 passa sem aviso |
| Comandos dos programas abertos | Comandos com sinais de mineração |
| Arquivos dos programas abertos | Os arquivos que estão em execução |
| O que inicia sozinho | Chaves Run, pasta Inicializar, tarefas, serviços e WMI |
| Exclusões do Defender | Pastas que o antivírus ignora |

Os programas do próprio Pack ficam fora da busca. Uma atualização do Windows pode confundir o resultado.
Um minerador bem escondido pode passar sem aviso.

Código: [src/scripts/Seguranca/principal.ps1](src/scripts/Seguranca/principal.ps1)

### Rede

![Opções de análise da rede](docs/prints/rede.png)

A tela tem três grupos.

**Medir.** Envia testes curtos para fora.

| Nº | Opção | O que faz |
| --- | --- | --- |
| 1 | Analisar a conexão | Mede demora e perda até o roteador e a internet, em cerca de 30 segundos. Alguns roteadores ignoram o teste |
| 2 | Comparar servidores de DNS | Compara o seu DNS com três públicos. Não muda nada. Trocar o DNS não aumenta a velocidade |
| 3 | Medir a estabilidade por 5 minutos | Testa uma vez por segundo e anota a hora de cada queda |

**Olhar o seu PC.** Nada sai do computador.

| Nº | Opção | O que faz |
| --- | --- | --- |
| 4 | Wi-Fi: sinal, canal e banda | Mostra o sinal em 2,4 ou 5 GHz. O Windows 11 pode pedir permissão de localização. O nome da rede não entra no relatório |
| 5 | Programas usando a internet agora | Conta as conexões abertas de cada programa. Não mede velocidade e não fecha nada |
| 6 | Placa de rede e cabo | Mostra velocidade do cabo, erros e data do driver. Algumas placas têm limite de 100 Mbps de fábrica |

![Opções de reset da rede](docs/prints/rede-resets.png)

**Resetar a rede.** Muda o Windows.

| Nº | Opção | O que faz | Risco |
| --- | --- | --- | --- |
| 7 | Reset completo da internet | Executa as opções 8, 9, 10, 12, 13, 14 e 15. Pede reinício no fim | Médio |
| 8 | Limpar o cache de DNS | Apaga os endereços guardados | Baixo |
| 9 | Pegar um endereço novo no roteador | Renova o IP | Baixo |
| 10 | Limpar as tabelas da rede local | Limpa ARP e NetBIOS | Baixo |
| 11 | Reiniciar a placa de rede | Desliga e liga o cabo e o Wi-Fi. Um download ou uma chamada pode cair | Baixo |
| 12 | Resetar o Winsock | Conserta danos de VPN ou de vírus. Pede reinício | Médio |
| 13 | Resetar o TCP/IP | Volta IPv4 e IPv6 ao padrão. Pede reinício | Médio |
| 14 | Voltar os ajustes do TCP ao padrão | Desfaz ajustes de programas otimizadores | Baixo |
| 15 | Tirar o proxy | Remove o proxy do Windows | Médio |
| 16 | Voltar o DNS para automático | Usa o DNS do roteador | Baixo |
| 17 | Redefinir toda a rede do Windows | Reinstala os adaptadores. Não há rede até reiniciar | Alto |
| 18 | Devolver IP e DNS de antes | Aplica o IP fixo e o DNS que o programa guardou | Médio |

**Cuidados antes de um reset:**

- A internet cai por alguns segundos.
- As opções 7 e 13 apagam o IP fixo e o DNS manual.
- A opção 7 apaga o proxy. Uma VPN pode precisar de nova configuração.
- Depois das opções 12 ou 17, o antivírus ou a VPN pode precisar de reinstalação.
- Depois da opção 17, o Windows pode pedir a senha do Wi-Fi.
- Use a opção 17 só quando as outras falharem.

**Como voltar atrás:**

Um reset não se desfaz sozinho. Antes dele, o programa guarda a configuração atual.
Se o programa não conseguir guardar, ele não muda nada.
A opção 18 devolve o IP e o DNS fixos. Ela só funciona se o adaptador mantiver o mesmo nome.
A opção 18 não devolve o proxy.

Os arquivos guardados se chamam `rede-antes-*`. Eles contêm os seus endereços de IP.

**Sem internet? Siga esta ordem:** 1, 8, 9, 11, 7. Deixe a 17 por último.

Código: [src/scripts/Rede/principal.ps1](src/scripts/Rede/principal.ps1)

### Processos e boot

![Opções de processos e inicialização](docs/prints/processos.png)

| Nº | Opção | O que faz | Muda o PC? |
| --- | --- | --- | --- |
| 1 | Ver os programas mais pesados | Mede processador e memória por 5 segundos | Não |
| 2 | Fechar programas que você escolher | Fecha programas da sua conta, como o botão X | Sim |
| 3 | Ver o que abre com o Windows | Lista a inicialização, inclusive os itens desligados | Não |
| 4 | Desligar um programa da inicialização | Usa a mesma chave do Gerenciador de Tarefas. Dá para desfazer | Sim |
| 5 | Medir o tempo de inicialização | Mostra os tempos que o Windows registrou | Não |
| 6 | Desfazer algo que o pack mudou | Volta as mudanças desta tela | Sim |

Os grupos na tela:

- **O que está aberto agora:** opções 1 e 2.
- **O que abre com o Windows:** opções 3 a 6.

**Cuidados:**

- Salve os seus trabalhos antes de fechar um programa.
- Antivírus, proteção e drivers aparecem com destaque e pedem nova confirmação.
- O programa pergunta antes de forçar o fechamento. Forçar perde o que não foi salvo.
- Nada é fechado nem desligado sem a sua escolha.

Código: [src/scripts/Processos-e-Boot/principal.ps1](src/scripts/Processos-e-Boot/principal.ps1)

### FPS

![Opções de FPS](docs/prints/fps.png)

| Nº | Opção | O que faz | Observação |
| --- | --- | --- | --- |
| 1 | Ver o que está segurando os jogos | Mostra plano de energia, Modo de Jogo, gravação, monitor, memória e driver | Não mede o FPS |
| 2 | Ligar o Modo de Jogo | Dá prioridade ao jogo | Quem grava a tela pode notar travadas na gravação |
| 3 | Desligar a gravação em segundo plano | Para a gravação contínua do Windows | A Game Bar continua. A gravação da NVIDIA e da AMD não muda |
| 4 | Windows 11: Otimizar jogos em janela | Reduz o atraso em jogos DirectX 10 e 11 em janela | Um jogo antigo pode piscar |
| 4 | Windows 10: Impedir aplicativos da Loja em segundo plano | Esses aplicativos param quando fechados | Não use se você depende do alarme do Windows |
| 5 | Usar a placa de vídeo forte em um jogo | Para PCs com duas placas de vídeo | Escolha o jogo aberto ou arraste o `.exe`. Atalho não funciona |
| 6 | Plano de energia de alto desempenho | Troca o plano e guarda o atual | Gasta mais energia. Em notebook, use na tomada |
| 7 | Desligar transparência e animações | Reduz efeitos visuais | Saia da conta e entre de novo para concluir |
| 8 | Desfazer algo que o pack mudou | Volta as mudanças desta tela | |

Os grupos na tela:

- **Primeiro, olhe:** opção 1.
- **Ajustes do Windows para jogos:** opções 2 a 5.
- **Ajustes do sistema inteiro:** opções 6 a 8.

![Lista de mudanças para desfazer](docs/prints/fps-desfazer.png)

Código: [src/scripts/FPS/principal.ps1](src/scripts/FPS/principal.ps1)

### Debloat

![Opções de Debloat](docs/prints/debloat.png)

| Nº | Opção | O que faz | Desfazer |
| --- | --- | --- | --- |
| 1 | Ver o que veio instalado e pode sair | Lista os aplicativos e mostra sugestões, widgets e busca na web | Não muda nada |
| 2 | Remover aplicativos que vieram com o Windows | Remove os itens que você marcar, só na sua conta | Reinstale pela Microsoft Store |
| 3 | Desligar sugestões e aplicativos instalados sozinhos | Tira as dicas do Windows | Sim |
| 4 | Windows 11: Desligar os Widgets | Vale para todas as contas. Você perde o clima na barra de tarefas | Sim |
| 4 | Windows 10: Desligar Notícias e Interesses | Tira o painel da barra de tarefas | Sim |
| 5 | Tirar resultados da internet da busca | A busca passa a mostrar só o que está no PC | Sim |
| 6 | Desfazer algo que o pack mudou | Volta as mudanças desta tela | |

Os grupos na tela:

- **Primeiro, olhe:** opção 1.
- **Tirar ou desligar:** opções 2 a 6.

**A opção 2 usa uma lista fechada:**

Notícias, Clima, Dicas, Solitaire, Atalho do Office, Pessoas, Hub de Comentários, Mapas, Filmes e TV, Realidade Misturada, Visualizador 3D, Print 3D, Skype, OneNote da Loja, Microsoft To Do, Power Automate, Clipchamp, Teams pessoal, Teams, Copilot, Vincular ao Celular, Microsoft Family, Cortana, Spotify da Loja, Candy Crush, Facebook, Disney+, TikTok, Netflix, Prime Video e LinkedIn.

A Microsoft Store, o Xbox, o Edge e partes do sistema nunca aparecem.

**Cuidados:**

- O risco da opção 2 é médio.
- Os dados guardados dentro do aplicativo são apagados.
- Uma atualização grande do Windows pode ligar as sugestões de novo.
- Um programa do fabricante, como um antivírus de teste, não aparece aqui. Remova em Configurações > Aplicativos.
- As opções 4 e 5 completam depois que você sai da conta e entra de novo.

Código: [src/scripts/Debloat/principal.ps1](src/scripts/Debloat/principal.ps1)

### Configurações

![Tela de configurações](docs/prints/config.png)

| Área | O que você muda |
| --- | --- |
| Tema | Claro, escuro ou igual ao Windows |
| Efeitos | Automático, completos, leves ou desligados |
| Janela | Tela cheia e menu aberto ou recolhido |
| Idioma | Português ou inglês. A troca é na hora |
| Relatórios e registros | Exportar pacote, escolher a pasta, abrir registros e abrir relatórios |
| Pendências ignoradas | Mostrar de novo |
| Sobre | Versão do programa, versão do Windows e endereço oficial |

**Atenção:** o pacote exportado (`.zip`) contém o nome do PC e caminhos com o seu nome de usuário.
Confira o conteúdo antes de enviar a alguém.

Código: [src/app/Config.cs](src/app/Config.cs)

## Arquivos que o programa cria

| Local | Conteúdo |
| --- | --- |
| `%LOCALAPPDATA%\PackWindows` | Suas preferências |
| `C:\ProgramData\PackWindows\relatorios` | Relatórios e cópias da rede (`rede-antes-*`) |
| `C:\ProgramData\PackWindows\pack.log` | Registro de uso dos últimos 30 dias |
| `C:\ProgramData\PackWindows\diario.jsonl` | Valor anterior de cada mudança, usado para desfazer |
| `C:\ProgramData\PackWindows\reparo.json` | Passo de um reparo que não terminou |
| `Documentos\PackWindows` | Pacotes `.zip` que você exportar |
| `PackWindows.exe.old`, ao lado do programa | Versão anterior depois de uma atualização. O programa apaga na próxima abertura |

**Para remover o programa:**

1. Desfaça as mudanças que você quer desfazer.
2. Feche o programa.
3. Apague o `PackWindows.exe`.
4. Apague as pastas da tabela.

Remover o programa não desfaz as mudanças no Windows.
Se você apagar o `diario.jsonl`, o programa não consegue mais desfazer.

O programa não instala serviço, não cria tarefa agendada e não se abre com o Windows.

## Privacidade e uso da rede

O programa não tem telemetria. Ele não tem conta, cadastro nem anúncio.
Ao abrir, ele pergunta ao GitHub se saiu uma versão nova.
Ele baixa a versão nova só se você aceitar.
Antes de trocar o arquivo, ele confere a assinatura do autor. Sem a assinatura certa, nada muda.

O pedido não leva dados do seu PC. Como em qualquer acesso, o GitHub vê o seu endereço de internet (IP).

**A rede é usada só nestes casos:**

| Ação | Para onde vai |
| --- | --- |
| Abrir o programa | `api.github.com`, para ver se há versão nova |
| Aceitar a atualização | `github.com`, para baixar o programa e a assinatura |
| Rede, opções 1 e 3 | Testes para o seu roteador, `1.1.1.1` e `8.8.8.8` |
| Rede, opção 2 | Consultas ao seu DNS e a `1.1.1.1`, `8.8.8.8` e `9.9.9.9` |
| Segurança, verificações e atualização do Defender | Servidores da Microsoft |
| Segurança, ferramenta de remoção da Microsoft | Pode enviar um relatório à Microsoft |
| Reparo, "Reparar os arquivos do Windows" | O DISM pode baixar arquivos originais pelo Windows Update |

Na opção 2, o programa consulta `microsoft.com`, `google.com`, `wikipedia.org`, `github.com` e `mozilla.org`.

O Microsoft Defender segue as configurações de envio do seu Windows.

Os relatórios ficam no seu PC. O programa não envia relatórios a ninguém.

## Como o código está organizado

| Pasta ou arquivo | Conteúdo |
| --- | --- |
| [src/app](src/app) | Janela do programa, em C# e XAML |
| [src/nucleo](src/nucleo) | Funções comuns em PowerShell: diário, relatório, ponto e catálogo |
| [src/scripts](src/scripts) | Uma pasta para cada tela que executa ações |
| [src/nucleo/55-catalogo.ps1](src/nucleo/55-catalogo.ps1) | Catálogo de ações |
| [src/lancador](src/lancador) e [build.ps1](build.ps1) | Distribuição antiga em `.bat`. Os testes usam |
| [testes](testes) | Testes automáticos |
| [build-exe.ps1](build-exe.ps1) | Gera o `PackWindows.exe` |

O `.exe` leva os scripts dentro dele. Ele executa os scripts no próprio processo.

## Compilar e testar

Você pode compilar, alterar e distribuir o código de graça. Siga as regras da [licença](LICENSE).

Gerar o programa:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File build-exe.ps1 -Saida "$PWD/dist/final"
```

Rodar os testes:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testes/testar.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testes/testar-atualizador.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testes/testar-idioma.ps1
```

A compilação usa o `csc.exe` do .NET Framework que vem no Windows.

## O que foi testado

**Máquina virtual com Windows 10 22H2 (build 19045):**

- Rede: os 18 botões e o **Parar**.
- Reset do Winsock, relatório, botão de reinício e rede depois do reinício.
- Reset do TCP/IP com IP fixo, com rede depois do reinício.
- Opção 18, que devolve o IP e o DNS.
- O programa abre sem internet depois do reinício.
- As ações de FPS e a lista de desfazer.

**Máquina virtual com Windows 11 25H2 (build 26200.6584):**

- As ações de FPS e a lista de desfazer.
- As 12 telas em tela cheia.

**Ainda sem teste:**

- Os resets além de Winsock, TCP/IP e opção 18, pela janela.
- Os resets de rede no Windows 11.
- O aviso de reinício depois de um reparo, pela janela.
- Um reinício no meio de um reparo.
- Os botões de correção de processador e de memória.
- As funções de placa de vídeo e de Wi-Fi. As máquinas virtuais não têm essas peças.
- PCs físicos de outras pessoas.

Não há garantia de funcionamento em todo PC. Leia a [licença](LICENSE).

## Licença

O uso é gratuito. A licença não permite vender o programa.

O código usa a [Apache License 2.0 com a condição Commons Clause](LICENSE). Copyright 2026 devchell. Esta regra vale da versão 1.1.1 em diante.

**Você pode:**

- Usar, copiar e alterar o programa.
- Distribuir a sua versão de graça.

**Você não pode:**

- Vender o programa nem uma versão dele.
- Cobrar por um serviço cujo valor venha, no todo ou em grande parte, do programa.

**Ao distribuir, você precisa:**

- Enviar junto os arquivos [LICENSE](LICENSE) e [NOTICE](NOTICE).
- Manter os avisos de autoria.
- Avisar, em cada arquivo alterado, que você o alterou.

**O que protege o autor:**

- O programa vem como está, sem garantia (seção 7 da licença).
- O autor não responde por danos, até onde a lei permite (seção 8).
- Quem altera ou distribui o código responde pela própria versão.
- A licença não dá direito de usar o nome Pack Windows nem a logo (seção 6).

## Cópias falsas e falhas de segurança

- O único download oficial é [github.com/devchell/pack-windows/releases](https://github.com/devchell/pack-windows/releases).
- O autor não confere versões de outras pessoas.
- Se uma cópia se passar pela oficial, não execute o arquivo.
- Avise o autor com o endereço onde você achou.
- Para relatar uma falha de segurança em privado, siga o [SECURITY.md](SECURITY.md).

## Créditos e marcas

- Os ícones são do [Font Awesome Free 6](https://fontawesome.com), sob a licença [CC BY 4.0](https://fontawesome.com/license/free).
- O Pack Windows não tem vínculo com a Microsoft. A Microsoft não aprova nem apoia este programa.
- Windows, Microsoft Defender, Xbox e Edge são marcas da Microsoft.
- As outras marcas pertencem aos donos.
