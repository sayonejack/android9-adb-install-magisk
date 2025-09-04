@echo off
setlocal enabledelayedexpansion

:: =======================================
:: Magisk-Delta-25.2 自动安装脚本
:: 适用于 Android x86/x64 模拟器
:: =======================================

echo ****************************
echo  Magisk Delta System Mode   
echo  Auto Installer for VM     
echo ****************************

set PATH=D:\Program Files\Microvirt\MEmu;%PATH%

:: 设置工作目录
set WORK_DIR=%~dp0
set MAGISK_DIR=%WORK_DIR%Magisk-Delta-25.2
set APK_FILE=%WORK_DIR%Magisk-Delta-25.2.apk

:: 检查必需文件
if not exist "%MAGISK_DIR%" (
    echo [错误] 找不到 Magisk-Delta-25.2 目录
    pause
    exit /b 1
)

if not exist "%APK_FILE%" (
    echo [错误] 找不到 Magisk-Delta-25.2.apk 文件
    pause
    exit /b 1
)

if not exist "%WORK_DIR%install_system.sh" (
    echo [错误] 找不到 install_system.sh 脚本文件
    pause
    exit /b 1
)

@REM adb kill-server

:: 检查 ADB 连接
echo [信息] 检查 ADB 连接状态...
adb devices | findstr "device" > nul
if %errorlevel% neq 0 (
    echo [错误] 未找到 ADB 设备，请确保模拟器已启动并开启 USB 调试
    pause
    exit /b 1
)

adb -e root
adb -e remount

:: 获取设备信息
echo [信息] 获取设备信息...
for /f "tokens=*" %%i in ('adb shell getprop ro.product.cpu.abi') do set ABI=%%i
for /f "tokens=*" %%i in ('adb shell getprop ro.build.version.sdk') do set API=%%i
echo - Device ABI: %ABI%
echo - API Level: %API%

:: 安装 Magisk APK
echo [信息] 安装 Magisk APK...
adb install -r "%APK_FILE%"
if %errorlevel% neq 0 (
    echo [警告] APK 安装失败，继续执行系统模式安装
)

:: 创建临时工作目录
echo [信息] 创建临时工作目录...
adb shell "mkdir -p /data/local/tmp/magisk_install"
adb shell "rm -rf /data/local/tmp/magisk_install/*"

:: 上传必要文件
echo [信息] 上传 Magisk 文件...
if "%ABI%"=="x86_64" (
    adb push "%MAGISK_DIR%\lib\x86_64\libmagisk64.so" /data/local/tmp/magisk_install/magisk64
    if exist "%MAGISK_DIR%\lib\x86_64\libmagisk32.so" (
        adb push "%MAGISK_DIR%\lib\x86_64\libmagisk32.so" /data/local/tmp/magisk_install/magisk32
    ) else if exist "%MAGISK_DIR%\lib\x86\libmagisk32.so" (
        adb push "%MAGISK_DIR%\lib\x86\libmagisk32.so" /data/local/tmp/magisk_install/magisk32
    )
    adb push "%MAGISK_DIR%\lib\x86_64\libmagiskpolicy.so" /data/local/tmp/magisk_install/magiskpolicy
    adb push "%MAGISK_DIR%\lib\x86_64\libmagiskinit.so" /data/local/tmp/magisk_install/magiskinit
    adb push "%MAGISK_DIR%\lib\x86_64\libmagiskboot.so" /data/local/tmp/magisk_install/magiskboot
) else if "%ABI%"=="x86" (
    adb push "%MAGISK_DIR%\lib\x86\libmagisk32.so" /data/local/tmp/magisk_install/magisk32
    adb push "%MAGISK_DIR%\lib\x86\libmagiskpolicy.so" /data/local/tmp/magisk_install/magiskpolicy
    adb push "%MAGISK_DIR%\lib\x86\libmagiskinit.so" /data/local/tmp/magisk_install/magiskinit
    adb push "%MAGISK_DIR%\lib\x86\libmagiskboot.so" /data/local/tmp/magisk_install/magiskboot
) else (
    echo [警告] 未知架构 %ABI%，尝试使用 x86_64 文件
    adb push "%MAGISK_DIR%\lib\x86_64\libmagisk64.so" /data/local/tmp/magisk_install/magisk64
    adb push "%MAGISK_DIR%\lib\x86_64\libmagiskpolicy.so" /data/local/tmp/magisk_install/magiskpolicy
    adb push "%MAGISK_DIR%\lib\x86_64\libmagiskinit.so" /data/local/tmp/magisk_install/magiskinit
    adb push "%MAGISK_DIR%\lib\x86_64\libmagiskboot.so" /data/local/tmp/magisk_install/magiskboot
)

:: 上传核心脚本和资源（关键缺失组件！）
adb push "%MAGISK_DIR%\assets\util_functions.sh" /data/local/tmp/magisk_install/
adb push "%MAGISK_DIR%\assets\boot_patch.sh" /data/local/tmp/magisk_install/
adb push "%MAGISK_DIR%\assets\addon.d.sh" /data/local/tmp/magisk_install/
adb push "%MAGISK_DIR%\assets\uninstaller.sh" /data/local/tmp/magisk_install/
adb push "%MAGISK_DIR%\assets\module_installer.sh" /data/local/tmp/magisk_install/

:: 上传busybox（关键！）
if "%ABI%"=="x86_64" (
    adb push "%MAGISK_DIR%\lib\x86_64\libbusybox.so" /data/local/tmp/magisk_install/busybox
) else (
    adb push "%MAGISK_DIR%\lib\x86\libbusybox.so" /data/local/tmp/magisk_install/busybox
)

:: 上传chromeos文件夹（重要组件！）
echo [信息] 上传 ChromeOS 支持文件...
adb shell "mkdir -p /data/local/tmp/magisk_install/chromeos"
adb push "%MAGISK_DIR%\assets\chromeos\futility" /data/local/tmp/magisk_install/chromeos/
adb push "%MAGISK_DIR%\assets\chromeos\kernel.keyblock" /data/local/tmp/magisk_install/chromeos/
adb push "%MAGISK_DIR%\assets\chromeos\kernel_data_key.vbprivk" /data/local/tmp/magisk_install/chromeos/

adb push "%APK_FILE%" /data/local/tmp/magisk_install/stub.apk

:: 上传安装脚本
echo [信息] 上传系统模式安装脚本...
adb push "%WORK_DIR%install_system.sh" /data/local/tmp/magisk_install/install_system.sh

:: 设置文件权限
echo [信息] 设置文件权限...
adb shell "chmod 755 /data/local/tmp/magisk_install/magisk64"
adb shell "chmod 755 /data/local/tmp/magisk_install/magisk32" 2>nul
adb shell "chmod 755 /data/local/tmp/magisk_install/magiskpolicy"
adb shell "chmod 755 /data/local/tmp/magisk_install/magiskinit"
adb shell "chmod 755 /data/local/tmp/magisk_install/magiskboot"
adb shell "chmod 755 /data/local/tmp/magisk_install/busybox"
adb shell "chmod 755 /data/local/tmp/magisk_install/install_system.sh"
adb shell "chmod 644 /data/local/tmp/magisk_install/util_functions.sh"
adb shell "chmod 644 /data/local/tmp/magisk_install/boot_patch.sh"
adb shell "chmod 644 /data/local/tmp/magisk_install/addon.d.sh"
adb shell "chmod 644 /data/local/tmp/magisk_install/uninstaller.sh"
adb shell "chmod 644 /data/local/tmp/magisk_install/module_installer.sh"
adb shell "chmod 644 /data/local/tmp/magisk_install/stub.apk"
adb shell "chmod 755 /data/local/tmp/magisk_install/chromeos/futility"
adb shell "chmod 644 /data/local/tmp/magisk_install/chromeos/kernel.keyblock"
adb shell "chmod 644 /data/local/tmp/magisk_install/chromeos/kernel_data_key.vbprivk"

:: 执行安装脚本
echo [信息] 执行系统模式安装...
adb shell "cd /data/local/tmp/magisk_install && ./install_system.sh"

if %errorlevel% equ 0 (
    echo [成功] Magisk 系统模式安装完成！
    echo.
    echo 安装摘要:
    echo - 安装方式: System Mode
    echo - 安装位置: /system/xbin
    echo - 配置文件: /system/xbin/config
    echo - Init 脚本: /system/etc/init/magisk.rc
    echo.
    
    :: 询问是否重启
    set /p REBOOT_CHOICE="是否立即重启模拟器？(Y/N): "
    if /i "%REBOOT_CHOICE%"=="Y" (
        echo [信息] 重启模拟器中...
        adb shell "reboot"
    ) else (
        echo [提示] 请手动重启模拟器以完成 Magisk 安装
    )
) else (
    echo [失败] Magisk 安装失败
    
    echo.
    echo 故障排除建议:
    echo 1. 确保模拟器已获得 Root 权限
    echo 2. 检查系统分区空间是否充足
    echo 3. 确认模拟器支持系统分区写入
    echo 4. 查看上面的错误信息进行调试
)

:: 清理临时文件
echo [信息] 清理临时文件...
adb shell "rm -rf /data/local/tmp/magisk_install"

echo.
pause
