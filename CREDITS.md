# 源码来源与作者署名 / Credits

本项目（小米 14 Ultra / `aurora` PABL-FB 适配）是对以下作者与项目源码/资源的二次开发与移植，特此明确署名并感谢所有原作者。发布或再分发时请保留本文件、`LICENSE`、`LICENSE-AUTO-RELOCK.txt` 与 `THIRD_PARTY_NOTICES.md`。

## 1. 上游源码与资源明细

| 作者 / 组织 | 项目与链接 | 许可证 / 说明 | 本项目实际使用的部分 |
| --- | --- | --- | --- |
| **WASDDestroy**（酷安 @WASD_Destroy） | [WASDDestroy/post-abl-fastboot](https://github.com/WASDDestroy/post-abl-fastboot) | 《PABL-FB 非商业个人使用许可协议》（见 `LICENSE`、`THIRD_PARTY_NOTICES.md`） | PABL-FB 上游工程整体框架；UEFI / Fastboot / LinuxLoader 源码、`Platforms/LanaiPkg` 适配基础、`scripts/extract_dxe.py`、`scripts/build.sh`、`scripts/verify_rebuilt_images.py`、`scripts/gpt_tool.py`、`tools/pack_trailing.c`、`android_ota`、设备声明式 JSON 规范与文档 |
| **Project-Aloha** | [Project-Aloha/mu_aloha_platforms](https://github.com/Project-Aloha/mu_aloha_platforms) | BSD-2-Clause（部分 BSD-2-Clause-Patent / BSD-3-Clause / MIT，详见 `THIRD_PARTY_NOTICES.md`） | SM8650 / `LanaiPkg` 平台支持：`Silicon/QC/Sm8650`、`Platforms/LanaiPkg`、`mu_libufdt`、EDK2 构建配置基础 |
| **xuyi726**（酷安 @許憶） | [xuyi726/pabl-fb-auto-relock](https://github.com/xuyi726/pabl-fb-auto-relock) | 自动脚本许可与特别禁止收费声明（见 `LICENSE-AUTO-RELOCK.txt`） | 自动伪回锁的 Windows 批处理流程、菜单与安全门控思路；`LICENSE-AUTO-RELOCK.txt` 原文保留 |
| **zhangtielei1-alt** | [zhangtielei1-alt/redmi-k80-pabl-fb](https://github.com/zhangtielei1-alt/redmi-k80-pabl-fb) | 本项目前作（与 PABL-FB 上游许可一致） | 红米 K80（zorn）SM8650 适配模板：`Platforms/LanaiPkg/Device/xiaomi-zorn` 的设备目录结构、平台构建文件、引导脚本与回退脚本框架；本机型在其基础上完成小米 14 Ultra（aurora）的设备档案、DXE 补丁重新定位、N1 面板/SMBIOS/充电配置、GPT4 与 ABL 候选回退 |
| **Linuxoid-cn** | [Linuxoid-cn/Mi8G3-Unlocker](https://github.com/Linuxoid-cn/Mi8G3-Unlocker)（v6.0.0，GPL-3.0） | GPL-3.0；仅使用其发布包内的原厂数据文件，未复制其程序代码 | `unlockFolder/factoryImages/Xiaomi14ultra/images/gpt_main4.bin`、`gpt_both4.bin`（原厂 stock GPT4 基线）与 `patch4.xml`；用于生成 `Fastboot_GPT_both4_A.bin` / 还原 GPT |
| **XiaomiFirmwareUpdater** | [XiaomiFirmwareUpdater](https://github.com/XiaomiFirmwareUpdater)；[XiaomiFirmwareUpdaterReleases/firmware_xiaomi_aurora](https://github.com/XiaomiFirmwareUpdaterReleases/firmware_xiaomi_aurora) | 第三方整理/镜像的官方固件包 | 从官方固件小包提取 `OS3.0.304.0` / `OS3.0.305.0` / `OS3.0.306.0` 的 `abl`、`uefi` 等（哈希见 `guide/firmware/abl_candidates/README.md`） |
| **小米 Xiaomi / 高通 Qualcomm** | 官方 OTA / 官方固件包 | 版权归原厂所有 | 原厂 `boot` / `abl` / `xbl` / `xbl_config` / `init_boot` / `vendor_boot` / `dtbo` / `vbmeta` / `uefi` 等镜像（仅用于本机型的刷机、还原与验证）；本源码仓库不包含这些闭源二进制 |

## 2. 本项目新增内容

以下内容由本仓库（`zhangtielei1-alt`）为小米 14 Ultra 新编写或重新定位，感谢上游提供的基础：

- `config/devices/sm8650/xiaomi-aurora.json`：aurora 设备档案（基线哈希、7 个 DXE 补丁、校验断言）
- `src_overlay/Platforms/LanaiPkg/Device/xiaomi-aurora/`：aurora 设备目录（`DXE.inc` / `DXE.dsc.inc` / `APRIORI.inc` / `PcdsFixedAtBuild.dsc.inc` / 内存与配置映射库等）
- `UsbConfigDxe`、`PmicDxe`、`QcomChargerDxe` 的 aurora 补丁重新定位（`QcomChargerDxe` ProjectType=4 → `PlatformN1`、电池 50000 Ω、25 °C）
- `guide/scripts/abl_fallback.ps1`：8 个官方 ABL 候选自动回退脚本（含 SHA-256 校验、`noavb-supported`/PABL Fastboot 判定、anti 检查、防误刷门控）
- GPT4 / NO_AVB 生成与验证、`docs/adaptation.md` 等

## 3. 许可与使用约束

- 本项目继续遵循上游《PABL-FB 非商业个人使用许可协议》；完整文本见 `LICENSE` 与 `THIRD_PARTY_NOTICES.md`。
- `LICENSE-AUTO-RELOCK.txt` 保留原作者 **coolapk@WASD_Destroy** 与二改/封装 **coolapk@許憶（xuyi726）** 的署名，以及“严禁使用本脚本收费代刷/倒卖/付费分发”的条款。
- 请勿删除或隐藏原作者 / 二改作者署名；如再分发衍生版本，请同时保留本 `CREDITS.md`。
- 原厂固件与闭源二进制版权归 Xiaomi / Qualcomm 等原权利人所有；本项目仅用于个人非商业学习、备份与自用，不提供任何明示或暗示的担保。
