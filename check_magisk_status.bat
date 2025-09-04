@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

title Magisk 状态检查器

echo.
echo ████████████████████████████████████
echo █      Magisk 状态检查器           █
echo █   Check Magisk Installation     █
echo ████████████████████████████████████
echo.

set PATH=D:\leidian\LDPlayer9;%PATH%

@REM adb kill-server
adb connect 127.0.0.1:5557
adb -s 127.0.0.1:5557 shell test

:: 检查ADB连接
echo [1/6] 检查设备连接...
adb devices | findstr -v "List" | findstr "device" >nul
if %errorlevel% neq 0 (
    echo ❌ 未找到已连接的设备
    goto :error_exit
)

:: 获取设备信息
for /f "tokens=*" %%a in ('adb shell "getprop ro.product.cpu.abi 2>/dev/null"') do set "ABI=%%a"
for /f "tokens=*" %%a in ('adb shell "getprop ro.build.version.sdk 2>/dev/null"') do set "API=%%a"
for /f "tokens=*" %%a in ('adb shell "getprop ro.product.model 2>/dev/null"') do set "MODEL=%%a"

echo ✅ 设备信息:
echo    型号: %MODEL%
echo    架构: %ABI%
echo    API: %API%

:: 检查Root权限
echo.
echo [2/6] 检查Root权限...
adb root >nul 2>&1
adb shell "whoami" 2>nul | findstr "root" >nul
if %errorlevel% equ 0 (
    echo ✅ Root权限正常
) else (
    echo ❌ Root权限不可用
    goto :error_exit
)

:: 检查Magisk二进制文件
echo.
echo [3/6] 检查Magisk二进制文件...
set MAGISK_FOUND=false

adb shell "test -f /system/xbin/magisk64 && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ magisk64 存在于 /system/xbin/
    set MAGISK_FOUND=true
)

adb shell "test -f /system/xbin/magisk && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ magisk 符号链接存在
) else (
    echo ❌ magisk 符号链接不存在
)

adb shell "test -f /system/xbin/su && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ su 符号链接存在
) else (
    echo ❌ su 符号链接不存在
)

adb shell "test -f /system/xbin/magiskpolicy && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ magiskpolicy 存在
) else (
    echo ❌ magiskpolicy 不存在
)

:: 检查配置文件
echo.
echo [4/6] 检查配置文件...
adb shell "test -f /system/xbin/config && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ 配置文件存在
    echo 配置内容:
    adb shell "cat /system/xbin/config" 2>nul
) else (
    echo ❌ 配置文件不存在
)

:: 检查Init脚本
echo.
echo [5/6] 检查Init启动脚本...
adb shell "test -f /system/etc/init/magisk.rc && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ magisk.rc 启动脚本存在
) else (
    echo ❌ magisk.rc 启动脚本不存在
)

:: 检查数据目录
echo.
echo [6/6] 检查数据目录结构...
adb shell "test -d /data/adb/magisk && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ /data/adb/magisk 目录存在
) else (
    echo ❌ /data/adb/magisk 目录不存在
)

adb shell "test -d /data/adb/modules && echo exists" 2>nul | findstr "exists" >nul
if %errorlevel% equ 0 (
    echo ✅ /data/adb/modules 目录存在
) else (
    echo ❌ /data/adb/modules 目录不存在
)

:: 检查Magisk进程
echo.
echo 🔍 检查运行状态...
adb shell "ps | grep magisk" 2>nul
if %errorlevel% equ 0 (
    echo ✅ 发现Magisk相关进程
) else (
    echo ❌ 未发现Magisk进程（可能需要重启）
)

:: 测试Magisk命令
echo.
echo 🧪 测试Magisk功能...
adb shell "/system/xbin/magisk -v" 2>nul
if %errorlevel% equ 0 (
    echo ✅ Magisk命令执行正常
) else (
    echo ❌ Magisk命令执行失败
)

:: 检查Magisk Manager应用
echo.
echo 📱 检查Magisk应用...
adb shell "pm list packages | grep magisk" 2>nul
if %errorlevel% equ 0 (
    echo ✅ 发现Magisk相关应用
) else (
    echo ❌ 未发现Magisk应用
)

:: 总结
echo.
echo ================================
echo           总结报告
echo ================================
if "%MAGISK_FOUND%"=="true" (
    echo 🎉 Magisk System Mode 安装状态: 已安装
    echo.
    echo 📋 建议:
    echo    • 如果是首次安装，请重启设备激活Magisk
    echo    • 安装Magisk Manager应用进行管理
    echo    • 检查SELinux状态: adb shell getenforce
) else (
    echo ❌ Magisk 未正确安装
    echo.
    echo 💡 可能的问题:
    echo    • Magisk二进制文件缺失
    echo    • 系统分区挂载失败
    echo    • 权限设置错误
    echo    • 需要重新运行安装脚本
)

echo.
pause
exit /b 0

:error_exit
echo.
echo ❌ 检查过程中遇到错误
echo 💡 确保模拟器已启动且ADB连接正常
echo.
pause
exit /b 1
