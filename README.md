# 小米 14 Ultra（aurora）PABL-FB 适配

面向小米 14 Ultra（`aurora`，国行 `24031PN0DC` / 国际 `24030PN60G`）的 [PABL-FB](https://github.com/WASDDestroy/post-abl-fastboot) 设备适配源码与离线引导脚本。
小米 14 Ultra 使用骁龙 8 Gen 3（SM8650 / `LanaiPkg`）。

支持系统：国行 HyperOS 4 `OS4.0.2.0.XNACNXM`（Android 17，安全补丁 2026-11-01）。

> 当前状态：已完成 7 个 Post-ABL DXE 补丁、SM8650 平台接入、EDK2 干净构建与 `verify_rebuilt_images.py --device-spec sm8650/xiaomi-aurora` 全量校验（`ALL VERIFICATION CHECKS PASSED.`），并已生成 NO_AVB GPT4 与单文件尾随引导镜像（`pack_trailing` roundtrip=EXACT）；**尚未在真机完成 `fastboot boot`、刷入与 Android 启动验证**。首次使用请先备份，并先做非破坏性内存引导测试。

## 成品下载

- GitHub Releases：[小米 14 Ultra PABL-FB 成品包（适配包 + 一键引导包 + 源码包）](https://github.com/zhangtielei1-alt/xiaomi-14-ultra-pabl-fb/releases/latest)
- 源码仓库：[zhangtielei1-alt/xiaomi-14-ultra-pabl-fb](https://github.com/zhangtielei1-alt/xiaomi-14-ultra-pabl-fb)

Release 资产：
- `Xiaomi14Ultra-AURORA-PABL-FB-guide.zip`：一键引导包（批处理、UEFI/尾随 boot、旧 ABL、NO_AVB GPT4、还原文件、8 个 ABL 候选与自动回退脚本）
- `Xiaomi14Ultra-AURORA-PABL-FB-adaptation.zip`：适配包（镜像、FD/DTB、设备档案、GPT、验证报告、适配记录）
- `Xiaomi14Ultra-AURORA-PABL-FB-source.zip`：适配源码包（对应本仓库 main）
- `Xiaomi14Ultra-AURORA-PABL-FB-complete.zip`：成品合集（以上三包）


## 本仓库包含

- `config/devices/sm8650/xiaomi-aurora.json`：小米 14 Ultra 声明式设备档案（基线哈希、7 个驱动补丁、内存映射断言等）
- `src_overlay/Platforms/LanaiPkg/`：SM8650 平台构建脚本（`PlatformBuild*.py`）、`Lanai.fdf`、`Lanai.dsc`、`LanaiNoSb.dsc`、`SecProtocolFinderLib` 与 `Device/xiaomi-aurora/`（驱动清单、APRIORI、PCD、内存与配置映射）
- `src_overlay/build_cfg/sm8650.json`：SM8650 boot payload 压缩与 UEFI 基址配置
- `mu_aloha_sm8650/`：需要并入 `mu_aloha_platforms` 的 SM8650 平台支持种子（`Silicon/QC/Sm8650/QcomPkg`、`Platforms/LanaiPkg/LanaiPkg.dec` 等）
- `tools/pack_trailing.c`：PABL-FB + 原厂 boot 的单文件无损尾随引导打包工具
- `guide/`：Windows 离线引导脚本（`一键伪回锁.bat` / `一键还原原厂.bat`）、备份脚本、`scripts/abl_fallback.ps1`（ABL 候选自动回退）与 `firmware/abl_candidates/`（8 个官方 ABL 候选清单）；大体积二进制见成品引导包
- `docs/adaptation.md`：适配细节、固件哈希、DXE 补丁偏移与验证记录

本源码仓库不含以下二进制文件：原厂 `boot`、原厂 `abl`、旧版官方 `abl`、原厂 GPT4，以及任何闭源厂商固件；成品 Release 中的适配包/引导包按下方流程从官方 OTA / 固件包提取并附带，请按需自行校验哈希。

## 适配要点

- 机型：小米 14 Ultra（`aurora`），SM8650 / `LanaiPkg`（Android DTB：`Qualcomm Technologies, Inc. Pineapple v2 SoC`）
- 显示：1440×3200 LTPO CMD-Mode OLED（`Panel_N1_42_02_0a_ltpo_dsc_cmd.xml`，无 sprconfig；dtbo 的 `mi,panel-id` = `00 00 4e 31 00 42 02 0a` → N1），顶部安全区 120 px
- SMBIOS：`Xiaomi` / `Xiaomi 14 Ultra` / `aurora`，SKU `24031PN0DC`
- 内存布局：沿用 SM8650 参考布局（aurora 与 zorn 的 `xbl_config.img` 中 `/soc/memorymap`、`/soc/registermap`、`/sw/uefi/int_param` 完全一致）。保留原厂 `0xA7000000` 的 UEFI 区域作为 `FD Reserved I`（供 SEC 阶段 `SecProtocolFinderLib` 扫描原厂 `XBLCore.te`），PABL-FB 新 UEFI 放在 `0xFF300000 / 0x00400000`；`DXE Heap = 0xB8000000 / 0x1BA00000`、`UEFI RESV = 0xA7ED9000 / 0x00127000`、`Kernel Log = 0xF9000000 / 0x00200000`、`Display Reserved = 0xFC400000 / 0x02B00000`
- 没有 EXFG 外置电量计：使用 PMIC 原生电量计路径；`QcomChargerDxeLA` 的 `ProjectType` 固定返回 `4`（`PlatformN1`，对应 `QcomChargerCfg.cfg` 的 `[PlatformN1]`），`BatteryID` 返回 50000 Ω，`BATT_THERM` ADC 调用跳过并固定 25 °C
- 7 个驱动补丁：`ClockDxe`、`SPMIDxe`、`QcomWDogDxe`、`UFSDxe`、`UsbConfigDxe`、`PmicDxe`、`QcomChargerDxe`（`QcomChargerDxeLA.efi`）。其中 `ClockDxe`、`SPMIDxe`、`QcomWDogDxe`、`UFSDxe` 与 zorn 原厂二进制相同、直接复用其补丁；`UsbConfigDxe`、`PmicDxe`、`QcomChargerDxe` 为 aurora 重新逆向定位（详见 `docs/adaptation.md`）
- 64 个原厂 DXE、72 个 RawFiles、Android DTB 与 `vendor_boot.img` 均由官方 `OS4.0.2.0.XNACNXM` 全量 OTA 严格校验提取

## 构建

1. 准备上游 PABL-FB 仓库（`WASDDestroy/post-abl-fastboot`，本适配基于 `v3.1.0` 目录）与 `mu_aloha_platforms` 工作区（PABL-FB 锁定的 `14ef986c8dd29dd82ef3067a1ebaa9cdd02450c1`）。
2. 把 `mu_aloha_sm8650/` 下的文件放入 `mu_aloha_platforms/` 对应位置（`Silicon/QC/Sm8650/` 与 `Platforms/LanaiPkg/`），提交到工作区 git 并把 `MU_ALOHA_COMMIT` 指向该提交（或把 `silicon_seed_from` 改为可用的种子目录）。
3. 把本仓库的 `src_overlay/` 与 `config/` 覆盖到 PABL-FB 仓库。
4. 提取并打补丁：

```bash
python3 scripts/extract_dxe.py --device sm8650/xiaomi-aurora --firmware /path/to/aurora-fw
```

`aurora-fw` 可以是官方 OTA `.zip`、解包目录（含 `uefi.img` 与 `vendor_boot.img`）或本地提取目录；脚本会按 `xiaomi-aurora.json` 锁定哈希校验，并按 7 个补丁表严格改写驱动。

5. 构建与校验：

```bash
WORK_DIR=/path/to/edkii_work \
MU_ALOHA_COMMIT=<含 Sm8650/LanaiPkg 的 mu_aloha 提交> \
ALLOW_SHALLOW_VERSION=1 PABL_FB_VERSION_CODE=1 \
bash scripts/build.sh --device sm8650/xiaomi-aurora --clean
python3 scripts/verify_rebuilt_images.py --device-spec sm8650/xiaomi-aurora
```

校验脚本应输出：`ALL VERIFICATION CHECKS PASSED.`。构建产物：

```text
output/target/product/sm8650/xiaomi-aurora/nosb_debug/images/uefi_aurora_nosb_v4.img
```

> 备注：`build.sh` 最后一步会用 `generate_update_json.py` 读取 git commit count 来生成 `update.json`。如果构建目录不是 git 仓库，这一步会报 `rev-parse --is-shallow-repository` 失败（镜像本身已生成）。可在同一目录手动补：

```bash
python3 scripts/generate_update_json.py \
  --device-spec sm8650/xiaomi-aurora \
  --pabl-img output/target/product/sm8650/xiaomi-aurora/nosb_debug/images/uefi_aurora_nosb_v4.img \
  --out output/target/product/sm8650/xiaomi-aurora/nosb_debug/update.json \
  --version-code 1
```

或构建时设 `GENERATE_UPDATE_JSON=0`。

## 引导包与还原

`guide/` 下脚本会检查以下文件，缺失时会拒绝刷入。请由成品引导包提供，或自行生成：

```text
guide/firmware/uefi_aurora_nosb_v4.img                    # 上述构建产物
guide/firmware/AURORA_PABL-FB_lossless_boot.img           # tools/pack_trailing 生成
guide/firmware/abl_OS3.0.6.0.WNACNXM_aurora.img           # 首选旧版 OS3.0.6.0 官方 ABL（NO_AVB 用）
guide/firmware/abl_candidates/abl_*.img                   # 8 个官方 ABL 候选（自动回退用）
guide/firmware/abl_candidates/candidates.txt              # 候选顺序与 SHA-256 清单
guide/scripts/abl_fallback.ps1                            # 候选自动回退脚本（PowerShell）
guide/firmware/Fastboot_GPT_both4_A.bin                   # NO_AVB GPT4（A 槽）
guide/restore/Fastboot_GPT_both4_stock_A.bin              # 原厂 A 槽 GPT4
guide/restore/boot_OS4.0.2.0.XNACNXM_aurora.img           # 原厂 boot.img
guide/restore/abl_OS4.0.2.0.XNACNXM_aurora.img            # 原厂 abl.img
```

单文件引导镜像可以由 `tools/pack_trailing` 生成：

```bash
clang -O2 -I android_ota/src \
  tools/pack_trailing.c android_ota/src/trailing_boot_host.c android_ota/src/crypto_util.c \
  -lz -o pack_trailing
./pack_trailing uefi_aurora_nosb_v4.img boot_OS4.0.2.0_XNACNXM.img AURORA_PABL-FB_lossless_boot.img
```

## ABL 候选自动回退

- 引导包在 `firmware/abl_candidates/` 提供 8 个国行官方 ABL：`OS4.0.2.0`、`OS3.0.306.0`、`OS3.0.305.0`、`OS3.0.304.0`、`OS3.0.7.0`（近 5 个版本）+ `OS3.0.6.0`（原推荐）、`OS3.0.5.0`、`OS3.0.4.0`。`OS3.0.308.0` 暂缺（未发布固件小包，可访问全量 OTA 镜像 404）。
- `[3]` 写入后会自动等待并检查 PABL-FB：`pabl-fb-device=sm8650/xiaomi-aurora` 且 `noavb-supported=yes` 才通过；否则按 `candidates.txt` 顺序自动尝试候选 ABL（跳过刚用过的 `OS3.0.6.0`）。也可在主菜单选 `[5]` 手动触发自动回退。
- 注意：`noavb-supported` 是 PABL UEFI 的编译期 PCD（本机型固定 `TRUE`），**不是 ABL 能力**；脚本以“能否进入 PABL-FB 且返回 yes”作为实际判定。若当前还在原厂 ABL Fastboot（变量查不到），即视为该候选不可用并继续下一个。
- 脚本会校验每个候选的 SHA-256、`product=aurora`、A 槽、已解锁与 `anti=0`；只执行 `fastboot flash abl` 与重启，不调用 `unlock_critical`、不清数据、不回锁。若当前在 PABL-FB Fastboot，会先 `fastboot reboot bootloader` 切回原厂再刷。

## 使用引导脚本

1. Windows 10/11 解压成品引导包，把 Google `platform-tools` 解压到 `platform-tools\`，或把 `adb`/`fastboot` 加入 PATH。
2. 手机保持已解锁 Bootloader、已 Root（FinaSU/KernelSU 授予 Shell Root）、开启 USB 调试。
3. 双击 `一键伪回锁.bat`：
   - `[2]` 先做 ADB Root 只读备份，确认生成 `backup_aurora\boot_a.img` 与 `abl_a.img`
   - `[1]` 做 `fastboot boot` 非破坏性测试
   - `[3]` 输入 `AURORA` 正式写入：旧 ABL → 单文件引导镜像 → NO_AVB GPT4，然后自动等待/检查 PABL-FB；失败则自动回退候选 ABL
4. 首次进入 PABL-FB 同意协议后，把 `Primary Boot OS` 设为 `Android (Trailing Boot)`，再启动。
5. 若默认 GREEN 无法解密 `/data`，不要清数据，在 PABL Fastboot 尝试：

```text
fastboot oem noavb-orange 1
fastboot oem boot-android
```

6. 还原原厂：双击 `一键还原原厂.bat`，输入 `RESTORE`。

仅支持 小米 14 Ultra（`aurora`）国行 A 槽。**不要执行** `fastboot -w`、清 `userdata`/`metadata`、`fastboot --set-active`，恢复原厂前不要回锁 Bootloader。PABL 阶段电池温度保护不完整，**禁止高温、低温或无人值守长时间充电**。

## 源码来源与作者署名

本适配是二次开发/移植，明确使用了以下作者的源码与资源，并保留其署名与许可：

| 作者 / 项目 | 源码 / 来源 | 在本项目中的用途 |
| --- | --- | --- |
| **WASDDestroy**（酷安 @WASD_Destroy） | [WASDDestroy/post-abl-fastboot](https://github.com/WASDDestroy/post-abl-fastboot) | PABL-FB 上游工程、UEFI/Fastboot 源码、构建/校验脚本与设备适配框架；遵循其《PABL-FB 非商业个人使用许可协议》 |
| **Project-Aloha** | [Project-Aloha/mu_aloha_platforms](https://github.com/Project-Aloha/mu_aloha_platforms) | SM8650 / `LanaiPkg` 平台支持基础（`mu_aloha_platforms`、`mu_libufdt` 等） |
| **xuyi726**（酷安 @許憶） | [xuyi726/pabl-fb-auto-relock](https://github.com/xuyi726/pabl-fb-auto-relock) | 自动伪回锁/Windows 一键脚本流程与 `LICENSE-AUTO-RELOCK.txt` 的特别禁止收费声明 |
| **zhangtielei1-alt** | [zhangtielei1-alt/redmi-k80-pabl-fb](https://github.com/zhangtielei1-alt/redmi-k80-pabl-fb) | 红米 K80（zorn）PABL-FB 适配模板；本机型沿用其 SM8650/LanaiPkg 设备目录结构与平台文件，并在其上完成 aurora 设备档案、DXE 补丁定位、GPT 与引导脚本 |
| **Linuxoid-cn** | [Linuxoid-cn/Mi8G3-Unlocker](https://github.com/Linuxoid-cn/Mi8G3-Unlocker) v6.0.0（GPL-3.0） | 其 `factoryImages/Xiaomi14ultra/images` 的 `gpt_main4.bin` / `gpt_both4.bin` / `patch4.xml` 作为 LUN4 GPT 基线（仅使用原厂数据文件，未复制其程序代码） |
| **XiaomiFirmwareUpdater** | [XiaomiFirmwareUpdater](https://github.com/XiaomiFirmwareUpdater) / [firmware_xiaomi_aurora](https://github.com/XiaomiFirmwareUpdaterReleases/firmware_xiaomi_aurora) | 官方固件小包来源（`OS3.0.304/305/306` 的 `abl`/`uefi` 提取；`OS3.0.4.0` 等） |
| **Xiaomi / Qualcomm** | 官方 OTA / 固件 | 原厂 `boot` / `abl` / `xbl` / `uefi` 等闭源固件版权归原厂所有，仅从官方固件中提取并随成品包提供用于本机型刷机与还原 |

许可与署名保留：
- 上游 PABL-FB 代码及衍生整合部分继续适用《PABL-FB 非商业个人使用许可协议》（`LICENSE`）与 `THIRD_PARTY_NOTICES.md`。
- `LICENSE-AUTO-RELOCK.txt` 保留原作者 coolapk@WASD_Destroy 与二改/封装 coolapk@許憶 的署名及“严禁收费代刷”条款。
- 请勿删除任何原作者 / 二改作者署名；请勿将本仓库或其衍生脚本用于收费代刷、倒卖或付费分发。完整来源清单与用途对应见 [CREDITS.md](CREDITS.md)。
- 严禁使用本仓库或其衍生脚本给他人收费代刷、倒卖或删除原作者 / 二改作者署名；仅限个人非商业学习与自用。
