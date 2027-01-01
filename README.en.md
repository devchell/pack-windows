<p align="center">
  <img src="docs/design/logo/pack-windows.png" width="128" alt="Pack Windows logo">
</p>

<h1 align="center">Pack Windows</h1>

<p align="center">Diagnostics, repair, cleanup, security and tweaks for Windows 10 and 11, in one program.</p>

<p align="center"><a href="README.md">Português</a> | <b>English</b></p>

<p align="center">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=flat-square" alt="Windows 10 and 11">
  <img src="https://img.shields.io/badge/version-1.2.0-2b2b2b?style=flat-square" alt="Version 1.2.0">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache%202.0%20%2B%20Commons%20Clause-2e7d32?style=flat-square" alt="Apache 2.0 license with Commons Clause"></a>
</p>

![Pack Windows home screen](docs/prints/inicio.png)

> **Download the program only from [github.com/devchell/pack-windows](https://github.com/devchell/pack-windows/releases).**
> The author does not answer for files from other places.
> Free to use. The [license](LICENSE) does not allow selling the program.

**The program starts in Portuguese.** To switch, open **Configurações** (Settings) and pick **English** under **Idioma** (Language). This document shows each Portuguese label in bold, followed by its meaning in English.

## Contents

- [What the program does](#what-the-program-does)
- [Download and open](#download-and-open)
- [Before you use it](#before-you-use-it)
- [How to use](#how-to-use)
- [Screens](#screens)
  - [Home](#home-início)
  - [My PC](#my-pc-meu-pc)
  - [Restore](#restore-restauração)
  - [Diagnostics](#diagnostics-diagnóstico)
  - [Repair](#repair-reparo)
  - [Cleanup](#cleanup-limpeza)
  - [Security](#security-segurança)
  - [Network](#network-rede)
  - [Processes and boot](#processes-and-boot-processos-e-boot)
  - [FPS](#fps)
  - [Debloat](#debloat)
  - [Settings](#settings-configurações)
- [Errors and fixes](docs/FAQ.en.md)
- [Files the program creates](#files-the-program-creates)
- [Privacy and network use](#privacy-and-network-use)
- [How the code is organized](#how-the-code-is-organized)
- [Build and test](#build-and-test)
- [What was tested](#what-was-tested)
- [License](#license)
- [Fake copies and security flaws](#fake-copies-and-security-flaws)
- [Credits and trademarks](#credits-and-trademarks)

## What the program does

Pack Windows is a single-file program: `PackWindows.exe`.
It uses tools that Windows already has, such as DISM, SFC and Microsoft Defender.
You choose each action. The program explains the action before it runs.

| Screen | Purpose | Changes the PC? | Code |
| --- | --- | --- | --- |
| [Home](#home-início) | Shows what needs attention | Only when you click | [Paginas.cs](src/app/Paginas.cs) |
| [My PC](#my-pc-meu-pc) | Shows parts, disks and drivers | No | [leitura.ps1](src/app/leitura.ps1) |
| [Restore](#restore-restauração) | Creates a restore point and opens Windows System Restore | Yes | [40-ponto.ps1](src/nucleo/40-ponto.ps1) |
| [Diagnostics](#diagnostics-diagnóstico) | Looks for errors, failures and signs of defects | No | [Diagnostico](src/scripts/Diagnostico/principal.ps1) |
| [Repair](#repair-reparo) | Checks and repairs Windows files and disk | Yes | [Reparo-do-Windows](src/scripts/Reparo-do-Windows/principal.ps1) |
| [Cleanup](#cleanup-limpeza) | Deletes old temporary files | Yes | [Limpeza](src/scripts/Limpeza/principal.ps1) |
| [Security](#security-segurança) | Looks for signs of viruses and miners | Some options | [Seguranca](src/scripts/Seguranca/principal.ps1) |
| [Network](#network-rede) | Analyzes the connection and resets the network | Some options | [Rede](src/scripts/Rede/principal.ps1) |
| [Processes and boot](#processes-and-boot-processos-e-boot) | Closes programs and adjusts startup | Some options | [Processos-e-Boot](src/scripts/Processos-e-Boot/principal.ps1) |
| [FPS](#fps) | Tunes Windows for games | Some options | [FPS](src/scripts/FPS/principal.ps1) |
| [Debloat](#debloat) | Removes apps that came with Windows | Some options | [Debloat](src/scripts/Debloat/principal.ps1) |
| [Settings](#settings-configurações) | Theme, effects, window and reports | Only the program | [Config.cs](src/app/Config.cs) |

## Download and open

**You need:**

- Windows 10 or Windows 11 for home or work.
- An account with administrator permission.

The program does not run on Windows Server or on versions older than Windows 10.
You do not need to install anything. The program uses the .NET Framework of Windows.

**Steps:**

1. Open the [releases](https://github.com/devchell/pack-windows/releases) page.
2. Download `PackWindows.exe`.
3. Open PowerShell in the folder of the file.
4. Calculate the code of the file:

```powershell
Get-FileHash .\PackWindows.exe -Algorithm SHA256
```

5. Compare the result with the SHA256 on the release page.
6. If the two are equal, open the program.
7. If they are different, delete the file. Do not open it.

**Windows warnings:**

The file has no digital signature. So Windows shows two warnings.

- **SmartScreen** shows "Windows protected your PC". Click **More info**. Click **Run anyway**. Do this only if the SHA256 matches.
- **User Account Control** says the publisher is unknown. Click **Yes** to open.

The program asks for administrator rights because repairs and resets change Windows.

From version 1.2.0 on, the program tells you when a new version is out. It asks before downloading.

Did you get an error? See [Errors and fixes](docs/FAQ.en.md).

## Before you use it

- Save your open work.
- Back up your important files.
- Create a restore point before a repair or a reset. Use the [Restore](#restore-restauração) screen.
- The program never creates a restore point by itself.
- Read each option card to the end.
- On a school or company PC, ask for authorization first.

A restore point brings back Windows files and programs. It does not replace a backup.

## How to use

1. Open `PackWindows.exe`.
2. Choose a screen in the left menu.
3. Check the Windows version that the screen shows.
4. Click an option.
5. Read the card.
6. Click **Sim** (Yes) to run. Click **Não** (No) to go back.
7. Wait until the bar reaches 100%.
8. Read the report.

**What the card shows:**

| Field | What it answers |
| --- | --- |
| **Faz** (Does) | What the option runs |
| **O que melhora** (What improves) | The expected gain |
| **Ponto de atenção** (Watch out) | What can go wrong |
| **No dia a dia** (Daily use) | What you will notice later |
| **Risco** (Risk) | None, very low, low, medium or high |
| **Dá para desfazer?** (Can you undo?) | How to go back, if possible |

**Screens with many choices:**

Some screens ask **Marque um ou mais** (Select one or more).

- Click **?** to read the help of an item.
- Select the items.
- Click **Confirmar marcadas** (Confirm selected).
- Click **Voltar** (Back) to leave without running.

**Several actions at once:**

Some actions can run in sequence, with one request.

1. Find the group **Pode marcar várias** (You can select several).
2. Select the box at the top of each action.
3. Click **Executar marcadas** (Run selected).
4. Click **Sim** (Yes).
5. Read the report. It shows one card for each result.

Queue rules:

- The actions run one after the other. They do not run at the same time.
- The program sets the order. The number in the box shows the order.
- An action without a box runs only alone.

| Screen | No. that you can select | No. that runs only alone |
| --- | --- | --- |
| Repair | 1 and 2 | 3 and 4 |
| Cleanup | The available **Limpar** (Clean) options | 1 |
| Security | 1, 2, 3, 4, 6, 7 and 10 | 5, 8, 9 and 11 |
| Network | 1 to 6 and 8 to 16 | 7, 17 and 18 |
| Processes and boot | 1, 3 and 5 | 2, 4 and 6 |
| FPS | 2, 3, 4, 6 and 7 | 1, 5 and 8 |
| Debloat | 3, 4 and 5 | 1, 2 and 6 |

**While it runs:**

- The bar shows the percentage.
- The log shows what the program is doing.
- If no signal arrives for some minutes, the program warns you.
- The **Parar** (Stop) button appears only on measurements that can stop.

**Window:**

- Press **F11** for full screen. Press **Esc** to leave.
- The menu footer has the theme button, **Configurações** (Settings) and **Recolher menu** (Collapse menu).
- The theme button switches between **Sistema** (System), **Claro** (Light) and **Escuro** (Dark).

**Tables in this document:**

- The program buttons show no numbers.
- The **No.** column only helps you find the line in this text.

## Screens

### Home (Início)

![Home in light theme](docs/prints/inicio.png)
![Home in dark theme](docs/prints/inicio-escuro.png)

The screen shows the state of the PC when you open the program.

- At the top: **Nada pedindo atenção** (Nothing needs attention) or **N coisas pedem atenção** (N items need attention).
- Numbers: size of temporary files, startup programs and days without a virus scan.
- Cards: processor, graphics card, memory and disk C:.
- **Analisar de novo** (Scan again) reads the data again.
- **Desfazer alterações** (Undo changes) opens the Restore screen.

**"Para resolver" (To fix) list:**

Each line has an **Ignorar** (Ignore) button and an **Executar** (Run) or **Ver** (View) button.

| Warning | When it appears |
| --- | --- |
| Restore point | There is none, or the last one is older than 7 days |
| Device with error | Windows marks a device with an error |
| Restart pending | An update waits for a restart |
| Unfinished repair | A repair stopped before the end |
| Virus scan | The last scan is older than 7 days |
| Temporary files | There are 512 MB or more |
| Startup | There are 8 programs or more |

The restart button asks for confirmation first. Save your work before you accept.
**Mostrar de novo** (Show again), on the Settings screen, brings back an ignored warning.

Code: [src/app/Paginas.cs](src/app/Paginas.cs)

### My PC (Meu PC)

![My PC with parts and disks](docs/prints/meupc.png)

This screen only reads. It changes nothing.

- System: Windows, edition and install date.
- Processor and motherboard.
- Video and memory.
- Disks: size, type, connection, health and free space.
- Sound and network.
- Devices with errors, with the error code.
- Installed drivers that are not from Microsoft.

**Buttons:**

- **Copiar tudo** (Copy all) copies the screen text. The text has no serial number, IP or Windows key.
- **Ler de novo** (Read again) reads the data again.

Code: [src/app/leitura.ps1](src/app/leitura.ps1) and [src/app/Paginas.cs](src/app/Paginas.cs)

### Restore (Restauração)

![Restore points screen](docs/prints/restauracao.png)

- The **Pontos neste PC** (Points on this PC) list shows the existing points.
- The screen shows how many days ago you created the last one.
- **Criar ponto agora** (Create point now) creates a point. If a point exists, the button shows **Criar outro agora** (Create another now).
- The **Voltar o PC para antes** (Take the PC back) card has the **Abrir a restauração do Windows** (Open Windows System Restore) button.
- That button opens the Windows tool.

When you take the PC back to a point:

- Your documents stay.
- Programs installed after the point are removed.

A point is created only when you click. The program never deletes points.

Code: [src/app/Paginas.cs](src/app/Paginas.cs) and [src/nucleo/40-ponto.ps1](src/nucleo/40-ponto.ps1)

### Diagnostics (Diagnóstico)

![Diagnostics options](docs/prints/diagnostico.png)

All options only read. The risk is none.

The screen opens with four buttons:

- **Analisar tudo (recomendado, até 1 minuto)** (Analyze all, recommended, up to 1 minute) runs the five tests at once.
- **Escolher os testes** (Choose the tests) lets you select only the ones you want.
- **Medir o PC durante o uso** (Measure the PC in use) follows the PC while you work or play.
- **Abrir os relatórios antigos** (Open old reports) shows the saved reports.

The tests and the measurement:

| Test | What it does | Note |
| --- | --- | --- |
| Windows and program errors | Groups the errors that Windows recorded | Not every error is a problem |
| Disks: health, errors and space | Shows health, read failures and free space | A disk can fail without warning |
| Video, drivers and parts | Shows video driver failures and devices with problems | It points to a suspect, but does not test the part |
| Blue screen, shutdown and heat | Looks at the last 30 days | A power cut looks like a power supply defect |
| What changed recently | Lists recent programs and updates | Some programs do not report the date |
| Measure the PC in use | Records usage, speed and temperature every 4 seconds, for up to 15 minutes | Temperature appears only on NVIDIA cards |

To measure a slowdown, leave the slow program open and use the PC.

![Diagnostics report](docs/prints/diagnostico-relatorio.png)

The report splits the findings into **Atenção** (Attention) and **Aviso** (Notice) cards, each with **O que fazer** (What to do).
At the end, the buttons that fit the result appear:

- **Arrumar o Windows** (Fix Windows), **Liberar espaço no disco** (Free disk space), **Ajustar o plano de energia** (Adjust power plan) or **Fechar programas pesados** (Close heavy programs) take you to the right screen.
- **Abrir o relatório completo** (Open full report) opens the report file.

Code: [src/scripts/Diagnostico/principal.ps1](src/scripts/Diagnostico/principal.ps1)

### Repair (Reparo)

![Repair options](docs/prints/reparo.png)

The screen opens with two check buttons. The fix buttons appear only if the check finds a defect.

| Option | What it does | Risk | Undo |
| --- | --- | --- | --- |
| Check Windows files | Looks for corrupted files. Does not fix | Very low | Changes nothing |
| Check the Windows disk (C:) | Checks the file structure with Windows open | Low | It can fix on the next restart |
| Repair Windows files | Replaces corrupted files with the originals and checks again | Medium | No button. A restore point brings back part |
| Fix disk errors (C:) | Schedules the fix for the next restart | Medium | None |

**Watch out:**

- The repair does not fix drivers or programs from other companies.
- The repair reverts a Windows file that you changed on purpose.
- During a disk fix, a damaged file can be lost. Back up first.
- The disk check does not prove that the part is healthy.

**Interrupted repair:**

The program records the current step. If the PC restarts in the middle, the Home screen warns you.
Click the warning to continue from the step where it stopped.

**Restart:**

When the repair needs a restart, the card **Falta reiniciar o PC para terminar** (Restart the PC to finish) appears.
The **Reiniciar o PC** (Restart the PC) button restarts the computer. Save your work first.

Code: [src/scripts/Reparo-do-Windows/principal.ps1](src/scripts/Reparo-do-Windows/principal.ps1)

### Cleanup (Limpeza)

![Cleanup options](docs/prints/limpeza.png)

The program shows what it will delete and the size. It deletes only after your **Sim** (Yes).
A deleted file does not come back.

| Item | Deletes | Note |
| --- | --- | --- |
| Temporary files of your account | Files older than 7 days | Your own files in this folder also go. Files in use stay |
| Windows temporary files | Files older than 7 days in `Windows\Temp` | Old install logs also go |
| Old error reports | Reports older than 30 days | Keep them if you are investigating a failure |
| Large blue screen file | `MEMORY.DMP` older than 30 days | It can free some GB. Many PCs do not have the file |
| Old Prefetch | `.pf` files unused for more than 7 days | Windows creates them again. The first program start is slower |

Cleanup does **not** touch Documents, Downloads, Recycle Bin or browser data.

![Measurement of the space that cleanup frees](docs/prints/limpeza-medir.png)

**Ver quanto dá para liberar** (See how much you can free) measures the space and deletes nothing.

![Confirmation before deleting](docs/prints/limpeza-confirmar.png)

Code: [src/scripts/Limpeza/principal.ps1](src/scripts/Limpeza/principal.ps1)

### Security (Segurança)

![Security options](docs/prints/seguranca.png)

Pack Windows is not an antivirus. The scans use Microsoft Defender.
A "suspicious" item does not prove that there is a virus.

| No. | Option | What it does | Changes the PC? | Risk |
| --- | --- | --- | --- | --- |
| 1 | Protection status | Shows the antivirus, the update, the last scan and the findings | No | None |
| 2 | Suspicious Defender exclusions | Lists what Defender ignores. Legitimate programs also create exclusions | No | None |
| 3 | What starts by itself | Lists programs, tasks, services and triggers, with signature and folder | No | None |
| 4 | Hosts, proxy and DNS | Shows connection redirects. VPNs and ad blockers appear here | No | None |
| 5 | Hidden miner | Looks for signs of a miner (see below) | No | None |
| 6 | Aggressive scan without deleting | Defender scans the folders that viruses use most and only warns | Does not delete | Low |
| 7 | Microsoft removal tool, read only | Runs MRT in read-only mode. It covers few virus families | No | None |
| 8 | Quick or full scan | Updates Defender and scans | It can quarantine | Medium |
| 9 | Offline scan | Restarts the PC and scans before Windows opens | Yes | Medium |
| 10 | Update only Defender | Downloads new definitions. Does not scan | Yes | Low |
| 11 | Remove Defender exclusions | Shows each exclusion and asks | Yes | Medium |

The groups on screen:

- **Só analisam** (Analysis only): options 1 to 7.
- **O Defender pode agir** (Defender can act): options 8 to 11.

**Watch out:**

- Option 6 opens compressed files. Real-time protection can act during the scan.
- Option 7 can send a report to Microsoft.
- In option 8, Defender can quarantine a pirated program or a legitimate tool. Quarantine lets you restore part of it.
- In option 9, save everything first. BitLocker can ask for the recovery key.
- In option 11, you can create the exclusion again in the Windows Security app.

![Choice of miner searches](docs/prints/seguranca-minerador.png)

**Miner searches.** Select one or more:

| Search | What it looks at |
| --- | --- |
| Hidden usage | Measures processor and graphics card with Task Manager closed and then open. Takes about 13 minutes |
| Connections to mining servers | The ports that miners use most. A miner on port 443 passes without warning |
| Commands of open programs | Commands with signs of mining |
| Files of open programs | The files that are running |
| What starts by itself | Run keys, Startup folder, tasks, services and WMI |
| Defender exclusions | Folders that the antivirus ignores |

The Pack programs are not part of the search. A Windows update can confuse the result.
A well-hidden miner can pass without warning.

Code: [src/scripts/Seguranca/principal.ps1](src/scripts/Seguranca/principal.ps1)

### Network (Rede)

![Network analysis options](docs/prints/rede.png)

The screen has three groups.

**Medir** (Measure). Sends short tests out of your PC.

| No. | Option | What it does |
| --- | --- | --- |
| 1 | Analyze the connection | Measures delay and loss to the router and the internet, in about 30 seconds. Some routers ignore the test |
| 2 | Compare DNS servers | Compares your DNS with three public ones. Changes nothing. A new DNS does not increase speed |
| 3 | Measure stability for 5 minutes | Tests once per second and records the time of each drop |

**Olhar o seu PC** (Look at your PC). Nothing leaves the computer.

| No. | Option | What it does |
| --- | --- | --- |
| 4 | Wi-Fi: signal, channel and band | Shows the signal on 2.4 or 5 GHz. Windows 11 can ask for location permission. The network name is not in the report |
| 5 | Programs using the internet now | Counts the open connections of each program. Does not measure speed and closes nothing |
| 6 | Network card and cable | Shows cable speed, errors and driver date. Some cards have a factory limit of 100 Mbps |

![Network reset options](docs/prints/rede-resets.png)

**Resetar a rede** (Reset the network). Changes Windows.

| No. | Option | What it does | Risk |
| --- | --- | --- | --- |
| 7 | Full internet reset | Runs options 8, 9, 10, 12, 13, 14 and 15. Asks for a restart at the end | Medium |
| 8 | Clear the DNS cache | Deletes the stored addresses | Low |
| 9 | Get a new address from the router | Renews the IP | Low |
| 10 | Clear local network tables | Clears ARP and NetBIOS | Low |
| 11 | Restart the network card | Turns cable and Wi-Fi off and on. A download or a call can drop | Low |
| 12 | Reset Winsock | Fixes damage from a VPN or a virus. Asks for a restart | Medium |
| 13 | Reset TCP/IP | Returns IPv4 and IPv6 to default. Asks for a restart | Medium |
| 14 | Return TCP settings to default | Undoes changes made by optimizer programs | Low |
| 15 | Remove the proxy | Removes the Windows proxy | Medium |
| 16 | Return DNS to automatic | Uses the router DNS | Low |
| 17 | Redefine the whole Windows network | Reinstalls the adapters. No network until restart | High |
| 18 | Give back the previous IP and DNS | Applies the fixed IP and the DNS that the program saved | Medium |

**Before a reset:**

- The internet drops for a few seconds.
- Options 7 and 13 erase a fixed IP and a manual DNS.
- Option 7 erases the proxy. A VPN can need a new configuration.
- After options 12 or 17, the antivirus or the VPN can need a reinstall.
- After option 17, Windows can ask for the Wi-Fi password.
- Use option 17 only when the others fail.

**How to go back:**

A reset does not undo itself. Before it, the program saves the current configuration.
If the program cannot save it, it changes nothing.
Option 18 gives back the fixed IP and DNS. It works only if the adapter keeps the same name.
Option 18 does not give back the proxy.

The saved files are named `rede-antes-*`. They contain your IP addresses.

**No internet? Follow this order:** 1, 8, 9, 11, 7. Leave 17 for last.

Code: [src/scripts/Rede/principal.ps1](src/scripts/Rede/principal.ps1)

### Processes and boot (Processos e boot)

![Process and startup options](docs/prints/processos.png)

| No. | Option | What it does | Changes the PC? |
| --- | --- | --- | --- |
| 1 | See the heaviest programs | Measures processor and memory for 5 seconds | No |
| 2 | Close programs that you choose | Closes programs of your account, like the X button | Yes |
| 3 | See what opens with Windows | Lists startup, including disabled items | No |
| 4 | Remove a program from startup | Uses the same key as Task Manager. You can undo | Yes |
| 5 | Measure boot time | Shows the times that Windows recorded | No |
| 6 | **Desfazer algo que o pack mudou** (Undo something the pack changed) | Reverts the changes of this screen | Yes |

The groups on screen:

- **O que está aberto agora** (What is open now): options 1 and 2.
- **O que abre com o Windows** (What opens with Windows): options 3 to 6.

**Watch out:**

- Save your work before you close a program.
- Antivirus, protection and drivers are highlighted and ask for a second confirmation.
- The program asks before it forces a program to close. A forced close loses unsaved work.
- Nothing is closed or disabled without your choice.

Code: [src/scripts/Processos-e-Boot/principal.ps1](src/scripts/Processos-e-Boot/principal.ps1)

### FPS

![FPS options](docs/prints/fps.png)

| No. | Option | What it does | Note |
| --- | --- | --- | --- |
| 1 | See what is holding back games | Shows power plan, Game Mode, recording, monitor, memory and driver | Does not measure FPS |
| 2 | Turn on Game Mode | Gives priority to the game | If you record the screen, you can notice stutter in the recording |
| 3 | Turn off background recording | Stops the continuous recording of Windows | The Game Bar stays. NVIDIA and AMD recording do not change |
| 4 | Windows 11: Optimize windowed games | Reduces delay in windowed DirectX 10 and 11 games | An old game can flicker |
| 4 | Windows 10: Block Store apps in the background | These apps stop when closed | Do not use it if you depend on the Windows alarm |
| 5 | Use the strong graphics card in a game | For PCs with two graphics cards | Choose the open game or drag the `.exe`. A shortcut does not work |
| 6 | High performance power plan | Changes the plan and saves the current one | Uses more power. On a laptop, use it plugged in |
| 7 | Turn off transparency and animations | Reduces visual effects | Sign out and sign in again to finish |
| 8 | **Desfazer algo que o pack mudou** (Undo something the pack changed) | Reverts the changes of this screen | |

The groups on screen:

- **Primeiro, olhe** (Look first): option 1.
- **Ajustes do Windows para jogos** (Windows settings for games): options 2 to 5.
- **Ajustes do sistema inteiro** (Settings for the whole system): options 6 to 8.

![List of changes to undo](docs/prints/fps-desfazer.png)

Code: [src/scripts/FPS/principal.ps1](src/scripts/FPS/principal.ps1)

### Debloat

![Debloat options](docs/prints/debloat.png)

| No. | Option | What it does | Undo |
| --- | --- | --- | --- |
| 1 | See what came installed and can be removed | Lists the apps and shows suggestions, widgets and web search | Changes nothing |
| 2 | Remove apps that came with Windows | Removes the items that you select, only in your account | Reinstall from the Microsoft Store |
| 3 | Turn off suggestions and apps that install themselves | Removes Windows tips | Yes |
| 4 | Windows 11: Turn off Widgets | Applies to all accounts. You lose the weather on the taskbar | Yes |
| 4 | Windows 10: Turn off News and Interests | Removes the taskbar panel | Yes |
| 5 | Remove internet results from search | Search shows only what is on the PC | Yes |
| 6 | **Desfazer algo que o pack mudou** (Undo something the pack changed) | Reverts the changes of this screen | |

The groups on screen:

- **Primeiro, olhe** (Look first): option 1.
- **Tirar ou desligar** (Remove or turn off): options 2 to 6.

**Option 2 uses a closed list:**

News, Weather, Tips, Solitaire, Office shortcut, People, Feedback Hub, Maps, Movies & TV, Mixed Reality, 3D Viewer, Print 3D, Skype, OneNote from the Store, Microsoft To Do, Power Automate, Clipchamp, personal Teams, Teams, Copilot, Phone Link, Microsoft Family, Cortana, Spotify from the Store, Candy Crush, Facebook, Disney+, TikTok, Netflix, Prime Video and LinkedIn.

Microsoft Store, Xbox, Edge and system parts never appear.

**Watch out:**

- The risk of option 2 is medium.
- The data stored inside the app is deleted.
- A large Windows update can turn the suggestions on again.
- A program from the PC maker, such as a trial antivirus, does not appear here. Remove it in Settings > Apps.
- Options 4 and 5 finish after you sign out and sign in again.

Code: [src/scripts/Debloat/principal.ps1](src/scripts/Debloat/principal.ps1)

### Settings (Configurações)

![Settings screen](docs/prints/config.png)

| Area | What you change |
| --- | --- |
| **Tema** (Theme) | Light, dark or same as Windows |
| **Efeitos** (Effects) | Automatic, full, light or off |
| **Janela** (Window) | Full screen and menu open or collapsed |
| **Idioma** (Language) | Portuguese or English. The change is immediate |
| **Relatórios e registros** (Reports and logs) | Export a package, choose the folder, open logs and reports |
| **Pendências ignoradas** (Ignored items) | Show again |
| **Sobre** (About) | Program version, Windows version and official address |

**Watch out:** the exported package (`.zip`) contains the PC name and paths with your user name.
Check the content before you send it to someone.

Code: [src/app/Config.cs](src/app/Config.cs)

## Files the program creates

| Location | Content |
| --- | --- |
| `%LOCALAPPDATA%\PackWindows` | Your preferences |
| `C:\ProgramData\PackWindows\relatorios` | Reports and network copies (`rede-antes-*`) |
| `C:\ProgramData\PackWindows\pack.log` | Usage log of the last 30 days |
| `C:\ProgramData\PackWindows\diario.jsonl` | Previous value of each change, used to undo |
| `PackWindows.exe.old`, next to the program | Previous version after an update. The program deletes it the next time it opens |
| `C:\ProgramData\PackWindows\reparo.json` | Step of a repair that did not finish |
| `Documents\PackWindows` | `.zip` packages that you export |

**To remove the program:**

1. Undo the changes that you want to undo.
2. Close the program.
3. Delete `PackWindows.exe`.
4. Delete the folders in the table.

Removing the program does not undo the changes in Windows.
If you delete `diario.jsonl`, the program can no longer undo.

The program does not install a service, does not create a scheduled task and does not start with Windows.

## Privacy and network use

The program has no telemetry. It has no account, sign-up or ads.
When it opens, it asks GitHub whether a new version is out.
It downloads the new version only if you accept.
Before replacing the file, it checks the author's signature. Without the right signature, nothing changes.

The request carries no data from your PC. As with any access, GitHub sees your internet address (IP).

**The network is used only in these cases:**

| Action | Where it goes |
| --- | --- |
| Opening the program | `api.github.com`, to check for a new version |
| Accepting the update | `github.com`, to download the program and the signature |
| Network, options 1 and 3 | Tests to your router, `1.1.1.1` and `8.8.8.8` |
| Network, option 2 | Queries to your DNS and to `1.1.1.1`, `8.8.8.8` and `9.9.9.9` |
| Security, Defender scans and update | Microsoft servers |
| Security, Microsoft removal tool | It can send a report to Microsoft |
| Repair, "repair Windows files" | DISM can download original files through Windows Update |

In option 2, the program queries `microsoft.com`, `google.com`, `wikipedia.org`, `github.com` and `mozilla.org`.

Microsoft Defender follows the sample submission settings of your Windows.

Reports stay on your PC. The program sends no report to anyone.

## How the code is organized

| Folder or file | Content |
| --- | --- |
| [src/app](src/app) | Program window, in C# and XAML |
| [src/nucleo](src/nucleo) | Shared PowerShell functions: journal, report, restore point and catalog |
| [src/scripts](src/scripts) | One folder for each screen that runs actions |
| [src/nucleo/55-catalogo.ps1](src/nucleo/55-catalogo.ps1) | Action catalog |
| [src/lancador](src/lancador) and [build.ps1](build.ps1) | Old `.bat` distribution. The tests use it |
| [testes](testes) | Automated tests |
| [build-exe.ps1](build-exe.ps1) | Builds `PackWindows.exe` |

The `.exe` carries the scripts inside it. It runs the scripts in its own process.

## Build and test

You may build, change and distribute the code for free. Follow the rules of the [license](LICENSE).

Build the program:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File build-exe.ps1 -Saida "$PWD/dist/final"
```

Run the tests:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testes/testar.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testes/testar-atualizador.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File testes/testar-idioma.ps1
```

The build uses the `csc.exe` of the .NET Framework that comes with Windows.

## What was tested

**Virtual machine with Windows 10 22H2 (build 19045):**

- Network: the 18 buttons and **Parar** (Stop).
- Winsock reset, report, restart button and network after the restart.
- TCP/IP reset with a fixed IP, with network after the restart.
- Option 18, which gives back the IP and DNS.
- The program opens without internet after the restart.
- FPS actions and the undo list.

**Virtual machine with Windows 11 25H2 (build 26200.6584):**

- FPS actions and the undo list.
- The 12 screens in full screen.

**Not tested yet:**

- Resets other than Winsock, TCP/IP and option 18, through the window.
- Network resets on Windows 11.
- The restart notice after a repair, through the window.
- A restart in the middle of a repair.
- The processor and memory fix buttons.
- The graphics card and Wi-Fi functions. The virtual machines do not have these parts.
- Physical PCs of other people.

There is no guarantee that it works on every PC. Read the [license](LICENSE).

## License

The program is free to use. The license does not allow selling it.

The code uses the [Apache License 2.0 with the Commons Clause condition](LICENSE). Copyright 2026 devchell. This rule applies from version 1.1.1 on.

**You may:**

- Use, copy and change the program.
- Distribute your version for free.

**You may not:**

- Sell the program or a version of it.
- Charge for a service whose value comes, entirely or in large part, from the program.

**When you distribute, you must:**

- Include the [LICENSE](LICENSE) and [NOTICE](NOTICE) files.
- Keep the authorship notices.
- State, in each changed file, that you changed it.

**What protects the author:**

- The program is provided as is, without warranty (section 7 of the license).
- The author is not liable for damage, as far as the law allows (section 8).
- Whoever changes or distributes the code answers for that version.
- The license gives no right to use the name Pack Windows or the logo (section 6).

## Fake copies and security flaws

- The only official download is [github.com/devchell/pack-windows/releases](https://github.com/devchell/pack-windows/releases).
- The author does not check versions made by other people.
- If a copy claims to be the official one, do not run the file.
- Send the author the address where you found it.
- To report a security flaw in private, follow [SECURITY.md](SECURITY.md).

## Credits and trademarks

- The icons are from [Font Awesome Free 6](https://fontawesome.com), under the [CC BY 4.0](https://fontawesome.com/license/free) license.
- Pack Windows is not affiliated with Microsoft. Microsoft does not approve or support this program.
- Windows, Microsoft Defender, Xbox and Edge are trademarks of Microsoft.
- Other trademarks belong to their owners.
