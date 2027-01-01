# Errors and fixes

[Português](FAQ.md) | **English** | [Back to the start](../README.en.md)

## How to read an error

When a part does not finish, the program shows three things:

1. What happened, in plain words.
2. What to do.
3. **Technical detail (CODE)**, with what Windows answered.

The **Copy error** button copies that text. It hides the user name, the PC name and the IP address.

Find the code in this list.

| Code | Subject |
| --- | --- |
| [PW-MODULO](#pw-modulo) | A Windows part did not load |
| [PW-INTERNET](#pw-internet) | Windows could not download a file |
| [PW-ESPACO](#pw-espaco) | Disk full |
| [PW-EM-USO](#pw-em-uso) | File in use |
| [PW-ACESSO](#pw-acesso) | Access denied |
| [PW-WMI](#pw-wmi) | Windows did not report the PC data |
| [PW-SERVICO](#pw-servico) | A service did not stop or change |
| [PW-FERRAMENTA](#pw-ferramenta) | Windows is missing a tool |
| [PW-GERAL](#pw-geral) | Another Windows error |
| [PW-APP](#pw-app) | Error in the program itself |

## PW-MODULO

**Message:** Windows could not load an internal part that this step uses (a PowerShell module).

**What to do:** Restart the PC and run it again.

You do not need to download NuGet or install modules. The parts the program uses already come with Windows.

If the error continues, go to **Repair**, run **Repair Windows files** and restart the PC.

## PW-INTERNET

**Message:** Windows tried to download a file and could not.

**What to do:** Check the internet and run again. A company or school network may block this download.

## PW-ESPACO

**Message:** The disk ran out of space before finishing.

**What to do:** Free up space on the Windows disk and run it again.

## PW-EM-USO

**Message:** Another program was using the file at that moment.

**What to do:** Close the other programs and run again. If that does not help, restart the PC.

## PW-ACESSO

**Message:** Windows did not allow the program to change this item.

**What to do:** Open Pack Windows again and accept the administrator prompt. An antivirus may also be blocking it.

On a school or company PC, talk to the person in charge. It may be a network rule.

## PW-WMI

**Message:** The Windows service that reports the PC data did not respond.

**What to do:** Restart the PC and run it again.

## PW-SERVICO

**Message:** A Windows service refused to be stopped or changed.

**What to do:** Restart the PC and run it again. If it continues, Windows or the antivirus is protecting that service.

## PW-FERRAMENTA

**Message:** This Windows is missing a tool that this step uses.

**What to do:** Run Windows Update and restart. "Lite" or modified Windows often removes these tools.

## PW-GERAL

**Message:** This part did not finish. The technical detail below is what Windows answered.

**What to do:** Restart the PC and run it again. If it repeats, [ask for help](#how-to-ask-for-help).

## PW-APP

This code points to a failure in the program itself, or in its update.

**What to do:**

1. Try again.
2. If it happens again, restart the PC.
3. If it still happens, [ask for help](#how-to-ask-for-help).

If the message is "The update failed", you are still on the current version. Download the new one from the [releases page](https://github.com/devchell/pack-windows/releases).

## Other questions

### I clicked Stop and the screen froze

This happened up to version 1.1.2. Update the program. The button now shows **Stopping...** and the scan really stops.

### The network reset did nothing

Before a reset, the program saves the current network settings. Without that copy, it changes nothing.

From version 1.2.0 on, the message shows the reason after **Cause:**. If the reason mentions a module, see [PW-MODULO](#pw-modulo).

### Do I need to install NuGet?

No. Pack Windows does not use NuGet. If PowerShell asks for NuGet, the request came from a command outside the program.

### How to update

- On version 1.1.2 or older, download the new version by hand one last time.
- From 1.2.0 on, just open the program. It tells you when a new version is out and only downloads it if you accept.

### How to change the language

Open **Settings** and pick the language under **Language**.

## How to ask for help

1. Click **Copy error**.
2. Open an [issue](https://github.com/devchell/pack-windows/issues).
3. Paste the text and say on which screen the error appeared.

The issue is public. Read the text before you send it. Do not attach the reports `.zip` package: it contains the PC name and your user name.
