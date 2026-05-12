@echo off
REM Script para compilar UploadUI.clw
echo.
echo Compilando UploadUI.clw con Clarion 11...
echo.

REM Compilar el archivo .clw
"C:\Clarion11\Bin\clarion.exe" UploadUI.clw /compile

REM Enlazar el ejecutable
"C:\Clarion11\Bin\clarion.exe" UploadUI.clw /link

echo.
if exist UploadUI.exe (
  echo *** Compilación exitosa! ***
  dir UploadUI.exe
) else (
  echo *** Error en la compilación ***
)

pause
