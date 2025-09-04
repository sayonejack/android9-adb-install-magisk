# Magisk-Delta-25.2 自动安装系统

一套完整的Magisk Delta System Mode自动化安装解决方案，专为Android x86/x64模拟器设计。

## 📦 项目组成

### 🎯 核心脚本
- **`install_magisk_to_emulator.bat`** - Windows主控脚本，负责环境检查、文件传输和远程执行
- **`install_system.sh`** - Android Shell安装脚本，执行系统级Magisk安装和配置
- **`check_magisk_status.bat`** - 安装状态检查和验证工具

### 📚 文档和资源
- **`README.md`** - 项目说明文档（本文件）
- **`使用说明.md`** - 详细的用户操作指南
- **`Magisk-Delta-25.2/`** - Magisk Delta原始安装包目录
- **`Magisk-Delta-25.2.apk`** - Magisk Manager应用程序

## 🚀 快速开始

### 📋 环境要求

✅ **必需条件:**
- Windows系统（支持批处理脚本）
- 已安装ADB工具（Android SDK Platform Tools）
- Android模拟器已启动并开启USB调试
- 模拟器已获得Root权限
- 系统分区支持重新挂载（约需20MB空间）

✅ **支持的模拟器:**
- 雷电模拟器 (LDPlayer)
- 逍遥模拟器 (MEmu)
- MuMu模拟器
- BlueStacks
- 其他支持Root的x86/x64模拟器

✅ **支持的Android版本:**
- Android 5.0+ (API 21+)
- x86和x86_64架构

### ⚡ 一键安装

```batch
# 确保文件结构完整
install_magisk_to_emulator.bat
```

### 🔍 安装后验证

```batch
# 检查安装状态
check_magisk_status.bat
```

## 🏗️ 安装原理

### 核心技术：System Mode

Magisk-Delta-25.2采用**System Mode**安装方式，直接将Magisk组件安装到系统分区，避免了Boot镜像修改的复杂性，特别适用于模拟器环境。

### 关键安装步骤

#### 1. **智能系统分区挂载**
```bash
# 多重挂载策略，确保兼容性
mount -o rw,remount /system          # 方法1：直接挂载
mount -o rw,remount $SYSTEM_DEV /system  # 方法2：通过设备节点
mount -o rw,remount /                # 方法3：根文件系统
# 方法4：检测系统是否已可写
```

#### 2. **完整组件安装**
关键二进制文件复制到 `/system/xbin/`:
- **`magisk64`** - 主要的Magisk二进制文件
- **`magisk32`** - 32位兼容支持
- **`magiskpolicy`** - SELinux策略修补工具
- **`magiskinit`** - 初始化和Manager提取工具 ⭐
- **`stub.apk`** - Manager应用提取源 ⭐

#### 3. **符号链接创建**
```bash
ln -sf magisk64 /system/xbin/magisk
ln -sf magisk64 /system/xbin/su  
ln -sf magisk64 /system/xbin/resetprop
```

#### 4. **SELinux策略修补**
```bash
./magiskpolicy --load /sepolicy --save /sepolicy --magisk
```

#### 5. **完整启动脚本配置**
创建 `/system/etc/init/magisk.rc` 包含：
- tmpfs挂载到 `/sbin`
- 文件复制和权限设置
- **Manager应用自动提取** (`magiskinit -x manager`)
- Magisk守护进程启动序列

#### 6. **数据环境建立**
完整目录结构：
```
/data/adb/
├── magisk/           # Magisk核心目录
│   └── util_functions.sh  # 工具函数脚本
├── modules/          # 模块安装目录
├── post-fs-data.d/   # 早期启动脚本
└── service.d/        # 服务启动脚本
```

## 📁 文件结构

```
项目根目录/
├── install_magisk_to_emulator.bat  # Windows主控脚本
├── install_system.sh               # Android安装脚本  
├── check_magisk_status.bat         # 状态检查工具
├── README.md                       # 项目文档
├── Magisk-Delta-25.2.apk          # Manager应用
└── Magisk-Delta-25.2/              # 原始安装包
    ├── assets/                      # 脚本资源
    │   ├── util_functions.sh        # 通用工具函数
    │   ├── boot_patch.sh            # Boot镜像修补
    │   ├── addon.d.sh               # 系统更新保护
    │   └── module_installer.sh      # 模块安装器
    ├── lib/                         # 二进制文件
    │   ├── x86_64/                  # x64架构
    │   │   ├── libmagisk64.so       # 主程序
    │   │   ├── libmagisk32.so       # 32位兼容
    │   │   ├── libmagiskpolicy.so   # SELinux工具
    │   │   ├── libmagiskinit.so     # 初始化程序
    │   │   └── libmagiskboot.so     # Boot工具
    │   └── x86/                     # x86架构
    ├── res/raw/                     # 核心脚本
    │   └── manager.sh               # 管理器脚本
    └── META-INF/                    # 签名信息
```

## 🎮 脚本功能详解

### 📊 install_magisk_to_emulator.bat

**Windows批处理主控脚本**

**主要职责:**
- 🔍 环境检查与设备连接验证
- 📤 智能文件传输管理
- 🎛️ 远程执行控制
- 📋 安装结果处理

**执行流程:**
```batch
[1/8] 环境检查 → 文件完整性验证
[2/8] 设备连接 → ADB状态检查 + Root权限获取
[3/8] APK安装 → Magisk Manager应用安装
[4/8] 文件传输 → 架构自适应二进制文件上传
[5/8] 权限设置 → 执行权限配置
[6/8] 远程安装 → 调用install_system.sh
[7/8] 结果处理 → 安装摘要显示
[8/8] 用户交互 → 重启确认和清理
```

### 🐧 install_system.sh

**Android Shell系统安装脚本**

**主要职责:**
- 🔧 系统级Magisk组件安装
- ⚙️ 完整运行环境配置
- 🚀 启动脚本和服务创建
- ✅ 安装完整性验证

**执行流程:**
```bash
[1/10] 环境检测 → 架构/API/权限验证
[2/10] 分区挂载 → 多策略智能挂载
[3/10] 目录准备 → 系统目录创建和权限测试
[4/10] 文件安装 → 核心组件复制和链接创建
[5/10] 权限配置 → SELinux上下文和文件权限
[6/10] 策略修补 → sepolicy文件处理
[7/10] 启动配置 → magisk.rc完整脚本创建
[8/10] 环境建立 → 数据目录和工具文件部署
[9/10] 完整性检查 → 关键文件和目录验证
[10/10] 系统还原 → 只读挂载恢复
```

### 🔍 check_magisk_status.bat

**安装状态检查工具**

**检查项目:**
- ✅ Root权限状态
- ✅ 核心二进制文件 (magisk64, magiskpolicy, magiskinit)
- ✅ 符号链接完整性 (magisk, su, resetprop)  
- ✅ 配置文件存在性
- ✅ 启动脚本部署
- ✅ 数据目录结构
- ✅ Manager应用状态
- ✅ 进程运行状况

## 📝 使用指南

### 🎯 标准安装流程

#### 步骤1: 准备工作
1. 确保模拟器已启动并获得Root权限
2. 开启模拟器的USB调试功能
3. 验证ADB连接: `adb devices`

#### 步骤2: 执行安装
```batch
# 双击运行主脚本
install_magisk_to_emulator.bat
```

#### 步骤3: 安装验证
- 脚本会提示重启模拟器，选择 `Y` 立即重启
- 重启完成后运行状态检查:
```batch
check_magisk_status.bat
```

#### 步骤4: 功能测试
- 打开Magisk Manager应用
- 验证Root权限授予功能
- 测试模块安装能力

### 🔧 故障排除

#### 常见问题解决

**1. "未找到ADB设备"**
```bash
解决方案:
- 确保模拟器已完全启动
- 开启开发者选项中的USB调试
- 重启ADB服务: adb kill-server && adb start-server
```

**2. "需要Root权限"**
```bash
解决方案:
- 在模拟器设置中启用Root权限
- 某些模拟器需要安装SuperSU应用
- 测试Root: adb shell su -c "whoami"
```

**3. "系统分区挂载失败"**
```bash
解决方案:
- 检查模拟器是否支持系统分区修改
- 尝试以管理员身份运行脚本
- 验证系统分区剩余空间 (需要20MB+)
```

**4. "Manager应用无法启动"**
```bash
解决方案:
- 确认magiskinit和stub.apk已正确安装
- 检查启动脚本中的Manager提取逻辑
- 重新安装并重启模拟器
```

#### 高级诊断

**检查关键文件:**
```bash
adb shell ls -la /system/xbin/magisk*
adb shell cat /system/xbin/config
adb shell cat /system/etc/init/magisk.rc
```

**查看启动日志:**
```bash
adb shell dmesg | grep magisk
adb logcat | grep Magisk
```

**SELinux状态检查:**
```bash
adb shell getenforce
adb shell ls -Z /system/xbin/magisk*
```

## ⚙️ 技术特性

### 🎯 智能化特性
- **架构自动检测** - 自动适配x86/x86_64架构
- **多重挂载策略** - 确保各种模拟器兼容性
- **容错能力强** - 智能错误处理和恢复机制
- **完整性验证** - 多层级安装状态检查

### 🔒 安全特性
- **权限最小化** - 仅在必要时获取权限
- **备份机制** - SELinux策略自动备份
- **状态恢复** - 安装失败时系统状态还原
- **签名验证** - 使用官方Magisk组件

### 🚀 性能特性
- **并行处理** - 文件传输和权限设置并行执行
- **缓存优化** - 避免重复操作和检查
- **资源节约** - 临时文件自动清理
- **快速启动** - 优化的启动脚本序列

## 📊 兼容性矩阵

| 模拟器品牌 | x86支持 | x86_64支持 | 测试状态 |
|----------|---------|-----------|----------|
| 雷电模拟器 | ✅ | ✅ | 完全兼容 |
| 逍遥模拟器 | ✅ | ✅ | 完全兼容 |
| MuMu模拟器 | ✅ | ✅ | 完全兼容 |
| BlueStacks | ✅ | ✅ | 基本兼容 |
| Nox模拟器 | ✅ | ✅ | 基本兼容 |
| 其他模拟器 | ⚠️ | ⚠️ | 需要测试 |

| Android版本 | API级别 | 支持状态 | 备注 |
|------------|---------|----------|------|
| Android 5.0 | 21 | ✅ 支持 | 最低要求 |
| Android 6.0 | 23 | ✅ 支持 | 完全兼容 |
| Android 7.0 | 24 | ✅ 支持 | 完全兼容 |
| Android 8.0+ | 26+ | ✅ 支持 | 推荐版本 |

## 🔄 版本信息

- **Magisk Delta版本**: 1327b58c-delta (25201)
- **安装模式**: System Mode
- **支持架构**: x86, x86_64
- **脚本版本**: v1.0

## ⚠️ 重要提醒

**🚨 安全提示:**
- 此方法**仅适用于模拟器环境**
- **不建议**在真实设备上使用System Mode
- 安装前建议**备份模拟器快照**
- 某些安全软件可能将此识别为可疑行为

**✅ 安装成功标志:**
- Magisk Manager应用正常启动
- Root权限请求功能正常
- 模块安装和管理可用
- `su`命令响应正确

**🔄 完全卸载方法:**
如需完全移除Magisk，请按顺序执行：
```bash
# 1. 删除系统文件
adb shell rm -rf /system/xbin/magisk*
adb shell rm -f /system/etc/init/magisk.rc

# 2. 清理数据目录（可选）
adb shell rm -rf /data/adb

# 3. 重启模拟器完成卸载
adb reboot
```

## 🎉 结语

这套Magisk-Delta-25.2自动安装系统为Android模拟器用户提供了完整、可靠、易用的Magisk安装解决方案。通过智能化的安装流程和完善的错误处理，让Magisk的强大功能触手可及！

如有问题或建议，请参考故障排除部分或查看详细的使用说明文档。

**祝您使用愉快！** 🚀✨