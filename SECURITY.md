# Segurança / Security

[Português](#português) | [English](#english)

## Português

### Versão com suporte

| Versão | Recebe correção |
| --- | --- |
| 1.2.x | Sim |

### Como relatar uma falha

1. Abra a aba **Security** deste repositório.
2. Clique em **Report a vulnerability**.
3. Descreva a falha, a versão do Windows e os passos.

O relato é privado. Não abra uma issue pública para falha de segurança.

### Não publique em uma issue

- Relatórios do programa.
- Pacotes `.zip` exportados.
- Capturas de tela com o nome do PC ou o caminho do seu usuário.
- Arquivos `rede-antes-*`. Eles contêm os seus endereços de IP.

### Achou uma cópia falsa?

1. Não execute o arquivo.
2. Abra uma [issue](https://github.com/devchell/pack-windows/issues) com o link onde você achou.
3. Denuncie a página ao GitHub ou ao site que hospeda a cópia.

### Como conferir o arquivo oficial

1. Baixe somente pela [página de versões](https://github.com/devchell/pack-windows/releases).
2. Calcule o SHA256:

```powershell
Get-FileHash .\PackWindows.exe -Algorithm SHA256
```

3. Compare com o SHA256 da página da versão.
4. Se forem diferentes, apague o arquivo.

Da versão 1.2.0 em diante, o programa pode atualizar a si mesmo. Ele só instala um arquivo com a assinatura do autor.

## English

### Supported version

| Version | Gets fixes |
| --- | --- |
| 1.2.x | Yes |

### How to report a flaw

1. Open the **Security** tab of this repository.
2. Click **Report a vulnerability**.
3. Describe the flaw, the Windows version and the steps.

The report is private. Do not open a public issue for a security flaw.

### Do not post these in an issue

- Program reports.
- Exported `.zip` packages.
- Screenshots with the PC name or your user path.
- `rede-antes-*` files. They contain your IP addresses.

### Did you find a fake copy?

1. Do not run the file.
2. Open an [issue](https://github.com/devchell/pack-windows/issues) with the link where you found it.
3. Report the page to GitHub or to the site that hosts the copy.

### How to check the official file

1. Download only from the [releases page](https://github.com/devchell/pack-windows/releases).
2. Calculate the SHA256:

```powershell
Get-FileHash .\PackWindows.exe -Algorithm SHA256
```

3. Compare it with the SHA256 on the release page.
4. If they are different, delete the file.

From version 1.2.0 on, the program can update itself. It only installs a file that carries the author's signature.
