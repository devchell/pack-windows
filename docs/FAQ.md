# Erros e soluções

**Português** | [English](FAQ.en.md) | [Voltar ao início](../README.md)

## Como ler um erro

Quando uma parte não termina, o programa mostra três coisas:

1. O que aconteceu, em linguagem simples.
2. O que fazer.
3. **Detalhe técnico (CÓDIGO)**, com a resposta do Windows.

O botão **Copiar erro** copia esse texto. Ele esconde o nome do usuário, o nome do PC e o IP.

Procure o código nesta lista.

| Código | Assunto |
| --- | --- |
| [PW-MODULO](#pw-modulo) | Uma peça do Windows não carregou |
| [PW-INTERNET](#pw-internet) | O Windows não conseguiu baixar um arquivo |
| [PW-ESPACO](#pw-espaco) | Disco cheio |
| [PW-EM-USO](#pw-em-uso) | Arquivo em uso |
| [PW-ACESSO](#pw-acesso) | Acesso negado |
| [PW-WMI](#pw-wmi) | O Windows não informou os dados do PC |
| [PW-SERVICO](#pw-servico) | Um serviço não parou ou não mudou |
| [PW-FERRAMENTA](#pw-ferramenta) | Falta uma ferramenta no Windows |
| [PW-GERAL](#pw-geral) | Outro erro do Windows |
| [PW-APP](#pw-app) | Erro no próprio programa |

## PW-MODULO

**Mensagem:** O Windows não conseguiu carregar uma peça interna que este passo usa (um módulo do PowerShell).

**O que fazer:** Reinicie o PC e rode de novo.

Você não precisa baixar o NuGet nem instalar módulos. As peças que o programa usa já vêm no Windows.

Se o erro continuar, vá em **Reparo**, rode **Reparar os arquivos do Windows** e reinicie o PC.

## PW-INTERNET

**Mensagem:** O Windows tentou baixar um arquivo e não conseguiu.

**O que fazer:** Confira a internet e rode de novo. Rede de empresa ou de escola pode bloquear esse download.

## PW-ESPACO

**Mensagem:** O disco ficou sem espaço para terminar.

**O que fazer:** Libere espaço no disco do Windows e rode de novo.

## PW-EM-USO

**Mensagem:** Outro programa estava usando o arquivo naquele momento.

**O que fazer:** Feche os outros programas e rode de novo. Se não resolver, reinicie o PC.

## PW-ACESSO

**Mensagem:** O Windows não deixou o programa mexer nesse item.

**O que fazer:** Abra o Pack Windows de novo e aceite o aviso de administrador. Um antivírus também pode estar bloqueando.

Em um PC da escola ou da empresa, fale com o responsável. Pode ser uma regra da rede.

## PW-WMI

**Mensagem:** O serviço do Windows que informa os dados do PC não respondeu.

**O que fazer:** Reinicie o PC e rode de novo.

## PW-SERVICO

**Mensagem:** Um serviço do Windows não aceitou ser parado ou alterado.

**O que fazer:** Reinicie o PC e rode de novo. Se continuar, o Windows ou o antivírus protege esse serviço.

## PW-FERRAMENTA

**Mensagem:** Falta neste Windows uma ferramenta que este passo usa.

**O que fazer:** Rode o Windows Update e reinicie. Windows "lite" ou modificado costuma apagar essas ferramentas.

## PW-GERAL

**Mensagem:** Esta parte não terminou. O detalhe técnico abaixo é a resposta do Windows.

**O que fazer:** Reinicie o PC e rode de novo. Se repetir, [peça ajuda](#como-pedir-ajuda).

## PW-APP

Este código indica uma falha do próprio programa, ou da atualização dele.

**O que fazer:**

1. Tente de novo.
2. Se repetir, reinicie o PC.
3. Se ainda repetir, [peça ajuda](#como-pedir-ajuda).

Se a mensagem for "Não deu para atualizar", você continua na versão atual. Baixe a nova na [página de versões](https://github.com/devchell/pack-windows/releases).

## Outras dúvidas

### Cliquei em Parar e a tela ficou presa

Isso acontecia até a versão 1.1.2. Atualize o programa. Agora o botão mostra **Parando...** e a busca para de verdade.

### O reset de rede não fez nada

Antes de um reset, o programa guarda a configuração atual da rede. Sem essa cópia, ele não muda nada.

Da versão 1.2.0 em diante, a mensagem mostra o motivo depois de **Causa:**. Se o motivo citar um módulo, veja [PW-MODULO](#pw-modulo).

### Preciso instalar o NuGet?

Não. O Pack Windows não usa o NuGet. Se o PowerShell pedir o NuGet, o pedido veio de um comando fora do programa.

### Como atualizar

- Na versão 1.1.2 ou anterior, baixe a versão nova à mão uma última vez.
- Da 1.2.0 em diante, abra o programa. Ele avisa quando sai uma versão nova e só baixa se você aceitar.

### Como mudar o idioma

Abra **Configurações** e escolha o idioma em **Idioma**.

## Como pedir ajuda

1. Clique em **Copiar erro**.
2. Abra uma [issue](https://github.com/devchell/pack-windows/issues).
3. Cole o texto e diga em qual tela o erro apareceu.

A issue é pública. Leia o texto antes de enviar. Não anexe o pacote `.zip` de relatórios: ele contém o nome do PC e o seu nome de usuário.
