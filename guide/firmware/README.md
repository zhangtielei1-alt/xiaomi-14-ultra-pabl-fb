guide firmware/ restore/ 目录说明：

本目录二进制文件较大，未随源码仓库提交；请从成品引导包获取，或按仓库根 README 自行构建/提取：

- `uefi_aurora_nosb_v4.img`：PABL-FB v4 单文件前段镜像（`build.sh --device sm8650/xiaomi-aurora`）
- `AURORA_PABL-FB_lossless_boot.img`：`tools/pack_trailing` 生成的单文件无损尾随引导镜像
- `abl_OS3.0.6.0.WNACNXM_aurora.img`：aurora 旧版官方 ABL（OS3.0.6.0.WNACNXM 全量 OTA 的 `abl` 分区）
- `Fastboot_GPT_both4_A.bin`：NO_AVB GPT4（A 槽，`gpt_tool.py patch --mode noavb-rename --slot a --fastboot-both`）
- `abl_candidates/`：8 个官方 ABL 候选、`candidates.txt`（顺序+SHA-256）与说明；`scripts/abl_fallback.ps1` 自动回退使用。
