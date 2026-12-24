# Dynabook X40-J Hackintosh-EFI

<img width="800" height="599" alt="image" src="https://github.com/user-attachments/assets/5f766ad6-b870-46d7-a481-8fbfa91ea2e6" />

<img width="800" height="599" alt="image" src="https://github.com/user-attachments/assets/c8f87fd8-a942-4500-b703-6f2e9260b45a" />

<img width="800" height="600" alt="image" src="https://github.com/user-attachments/assets/b968a695-dfef-47a8-aaf2-babb3a1b8a03" />


Dynabook X40-J（11 代 Tiger Lake）黑苹果 EFI，支持 macOS Tahoe（26.7+），重点优化 Tiger Lake 核显稳定性，并整理 S0ix、蓝牙、音频、摄像头、触控板、亮度、HDMI 等驱动配置。

> 配置中的 SMBIOS 已脱敏为占位符，使用前请按[第 6 节](#6-使用说明)生成并替换。所有第三方驱动的许可证与来源索引见 [`EFI/ThirdPartyLicenses/README.md`](EFI/ThirdPartyLicenses/README.md)。

## 1. 最低系统要求

| 系统 | 版本 |
|------|------|
| macOS Tahoe | 26.7 或更新 |
| macOS Sequoia | 15.x（仅保留条件驱动条目，未在本机验证） |

- Tahoe：WhateverXe 要求 26.7+。本机已在 **macOS 26.7.4（25G429，Darwin 25.6.0）** 验证。
- Sequoia：`ForbiddenItlwm-Sequoia` 已按内核 24.2–24.99 条件启用；`BTLEAdvFixup-Sequoia` 默认禁用，在 Sequoia 上使用时需启用它并停用 Tahoe 版。
- 引导：直接使用仓库内随附的 `OpenCore.efi`、`Drivers` 与 `config.plist`，不要单独替换 OpenCore 版本。

## 2. 机型信息

| 项目 | 值 |
|------|-----|
| 机器 | Dynabook X40-J（11 代 Tiger Lake U 笔记本） |
| CPU | Intel Core i7-1185G7（4C8T） |
| 核显 | Intel Iris Xe Graphics 96EU（`0x9A49`），WhateverXe 0.9.0 + Lilu 1.7.2 |
| 内存 | 32 GB |
| 无线 | Intel Wi-Fi 6 + 蓝牙 |
| 音频 | AppleALC 1.9.8（`alcid=11`）+ SimpleHDA 1.0.3 + TGLDmic 0.5.0 |
| SMBIOS | MacBookPro16,2 |
| 系统 | macOS 26.7.4（Tahoe，25G429） |

不适配其他机型的部分（SSDT / USB 定制表 / WEX 参数）请按需自行调整。仓库内 `SSDT-G83-*.aml` 等文件名与部分配置注释为历史命名，本机实际为 Dynabook X40-J，相关 ACPI 与 USB 映射已在 X40-J 上验证通过。

## 3. 正常功能

| 功能 | 状态 | 说明 |
|------|------|------|
| Wi-Fi | ✅ | ForbiddenItlwm-Tahoe 0.8.0-alpha.1（含 macOS 26.7.4 25G429 校验）/ ForbiddenItlwm-Sequoia 0.7.0（按内核版本条件加载）。 |
| 蓝牙 | ✅ | IntelBluetoothFirmware 2.5.4 + BlueToolFixup 2.7.3 + BTLEAdvFixup-Tahoe 0.9.14（`-btleadv`）；修复连接蓝牙键盘导致系统蓝牙开关关闭的问题。 |
| AirDrop | ✅ | ForbiddenItlwm-Tahoe 0.8.0-alpha.1（支持 25G429）+ BTLEAdvFixup-Tahoe 0.9.14 + `-btleadv`；重启后已确认 `awdl0` 存在、`ItlwmAWDLBuildCheck = verified`、`ItlwmAWDLMiState = on`，隔空投送可用。此前 0.7.0 因 `25G429` 未在内置校验列表而显示 `blocked: unverified macOS build`。 |
| USB | ✅ | USBToolBox 1.2.0 + UTBMap 1.1 定制端口表。 |
| 睡眠 / 唤醒 | ✅ | S0ixStandby 0.10.11 + `SSDT-DEEPIDLE.aml` + `SSDT-G83-PWRWAKE.aml`（电源键 EC GPE 唤醒）+ pmset；本机已验证短时/中午睡眠正常唤醒，长时间待机耗电未复测。 |
| 内屏（息屏）唤醒 | ✅ | 已验证熄屏/睡眠恢复；长时间熄屏场景待复测。 |
| 内屏亮度 | ✅ | `SSDT-PNLF-XSPNLF.aml` + `-wex-blfix`。 |
| `Fn` 亮度快捷键 | ✅ | BrightnessKeys 1.0.3。 |
| 声卡（扬声器 / 耳机） | ✅ | AppleALC 1.9.8（`alcid=11`）+ SimpleHDA 1.0.3 + `HDAS → HDEF`。 |
| 内置麦克风 | ✅ | TGLDmic 0.5.0（`-tgldmic`）；本机已安装 `/Library/Audio/Plug-Ins/HAL/TGLDmic.driver` 0.5.0。 |
| 触控板 / 键盘 | ✅ | VoodooI2C 2.9.1 + VoodooI2CHID + VoodooGPIO + VoodooPS2Controller；配合 `SSDT-I2C0ADR.aml` 与 TPD0 补丁。 |
| 电池状态 | ✅ | SMCBatteryManager 1.3.8。 |
| GPU 加速（Metal） | ✅ | WhateverXe 0.9.0（`feat/tgl-stampfix`）+ `-wex-tgl-no-posh -wex-tgl-gpurec -wex-tgl-stampfix`；冷启动微信 Metal shader 编译不再 hang / panic。 |
| H.264 / HEVC 硬解 | ⚠️ | 随核显驱动启用，未单独复测。 |
| 外接 HDMI | ⚠️ | 已启用 `-wex-hdmi-clock600`、`-wex-hdmi-scdc-write`；未单独复测 4K@60Hz。 |
| 外接 Type-C 显示器（DP Alt Mode） | ✅ | 已修复开机前已连接 Type-C 显示器时冷启动后保持黑屏、需断开重启后再连接才显示的问题；冷启动直连外接显示已实测。 |
| 内置摄像头 | ✅ | 随 USB 定制映射启用，本机已验证摄像头可用。 |
| 外接 Type-C 扩展坞视频 | ⚠️ | 扩展坞其他接口未单独验证。 |
| TF（microSD）卡槽 | ⏸ 默认关闭 | RealtekCardReader 0.9.8 / Friend 1.0.5 已保留但禁用，避免影响 S0ix 稳定性。 |

## 4. 已知问题

| 问题 | 现状 / 处理 |
|------|------------|
| GPU hang / WindowServer watchdog panic | 已通过 WhateverXe 0.9.0 `feat/tgl-stampfix` 与 `-wex-tgl-no-posh`、`-wex-tgl-gpurec`、`-wex-tgl-stampfix` 解决微信冷启动 Metal 编译场景，并加入 TGL CSB12 同提交重复事件恢复逻辑，避免重复 completion 在无匹配队列时触发内核 panic；其他高负载场景继续观察。 |
| 长时间睡眠耗电 / 异常唤醒 | 本机短时睡眠与唤醒正常；整夜待机与耗电未复测。已启用 `SSDT-G83-PWRWAKE.aml` 为 `\_SB.PWRB` 补充 EC GPE `0x6E` 的 `_PRW`，若遇无法唤醒优先短按电源键。 |
| 关机偶发 `shutdown_stall_*.shutdownStall` | 属于用户态守护进程退出慢触发的 1 秒采样报告，非 kernel panic；新会话可正常启动。 |
| 部分驱动默认关闭 | Realtek 读卡器、VoodooSMBus、VoodooRMI、DeepIdleInputWake、IntelBTPatcher 默认关闭，按需启用并自行测试。 |
| macOS 15 Sequoia | 条件驱动条目保留但未本机验证；使用前按第 1 节调整 BTLEAdvFixup。 |
| 签名与系统组件 | WhateverXe 为自定义编译版本；请保持 AMFIAnchor / AMFIAnchorInjector 启用与 `SecureBootModel=Disabled`，并确保系统内已安装 WhateverXe-Graphics 0.4.6 运行组件（本机已安装 `org.b00t0x.WhateverXe.Common` / `org.b00t0x.WhateverXe.Tahoe` 0.4.6）。不要手动修改 `/Library/Extensions` 或系统卷里的已签名 kext。 |
| 其他 X40-J 批次 / BIOS | 仅在本机验证；不同批次、BIOS 版本或系统版本可能需要调整 ACPI / 驱动。 |

## 5. WEX（WhateverXe）改进点

本版使用 WhateverXe 0.9.0 自定义构建（基于 `lppsuixn/WhateverXe` `feat/tgl-stampfix` 提交 `1b928879ed56f455b32dff9ba2f6c7d8eceb0321`，含 Type-C 冷启动训练租约修复与 TGL CSB12 同提交重复事件恢复，二进制 SHA-256 `d0231c79dc32bace553c367d9e2111e9e35a85c15824757e1c384bb65a9d1b3c`）。驱动改进与显示修正如下：

| 解决的问题 | 启动参数 |
|-----------|---------|
| 微信 / Metal shader 编译时 TGL 核显 hang，孤儿 stamp 引发 `GPURestartSkipped` 活锁并最终 WindowServer watchdog panic | `-wex-tgl-no-posh`、`-wex-tgl-gpurec`、`-wex-tgl-stampfix` |
| 睡眠唤醒后 CSB12 状态不同步 | `-wex-tgl-s0-csb-resync` |
| TGL CSB12 同提交重复 completion（同 context/counter、`newQueue=0`）触发调度器内核 panic | 无需新增启动参数；active bank 两个 work item 的 context ID 匹配时走原生 ElementSwitch，否则作为过期完成忽略 |
| 原生 HDMI 的 4K@60Hz 模式无法选择或周期性黑闪 | `-wex-hdmi-clock600` 与 `-wex-hdmi-scdc-write` 一起启用 |
| 驱动接管时因异常显示时钟导致内屏黑屏 | `-wex-cdclk-sanitize` |
| 开机亮度偏低 | `-wex-blfix` |
| 显示休眠 DC6 相关异常 | `-nodisplaysleepDC6` |
| 开机前已连接 Type-C 显示器时冷启动后保持黑屏，需断开重启后再连接才显示 | 无需新增启动参数；修复训练租约对固件遗留 DDI 时钟选择器的误判 |

本机 `ioreg` 验证状态：

- `TGLNoPOSHReady = Yes`，`TGLNoPOSHLive` 计数随运行增长
- `TGLGpuRecReady = Yes`、`TGLStampFixReady = Yes`、`TGLGpuRecWithPOSH = No`（启用 `-wex-tgl-no-posh` 后的预期值）
- `TGLGpuRecLive` revision 2，flags 为 `3`（Registers + Stamps）
- `TGLRecoverySinglePassReady = Yes`、`TGLRecoverySinglePassRequested = Yes`、`TGLResetDomainPollReady = Yes`，`TGLRecoveryLive` 全 0
- 冷启动微信并集中编译 Metal shader 后，内核日志无 `Signaling hardware error`、`GPURestartSkipped`、`no channel associated`、`display ... has become stuck`，无新增 panic
- 加载 CSB12 重复事件恢复候选（`d0231c79…`）后：`TGLGpuRecLive` 无 GPU reset，`TGLCSB12Live` 已就绪引擎 `error = 0`；该恢复路径本身仍待后续硬件触发回归

## 6. 使用说明

1. 挂载 EFI 分区（例如 `diskutil mount diskXs1`），把本仓库的 `EFI` 覆盖过去（机器自带的 Windows 引导目录可保留不动）。
2. BIOS 设置：关闭 **Secure Boot** 即可启动，其他项保持默认。
3. **三码替换（必做一次）**。发布版中 `PlatformInfo → Generic` 已替换为以下占位符：

   | 字段 | 占位符 |
   |------|--------|
   | `SystemSerialNumber` | `C02XXXXXXXXX` |
   | `MLB` | `C02XXXXXXXXXXXXXX` |
   | `SystemUUID` | `12345678-1234-4321-8765-1234567890AB` |
   | `ROM` | `112233445566`（6 字节） |

   首次安装可用 [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) 选择 `MacBookPro16,2` 生成三码并替换；`ROM` 通常取本机无线网卡 MAC 或随机 6 字节值。不要使用占位符登录 Apple ID / iCloud。
4. **安装核显运行组件（必装）**：进入 macOS 后，安装配套的 [WhateverXe-Graphics-0.4.6.pkg](https://github.com/b00t0x/WhateverXe-Graphics/releases/download/v0.4.6/WhateverXe-Graphics-0.4.6.pkg) 并重启（本机已安装 0.4.6）。EFI 已包含 AMFIAnchor 与 Injector，请保持启用，不要混入旧 AMFIPass Mod。
5. **内置麦克风组件**：EFI 已包含 `TGLDmic.kext`（0.5.0），系统侧需存在 `/Library/Audio/Plug-Ins/HAL/TGLDmic.driver`（本机已存在 0.5.0）。若新系统未出现 `Internal Microphone (TGLDmic)`，请安装对应的 TGLDmic HAL 包后重启。
6. **睡眠与 `pmset` 建议**：本 EFI 的睡眠/唤醒参数已写在 `config.plist` 的 `NVRAM → Add → boot-args`，无需重复添加。若之前按旧版说明关闭过睡眠，先恢复 `sudo pmset -a disablesleep 0`，再按需执行：

   ```bash
   sudo pmset -a hibernatemode 0 standby 0 powernap 0 tcpkeepalive 0 proximityxwake 0 womp 0
   sudo pmset -b sleep 10
   ```

7. 重启后按[第 13 节](#13-验证与排查)检查 GPU 补丁、睡眠与内核日志。

## 7. 关联项目

| 项目 | 说明 |
|------|------|
| [WhateverXe](https://github.com/b00t0x/WhateverXe) | 核显驱动上游（BSD-3-Clause） |
| [lppsuixn/WhateverXe `feat/tgl-stampfix`](https://github.com/lppsuixn/WhateverXe/tree/feat/tgl-stampfix) | 本仓库使用的自定义构建分支（提交 `1b92887`） |
| [AMFIAnchor](https://github.com/b00t0x/AMFIAnchor) | 核显组件签名信任锚（0.1.2 + Injector 1.0.0） |
| [WhateverXe Graphics](https://github.com/b00t0x/WhateverXe-Graphics) | 核显系统运行组件 0.4.6（首次进系统必装，见使用说明） |

其他随 EFI 分发的第三方驱动版权归各自作者，其许可证与来源索引见 [`EFI/ThirdPartyLicenses/README.md`](EFI/ThirdPartyLicenses/README.md) 及各 kext 内附带的许可证文件。

## 8. 版本与更新

- 当前版本：2026-12-23，分支 `main`。
- TGL CSB12 重复事件恢复：新增同提交重复 completion 的窄范围恢复，匹配 active bank 双 work item context 时走原生 ElementSwitch，否则作为过期完成忽略，避免原 fail-stop 内核 panic；更新 WhateverXe 二进制（SHA-256 `d0231c79dc32bace553c367d9e2111e9e35a85c15824757e1c384bb65a9d1b3c`）。重启加载后已确认 `TGLGpuRecLive` 无 reset、`TGLCSB12Live` error = 0，重复事件场景待后续硬件回归。
- Type-C 冷启动修复：修复开机前已连接 Type-C 显示器（DP Alt Mode）时冷启动后保持黑屏、需断开重启后再连接才显示的问题；更新 WhateverXe 二进制（SHA-256 `95d4ef2b427ec8cd182e1af87aba9499120df887556063053f12dc70a8ae4a89`），已通过冷启动直连外接显示实测。
- 摄像头验证：内置摄像头随 USB 定制映射启用，本机已验证可用。
- 2026-12-21 初始公开版；AirDrop 修复：ForbiddenItlwm-Tahoe 升级至 0.8.0-alpha.1（内置 macOS 26.7.4 `25G429` AWDL 校验；此前 0.7.0 会以 `blocked: unverified macOS build` 拦截 AWDL），BTLEAdvFixup-Tahoe 0.9.14 与 `-btleadv` 保持不变。重启后已验证：`awdl0` 存在、`ItlwmAWDLBuildCheck = verified`、`ItlwmAWDLMiState = on`、`BTLEAdvHookRouted = 1`、`BTLEAdvVerifyHook = 1`、`BTLEAdvPatchedPages = 8`，隔空投送可用。
- 验证状态：macOS 26.7.4（25G429）冷启动微信 Metal shader 编译测试通过，无 GPU hang / panic。
- 变更记录见 git 提交历史；发布 Releases 时建议附打包好的 EFI zip 与 SHA-256 校验文件。

## 9. 驱动支持列表

配置状态以当前 `EFI/OC/config.plist` 为准；“未加载”表示文件存在但未在 `Kernel → Add` 中启用。

### 核心 / 图形 / SMC

| 驱动 | 版本 | 状态 | 作用 / 说明 |
|------|------|------|------------|
| Lilu | 1.7.2 | 启用 | 内核补丁基础库 |
| AMFIAnchor | 0.1.2 | 启用（20.0–25.99） | 为 WEX 签名组件提供 AMFI/CoreTrust 信任锚 |
| AMFIAnchorInjector | 1.0.0 | 启用（20.0–25.99） | 注入 WEX 签名 CA 的公钥 SPKI/SKID 信任锚配置 |
| WhateverXe | 0.9.0（`feat/tgl-stampfix` 自编译） | 启用 | Tiger Lake 核显驱动与稳定性补丁 |
| VirtualSMC | 1.3.8 | 启用 | SMC 模拟 |
| SMCProcessor | 1.3.8 | 启用 | CPU 温度/功耗传感器 |
| SMCSuperIO | 1.3.8 | 启用 | 风扇/IO 传感器 |
| SMCBatteryManager | 1.3.8 | 启用 | 电池电量与电源状态 |
| SMCLightSensor | 1.3.8 | 未加载 | 环境光传感器（文件保留） |

### 音频

| 驱动 | 版本 | 状态 | 作用 / 说明 |
|------|------|------|------------|
| AppleALC | 1.9.8 | 启用 | 声卡布局 `alcid=11` |
| SimpleHDA | 1.0.3 | 启用（25.0+） | HDA 音频辅助驱动（laobamac），配合 AppleALC 使用 |
| TGLDmic | 0.5.0 | 启用（19.0+） | Tiger Lake 数字麦克风（`-tgldmic`） |

### 输入 / 触控板 / 亮度

| 驱动 | 版本 | 状态 | 作用 / 说明 |
|------|------|------|------------|
| VoodooI2C | 2.9.1 | 启用 | I2C 总线驱动 |
| VoodooI2CHID | 1.0 | 启用 | I2C HID 触控板/触摸屏 |
| VoodooI2CServices | 1.0 | 启用 | VoodooI2C 辅助服务 |
| VoodooGPIO | 1.1 | 启用 | GPIO 驱动 |
| VoodooInput | 1.1.7 | 启用 | 多点触控输入抽象 |
| VoodooPS2Controller | 2.3.8 | 启用 | PS/2 键盘、鼠标、Trackpad（含插件） |
| BrightnessKeys | 1.0.3 | 启用 | 亮度快捷键 |
| VoodooSMBus | 3.0 | 禁用 | SMBus 触控板方案（本机未使用） |
| VoodooRMI | 1.4.3 | 禁用 | Synaptics RMI 触控板方案（含 PlugIns，未使用） |

### 无线 / 蓝牙 / 网络

| 驱动 | 版本 | 状态 | 作用 / 说明 |
|------|------|------|------------|
| ForbiddenItlwm-Tahoe | 0.8.0-alpha.1 | 启用（25.0–25.99） | macOS 26 Tahoe Intel Wi-Fi 与 AirDrop/AWDL（含 25G429） |
| ForbiddenItlwm-Sequoia | 0.7.0 | 启用（24.2–24.99） | macOS 15 Sequoia Intel Wi-Fi |
| IntelBluetoothFirmware | 2.5.4 | 启用 | Intel 蓝牙固件加载 |
| BlueToolFixup | 2.7.3 | 启用（21.0+） | 蓝牙工具链修复 |
| BTLEAdvFixup-Tahoe | 0.9.14 | 启用（25.0–25.99） | Tahoe 蓝牙连接/广播修复（`-btleadv`，二进制与 ForbiddenItlwm 0.8.0-alpha.1 发布包一致） |
| BTLEAdvFixup-Sequoia | 0.9.13 | 禁用（24.2–24.99） | Sequoia 对应版本（文件保留；在 Sequoia 上请改用此版本） |
| IntelBTPatcher | 2.5.4 | 禁用 | 蓝牙补丁（当前方案未启用） |

### USB / 电源 / 读卡器

| 驱动 | 版本 | 状态 | 作用 / 说明 |
|------|------|------|------------|
| USBToolBox | 1.2.0 | 启用 | USB 端口映射基础 |
| UTBMap | 1.1 | 启用 | 本机 USB 端口映射（plist-only） |
| S0ixStandby | 0.10.11 | 启用 | S0ix 待机支持 |
| DeepIdleInputWake | 1.1.1 | 禁用 | 深度空闲输入唤醒扩展（文件保留） |
| RealtekCardReader | 0.9.8 | 禁用 | Realtek 读卡器（S0ix 稳定性考虑关闭） |
| RealtekCardReaderFriend | 1.0.5 | 禁用 | 读卡器配套（同步关闭） |

## 10. 启动参数（`boot-args`）逐项说明

当前 `NVRAM → Add → 7C436110-AB2A-4BBB-A880-FE41995C9F82 → boot-args`：

```text
-allow3d -disablegfxfirmware -igfxdvmt -vi2c-force-polling alcid=11 -wex-cdclk-sanitize -wex-blfix -tgldmic -itlwmlidwake keepsyms=1 -btleadv -wex-hdmi-clock600 -wex-hdmi-scdc-write -s0ixacnortc -s0ixd3 -s0ixishpm s0ixishdelay=240 -s0ixhdapm s0ixhdapg=0 -s0ixpwrbtnwake -s0ixecfilter s0ixecignore=11, -s0ixrtsxpm -s0ixtpmidle -nodisplaysleepDC6 -wex-tgl-s0-csb-resync -wex-tgl-no-posh -wex-tgl-gpurec -wex-tgl-stampfix
```

| 参数 | 说明 |
|------|------|
| `-allow3d` | 允许核显 3D/Metal 加速路径 |
| `-disablegfxfirmware` | 禁用核显固件加载（Intel 核显必需） |
| `-igfxdvmt` | 核显 DVMT 相关修复 |
| `-vi2c-force-polling` | VoodooI2C 强制轮询 |
| `alcid=11` | AppleALC 音频布局 ID 11 |
| `-wex-cdclk-sanitize` | WhateverXe 显示时钟清理 |
| `-wex-blfix` | 背光相关修复 |
| `-tgldmic` | 启用 TGLDmic 数字麦克风 |
| `-itlwmlidwake` | Intel Wi-Fi 合盖唤醒相关 |
| `keepsyms=1` | panic 时保留内核符号便于分析 |
| `-btleadv` | 启用 BTLEAdvFixup（AirDrop 蓝牙 LE 广播补丁；ForbiddenItlwm-Tahoe 0.8.0-alpha.1 已内置 25G429 校验，无需再添加 `-itlawdlanybuild`） |
| `-wex-hdmi-clock600` | HDMI 时钟 600MHz 修复 |
| `-wex-hdmi-scdc-write` | HDMI SCDC 写入修复 |
| `-s0ixacnortc` | S0ixStandby：ACPI/RTC 相关处理 |
| `-s0ixd3` | S0ixStandby：允许 D3 状态 |
| `-s0ixishpm` | S0ixStandby：ISH 电源管理 |
| `s0ixishdelay=240` | S0ixStandby：ISH 延迟（240） |
| `-s0ixhdapm` | S0ixStandby：HDA 电源管理 |
| `s0ixhdapg=0` | S0ixStandby：HDA PG 参数 |
| `-s0ixpwrbtnwake` | S0ixStandby：电源键唤醒 |
| `-s0ixecfilter` | S0ixStandby：EC 事件过滤 |
| `s0ixecignore=11,` | S0ixStandby：忽略 EC 事件 11 |
| `-s0ixrtsxpm` | S0ixStandby：RTSX 读卡器电源管理 |
| `-s0ixtpmidle` | S0ixStandby：TPM 空闲 |
| `-nodisplaysleepDC6` | 显示休眠 DC6 相关修复 |
| `-wex-tgl-s0-csb-resync` | TGL CSB12 唤醒重同步 |
| `-wex-tgl-no-posh` | 禁用 POSH 标志与 LRC 寄存器清理 |
| `-wex-tgl-gpurec` | TGL reset-domain GPU 恢复 |
| `-wex-tgl-stampfix` | 孤儿 stamp 修复（防止 WindowServer watchdog） |

> 未启用的可选参数：`-wex-tgl-gpurec-halt`、`-wex-mtl-poshfix`（默认不启用，遇到特定场景再按需评估）。

## 11. ACPI 与 OpenCore 关键配置

### 启用的 SSDT

| 文件 | 作用 |
|------|------|
| `SSDT-PLUG-DRTNIA.aml` | CPU 电源管理（XCPM） |
| `SSDT-EC-USBX-Laptop.aml` | EC 与 USBX 电源属性 |
| `SSDT-I2C0ADR.aml` | 为 VoodooI2C 补充 `I2C0` 的 `_ADR` |
| `SSDT-PNLF-XSPNLF.aml` | 内置背光 PNLF（`APP0002`，`UID=0x13`） |
| `SSDT-DEEPIDLE.aml` | 启用 Deep Idle 以配合 S0ixStandby |
| `SSDT-G83-PWRWAKE.aml` | 为 `\_SB.PWRB` 补充 `_PRW`（EC GPE `0x6E`），使电源键可唤醒 Deep Idle（历史命名沿用 G83） |

### 保留但禁用的 SSDT 与 ACPI Patch

- `SSDT-PNLF-TGL.aml`（备用 PNLF）、`SSDT-G83-Brightness.aml`（历史命名的亮度热键方案）、`SSDT-G83-RPWAKE.aml` 均保留在目录中但默认禁用。
- 启用的 ACPI Patch：`OSYS: Windows 2013 -> Darwin`（暴露 TPD0 I2C）、`I2CN=SDS0 -> I2CN=1`（暴露 TPD0）、`TPD0 _STA -> Return(0x0F)`、`HDAS → HDEF`。
- `HDAS → HDEF` 补丁注释中写的 `alcid=7` 是历史备注，实际启动参数为 `alcid=11`。
- 其他 HPET/IRQ/热键/RP 唤醒/GPE 补丁在配置中保留为禁用状态，便于按需开启。

### 关键配置摘要

- DeviceProperties：`PciRoot(0x0)/Pci(0x2,0x0)` 下 `framebuffer-patch-enable=01000000`、`framebuffer-stolenmem=0000c003`（60 MB）。
- Kernel Patches：启用 `kernel Visual | thread_invoke, thread_dispatch | Remove non-monotonic time panic | 12.0-26.3` 与 `kernel laobamac | thread_invoke, thread_dispatch | Remove non-monotonic time panic | 26.4+`（各 2 处）。
- `PlatformInfo → Generic`：`SystemProductName=MacBookPro16,2`、`AdviseFeatures=Yes`、`SpoofVendor=Yes`、`MaxBIOSVersion=No`、`SystemMemoryStatus=Auto`。
- Booter Quirks：`AvoidRuntimeDefrag`、`SetupVirtualMap`、`EnableWriteUnprotector`、`ProvideCustomSlide`、`EnableSafeModeSlide`、`SyncRuntimePermissions` 启用。
- Kernel Quirks：`AppleCpuPmCfgLock`、`AppleXcpmCfgLock`、`AppleXcpmExtraMsrs`、`CustomSMBIOSGuid`、`DisableIoMapper`、`DisableLinkeditJettison`、`DisableRtcChecksum`、`PanicNoKextDump`、`PowerTimeoutKernelPanic` 启用。
- UEFI Quirks：`EnableVectorAcceleration`、`IgnoreInvalidFlexRatio`、`ReleaseUsbOwnership`、`RequestBootVarRouting` 启用。
- UEFI 驱动：`HfsPlus.efi`、`OpenRuntime.efi`、`OpenCanopy.efi`、`ResetNvramEntry.efi`。
- Security：`SecureBootModel=Disabled`、`Vault=Optional`、`ScanPolicy=0`、`ExposeSensitiveData=6`。
- Boot：OpenCanopy External 选择器，5 秒超时，`HideAuxiliary=false`；控制台强制分辨率 `1920x1080`（`ProvideConsoleGop=true`，`TextRenderer=BuiltinGraphics`）。

## 12. 目录结构

```text
.
├── README.md
├── .gitattributes
├── .gitignore
└── EFI
    ├── BOOT
    │   └── BOOTx64.efi
    ├── OC
    │   ├── ACPI/                  # SSDT 表
    │   ├── Drivers/               # HfsPlus / OpenCanopy / OpenRuntime / ResetNvramEntry
    │   ├── Kexts/                 # 驱动（含按系统版本条件加载的 Sequoia/Tahoe 版本）
    │   ├── Resources/             # OpenCanopy 主题与字体
    │   ├── OpenCore.efi
    │   └── config.plist           # 已脱敏的配置
    └── ThirdPartyLicenses/
        └── README.md              # 第三方驱动许可证与来源索引
```

## 13. 验证与排查

```bash
# 查看 GPU 补丁状态
ioreg -l | grep -E 'TGLNoPOSH|TGLGpuRec|TGLStampFix|TGLRecovery|TGLResetDomainPoll'

# 查看 S0ix / 睡眠相关
pmset -g
pmset -g assertions

# 查看是否有新的 GPU hang / 硬件报错
/usr/bin/log show --last 20m --predicate 'process == "kernel" AND (eventMessage CONTAINS "Signaling hardware error" OR eventMessage CONTAINS "GPURestart" OR eventMessage CONTAINS "no channel associated" OR eventMessage CONTAINS "has become stuck")'

# 查看 AirDrop / AWDL 状态（安装新驱动后重启再执行）
ifconfig awdl0
ioreg -l -w0 | grep -E 'ItlwmAWDLBuildCheck|ItlwmAWDLMiState|BTLEAdvHookRouted|BTLEAdvVerifyHook|BTLEAdvPatchedPages|ITLAWDL'
```

正常启动后应看到：

- `TGLNoPOSHReady = Yes`（`TGLNoPOSHLive` 计数会随运行增长）
- `TGLGpuRecReady = Yes`、`TGLGpuRecWithPOSH = No`（配合 `-wex-tgl-no-posh`）
- `TGLStampFixReady = Yes`
- `TGLGpuRecLive` revision 2，flags 为 `3`（Registers + Stamps）
- `awdl0` 接口存在；`ItlwmAWDLBuildCheck = verified`；`BTLEAdvHookRouted = 1`、`BTLEAdvVerifyHook = 1`、`BTLEAdvPatchedPages` 大于 0（同时需保持 Wi-Fi 已连接网络）

若出现 GPU 相关异常、睡眠无法唤醒或系统更新后驱动失效，建议先回滚到可用的完整 EFI 备份，并附上 `ioreg` 输出与最近的内核日志再排查。
