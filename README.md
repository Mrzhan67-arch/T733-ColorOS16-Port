# T733 ColorOS 16 平板移植（fix53）

面向 **Galaxy Tab S7 FE Wi-Fi / SM-T733（gts7fewifi）** 的 ColorOS 16 线刷安装包（Odin / samloader 使用的 AP 包，内含 super 只读分区镜像），不是 Recovery 卡刷 zip，也不是精简版系统。

当前稳定基线：**fix53**（2026-12-27 整理）。
定位：**日常使用基本可用的适配版本**，仍存在多窗口、相机功能受限及部分系统组件问题，详见 [KNOWN_ISSUES.md](KNOWN_ISSUES.md)。

> **首次安装注意**：本包是只写 `super` 分区的增量线刷包。如果设备当前仍是官方 One UI，**只解锁 Bootloader 不能直接刷入本包**；必须先刷入 T733 LineageOS 24 底包（包含 `boot`、`dtbo`、`vendor_boot`、`vbmeta` 和 Lineage 动态分区布局），确认能正常进入 LineageOS 24 后，再按本文刷入 fix53 AP 包。本项目验证使用的底包文件为 `lineage-24.0-20261209-UNOFFICIAL-gts7fewifi-vanilla.zip`（SHA-256：`0b2359a82cf00dfe95a7f020f6f35af1867c6122f825333e74062cb04787d3a2`）。

> 本项目仅用于个人备份、学习与设备研究，不是 OPPO、三星或高通的官方固件。刷机有风险，请先完整阅读本文并自行备份数据。

---

## 1. 设备与版本信息

| 项目 | 内容 |
|---|---|
| 设备型号 | SM-T733 / gts7fewifi（Tab S7 FE Wi-Fi） |
| 硬件 | 6GB RAM + 128GB ROM，骁龙 778G（SM7325），Adreno 642L |
| 屏幕 | 2560×1600，16:10，60Hz，约 340dpi |
| 系统 | Android 16 / ColorOS 16 移植版 |
| 当前基线 | fix53 |
| 前置条件 | Bootloader 已解锁；已刷入 T733 LineageOS 24 底包（或兼容的 ColorOS 16 移植底包），`boot` / `dtbo` / `vendor_boot` / `vbmeta` 启动链已匹配 |
| Root/Magisk | 不需要；本项目未包含 Magisk |

### 镜像包信息

- 文件名：`T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5`
- 大小：4,649,533,520 字节（约 4.65 GB）
- SHA-256：`86de254e125faaf27e318b6db4005d87e8677b71947f96c77718d8d97abb6745`
- 包内唯一文件：`super.img.lz4`
- 分区范围：`system`（含 `system_ext`、`my_product`）、`product`、`vendor`、`odm`
- 不包含：`boot`、`dtbo`、`vbmeta`、`userdata`、`metadata`、`cache`、`efs`、`modem` 和 bootloader

> 因为 GitHub Release 单文件上限为 2 GiB，发布包拆成 3 个分卷，下载后按第 3 节拼接即可。

---

## 2. 移植原理与内容说明

### 2.1 这是哪种移植

这不是从源码编译的 ColorOS，也不是通用 GSI 或直接套用其他机型的完整固件，而是“ColorOS 系统层 + T733 硬件层”的底层缝合式移植（hybrid graft）：

- **硬件与启动层保留 T733 LineageOS 24**：继续使用 T733 的 LineageOS 24 启动链（`boot`、`dtbo`、`vbmeta`、`vendor_boot` 和 5.4.305 内核），以及 T733 / LineageOS 24 的 `vendor`、`odm` 硬件驱动栈；不是原厂 One UI 的启动链。
- **系统与应用层来自 ColorOS 16**：取 OPPO Pad 3 Pro（OPD2401）ColorOS 16.0.5.1201(CN01) 的 `system`、`system_ext`、`product`、`my_product`，把 `system_ext` 和 `my_product` 合并进 T733 的 `system` 分区，把产品组件放进 T733 的 `product` 分区；不混入 `my_stock`、`my_region`、`my_manifest` 等与当前适配无关的分区。
- **中间做兼容缝合**：给 ColorOS 的框架清单和兼容矩阵补入 T733 内核 5.4 的声明，对齐 VINTF 与 SELinux 策略、文件上下文和标签，补 priv-app 权限白名单、LatinIME 和 WebView 落位，修正 2560×1600、60Hz、SM7325、6GB 内存等硬件属性，并移除与 T733 不兼容的 OPPO NAND swap 等逻辑。
- **重新打包回 T733 布局**：把 `system` 用 EROFS+LZ4 重建、`product` 用 ext4 重建，写回 T733 原有 `super` 动态分区布局；`vendor`、`odm` 保持 T733 / LineageOS 24 基线不变，最终封装成只含 `super.img.lz4` 的三星 AP 包。
- **叠加适配补丁**：当前 fix53 在系统层再叠加圆角、电量、音量等 overlay、权限白名单和少量 framework/JNI 补丁，用于修正移植后与 T733 屏幕、分区和 OPPO 框架不一致的行为。

这样做的好处是保留 T733 的硬件驱动和启动链，不需要为 ColorOS 重写驱动；代价是 ColorOS 框架与三星/高通 HAL 之间存在接口、SELinux、权限和功能语义差异，必须逐个服务、逐个应用补缝，因此仍会有圆角动画、小窗、相机专业模式、部分组件入口等残留问题（见第 7 节和 [KNOWN_ISSUES.md](KNOWN_ISSUES.md)）。

### 2.2 内容说明

本镜像包只包含只读系统分区。预装应用只保留 OPPO 官方应用、AOSP/Google 系统组件和移植所需的 Lineage 系统组件。

---

## 3. 下载与校验

从本仓库的 **Releases → fix53** 下载以下 3 个文件：

```text
T733_fix53_AP.tar.md5.partaa
T733_fix53_AP.tar.md5.partab
T733_fix53_AP.tar.md5.partac
```

### Windows 拼接（PowerShell 或 CMD）

把三个分卷放在同一目录，然后执行：

```cmd
copy /b T733_fix53_AP.tar.md5.partaa + T733_fix53_AP.tar.md5.partab + T733_fix53_AP.tar.md5.partac T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5
```

也可以直接运行仓库内脚本：

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\verify_and_join.ps1
```

### Linux / macOS

```bash
cat T733_fix53_AP.tar.md5.partaa \
    T733_fix53_AP.tar.md5.partab \
    T733_fix53_AP.tar.md5.partac \
    > T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5
sha256sum T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5
```

或：

```bash
bash ./tools/verify_and_join.sh
```

### 校验值

拼接后文件大小应为 **4,649,533,520 字节**，SHA-256 必须为：

```text
86de254e125faaf27e318b6db4005d87e8677b71947f96c77718d8d97abb6745
```

Windows 可用：

```powershell
Get-FileHash .\T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5 -Algorithm SHA256
```

**校验不通过不要刷机。**

---

## 4. 简单使用方法（Odin 图形界面）

适合平时用 Windows 刷机的用户。本包是线刷包：在 Download 模式通过 Odin 写入 AP 槽，不是在 Recovery 里卡刷 zip。

### 4.1 准备

1. 电量建议 50% 以上，使用可传数据的 USB 线。
2. 备份照片、文档、聊天记录等重要数据。
3. Windows 安装 Samsung USB Driver 和 Odin3。
4. 确认设备是 **SM-T733 Wi-Fi 版**，Bootloader 已解锁，且已刷入 T733 LineageOS 24 底包（或兼容的 ColorOS 16 移植底包）。如果当前仍是官方 One UI，只解锁 Bootloader 不够，需要先完成 T733 LineageOS 24 底包刷入并确认能正常开机，再继续刷本包。
5. 确认已拼接出完整的 `.tar.md5` 文件并通过 SHA-256 校验。

### 4.2 进入 Download 模式

- 设备关机后，按住 **音量下 + 电源键** 并连接 USB；出现警告界面后按 **音量上** 继续。
- 如果系统可正常开机，也可以执行 `adb reboot download`。

### 4.3 用 Odin 刷入

1. 打开 Odin3，确认左上角 `ID:COM` 出现设备连接标识。
2. 只把 `T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5` 放进 **AP** 槽。
3. **不要**加载 BL、CP、CSC 或 HOME_CSC。
4. 保持默认选项：`Auto Reboot`、`F. Reset Time`；**不要**勾选 `Re-Partition`、`Nand Erase`、`Clear EFS`。
5. 点击 **Start**，等待显示 `PASS!`。
6. 设备会自动重启。首次开机可能较慢，请耐心等待 5–10 分钟。

### 4.4 注意事项

- 只支持 SM-T733 Wi-Fi；不要在 SM-T735、SM-T738 或其他平板上刷。
- 这不是从原厂 One UI 直接转 ColorOS 的完整包，只包含 `super` 分区，不含 `boot`、`dtbo`、`vendor_boot`、`vbmeta`；只解锁 Bootloader 后直接刷入本包不能保证开机，必须先具备兼容的 T733 LineageOS 24 启动链。
- 只刷 AP/super，不清 userdata。但如果底包版本差异过大导致无法开机，可能需要在 Recovery 中格式化 data（会丢失全部数据）。
- 刷机中断电、线材接触不良或刷错分区都可能导致无法开机。

---

## 5. 专业用户使用方法（samloader 命令行）

适合已经熟悉三星 Download 模式、ADB 和命令行的用户。以下命令与制作 fix53 时使用的流程一致。

开始前确认设备已刷入 T733 LineageOS 24 底包（或兼容的 ColorOS 16 移植底包）并确认能正常开机，且 Bootloader 已解锁；从官方 One UI 仅解锁 Bootloader 后直接刷本包不在适用范围内。

### 5.1 进入 Download 模式

设备正常开机且 ADB 可用时：

```bash
adb reboot download
```

或关机后按住 **音量下 + 电源键** 插入 USB，再按 **音量上** 进入 Download。

### 5.2 检测设备

```bash
samloader detect --usb-backend vcom
```

看到设备已检测到后继续。

### 5.3 只刷 AP/super

```bash
samloader flash --verbose --usb-backend vcom -a T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5
```

说明：

- `-a` 只提交 AP（super）包；**不要**额外刷 BL/CP/CSC，不要清数据分区。
- 确保 samloader 以退出码 0 结束并自动重启设备。
- Windows 需要正确的 USB 驱动；Linux 需要相应的 USB 权限。
- 刷机过程中不要拔出 USB 或让电脑休眠。

### 5.4 刷后只读检查

开机后可执行：

```bash
adb shell getprop sys.boot_completed
adb shell getprop ro.product.device
adb shell getprop ro.build.version.release
adb shell getenforce
```

正常情况下应能看到 `sys.boot_completed=1`、`ro.product.device=gts7fewifi` 和 `Enforcing`。

---

## 6. 回滚方法

1. 保留刷机前的可开机 AP 包（必须是同一设备可用版本）。
2. 重新进入 Download 模式，在 Odin 中只加载旧 AP 到 AP 槽，或在命令行执行：

```bash
samloader flash --verbose --usb-backend vcom -a <旧版可用AP包.tar.md5>
```

3. 如果系统无法进入 Download 或反复重启，请使用原厂完整固件按 SM-T733 对应版本恢复；不要在未确认机型的情况下刷入其他设备固件，也不要重新锁定 Bootloader。

---

## 7. 已知问题

完整问题列表、影响范围及规避方式见 [KNOWN_ISSUES.md](KNOWN_ISSUES.md)。主要问题摘要如下：

- **多窗口与分屏**：小窗圆角仅完成计算器样本验证；全屏切换至浮窗时存在黑帧、重影、位置偏移及横屏应用跳变为竖屏小窗的现象；全屏与分屏切换时存在圆角三段跳变，分屏恢复全屏时先显示大圆角再刷新为适配值；三窗拖动分隔条可能触发 `com.oplus.pscanvas` 空指针异常；小窗吸边最小化图标闪烁且恢复存在数秒延迟；分屏双应用推荐面板缺失。
- **相机**：OPPO 官方相机仅提供最基本的拍照、录像和自拍功能；内置滤镜不可用，其他官方增强拍摄功能未适配；原生专业模式不可用；前置摄像头录像模式下点击景深功能（“f”按钮）可能导致相机闪退。基础后置拍照、前置拍照、自拍、1080p 录像、录像保存、缩略图刷新及快速切换摄像头可用。
- **系统组件**：智能侧边栏组件已包含但完整功能未完成验收；潮汐引擎入口缺失或无法打开；O1 超感画质引擎未实现；充电异常提示可能误报；关机充电动画未完成实机验证；Audiox 与杜比 Atmos 不可用；锁屏约 10 秒超时、实体电源键耗时及自动旋转流程待复核。
- **小布助手**：登录及对话功能可用；界面显示存在轻微异常。
- **第三方应用兼容性**：部分应用可能出现启动黑屏、进程阻塞、平板布局分支或登录状态保持异常；暂无通用系统级修复方案。
- **软件商店**：Today 风格改造未合入当前镜像；自动更新未彻底关闭；广告、福利推广及低质量推荐未屏蔽。
- **其他**：通知铃声预览存在残余后台等待日志；电池容量显示已修正，其余电池字段与充电策略暂缓；开机日志存在 `minidumpreader` 等残余异常记录；键盘盒盖不息屏行为按约定保留。

---

## 8. 仓库文件说明

```text
README.md                      本说明
KNOWN_ISSUES.md                当前已知问题与验证边界
tools/verify_and_join.ps1      Windows 分卷拼接与 SHA-256 校验脚本
tools/verify_and_join.sh       Linux/macOS 分卷拼接与 SHA-256 校验脚本
```

镜像本体通过 GitHub Releases 发布，不提交到普通 Git 历史中。

---

## 9. 版权与免责声明

- ColorOS、OPPO 应用及其相关组件的版权归 OPPO 及其关联方所有；Samsung、Qualcomm 等组件版权归各自权利人所有。
- 本仓库仅用于个人设备备份、兼容性研究和学习交流，**禁止商业使用**。
- 如权利人认为内容不宜公开，请联系仓库维护者删除。
- 刷机属于高风险操作，可能导致数据丢失、无法开机或保修失效；使用本包即表示你理解并自行承担风险。