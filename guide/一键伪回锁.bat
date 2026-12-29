@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1
cd /d "%~dp0"
title 小米 14 Ultra PABL-FB 引导工具（离线版）

set "FB=fastboot"
set "ADB=adb"
if exist "platform-tools\fastboot.exe" set "FB=platform-tools\fastboot.exe"
if exist "platform-tools\adb.exe" set "ADB=platform-tools\adb.exe"
set "PS=powershell"
if exist "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "ABLFALLBACK=scripts\abl_fallback.ps1"
set "ABLCAND=firmware\abl_candidates\candidates.txt"

set "IMG=firmware\uefi_aurora_nosb_v4.img"
set "PACK=firmware\AURORA_PABL-FB_lossless_boot.img"
set "OLDABL=firmware\abl_OS3.0.6.0.WNACNXM_aurora.img"
set "GPTA=firmware\Fastboot_GPT_both4_A.bin"
set "RGPT=restore\Fastboot_GPT_both4_stock_A.bin"
set "RBOOT=restore\boot_OS4.0.2.0.XNACNXM_aurora.img"
set "RABL=restore\abl_OS4.0.2.0.XNACNXM_aurora.img"
set "NEED_MISSING=0"

for %%F in ("%IMG%" "%PACK%" "%OLDABL%" "%GPTA%" "%RGPT%" "%RBOOT%" "%RABL%" "%ABLFALLBACK%" "%ABLCAND%") do (
  if not exist %%F (
    echo [缺少文件] %%F
    set "NEED_MISSING=1"
  )
)

if /i "%~1"=="--restore-action" goto :DO_RESTORE

:MENU
cls
echo ================================================================================
echo Xiaomi 14 Ultra (aurora) PABL-FB 离线引导工具
echo 参照 pabl-fb-auto-relock 的安全流程制作；仅适用于国行 Xiaomi 14 Ultra / aurora / A 槽
echo ================================================================================
echo  [1] 非破坏性测试：fastboot boot PABL-FB（不写任何分区）
echo  [2] 只读备份当前分区到电脑 backup_aurora 目录（需开机 ADB Root）
echo  [3] 一键伪回锁：刷旧 ABL + 单文件无损引导镜像 + NO_AVB GPT4
echo  [4] 一键还原原厂：刷回原厂 GPT4 + 原厂 boot + 原厂 ABL
echo  [5] ABL 候选自动回退（PABL-FB 起不来 / noavb-supported 非 yes 时）
echo  [6] 退出
echo --------------------------------------------------------------------------------
echo  提示：首次使用请先做 [2] 备份，再执行 [1] 测试；[3] 会改写分区，并在 PABL-FB 检查失败时自动回退 ABL。
echo ================================================================================
if "%NEED_MISSING%"=="1" (
  echo.
  echo [警告] 上面的必需文件缺失，请完整解压整个压缩包，不要只单独复制 .bat！
  echo.
  pause
  goto :EOF
)
set "CH="
set /p "CH=请选择操作 [1-6]: "
if "%CH%"=="1" goto :TEST_BOOT
if "%CH%"=="2" goto :DO_BACKUP
if "%CH%"=="3" goto :DO_FLASH
if "%CH%"=="4" goto :DO_RESTORE
if "%CH%"=="5" goto :DO_ABL_FALLBACK
if "%CH%"=="6" exit /b 0
goto :MENU

:TEST_BOOT
call :TO_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
call :CHECK_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
echo.
echo 即将执行：%FB% boot %IMG%
echo 该命令只从内存引导 PABL-FB，不写入手机闪存。
pause
%FB% boot "%IMG%"
if errorlevel 1 (
  echo [失败] fastboot boot 返回错误。手机分区未被修改。
  goto :PAUSE_MENU
)
echo [OK] 已发送内存引导指令。观察手机是否出现 PABL-FB 菜单。
echo 测试完毕后长按电源键重启；若无法重启，按音量下+电源进入 Fastboot。
goto :PAUSE_MENU

:DO_BACKUP
echo.
echo 将使用 ADB + root 读取当前 A 槽关键分区，并拉回电脑 backup_aurora 目录。
echo 请确认手机已开机、已开启 USB 调试，并在 FinaSU/KernelSU 中允许 Shell Root。
pause
%ADB% devices | findstr /r /i "device$" >nul
if errorlevel 1 (
  echo [失败] 未检测到 ADB 设备。请连接数据线并在手机允许 USB 调试授权。
  goto :PAUSE_MENU
)
%ADB% push "scripts\backup_aurora.sh" /data/local/tmp/backup_aurora.sh
if errorlevel 1 (
  echo [失败] 推送备份脚本失败。
  goto :PAUSE_MENU
)
echo 正在手机端执行只读备份，可能需要 1-2 分钟...
%ADB% shell su -c "sh /data/local/tmp/backup_aurora.sh"
if errorlevel 1 (
  echo [失败] root 备份命令失败。请确认 FinaSU/KernelSU 已给 Shell Root 权限。
  echo 也可以按 README 里的 ADB root 命令手动备份。
  goto :PAUSE_MENU
)
if exist "backup_aurora" ren "backup_aurora" "backup_aurora_old_%RANDOM%"
%ADB% pull /sdcard/Download/aurora_backup backup_aurora
if errorlevel 1 (
  echo [失败] 拉取备份失败，请在手机 /sdcard/Download/aurora_backup 检查。
  goto :PAUSE_MENU
)
if not exist "backup_aurora\boot_a.img" (
  echo [警告] 已拉取目录，但未找到 boot_a.img，请人工检查 backup_aurora 内容。
) else (
  echo [OK] 备份已保存到：%CD%\backup_aurora
)
goto :PAUSE_MENU

:DO_FLASH
call :TO_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
call :CHECK_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
if not exist "backup_aurora\boot_a.img" (
  echo.
  echo [已拦截] 未找到 backup_aurora\boot_a.img。
  echo 请先执行菜单 [2] 完成只读备份，再回来刷入。
  goto :PAUSE_MENU
)
if not exist "backup_aurora\abl_a.img" (
  echo.
  echo [已拦截] 未找到 backup_aurora\abl_a.img。
  echo 请先执行菜单 [2] 完成只读备份，再回来刷入。
  goto :PAUSE_MENU
)
set "ANTI="
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar anti 2^>^&1') do (
  if /i "%%A"=="anti" set "ANTI=%%B"
)
if defined ANTI set "ANTI=!ANTI: =!"
if defined ANTI if not "!ANTI!"=="0" (
  echo.
  echo [已拦截] fastboot getvar anti=!ANTI!（大于 0），刷入旧 ABL 可能触发 ARB 熔断，已中止。
  echo 请勿继续刷旧版 ABL；恢复原厂后改用其它方案。
  goto :PAUSE_MENU
)
echo.
echo ================================================================================
echo 即将对以下设备刷入（会改写分区，但不清 userdata/metadata）：
echo   设备 product : !PRODUCT!
echo   当前槽位     : !SLOT!
echo   旧 ABL       : %OLDABL%
echo   单文件引导   : %PACK%
echo   NO_AVB GPT4  : %GPTA%
echo   ABL 回退候选 : firmware\abl_candidates\（PABL-FB 未启动 / noavb-supported 非 yes 时自动逐个尝试）
echo ================================================================================
echo 严禁在刷入过程中拔线或断电。确认继续请输入 AURORA：
set "CONFIRM="
set /p "CONFIRM=请输入 AURORA 确认："
if /i not "!CONFIRM!"=="AURORA" (
  echo 已取消。
  goto :PAUSE_MENU
)
echo.
echo [1/3] 刷入旧版 ABL（兼容 NO_AVB）...
%FB% flash abl "%OLDABL%"
if errorlevel 1 goto :FLASH_FAIL
echo [2/3] 刷入单文件无损尾随引导镜像（PABL-FB + 原厂 boot）...
%FB% flash boot "%PACK%"
if errorlevel 1 goto :FLASH_FAIL
echo [3/3] 刷入 NO_AVB 零空洞 GPT4...
%FB% flash partition:4 "%GPTA%"
if errorlevel 1 goto :FLASH_FAIL
echo.
echo [OK] 写入完成，正在重启进入 PABL-FB...
%FB% reboot
echo.
echo 等待并检查 PABL-FB：noavb-supported=yes 才通过；否则自动按候选清单尝试 ABL...
call :PS_ABL_CHECK_AFTER_FLASH
if errorlevel 1 goto :ABL_FALLBACK_FAILED
echo.
echo 首次进入 PABL-FB 后：
echo   1) 等待 10 秒并同意非商业许可协议；
echo   2) 进入 PABL Settings，把 Primary Boot OS 设为 Android (Trailing Boot)；
echo   3) 返回选择 START；若 /data 解密失败，尝试 fastboot oem noavb-orange 1 后 boot-android。
echo   进入 Android 后建议安装 pabl_ota_bridge.zip（未随本离线包提供）。
goto :PAUSE_MENU

:FLASH_FAIL
echo.
echo [失败] 写入阶段返回错误。
echo 如果手机仍能进入 Fastboot，请立刻运行菜单 [4] 一键还原原厂。
echo 如果手机无法进入 Fastboot，请用 9008/EDL 刷回官方 OS4.0.2.0.XNACNXM 固件。
goto :PAUSE_MENU

:DO_RESTORE
for %%F in ("%RGPT%" "%RBOOT%" "%RABL%") do (
  if not exist %%F (
    echo [缺少文件] %%F
    goto :PAUSE_MENU
  )
)
call :TO_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
call :CHECK_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
echo.
echo ================================================================================
echo 即将恢复原厂分区：原厂 GPT4、原厂 boot、原厂 ABL。
echo 该操作不主动清除 userdata；输入 RESTORE 确认继续：
set "CONFIRM="
set /p "CONFIRM=请输入 RESTORE 确认："
if /i not "!CONFIRM!"=="RESTORE" (
  echo 已取消。
  goto :PAUSE_MENU
)
echo [1/3] 恢复原厂 GPT4（先恢复 vbmeta_a）...
%FB% flash partition:4 "%RGPT%"
if errorlevel 1 goto :RESTORE_FAIL
echo [2/3] 恢复原厂 boot...
%FB% flash boot "%RBOOT%"
if errorlevel 1 goto :RESTORE_FAIL
echo [3/3] 恢复原厂 ABL...
%FB% flash abl "%RABL%"
if errorlevel 1 goto :RESTORE_FAIL
echo.
echo [OK] 原厂分区恢复完成，正在重启...
%FB% reboot
goto :PAUSE_MENU

:RESTORE_FAIL
echo.
echo [失败] 还原原厂过程中返回错误。请勿回锁 Bootloader。
echo 若无法进入 Fastboot，请使用 9008/EDL 刷入完整官方 OS4.0.2.0.XNACNXM 固件。
goto :PAUSE_MENU

:PS_ABL_CHECK_AFTER_FLASH
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%ABLFALLBACK%" -Fastboot "%FB%" -AfterFlash -SkipVersion "OS3.0.6.0.WNACNXM"
exit /b %ERRORLEVEL%

:DO_ABL_FALLBACK
if not exist "%ABLFALLBACK%" (
  echo [缺少文件] %ABLFALLBACK%
  goto :PAUSE_MENU
)
if not exist "%ABLCAND%" (
  echo [缺少文件] %ABLCAND%
  goto :PAUSE_MENU
)
echo.
echo ================================================================================
echo ABL 候选自动回退
echo 候选清单：%ABLCAND%
echo 将按清单顺序逐个刷入官方 ABL 候选并重启；进入 PABL-FB 且 noavb-supported=yes 才停止。
echo 不会调用 unlock_critical、不会清数据、不会回锁；但会多次改写 abl 并重启，请保持供电与数据线。
echo ================================================================================
pause
call :TO_FASTBOOT
if errorlevel 1 goto :PAUSE_MENU
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%ABLFALLBACK%" -Fastboot "%FB%"
if errorlevel 1 goto :ABL_FALLBACK_FAILED
goto :PAUSE_MENU

:ABL_FALLBACK_FAILED
echo.
echo [失败] 自动回退未通过（未进入 PABL-FB / noavb-supported 非 yes / GPT 不是 NO_AVB）。
echo 请保持或进入原厂 Bootloader Fastboot；若当前在 PABL-FB Fastboot，先执行 fastboot reboot bootloader。
echo 再运行菜单 [4] 一键还原原厂；恢复原厂并确认可开机前不要回锁。
goto :PAUSE_MENU

:TO_FASTBOOT
%ADB% devices | findstr /r /i "device$" >nul
if not errorlevel 1 (
  echo 检测到 ADB 设备，正在重启到 Bootloader...
  %ADB% reboot bootloader
  timeout /t 3 /nobreak >nul
)
set /a WAIT_COUNT=0
:WAIT_FB_LOOP
%FB% devices | findstr /r /i "fastboot$" >nul
if not errorlevel 1 exit /b 0
set /a WAIT_COUNT+=1
if !WAIT_COUNT! GEQ 30 (
  echo [失败] 未检测到 Fastboot 设备。
  echo 请关机后按住 音量下 + 电源 进入原厂 Fastboot，再回到菜单重试。
  exit /b 1
)
timeout /t 2 /nobreak >nul
goto :WAIT_FB_LOOP

:CHECK_FASTBOOT
set "SLOT="
set "PRODUCT="
set "PABLDEV="
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar current-slot 2^>^&1') do (
  if /i "%%A"=="current-slot" set "SLOT=%%B"
)
if defined SLOT set "SLOT=!SLOT: =!"
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar product 2^>^&1') do (
  if /i "%%A"=="product" set "PRODUCT=%%B"
)
if defined PRODUCT set "PRODUCT=!PRODUCT: =!"
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar pabl-fb-device 2^>^&1') do (
  if /i "%%A"=="pabl-fb-device" set "PABLDEV=%%B"
)
if defined PABLDEV set "PABLDEV=!PABLDEV: =!"
echo.
echo 设备信息：product=!PRODUCT! current-slot=!SLOT! pabl-fb-device=!PABLDEV!
if defined PABLDEV (
  echo [已拦截] 当前处于 PABL-FB Fastboot。请关机后按住 音量下 + 电源 进入原厂 Fastboot 再操作。
  exit /b 1
)
if /i not "!SLOT!"=="a" (
  echo [已拦截] 当前槽位不是 A（检测到 !SLOT!）。本离线包只支持 A 槽，不能直接刷入。
  exit /b 1
)
echo !PRODUCT! | findstr /i "aurora" >nul
if errorlevel 1 (
  echo [已拦截] 设备 product 不是 aurora（检测到 !PRODUCT!）。刷错机型可能变砖，已中止。
  exit /b 1
)
exit /b 0

:PAUSE_MENU
echo.
pause
goto :MENU
