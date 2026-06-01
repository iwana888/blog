@echo off
echo Compiling BlogServer project...

REM Set Delphi environment variables
set BDS="D:\Program Files (x86)\Embarcadero\Studio\23.0"
set BDSLIB=%BDS%\lib\win32\release
set BDSSRC=%BDS%\source
set BDSRTL=%BDS%\source\rtl\sys

REM Set PATH to include Delphi compiler
set PATH=%BDS%\bin;%PATH%

REM Set mORMot2 framework path (if exists)
if exist "D:\project\delphi\wce\mORMot2-master\src" (
    set MORMPATH=D:\project\delphi\wce\mORMot2-master\src
    echo Found mORMot2 path: %MORMPATH%
) else (
    echo mORMot2 path not found
    set MORMPATH=
)

REM Compile project
echo Using compiler: dcc32.exe
if "%MORMPATH%"=="" (
    dcc32 -U%BDSLIB% -U%BDSSRC% BlogServer.dpr
) else (
    REM Add all mORMot2 subdirectories to search path
    REM Also add Delphi source path for variants unit
    dcc32 -U%BDSLIB% -U%BDSSRC% -U%BDSSRC%\rtl\sys -U%MORMPATH% -U%MORMPATH%\core -U%MORMPATH%\orm -U%MORMPATH%\rest -U%MORMPATH%\db -U%MORMPATH%\net -U%MORMPATH%\crypt BlogServer.dpr
)

if %errorlevel% equ 0 (
    echo Compilation successful!
    echo Executable: BlogServer.exe
) else (
    echo Compilation failed, error code: %errorlevel%
)

pause