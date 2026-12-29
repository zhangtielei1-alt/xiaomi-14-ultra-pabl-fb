# 小米 14 Ultra (aurora) 适配记录

## 固件基线

- 机型：小米 14 Ultra（代号 `aurora`，国行 `24031PN0DC` / 国际 `24030PN60G`），SM8650-AB（Snapdragon 8 Gen 3）
- 版本：国行 HyperOS 4 `OS4.0.2.0.XNACNXM`（Android 17，安全补丁 `2026-11-01`）
- 构建指纹：`Xiaomi/aurorapro/aurora:17/CP2A.260605.016/17OS4.0.261123.204302774.QCPECN.S:user/release-keys`
- 官方 OTA：`aurora-ota_full-OS4.0.2.0.XNACNXM-user-17.0-738eed61aa.zip`（8,362,753,327 B，MD5 `738eed61aa0caa0a2472a5f07866271a`）
- Android DTB：`Qualcomm Technologies, Inc. Pineapple v2 SoC`
- 平台包：`LanaiPkg`（`Silicon/QC/Sm8650`），UEFI 构建字符串 `BOOT.MXF.2.1-01919.2-LANAI-1.78639.7.93787.2`（`LanaiLAA`）

## 锁定哈希

| 文件 | SHA-256 |
| --- | --- |
| `uefi.img`（OTA 原始分区） | `167dd3b0db82c87ae34f641b60f3c4e6133458585f37f2743489687bc95f2529` |
| `uefi.elf`（去尾零，配置锁定值） | `6eefa5c1c47f2fd0b34cbc2c9aaa1afa4322246263c6d46ae765ae2d1d6c7dbd` |
| `vendor_boot.img` | `d2dcda9684504bdb445f8085b37542ec0bf90938ed99e7e95dafeb5e33683c77` |
| Android DTB（目标 DTB） | `970d514ef369aa809133db11f7e37c1d5a5e9562b348e22801c0de336ad722ad` |
| `boot.img` | `b832c8cea8b87a7869e8358352bec36d9070dcd66995479e67815dde8c2f84ad` |
| `init_boot.img` | `511242bd10b89871c0fea6c6a349746fefe07ac04f7417fc923620e4aa6eeaaa` |
| `dtbo.img` | `e730768e3dba90ea8f24281401937cb0be871e6e0a5f5357cfa7cb6550f0dca4` |
| `abl.img`（OS4.0.2.0 原厂） | `f0e89c771ef45a136d667aa291279ae8b4cd7d10141623aeae8b387460f56097` |
| `abl.img`（OS3.0.6.0 旧版，首选 NO_AVB ABL） | `3f01cef5caf4d7115d0272ab467f2c8c0f1ab695a2fc87081763c3563f67c437` |
| `abl` 候选 8 个版本 | 见 `guide/firmware/abl_candidates/README.md`（`OS3.0.6.0/5.0/4.0/7.0/304.0/305.0/306.0/4.0.2.0`） |

首选旧版 ABL 取自官方 `OS3.0.6.0.WNACNXM` 全量 OTA（2026-01-13，安全补丁 2026-01-01，`Xiaomi/aurorapro/aurora:16/BP2A.250605.031.A3/OS3.0.6.0.WNACNXM:user/release-keys`）。OS3.0.6.0 与 OS4.0.2.0 的 `xbl.img` 大小一致，仅 196 字节差异（版本/签名元数据区），方案只更换 `abl`，不刷 `xbl`。

另外已加入 8 个官方 ABL 候选（`OS3.0.6.0/5.0/4.0/7.0/304.0/305.0/306.0/4.0.2.0`），其中后五个为近 5 个版本，前三个为旧版备用；`OS3.0.308.0` 因未发布固件小包且可访问全量 OTA 镜像 404 暂未收录。候选文件与哈希见 `guide/firmware/abl_candidates/`。

## GPT4 与引导镜像

国行 `OS4.0.2.0.XNACNXM` 没有单独的官方线刷包；GPT4 基线取自 Mi8G3-Unlocker v6.0.0 Release 的 `unlockFolder/factoryImages/Xiaomi14ultra/images/gpt_main4.bin`（70 个分区、LUN4 为 497093 扇区、无 `pvmfw`），其 `patch4.xml` 与 EEA `OS4.0.1.0.XNAEUXM` 线刷包中的 `patch4.xml` 完全一致。已核对 `OS4.0.2.0.XNACNXM` OTA 分区镜像均可装入该 GPT 的分区容量（`boot` 96 MiB、`init_boot` 8 MiB、`vendor_boot` 96 MiB、`uefi` 2.81 MiB/5 MiB、`abl` 0.29 MiB/8 MiB、`dtbo` 20 MiB/24 MiB、`vbmeta` 8 KiB/128 KiB）。

- `Fastboot_GPT_both4_A.bin`：A 槽 NO_AVB 零空洞更名 GPT4（`vbmeta_a -> xbmeta_a`；A 槽属性 prio=3/active/success 置位，B 槽 inactive；无 `pvmfw`），SHA-256 `d83060bda751ff745b05e99db164c8c80f4c738c3f1cd9d2cbbf5a367dbbf13c`
- `NoAvb_GPT_main4_A.bin`：未压缩 NO_AVB 主表，SHA-256 `4650c536113a0b630076a5962968c7cdefab5b8d736ffac8e14de23588181e14`
- `Fastboot_GPT_both4_stock_A.bin`：原厂 stock 布局（原厂 `vbmeta_a` 名称、A/B 属性保持原厂零值、active slot 由 TypeGUID 表示），与 Mi8G3 包内 `gpt_both4.bin` 完全一致，SHA-256 `591ecf823dcff4a9cca61755ff627fd95b17c3957a28ad8a55849a98f5431f89`
- `gpt_main4_stock_aurora.bin`（原厂主表参考），SHA-256 `5f5c035bfbbd89416566152271e89cf506e8931138b2fbc4a7c3a38e4752aa75`

`last_parti` 按 Qualcomm 原厂惯例在 `gpt_main*` 中保持未展开占位（0 扇区）；`fastboot flash partition:4 Fastboot_GPT_both4_A.bin` 由 stock fastboot 用 45056 B compacted `gpt_both4` 自动展开，不会擦除 LUN 数据。

## 适配细节

- 显示：1440×3200 LTPO CMD-Mode OLED，`Panel_N1_42_02_0a_ltpo_dsc_cmd.xml`（180×168 控制台，顶部安全区 120 px）；dtbo 中 `qcom,mdss_dsi_n1_42_02_0a_dsc_cmd` 的 `mi,panel-id` 为 `00 00 4e 31 00 42 02 0a`（N1）。该面板没有独立 `sprconfig_*.xml`。
- SMBIOS：`Xiaomi` / `Xiaomi 14 Ultra` / `aurora`，SKU `24031PN0DC`
- 内存映射与配置映射：aurora 原厂 `xbl_config.img` 与 zorn 的 `xbl_config.img` 在 `/soc/memorymap`（41 项）、`/soc/registermap`、`/sw/uefi/int_param`、`/sw/uefi/str_param` 上完全一致，直接沿用：`UEFI FD = 0xFF300000 / 0x00400000`、`FD Reserved I = 0xA7000000 / 0x00400000`、`DXE Heap = 0xB8000000 / 0x1BA00000`、`UEFI RESV = 0xA7ED9000 / 0x00127000`、`Kernel Log = 0xF9000000 / 0x00200000`、`Display Reserved = 0xFC400000 / 0x02B00000`、`DloadCookieAddr = 0x01FD9000`、`DRAM_CLK_PERIOD_ADDR = 0x240BA050`、`SharedIMEMBaseAddr = 0x146AA000`、`UsbFnIoRevNum = 0x00010001`
- 没有 `EXFG` 外置电量计：电量与温度走 PMIC/QBG 路径
- `QcomChargerDxeLA`：
  - `ChargerPlatform_GetProjectType` 固定返回 **4**（`PlatformN1`）。由 `QcomChargerCfg.cfg` 分段选择代码确认：`w8==4` → `PlatformN1`（`PlatformMTP/N2/N3/N11U/N8/N18/...` 对应其它值）
  - `ChargerLibTarget_GetBatteryID` 返回 50000 Ω（`RegularBatteryIdMin=15000` / `RegularBatteryIdMax=137000` 内）
  - `BATT_THERM` ADC 调用跳过，温度固定 25 °C
- 驱动集：aurora uefi 与 zorn uefi 的 102 个 PE 驱动 GUID 集合完全相同；沿用 zorn 的 64 项 DXE 清单（`DXE.dsc.inc` / `DXE.inc`）与 APRIORI（原始 APRIORI GUID 序列亦与 zorn 完全一致）；RawFiles 72 项（名称与 GUID 均与 zorn 一致），DTB 取 `vendor_boot.img` 中第一个 DTB（Pineapple v2）
- 不加载 `GlinkDxe`（`7942a7eb-...`）与 `QRKSDxe`（`3cf7f36e-...`）；`TzDxeLA` 保持原厂

### DXE 补丁（`verify.dxe_binary_patches` 与 `patched_dxe_sha256`）

`ClockDxe`、`SPMIDxe`、`QcomWDogDxe`、`UFSDxe` 与 zorn 原厂二进制完全相同，复用其补丁；`UsbConfigDxe`、`PmicDxe`、`QcomChargerDxe`（`QcomChargerDxeLA.efi`）为 aurora 重新定位：

| 驱动 | 原始偏移 | 补丁字节 | 说明 |
| --- | --- | --- | --- |
| `ClockDxe` | `0xA6F4` | `000080d2c0035fd6` | `Clock_InitCESTA` 直接返回成功（与 zorn 同） |
| `SPMIDxe` | `0x0154C` / `0x02E58` | `00008052c0035fd6` ×2 | SPMI 写包装 / 通道重初始化 `mov w0,#0; ret`（与 zorn 同） |
| `QcomWDogDxe` | `0x022A4` | `00008052c0035fd6` | 看门狗二次初始化入口直接返回成功（与 zorn 同） |
| `UFSDxe` | `0x0B008` / `0x12164` / `0x1A4B0` | `210080d2db060094` / `e00313aa0100805259fcff9703000014` / `00008052c0035fd6` | 保留 ABL UFS 状态、跳过二次 IOMMU/复位、ExitBootServices 空操作（与 zorn 同） |
| `UsbConfigDxe` | `0x041E8` / `0x0561C` | `96000014` / `0d000014` | 跳过二次 USB IOMMU 绑定与 ExitBootServices detach 分支（aurora 与 zorn 仅 88 字节差异、均在补丁点之外，补丁字节相同） |
| `PmicDxe` | `0x143EC` / `0x1DAB4` | `00008052c0035fd6` ×2 | `pm_post_pmic_initialization` 入口与 SPMI 长写包装入口改为 `mov w0,#0; ret`（aurora 补丁点前 8 字节与 zorn 一致） |
| `QcomChargerDxe` | `0x8684` / `0xE454` / `0xEBC0` / `0xEBC8` | `88008052080000b9e0031faac0035fd6` / `086a9852080000b9e0031faac0035fd6` / `e0031faa` / `22038052` | `GetProjectType`→4（PlatformN1）；`GetBatteryID`→50000；跳过 `BATT_THERM` `bl`；温度 `mov w2,#25` |

补丁后哈希（`patched_dxe_sha256`）：

```text
UFSDxe          3b63e65533ff8bfeca3e4c3b47de0174d788fee70b1077e2e51fac4021350872
UsbConfigDxe    2db03813f4198e8183b5aa5eb99bcc6d57cc0689b9f91768802ca2c05acf7097
ClockDxe        e6a924e8d294548b7e70ff83e2216e40262710af2a5e5816b546c8989b1e9994
PmicDxe         29d990b2924bdf8079da2dbcc29cc70927e3958ecfb26433f8d7b29ee969786f
QcomChargerDxe  17b62d204e77d9ce7c3b65e3e668e6c36add01587d6203dfb068d2b8eebbf0ba
QcomWDogDxe     a46318a52aa819d6711c4d418a6886effb8843b91aa2dc1788a6808604d664a3
SPMIDxe         92d56a018f295fb78e75aee272b27ea1e70466996c8d92194a9d088a95377562
```

### ABL 候选自动回退

- 触发与判定：`[3]` 写入后或 `[5]` 手动运行 `scripts/abl_fallback.ps1`。依次刷入候选 ABL 并重启，只有重新进入 PABL-FB Fastboot（`pabl-fb-device=sm8650/xiaomi-aurora`）且 `fastboot getvar noavb-supported` 返回 `yes` 才停止；否则尝试下一个。若 `vb-mode` 不是 `noavb-*`，提示 GPT 可能未处于 NO_AVB 状态并停止回退。
- **`noavb-supported` 语义**：源码 `FastbootCmds.c` 中为 `FixedPcdGetBool (PcdPablNoAvbSupported) ? "yes" : "no"`，是编译期常量（aurora 设备为 `TRUE`），不随 ABL 版本变化；它不能单独判定 ABL 的 NO_AVB 能力。在原厂 ABL Fastboot 下该变量查不到（不是 yes），脚本据此识别“PABL-FB 未启动”。
- 安全：脚本校验每份候选 SHA-256、`product=aurora`、A 槽、`unlocked`，`anti > 0` 时中止；只 `fastboot flash abl` 与重启，不调用 PABL 的 `flashing unlock_critical`（该命令会写 `misc` 的 `RECOVERY_WIPE_DATA`，可能触发数据清除），若当前在 PABL-FB Fastboot 先 `fastboot reboot bootloader` 切回原厂 Bootloader 再刷。不改 GPT、不清数据、不回锁。
- 离线验证：以 PowerShell 7 + mock fastboot 状态机跑过 6 个场景（刷入后成功、初始失败→后续候选成功、PABL 非 yes→切原厂→成功、GPT 非 NO_AVB 中止、全部失败、anti=1 中止、正常态不强刷），脚本逻辑与退出码符合预期。真机行为未验证。

### 验证记录

- `extract_dxe.py --device sm8650/xiaomi-aurora --firmware <OS4.0.2.0 解包目录>`：64 个原厂 DXE，7 个严格打补丁，72 个 RawFiles，DTB 校验通过
- `verify_rebuilt_images.py --device-spec sm8650/xiaomi-aurora`：`ALL VERIFICATION CHECKS PASSED.`
- `uefi_aurora_nosb_v4.img` SHA-256 `fd4e927c4f59844164481e010d7167f27938b4013678cd7b19db0b0ad53a30ba`（2,609,152 B）
- 中间产物：`SM8650_EFI_AURORA_NOSB.fd` SHA-256 `63fef57333862a8c10fcbdc368065ab2af3044ecce83fbf5525292020a978647`；`aurora_sm8650.dtb` SHA-256 `970d514ef369aa809133db11f7e37c1d5a5e9562b348e22801c0de336ad722ad`
- 单文件尾随引导镜像：`pack_trailing` 字节级逆向还原校验通过（`roundtrip=EXACT`，原厂 boot SHA-256 `b832c8ce...` 一致），镜像 SHA-256 `b57731c0774ff1a3a734996793723e4d08a92ae3cae369bee76557ae33282681`
- GPT4：`Fastboot_GPT_both4_A.bin` 通过 `gpt_tool.py verify`（`kind=both layout=noavb-rename active_slot=a parts=70 hcrc=True pcrc=True`）

尚未完成：真机 `fastboot boot`、N1 面板目检、旧 ABL 的 `fastboot getvar noavb-supported` 实测、Android 启动、FBE 解密与 OTA 迁移。

## 备注与风险

- `OS4.0.2.0.XNACNXM` 没有国行官方线刷包，GPT4 布局来自 Mi8G3-Unlocker v6.0.0 的 factoryImages（与 EEA `OS4.0.1.0.XNAEUXM` 的 `patch4.xml` 一致）；首次刷入前请先做全量分区备份，若真机 LUN4 布局与 GPT 不符，应以本机 `gpt_main4` 重新生成。
- 首选旧版 ABL 为 `OS3.0.6.0.WNACNXM`（2026-01-13，2026-01-01 安全补丁）；若该 ABL 无法让 PABL-FB 启动，可运行自动回退尝试其他 7 个官方候选（`OS3.0.5.0/4.0/7.0/304.0/305.0/306.0/4.0.2.0`）。真机若仍全部失败，应恢复原厂并再评估 ARB 兼容的早期官方签名 ABL。
- 未在真机验证前，不要把本适配用于唯一主力机；操作前备份 `boot`、`init_boot`、`vendor_boot`、`dtbo`、`vbmeta*`、`abl`、`xbl`、`uefi`、`persist`、`modemst*`、`fsg/fsc`、`devinfo` 与 GPT。
