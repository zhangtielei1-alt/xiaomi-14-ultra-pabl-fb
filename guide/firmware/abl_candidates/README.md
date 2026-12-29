# ABL 候选清单

`candidates.txt` 是自动回退使用的候选列表，格式为：

```text
版本|文件名|SHA-256|说明
```

脚本按从上到下的顺序尝试，可自行调整顺序、删除条目或追加新候选。

本目录共收录 8 个国行官方 ABL（均为 307200 字节 ELF32 ARM，SHA-256 已锁定）：

| 版本 | 构建 / 安全补丁 | SHA-256 |
| --- | --- | --- |
| `OS3.0.6.0.WNACNXM` | 2026-01-13 / 2026-01-01 | `3f01cef5caf4d7115d0272ab467f2c8c0f1ab695a2fc87081763c3563f67c437` |
| `OS3.0.5.0.WNACNXM` | 2025-11-28 / 2025-11-01 | `bcee2feab014e55f39885dcfe8a9294c5459a4921bb81ab464786012c6311c03` |
| `OS3.0.4.0.WNACNXM` | 2025-11-11 | `f7be20c6999e28524c2fa27a2b7f3fa0490a03d91da41c347ea0d3e2507a341f` |
| `OS3.0.7.0.WNACNXM` | 2026-01-28 / 2026-02-01 | `dd7d3457fbc0442553347d51802494de1c35d265c474b9d4d57cb77b0a9a5fc0` |
| `OS3.0.304.0.WNACNXM` | 2026-04-03 | `39875e87e76467021a08219e68bed1b71cf223c9f2a96f669f95ca7f18cd6c0d` |
| `OS3.0.305.0.WNACNXM` | 2026-05-28 | `ea16b5632de5ddd967938f9bbbc8767037b5b548875151196fe553e65c629d10` |
| `OS3.0.306.0.WNACNXM` | 2026-08-04 | `3a163a82d74e45f2b6b7c2ae9f28ab2ca04f5b89e83988908c56b7d64e6f6ffe` |
| `OS4.0.2.0.XNACNXM` | 2026-11-23 / 2026-11-01 | `f0e89c771ef45a136d667aa291279ae8b4cd7d10141623aeae8b387460f56097` |

- “近 5 个版本”指 `OS4.0.2.0`、`OS3.0.306.0`、`OS3.0.305.0`、`OS3.0.304.0`、`OS3.0.7.0`；另保留原推荐的 `OS3.0.6.0` 以及更早的 `OS3.0.5.0`、`OS3.0.4.0` 作为备用。
- `OS3.0.308.0.WNACNXM` 暂未收录：XMFirmwareUpdater 未发布其 firmware 小包，可访问的全量 OTA 镜像返回 404。后续如取得官方 `abl`，放入本目录并在 `candidates.txt` 追加一行即可。
- 来源：官方全量 OTA 的 `abl` 分区，或 XiaomiFirmwareUpdater 官方固件包（GitHub Releases）。所有文件均逐个校验 SHA-256 后才会刷入。

## 关于 noavb-supported

`fastboot getvar noavb-supported` 是 PABL-FB UEFI 内 `PcdPablNoAvbSupported` 的**编译期常量**（本机型固定为 `TRUE`，源码 `FastbootCmds.c` 中 `NoAvbSupportedVarStr = FixedPcdGetBool (PcdPablNoAvbSupported) ? "yes" : "no"`），**不随 ABL 版本变化**。因此它不能用来判断“某个 ABL 是否支持 NO_AVB”。

自动回退脚本实际使用的判定是：

1. 候选 ABL 刷入后正常重启；
2. 能再次枚举到 Fastboot，并且 `pabl-fb-device` 为 `sm8650/xiaomi-aurora`、`noavb-supported` 为 `yes`（说明 PABL-FB 已被该 ABL 正常加载）；
3. 同时 `vb-mode` 以 `noavb-` 开头（否则会提示 GPT 可能未写入 NO_AVB）。

若仍停留在原厂 ABL Fastboot（`noavb-supported` 查询失败/不是 yes），或 `vb-mode` 不对，脚本会按 `candidates.txt` 顺序继续尝试下一个 ABL。

## 安全约定

- 仅支持 `aurora` / A 槽 / 已解锁 Bootloader；读取 `fastboot getvar anti`，数值大于 0 时停止自动回退。
- 只执行 `fastboot flash abl`（在**原厂 Bootloader Fastboot** 下）与 `fastboot reboot`。
- 不调用 PABL-FB 的 `fastboot flashing unlock_critical`（该命令在 PABL 中会写 `misc` 的 `RECOVERY_WIPE_DATA` 标记，可能触发数据清除）；若当前处于 PABL-FB Fastboot，脚本会先 `fastboot reboot bootloader` 切回原厂 Bootloader 再刷。
- 不执行 `fastboot -w`、`erase userdata`、`erase metadata`，不修改 GPT，不回锁。
- 脚本会把 `Primary Boot OS` 设为 `pabl` 以便检测候选是否成功；进入 PABL-FB 后可按 README 改回 `Android (Trailing Boot)`。
- 本机制为离线模拟验证（mock fastboot 状态机）通过，尚未在真机验证；首次使用请先备份，并在 `fastboot boot` 可用的前提下谨慎测试。
