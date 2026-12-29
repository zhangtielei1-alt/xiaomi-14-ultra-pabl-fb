# 小米 14 Ultra（aurora）PABL-FB 一键引导包

本包参照 `pabl-fb-auto-relock` 与红米 K80（zorn）适配的结构制作，提供 **小米 14 Ultra（代号 aurora，骁龙 8 Gen 3 / SM8650，国行型号 24031PN0DC）** 专用的离线引导文件与两个批处理入口：

- `一键伪回锁.bat`：体检、备份、非破坏性引导测试、一键刷入、还原原厂。
- `一键还原原厂.bat`：直接进入还原原厂流程。
- `firmware/AURORA_PABL-FB_lossless_boot.img`：单文件无损尾随引导镜像，把 PABL-FB 前段与 `OS4.0.2.0.XNACNXM` 原厂 `boot` 尾部合并；已做字节级逆向还原校验（原厂 boot SHA-256 完全一致）。
- `firmware/uefi_aurora_nosb_v4.img`：单独 PABL-FB 前段镜像，用于 `fastboot boot` 非破坏性测试。
- `firmware/abl_OS3.0.6.0.WNACNXM_aurora.img`：用于打开 NO_AVB 的旧版官方 ABL（来自 OS3.0.6.0.WNACNXM 全量 OTA，2026-01-13）。
- `firmware/abl_candidates/`：8 个国行官方 ABL 候选（近 5 个版本 + 3 个旧版备用）与 `candidates.txt`，哈希/来源见该目录 README。
- `scripts/abl_fallback.ps1`：ABL 候选自动回退脚本（PowerShell），由 `一键伪回锁.bat` 的 `[3]`/`[5]` 调用。
- `firmware/Fastboot_GPT_both4_A.bin`：A 槽零空洞 NO_AVB GPT4（`vbmeta_a -> xbmeta_a`；无 `pvmfw` 分区）。
- `restore/`：原厂 A 槽 GPT4、原厂 `boot` 与原厂 ABL，用于一键还原。

## 关键哈希

```text
firmware/AURORA_PABL-FB_lossless_boot.img
SHA-256: b57731c0774ff1a3a734996793723e4d08a92ae3cae369bee76557ae33282681

firmware/uefi_aurora_nosb_v4.img
SHA-256: fd4e927c4f59844164481e010d7167f27938b4013678cd7b19db0b0ad53a30ba

firmware/abl_OS3.0.6.0.WNACNXM_aurora.img
SHA-256: 3f01cef5caf4d7115d0272ab467f2c8c0f1ab695a2fc87081763c3563f67c437

firmware/Fastboot_GPT_both4_A.bin
SHA-256: d83060bda751ff745b05e99db164c8c80f4c738c3f1cd9d2cbbf5a367dbbf13c

restore/Fastboot_GPT_both4_stock_A.bin
SHA-256: 591ecf823dcff4a9cca61755ff627fd95b17c3957a28ad8a55849a98f5431f89

restore/boot_OS4.0.2.0.XNACNXM_aurora.img
SHA-256: b832c8cea8b87a7869e8358352bec36d9070dcd66995479e67815dde8c2f84ad

restore/abl_OS4.0.2.0.XNACNXM_aurora.img
SHA-256: f0e89c771ef45a136d667aa291279ae8b4cd7d10141623aeae8b387460f56097
```

ABL 候选（8 个版本）的哈希与来源见 `firmware/abl_candidates/README.md`。

## 使用前准备

1. 完整解压压缩包到普通目录，不要在压缩包里直接双击。
2. 电脑安装或放入 `platform-tools`：将 Google platform-tools 解压到本目录的 `platform-tools\`，或把 `adb`/`fastboot` 加到 PATH。
3. 手机保持已解锁 Bootloader，电量大于 50%，开启 USB 调试，并授予 FinaSU/KernelSU 的 Shell Root 权限。
4. 先做备份：在菜单选 `[2]`，或按 README 下方的 ADB root 命令手工备份。没有 `backup_aurora\boot_a.img` 与 `backup_aurora\abl_a.img` 时，脚本会拒绝刷入。

## 操作顺序

1. 双击 `一键伪回锁.bat`。
2. 选 `[1]`：`fastboot boot uefi_aurora_nosb_v4.img` 非破坏性测试。检查 N1 面板显示（1440×3200）、顶部安全区、音量键与 USB Fastboot。
3. 选 `[2]`：ADB Root 备份当前分区到 `backup_aurora\`。
4. 选 `[3]`：输入 `AURORA` 确认，脚本自动执行：
   - `fastboot flash abl firmware/abl_OS3.0.6.0.WNACNXM_aurora.img`
   - `fastboot flash boot firmware/AURORA_PABL-FB_lossless_boot.img`
   - `fastboot flash partition:4 firmware/Fastboot_GPT_both4_A.bin`
   - `fastboot reboot`
   - 等待设备并检查 PABL-FB：`pabl-fb-device=sm8650/xiaomi-aurora` 且 `noavb-supported=yes` 才算通过；否则自动按 `firmware/abl_candidates/candidates.txt` 顺序逐个刷入候选 ABL（跳过刚用过的 `OS3.0.6.0.WNACNXM`），重新检查直到进入 PABL-FB。全部候选失败会提示还原原厂。
   - 也可以随时在主菜单选 `[5]` 单独运行 ABL 候选自动回退。
5. 首次进入 PABL-FB：等待 10 秒同意非商业协议；`PABL Settings` 将 `Primary Boot OS` 设为 `Android (Trailing Boot)`；返回选 `START`。
6. 如果默认 GREEN 无法解密 `/data`，不要清数据。在 PABL Fastboot 执行：
   ```text
   fastboot oem noavb-orange 1
   fastboot oem boot-android
   ```
7. 进入 Android 后，按需安装 `pabl_ota_bridge.zip` 支持 OTA（未随本离线包提供）。

## ABL 候选与自动回退

- 候选清单：`firmware/abl_candidates/candidates.txt`（按从上到下的顺序尝试）。当前收录 8 个国行官方 ABL：`OS4.0.2.0`、`OS3.0.306.0`、`OS3.0.305.0`、`OS3.0.304.0`、`OS3.0.7.0`（近 5 个版本）+ `OS3.0.6.0`（原推荐）、`OS3.0.5.0`、`OS3.0.4.0`。
- `OS3.0.308.0.WNACNXM` 暂未收录：XMFirmwareUpdater 未发布其固件小包，可访问的全量 OTA 镜像返回 404；如后续取得官方 `abl`，放入目录并追加到 `candidates.txt` 即可。
- **关于 `noavb-supported`**：它是 PABL-FB UEFI 的编译期 PCD（本机型固定 `TRUE`），**不随 ABL 版本变化**，不能直接当作“ABL 是否支持 NO_AVB”的判断。脚本的真正判定是“候选 ABL 刷入并重启后，能否再次进入 PABL-FB Fastboot（`pabl-fb-device=sm8650/xiaomi-aurora`）并返回 `noavb-supported=yes`，且 `vb-mode` 为 `noavb-*`”。若仍停/回到原厂 ABL Fastboot（该变量查不到）就继续下一个候选。
- 自动回退只支持 `aurora` / A 槽 / 已解锁；`fastboot getvar anti` 大于 0 时会中止。脚本只做 `fastboot flash abl` 与重启，不调用 PABL 的 `flashing unlock_critical`（会写 `misc` 的 `RECOVERY_WIPE_DATA` 标记，存在清数据风险）；如果当前在 PABL-FB Fastboot，会先 `fastboot reboot bootloader` 切回原厂 Bootloader 再刷。
- 脚本会把 `Primary Boot OS` 设为 `pabl` 以便检测；进入 PABL-FB 后可按正常流程改回 `Android (Trailing Boot)`。
- 机制已通过 PowerShell + mock fastboot 的离线状态机验证；**尚未在真机验证**，首次使用请先备份。

## 还原原厂

双击 `一键还原原厂.bat`，或主菜单选 `[4]`，输入 `RESTORE` 确认（若当前在 PABL-FB Fastboot，请先执行 `fastboot reboot bootloader` 切回原厂 Bootloader；`[4]` 会拒绝在 PABL-FB Fastboot 下操作）。顺序为：

```text
fastboot flash partition:4 restore/Fastboot_GPT_both4_stock_A.bin
fastboot flash boot restore/boot_OS4.0.2.0.XNACNXM_aurora.img
fastboot flash abl restore/abl_OS4.0.2.0.XNACNXM_aurora.img
fastboot reboot
```

## 安全红线

- 不要执行 `fastboot -w`、`fastboot erase userdata`、`fastboot erase metadata`、`fastboot --set-active`。
- 不要在 PABL-FB Fastboot 下执行 `fastboot flashing unlock_critical` / `unlock`（PABL 的实现会写入 `RECOVERY_WIPE_DATA`，可能清数据）；自动回退脚本不会调用它们。
- 在完整恢复原厂 GPT、原厂 boot、原厂 ABL 并确认可正常开机前，不要执行 `fastboot oem lock`。
- PABL-FB 阶段软件温控不完整，不要在高温、低温或无人看管时长时间停留充电。
- 本包只覆盖 A 槽；B 槽需另做对应 GPT 与恢复文件。
- 首次真机刷入建议先做非破坏性 `fastboot boot` 测试；如测试不通过，不要继续写入。
- 本包面向 小米 14 Ultra（aurora / SM8650），**不要用于红米 K80 / K80 Pro 或其它机型**。
- 本适配尚未在真机完成验证（仅完成构建、静态校验与离线模拟）；请先备份再试。

## 手工备份命令（不依赖菜单 [2]）

手机开启 USB 调试并允许 root 后，在电脑 PowerShell 执行：

```powershell
adb shell
su
mkdir -p /sdcard/Download/aurora_backup
for p in boot_a boot_b init_boot_a init_boot_b vendor_boot_a vendor_boot_b dtbo_a dtbo_b vbmeta_a vbmeta_b vbmeta_system_a vbmeta_system_b abl_a abl_b xbl_a xbl_b uefi_a uefi_b persist modemst1 modemst2 fsg fsc devinfo; do dd if=/dev/block/by-name/$p of=/sdcard/Download/aurora_backup/$p.img; done
exit
exit
adb pull /sdcard/Download/aurora_backup C:\aurora_guide\backup_aurora
```
