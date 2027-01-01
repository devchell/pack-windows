@echo off
rem Pack Windows @@VERSAO@@ - @@TITULOASCII@@
rem Este arquivo analisa o Windows, salva o resultado em uma pasta e abre o .ps1 certo.
rem Gerado por build.ps1. Nao edite.
setlocal EnableExtensions DisableDelayedExpansion
title Pack Windows: @@TITULOASCII@@
set "AQUI=%~dp0"
set "SIS=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 set "SIS=%SystemRoot%\Sysnative"
set "PS=%SIS%\WindowsPowerShell\v1.0\powershell.exe"
rem Aberto pelo PowerShell 7, este .bat herda a lista de modulos dele. O 5.1 precisa da propria.
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
set "CV=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion"
set "PW_DADOS=%LOCALAPPDATA%\PackWindows\@@NOME@@"

echo.
echo   PACK WINDOWS: @@TITULOASCII@@
echo.

set "BUILD="
set "TIPO="
for /f "tokens=2,*" %%A in ('%SIS%\reg.exe query "%CV%" /v CurrentBuild 2^>nul ^| %SIS%\find.exe "REG_SZ"') do set "BUILD=%%B"
for /f "tokens=2,*" %%A in ('%SIS%\reg.exe query "%CV%" /v InstallationType 2^>nul ^| %SIS%\find.exe "REG_SZ"') do set "TIPO=%%B"
if not defined BUILD goto semwindows
for /f "delims=0123456789" %%X in ("%BUILD%") do goto semwindows
if /i not "%TIPO%"=="Client" goto foradolista
set "ALVO="
if %BUILD% GEQ 10240 set "ALVO=win10"
if %BUILD% GEQ 22000 set "ALVO=win11"
if not defined ALVO goto foradolista
if "%ALVO%"=="win10" (set "HASH=@@HASH10@@" & set "TAM=@@TAM10@@") else (set "HASH=@@HASH11@@" & set "TAM=@@TAM11@@")

set "PW_ARQ=%AQUI%@@NOME@@_%ALVO%.ps1"
if not exist "%PW_ARQ%" goto semarquivo
for %%F in ("%PW_ARQ%") do if not "%%~zF"=="%TAM%" goto trocado
if not exist "%PS%" goto sempowershell

if not exist "%PW_DADOS%\" mkdir "%PW_DADOS%" 2>nul
(
  echo versao=@@VERSAO@@
  echo build=%BUILD%
  echo tipo=%TIPO%
  echo alvo=%ALVO%
) > "%PW_DADOS%\sistema.ini" 2>nul
if not exist "%PW_DADOS%\sistema.ini" goto sempasta

echo   Windows encontrado: %ALVO%, build %BUILD%
echo   Abrindo...
set "PW_HASH=%HASH%"
@@ABRIR@@
set "R=%ERRORLEVEL%"
if "%R%"=="0" exit /b 0
if "%R%"=="21" goto limitado
if "%R%"=="22" goto politica
if "%R%"=="23" goto recusado
if "%R%"=="24" goto trocado
echo.
echo   O script parou antes da hora. Mande uma foto desta janela em github.com/devchell/pack-windows/issues.
echo   Erro: %R%
goto fim

:semarquivo
echo   Falta um arquivo ao lado deste.
echo   Isso acontece quando o .bat abre de dentro do .zip.
echo.
echo   1. Feche esta janela.
echo   2. Clique no .zip com o lado direito e escolha Extrair tudo.
echo   3. Abra a pasta nova e rode o .bat de novo.
goto fim
:trocado
echo   Um arquivo do pack mudou ou veio incompleto. Nada foi executado.
echo   Baixe o .zip de novo em github.com/devchell/pack-windows/releases.
goto fim
:semwindows
echo   Falhou a leitura do Windows deste PC. Nada foi alterado.
goto fim
:foradolista
echo   Este pack atende o Windows 10 e o Windows 11.
echo   O Windows deste PC ficou de fora. Nada foi alterado.
goto fim
:sempowershell
echo   Falta o PowerShell do Windows neste PC. Nada foi alterado.
goto fim
:sempasta
echo   Falhou ao salvar os dados em "%PW_DADOS%"
echo   Nada foi alterado.
goto fim
:limitado
:politica
echo   Uma regra deste PC bloqueia scripts. O pack respeita a regra.
echo   Se o PC for da escola ou da empresa, fale com o suporte de TI.
goto fim
:recusado
echo   O Windows ficou sem a sua permissao de administrador. Nada foi alterado.
echo   Para usar este script, rode de novo e escolha Sim no aviso do Windows.
goto fim
:fim
echo.
pause
exit /b 1
