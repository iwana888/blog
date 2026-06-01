@echo off
echo 正在编译BlogServer项目...

REM 设置Delphi编译器路径
set PATH=D:\Program Files (x86)\Embarcadero\Studio\23.0\bin;%PATH%

REM 编译项目
dcc32 BlogServer.dpr

if %errorlevel% equ 0 (
    echo 编译成功！
    echo 可执行文件: BlogServer.exe
) else (
    echo 编译失败，错误代码: %errorlevel%
)

pause