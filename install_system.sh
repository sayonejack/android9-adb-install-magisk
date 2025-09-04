#!/system/bin/sh

# =======================================
# Magisk Delta System Mode Installation Script
# For Android x86/x64 Emulators
# =======================================

export PATH=/system/bin:/system/xbin:$PATH

MAGISKSYSTEMDIR='/system/xbin'
MAGISKBIN="$MAGISKSYSTEMDIR"

echo '****************************'
echo ' Magisk Delta (System Mode) '
echo ' by HuskyDG '
echo '****************************'
echo '*******************'
echo ' Powered by Magisk '
echo '*******************'

# 检测架构
ABI=$(getprop ro.product.cpu.abi)
API=$(getprop ro.build.version.sdk)
echo "- Device platform: $ABI"
echo "- API level: $API"

# 检查Android版本支持
if [ $API -lt 21 ]; then
    echo "! Magisk only supports Android 5.0+ (API 21+)"
    echo "! Current API level: $API"
    exit 1
fi

# 重新挂载系统分区为读写
echo "- Remount system partition as read-write"

# 检查当前挂载情况
echo "- Current mount points:"
mount | grep system

# 尝试多种挂载方式
REMOUNT_SUCCESS=false

# 方法1: 直接挂载 /system
if mount -o rw,remount /system 2>/dev/null; then
    echo "✓ /system remounted successfully"
    REMOUNT_SUCCESS=true
elif mount -o remount,rw /system 2>/dev/null; then
    echo "✓ /system remounted successfully (method 2)"
    REMOUNT_SUCCESS=true
# 方法2: 查找系统分区设备并挂载
else
    # 查找system分区设备
    SYSTEM_DEV=$(mount | grep " /system " | cut -d' ' -f1)
    if [ -n "$SYSTEM_DEV" ]; then
        echo "- Found system device: $SYSTEM_DEV"
        if mount -o rw,remount "$SYSTEM_DEV" /system 2>/dev/null; then
            echo "✓ System partition remounted via device"
            REMOUNT_SUCCESS=true
        fi
    fi
fi

# 方法3: 尝试root filesystem
if [ "$REMOUNT_SUCCESS" = false ]; then
    if mount -o rw,remount / 2>/dev/null; then
        echo "✓ Root filesystem remounted"
        REMOUNT_SUCCESS=true
    fi
fi

# 方法4: 对于某些模拟器，系统可能已经是可写的
if [ "$REMOUNT_SUCCESS" = false ]; then
    # 测试是否可以写入
    if touch /system/.magisk_test 2>/dev/null; then
        rm -f /system/.magisk_test
        echo "✓ System partition is already writable"
        REMOUNT_SUCCESS=true
    fi
fi

if [ "$REMOUNT_SUCCESS" = false ]; then
    echo "! Failed to remount system partition as read-write"
    echo "! This may be normal for some emulators"
    echo "! Attempting installation anyway..."
fi

# 检查系统分区可用空间
AVAILABLE_SPACE=$(df -h /system | tail -1 | awk '{print $4}' | sed 's/M//')
if [ "$AVAILABLE_SPACE" -lt 30 2>/dev/null ]; then
    echo "! Warning: Low space on /system partition"
    echo "! Available: ${AVAILABLE_SPACE}M, Recommended: 30M+"
fi

# 创建Magisk系统目录
echo "- Create Magisk system directory"
mkdir -p $MAGISKSYSTEMDIR 2>/dev/null
if [ ! -d "$MAGISKSYSTEMDIR" ]; then
    echo "! Failed to create $MAGISKSYSTEMDIR"
    echo "! Trying alternative approach..."
    
    # 尝试使用 /system/bin 作为备用位置
    MAGISKSYSTEMDIR='/system/bin'
    echo "- Trying alternative location: $MAGISKSYSTEMDIR"
    
    if [ ! -d "$MAGISKSYSTEMDIR" ]; then
        echo "! System directory not accessible"
        exit 1
    fi
fi

echo "- Using Magisk directory: $MAGISKSYSTEMDIR"

# 复制文件到系统分区
echo "- Copy files to system partition"

# 测试写入权限
echo "- Testing write permissions..."
if ! touch "$MAGISKSYSTEMDIR/.magisk_write_test" 2>/dev/null; then
    echo "! No write permission to $MAGISKSYSTEMDIR"
    echo "! Trying to fix permissions..."
    chmod 755 "$MAGISKSYSTEMDIR" 2>/dev/null
    if ! touch "$MAGISKSYSTEMDIR/.magisk_write_test" 2>/dev/null; then
        echo "! Unable to write to system partition"
        echo "! Your emulator may not support system modification"
        exit 1
    fi
fi
rm -f "$MAGISKSYSTEMDIR/.magisk_write_test" 2>/dev/null
echo "  ✓ Write permission confirmed"

# 复制主要二进制文件
if [ -f "magisk64" ]; then
    if cp magisk64 "$MAGISKSYSTEMDIR/magisk64" 2>/dev/null; then
        echo "  ✓ magisk64 copied"
    else
        echo "! Failed to copy magisk64"
        ls -la magisk64
        ls -la "$MAGISKSYSTEMDIR/"
        exit 1
    fi
else
    echo "! magisk64 not found"
    exit 1
fi

# 复制32位二进制文件（可选）
if [ -f "magisk32" ]; then
    if cp magisk32 "$MAGISKSYSTEMDIR/magisk32" 2>/dev/null; then
        echo "  ✓ magisk32 copied"
    else
        echo "  ⚠ magisk32 copy failed (optional)"
    fi
fi

# 复制magiskpolicy
if [ -f "magiskpolicy" ]; then
    if cp magiskpolicy "$MAGISKSYSTEMDIR/magiskpolicy" 2>/dev/null; then
        echo "  ✓ magiskpolicy copied"
    else
        echo "! Failed to copy magiskpolicy"
        ls -la magiskpolicy
        ls -la "$MAGISKSYSTEMDIR/"
        exit 1
    fi
else
    echo "! magiskpolicy not found"
    exit 1
fi

# 复制magiskinit（关键组件）
if [ -f "magiskinit" ]; then
    if cp magiskinit "$MAGISKSYSTEMDIR/magiskinit" 2>/dev/null; then
        echo "  ✓ magiskinit copied"
    else
        echo "! Failed to copy magiskinit"
        exit 1
    fi
else
    echo "! magiskinit not found"
    exit 1
fi

# 创建符号链接
echo "- Create symbolic links"
ln -sf magisk64 "$MAGISKSYSTEMDIR/magisk" 2>/dev/null
ln -sf magisk64 "$MAGISKSYSTEMDIR/su" 2>/dev/null
ln -sf magisk64 "$MAGISKSYSTEMDIR/resetprop" 2>/dev/null

# 设置权限和SELinux上下文（使用700权限，与原始代码一致）
echo "- Set permissions and SELinux context"
chmod -R 700 "$MAGISKSYSTEMDIR" 2>/dev/null
chcon -R u:object_r:system_file:s0 "$MAGISKSYSTEMDIR" 2>/dev/null

# 验证文件完整性
echo "- Verify installation"
for binary in magisk64 magiskpolicy magiskinit; do
    if [ ! -f "$MAGISKSYSTEMDIR/$binary" ] || [ ! -x "$MAGISKSYSTEMDIR/$binary" ]; then
        echo "! $binary installation verification failed"
        exit 1
    fi
done

# 创建配置文件
echo "- Create configuration file"
echo "SYSTEMMODE=true" > "$MAGISKSYSTEMDIR/config"
echo "MAGISK_VER=1327b58c-delta" >> "$MAGISKSYSTEMDIR/config"
echo "MAGISK_VER_CODE=25201" >> "$MAGISKSYSTEMDIR/config"

# 修补SELinux策略文件
echo "- Patch sepolicy file"
SEPOLICY_FILE="/sepolicy"
[ -f /system_root/sepolicy ] && SEPOLICY_FILE="/system_root/sepolicy"
echo "- Sepolicy file is $SEPOLICY_FILE"

if [ -f "$SEPOLICY_FILE" ]; then
    # 备份原始sepolicy
    cp "$SEPOLICY_FILE" "$SEPOLICY_FILE.bak" 2>/dev/null
    
    # 应用Magisk策略补丁
    if ./magiskpolicy --load "$SEPOLICY_FILE" --save "$SEPOLICY_FILE" --magisk 2>/dev/null; then
        echo "  ✓ SELinux policy patched successfully"
    else
        echo "  ⚠ SELinux policy patch failed, but continuing..."
        # 恢复备份（如果存在）
        [ -f "$SEPOLICY_FILE.bak" ] && cp "$SEPOLICY_FILE.bak" "$SEPOLICY_FILE"
    fi
else
    echo "  ⚠ SELinux policy file not found, skipping patch"
fi

# 添加init启动脚本（使用bootanim.rc劫持方法）
echo "- Add init boot script"
INIT_RC_DIR="/system/etc/init"
mkdir -p "$INIT_RC_DIR" 2>/dev/null

# 确定架构相关变量
if [ "$ABI" = "x86_64" ]; then
    magisk_name="magisk64"
else
    magisk_name="magisk32"
fi

# 设定临时目录
MAGISKTMP="/sbin"

# 使用bootanim.rc劫持方法（基于原始代码第582-584行）
BOOTANIM_RC="$INIT_RC_DIR/bootanim.rc"

# 创建/备份bootanim.rc
if [ ! -f "$BOOTANIM_RC" ]; then
    echo "service bootanim /system/bin/bootanimation" > "$BOOTANIM_RC"
    echo "    class core animation" >> "$BOOTANIM_RC"
    echo "    user graphics" >> "$BOOTANIM_RC"
    echo "    group graphics audio" >> "$BOOTANIM_RC"
    echo "    disabled" >> "$BOOTANIM_RC"
    echo "    oneshot" >> "$BOOTANIM_RC"
    echo "    writepid /dev/stune/top-app/tasks" >> "$BOOTANIM_RC"
fi

# 备份原始bootanim.rc
cp "$BOOTANIM_RC" "$BOOTANIM_RC.bak" 2>/dev/null

# 将Magisk启动脚本添加到bootanim.rc（关键修复！）
cat >> "$BOOTANIM_RC" << INITRC_EOF

# Magisk Delta System Mode Init Script

on post-fs-data
    start logd
    start adbd
    mkdir $MAGISKTMP
    mount tmpfs tmpfs $MAGISKTMP mode=0755
    copy $MAGISKSYSTEMDIR/magisk64 $MAGISKTMP/magisk64
    chmod 0755 $MAGISKTMP/magisk64
    symlink ./$magisk_name $MAGISKTMP/magisk
    symlink ./magisk $MAGISKTMP/su
    symlink ./magisk $MAGISKTMP/resetprop
    copy $MAGISKSYSTEMDIR/magisk32 $MAGISKTMP/magisk32
    chmod 0755 $MAGISKTMP/magisk32
    copy $MAGISKSYSTEMDIR/magiskinit $MAGISKTMP/magiskinit
    chmod 0755 $MAGISKTMP/magiskinit
    copy $MAGISKSYSTEMDIR/magiskpolicy $MAGISKTMP/magiskpolicy
    chmod 0755 $MAGISKTMP/magiskpolicy
    exec u:r:su:s0 root root -- $MAGISKTMP/magiskpolicy --live --magisk "allow * magisk_file lnk_file *"
    copy $MAGISKSYSTEMDIR/stub.apk $MAGISKTMP/stub.apk
    chmod 0644 $MAGISKTMP/stub.apk
    exec u:r:magisk:s0 root root -- $MAGISKTMP/magiskinit -x manager $MAGISKTMP/stub.apk
    write /dev/.magisk_livepatch 0
    mkdir $MAGISKTMP/.magisk 700
    mkdir $MAGISKTMP/.magisk/mirror 700
    mkdir $MAGISKTMP/.magisk/block 700
    copy $MAGISKSYSTEMDIR/config $MAGISKTMP/.magisk/config
    rm /dev/.magisk_unblock
    exec u:r:magisk:s0 root root -- $MAGISKTMP/magisk --post-fs-data
    wait /dev/.magisk_unblock 40
    rm /dev/.magisk_unblock
    rm /dev/.magisk_livepatch
    exec u:r:magisk:s0 root root -- $MAGISKTMP/magisk --service

on property:sys.boot_completed=1
    mkdir /data/adb/magisk 755
    umount /system/bin/su
    rm /system/bin/su
    symlink ./magisk /system/bin/su
    mount none /system/bin /system/bin remount ro
    exec u:r:magisk:s0 root root -- $MAGISKTMP/magisk --boot-complete

on property:init.svc.zygote=restarting
    exec u:r:magisk:s0 root root -- $MAGISKTMP/magisk --zygote-restart

on property:init.svc.zygote=stopped
    exec u:r:magisk:s0 root root -- $MAGISKTMP/magisk --zygote-restart
INITRC_EOF

chmod 644 "$BOOTANIM_RC"
echo "  ✓ Magisk init script added to bootanim.rc"
MAGISK_RC="$BOOTANIM_RC"  # 更新变量以保持兼容性

# 复制stub.apk到系统目录（关键！）
echo "- Copy stub.apk for manager extraction"
if [ -f "stub.apk" ]; then
    if cp stub.apk "$MAGISKSYSTEMDIR/stub.apk" 2>/dev/null; then
        echo "  ✓ stub.apk copied"
        chmod 644 "$MAGISKSYSTEMDIR/stub.apk"
    else
        echo "  ⚠ stub.apk copy failed"
    fi
fi

# 创建Magisk数据目录结构
echo "- Create Magisk data directories"
mkdir -p /data/adb/magisk 2>/dev/null
mkdir -p /data/adb/modules 2>/dev/null
mkdir -p /data/adb/post-fs-data.d 2>/dev/null  
mkdir -p /data/adb/service.d 2>/dev/null

# 设置数据目录权限
chmod 755 /data/adb
chmod 755 /data/adb/magisk /data/adb/modules /data/adb/post-fs-data.d /data/adb/service.d

# 实现fix_env功能 - 设置完整Magisk环境（关键！）
echo "- Setup Magisk environment (fix_env equivalent)"

# 设置变量（基于原始代码）
NVBASE="/data/adb"
MAGISKBIN="$NVBASE/magisk"

# 清理并创建MAGISKBIN目录
rm -rf "$MAGISKBIN"/* 2>/dev/null
mkdir -p "$MAGISKBIN" 2>/dev/null
chmod 700 "$NVBASE"

# 复制所有必需文件到MAGISKBIN（基于updater-script第75行）
echo "- Copy all required files to $MAGISKBIN"

# 复制二进制文件
for binary in magisk64 magisk32 magiskpolicy magiskinit magiskboot busybox; do
    if [ -f "$binary" ]; then
        if cp "$binary" "$MAGISKBIN/$binary" 2>/dev/null; then
            echo "  ✓ $binary copied to MAGISKBIN"
        else
            echo "  ⚠ Failed to copy $binary to MAGISKBIN"
        fi
    fi
done

# 复制脚本文件（COMMONDIR内容）
for script in util_functions.sh boot_patch.sh addon.d.sh uninstaller.sh module_installer.sh; do
    if [ -f "$script" ]; then
        if cp "$script" "$MAGISKBIN/$script" 2>/dev/null; then
            echo "  ✓ $script copied to MAGISKBIN"
        else
            echo "  ⚠ Failed to copy $script to MAGISKBIN"
        fi
    fi
done

# 复制stub.apk
if [ -f "stub.apk" ]; then
    cp stub.apk "$MAGISKBIN/stub.apk" 2>/dev/null
    echo "  ✓ stub.apk copied to MAGISKBIN"
fi

# 复制chromeos目录（重要！基于updater-script第60行）
if [ -d "chromeos" ]; then
    if cp -r chromeos "$MAGISKBIN/" 2>/dev/null; then
        echo "  ✓ chromeos directory copied to MAGISKBIN"
        chmod -R 755 "$MAGISKBIN/chromeos"
    else
        echo "  ⚠ Failed to copy chromeos directory"
    fi
fi

# 设置MAGISKBIN权限
chmod -R 755 "$MAGISKBIN"
chown -R 0:0 "$MAGISKBIN" 2>/dev/null

echo "  ✓ Magisk environment setup completed"

# 检查安装完整性
echo "- Final installation check"
INSTALL_SUCCESS=true

# 验证关键文件
for file in "$MAGISKSYSTEMDIR/magisk64" "$MAGISKSYSTEMDIR/magiskpolicy" "$MAGISKSYSTEMDIR/magiskinit" "$MAGISK_RC"; do
    if [ ! -f "$file" ]; then
        echo "! Missing critical file: $file"
        INSTALL_SUCCESS=false
    else
        echo "  ✓ Found: $file"
    fi
done

# 验证stub.apk（重要用于manager app启动）
if [ -f "$MAGISKSYSTEMDIR/stub.apk" ]; then
    echo "  ✓ Found: $MAGISKSYSTEMDIR/stub.apk"
else
    echo "  ⚠ stub.apk not found (manager app may not work)"
fi

# 验证目录结构
for dir in "/data/adb/magisk" "/data/adb/modules"; do
    if [ ! -d "$dir" ]; then
        echo "! Missing directory: $dir"
        INSTALL_SUCCESS=false
    else
        echo "  ✓ Found: $dir"
    fi
done

# 验证MAGISKBIN环境（关键！）
echo "- Verify MAGISKBIN environment"
MAGISKBIN="/data/adb/magisk"

# 验证关键的MAGISKBIN文件（基于env_check函数要求）
for file in util_functions.sh busybox boot_patch.sh magiskboot; do
    if [ -f "$MAGISKBIN/$file" ]; then
        echo "  ✓ Found: $MAGISKBIN/$file"
    else
        echo "  ⚠ Missing: $MAGISKBIN/$file"
        INSTALL_SUCCESS=false
    fi
done

# 验证二进制文件在MAGISKBIN中
for binary in magisk64 magiskpolicy magiskinit magiskboot; do
    if [ -f "$MAGISKBIN/$binary" ] && [ -x "$MAGISKBIN/$binary" ]; then
        echo "  ✓ Found executable: $MAGISKBIN/$binary"
    else
        echo "  ⚠ Missing or not executable: $MAGISKBIN/$binary"
    fi
done

# 验证chromeos目录
if [ -d "$MAGISKBIN/chromeos" ]; then
    echo "  ✓ Found: $MAGISKBIN/chromeos directory"
    if [ -x "$MAGISKBIN/chromeos/futility" ]; then
        echo "  ✓ ChromeOS futility tool is executable"
    else
        echo "  ⚠ ChromeOS futility tool not executable"
    fi
else
    echo "  ⚠ Missing: $MAGISKBIN/chromeos directory"
fi

if [ "$INSTALL_SUCCESS" = true ]; then
    echo ""
    echo "✅ All done!"
    echo ""
    echo "📋 Installation Summary:"
    echo "   • Installation type: System Mode"
    echo "   • Binary location: $MAGISKSYSTEMDIR"
    echo "   • Config file: $MAGISKSYSTEMDIR/config"
    echo "   • Init script: $MAGISK_RC (bootanim.rc hijack)"
    echo "   • MAGISKBIN directory: /data/adb/magisk"
    echo "   • Data directory: /data/adb"
    echo "   • Environment: Complete with busybox + magiskboot + all scripts + chromeos"
    echo ""
    echo "🔄 Please reboot your device to complete installation"
    
    # 重新挂载为只读（如果成功重新挂载过的话）
    if [ "$REMOUNT_SUCCESS" = true ]; then
        mount -o ro,remount /system 2>/dev/null
        echo "  ✓ System partition remounted as read-only"
    fi
    exit 0
else
    echo ""
    echo "❌ Installation failed!"
    echo "Please check the error messages above and try again."
    
    # 重新挂载为只读（如果成功重新挂载过的话）
    if [ "$REMOUNT_SUCCESS" = true ]; then
        mount -o ro,remount /system 2>/dev/null
    fi
    exit 1
fi
