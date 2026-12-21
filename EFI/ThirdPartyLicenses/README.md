# 随 EFI 分发的第三方驱动

驱动二进制版权归各自作者。此目录收录主要第三方驱动的许可证及上游源码入口；其余组件保留在其 kext 包内或遵循对应上游项目的开源许可。

| 组件 | 许可文件 | 对应源码 / 上游 |
| --- | --- | --- |
| ForbiddenItlwm 0.8.0-alpha.1（Tahoe）/ 0.7.0（Sequoia） | [驱动](ForbiddenItlwm.txt)、[Intel 固件](ForbiddenItlwm-Intel-Firmware.txt) | [v0.8.0-alpha.1 源码](https://github.com/retropineaple/ForbiddenItlwm/tree/v0.8.0-alpha.1)（Tahoe）、[d11dfc9 源码归档](https://github.com/retropineaple/ForbiddenItlwm/archive/d11dfc95d4156fa91c9eb6d5283b93d218a7bc0a.tar.gz)（Sequoia） |
| BTLEAdvFixup 0.9.14（Tahoe）/ 0.9.13（Sequoia） | [BTLEAdvFixup](BTLEAdvFixup.txt) | [v0.8.0-alpha.1 的 BTLEAdvFixup](https://github.com/retropineaple/ForbiddenItlwm/tree/v0.8.0-alpha.1/BTLEAdvFixup)（Tahoe）、[d11dfc9 的 BTLEAdvFixup](https://github.com/retropineaple/ForbiddenItlwm/tree/d11dfc95d4156fa91c9eb6d5283b93d218a7bc0a/BTLEAdvFixup)（Sequoia） |
| IntelBluetoothFirmware、IntelBTPatcher 2.5.4 | [驱动](IntelBluetoothFirmware.txt)、[Intel 固件](IntelBluetoothFirmware-Intel-Firmware.txt) | [9c305e2 源码归档](https://github.com/lshbluesky/IntelBluetoothFirmware/archive/9c305e2e51b3c7d563e80068300163671b38a62b.tar.gz) |
| S0ixStandby 0.10.11 | [S0ixStandby](S0ixStandby.txt) | [v0.10.11 源码](https://github.com/labrouss/S0ixStandby/tree/v0.10.11) |
| TGLDmic 0.5.0 | [TGLDmic](TGLDmic.txt) | [v0.5.0 源码](https://github.com/labrouss/TGLDmic/tree/v0.5.0) |
| DeepIdleInputWake 1.1.1（配置中禁用） | [S0ixStandby](DeepIdleInputWake/LICENSE-S0ixStandby.txt)、[WhateverXe](DeepIdleInputWake/LICENSE-WhateverXe.txt) | [DeepIdleInputWake 上游源码](https://github.com/labrouss/S0ixStandby/tree/v0.10.11/DeepIdleInputWake) |
| SimpleHDA 1.0.3 | [组件声明](SimpleHDA/NOTICE.md)、[许可证目录](SimpleHDA/) | [v1.0.3 源码](https://github.com/laobamac/SimpleHDA/tree/v1.0.3) |
| AMFIAnchor 0.1.2、AMFIAnchorInjector 1.0.0 | [LICENSE](README.md#amfianchor)、kext 内 `Contents/Resources/LICENSE.txt` 与 `NOTICES.md` | [b00t0x/AMFIAnchor](https://github.com/b00t0x/AMFIAnchor) |
| WhateverXe 0.9.0（`feat/tgl-stampfix` @ `1b92887`） | [WhateverXe](WhateverXe.txt) | [b00t0x/WhateverXe 上游](https://github.com/b00t0x/WhateverXe)、[lppsuixn/WhateverXe 分支](https://github.com/lppsuixn/WhateverXe/tree/feat/tgl-stampfix) |

## AMFIAnchor

`AMFIAnchor.kext` 及其 `AMFIAnchorInjector.kext` 原始代码与工具采用 BSD-3-Clause 许可，版权归 `b00t0x` 所有，完整许可证位于 `EFI/OC/Kexts/AMFIAnchor.kext/Contents/Resources/LICENSE.txt`；构建依赖 Lilu 与 MacKernelSDK 的声明见同目录 `NOTICES.md` 与 `LICENSES/`。`AMFIAnchorInjector.kext` 仅包含 WEX 签名 CA 的公钥 SPKI/SKID，不包含任何私钥或部署证书。

## 其他组件

Lilu、VirtualSMC、AppleALC、BlueToolFixup、BrightnessKeys、VoodooPS2Controller、IntelMausi、USBToolBox、VoodooI2C/VoodooGPIO/VoodooInput、VoodooSMBus、VoodooRMI、RealtekCardReader、HfsPlus/OpenRuntime/OpenCanopy 等组件按其各自上游项目（主要为 Acidanthera 及相关作者）的许可证分发；本目录保留主要随 EFI 重新打包/修改组件的许可证与上游索引。
