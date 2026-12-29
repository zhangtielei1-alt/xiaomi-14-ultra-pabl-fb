param(
  [string]$GuideDir = "",
  [string]$Fastboot = "fastboot",
  [switch]$AfterFlash,
  [string]$SkipVersion = "",
  [switch]$Force,
  [switch]$NoPrompt,
  [int]$WaitSeconds = 60
)

$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

function Write-Line([string]$Text = "") { Write-Host $Text }

if ([string]::IsNullOrWhiteSpace($GuideDir)) {
  $GuideDir = Split-Path -Parent $PSScriptRoot
}
try { $GuideDir = (Resolve-Path -LiteralPath $GuideDir).Path }
catch { Write-Host "[错误] 找不到引导包目录: $GuideDir"; exit 2 }

if (Test-Path -LiteralPath $Fastboot) {
  $Fastboot = (Resolve-Path -LiteralPath $Fastboot).Path
} else {
  $cmd = Get-Command $Fastboot -ErrorAction SilentlyContinue
  if ($null -eq $cmd) {
    Write-Host "[错误] 找不到 fastboot 可执行文件: $Fastboot"
    exit 2
  }
  $Fastboot = $cmd.Source
}

$candDir = Join-Path (Join-Path $GuideDir "firmware") "abl_candidates"
$candFile = Join-Path $candDir "candidates.txt"

function Invoke-FB([string[]]$ArgList) {
  try {
    $lines = & $Fastboot @ArgList 2>&1 | ForEach-Object { $_.ToString() }
    if ($null -eq $lines) { return "" }
    return ($lines -join "`n")
  } catch {
    return "ERROR: " + $_.Exception.Message
  }
}

function Get-FBVar([string]$Name) {
  $out = Invoke-FB @('getvar', $Name)
  $pat = '^\s*(?:\(bootloader\)\s*)?' + [regex]::Escape($Name) + ':\s*(.*?)\s*$'
  foreach ($line in ($out -split "`r?`n")) {
    if ($line -match $pat) {
      $val = $Matches[1].Trim()
      if ($val -ne "") { return $val }
    }
  }
  return $null
}

function Get-FastbootDevices {
  $out = Invoke-FB @('devices')
  foreach ($line in ($out -split "`r?`n")) {
    if ($line -match '^\s*\S+\s+fastboot\s*$') { return $true }
  }
  return $false
}

function Wait-FB([int]$Seconds) {
  $deadline = (Get-Date).AddSeconds($Seconds)
  while ($true) {
    if (Get-FastbootDevices) { return $true }
    if ((Get-Date) -ge $deadline) { return $false }
    Start-Sleep -Milliseconds 1200
  }
}

function Wait-FBDisappear([int]$Seconds) {
  $deadline = (Get-Date).AddSeconds($Seconds)
  while ($true) {
    if (-not (Get-FastbootDevices)) { return $true }
    if ((Get-Date) -ge $deadline) { return $false }
    Start-Sleep -Milliseconds 700
  }
}

function Test-PablRunning {
  $v = Get-FBVar 'pabl-fb-device'
  if ($null -eq $v) { return $false }
  return ($v -match 'xiaomi-aurora')
}

function Test-NoAvbYes {
  $v = Get-FBVar 'noavb-supported'
  if ($null -eq $v) { return $false }
  return ($v.Trim().ToLower() -eq 'yes')
}

function Get-FBStateText {
  $slot = Get-FBVar 'current-slot'; if ($null -eq $slot) { $slot = '?' }
  $un = Get-FBVar 'unlocked'; if ($null -eq $un) { $un = '?' }
  $pabl = Get-FBVar 'pabl-fb-device'; if ($null -eq $pabl) { $pabl = '-' }
  $na = Get-FBVar 'noavb-supported'; if ($null -eq $na) { $na = '-' }
  $vb = Get-FBVar 'vb-mode'; if ($null -eq $vb) { $vb = '-' }
  $pb = Get-FBVar 'primary-boot-os'; if ($null -eq $pb) { $pb = '-' }
  return ("slot={0} unlocked={1} pabl-fb-device={2} noavb-supported={3} vb-mode={4} primary-boot-os={5}" -f $slot, $un, $pabl, $na, $vb, $pb)
}

function Wait-ForManualFastboot([string]$Message) {
  if ($NoPrompt) { return $false }
  for ($i = 0; $i -lt 2; $i++) {
    Write-Host ""
    Write-Host $Message
    $resp = Read-Host "进入 Fastboot 后按回车继续重试；输入 Q 退出"
    if ($null -ne $resp -and $resp.Trim().ToLower() -eq "q") { return $false }
    if (Wait-FB 20) { return $true }
    Write-Host "[超时] 仍未检测到 Fastboot 设备。"
  }
  return $false
}

function Wait-DeviceAfterReboot([int]$Seconds) {
  [void](Wait-FBDisappear 12)
  if (Wait-FB $Seconds) { return $true }
  return (Wait-ForManualFastboot "[超时] 手机重启后没有回到 Fastboot。请查看手机屏幕；若未进入 PABL-FB，请长按 音量下 + 电源 进入原厂 Bootloader Fastboot。")
}

function Test-Preconditions {
  $prod = Get-FBVar 'product'
  if ($prod -and ($prod -notmatch '(?i)aurora')) {
    Write-Host "[中止] 设备 product=$prod，不是 aurora；刷错机型可能变砖，已停止。"
    return $false
  }
  $slot = Get-FBVar 'current-slot'
  if ($slot -and ($slot.Trim().ToLower() -ne "a")) {
    Write-Host "[中止] 当前槽位不是 A（current-slot=$slot）。本脚本只支持 A 槽。"
    return $false
  }
  $un = Get-FBVar 'unlocked'
  if ($un) {
    $u = $un.Trim().ToLower()
    if ($u -eq "no" -or $u -eq "false" -or $u -eq "0") {
      Write-Host "[中止] 设备未解锁（unlocked=$un），无法刷入 ABL。"
      return $false
    }
  }
  $anti = Get-FBVar 'anti'
  if ($anti -and ($anti -match '^\d+$') -and ([int]$anti -gt 0)) {
    Write-Host "[中止] fastboot getvar anti=$anti（大于 0），降级 ABL 有触发 ARB 的风险，已停止自动回退。"
    return $false
  }
  return $true
}

function Switch-ToStockBootloader {
  if (-not (Test-PablRunning)) { return $true }
  Write-Host "  当前处于 PABL-FB Fastboot；先切回原厂 Bootloader Fastboot 再刷 ABL（不调用 PABL critical 解锁，避免触发数据清除标记）。"
  [void](Invoke-FB @('oem', 'set-primary-boot', 'pabl'))
  [void](Invoke-FB @('reboot', 'bootloader'))
  [void](Wait-FBDisappear 15)
  if (-not (Wait-FB 40)) {
    if (-not (Wait-ForManualFastboot "[超时] 未检测到 Bootloader Fastboot。请长按 音量下 + 电源 进入 Fastboot。")) { return $false }
  }
  if (Test-PablRunning) {
    Write-Host "[中止] 仍处于 PABL-FB Fastboot，没有切到原厂 Bootloader。为避免 PABL critical 解锁/清数据风险，已停止；请手动重启到 Bootloader 后重试。"
    return $false
  }
  return $true
}

Write-Host "================================================================"
Write-Host " 小米 14 Ultra (aurora) ABL 候选自动回退"
if ($AfterFlash) {
  Write-Host " 模式：刷入后检查（noavb-supported=yes 即通过；否则自动回退）"
} else {
  Write-Host " 模式：独立回退（按候选清单顺序尝试 ABL）"
}
Write-Host "================================================================"

if (-not (Test-Path -LiteralPath $candFile)) {
  Write-Host "[错误] 找不到候选清单: $candFile"
  exit 2
}

$candidates = @()
foreach ($raw in (Get-Content -LiteralPath $candFile -Encoding UTF8)) {
  $line = $raw.Trim()
  if ($line -eq "" -or $line.StartsWith("#")) { continue }
  $parts = $line.Split('|')
  if ($parts.Count -lt 3) { continue }
  $version = $parts[0].Trim()
  $file = $parts[1].Trim()
  $sha = $parts[2].Trim()
  $note = ""
  if ($parts.Count -ge 4) { $note = $parts[3].Trim() }
  $path = Join-Path $candDir $file
  $valid = $false
  if (Test-Path -LiteralPath $path) {
    try {
      $h = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLower()
      $valid = ($h -eq $sha.ToLower())
    } catch { $valid = $false }
  }
  $candidates += [pscustomobject]@{
    Version = $version; File = $file; Path = $path; Sha = $sha; Note = $note; Valid = $valid
  }
}
if ($candidates.Count -eq 0) {
  Write-Host "[错误] 候选清单为空: $candFile"
  exit 2
}

if ($AfterFlash) {
  Write-Host "等待设备重启进入 PABL-FB（最多 $WaitSeconds 秒）..."
  [void](Wait-FBDisappear 15)
  if (-not (Wait-FB $WaitSeconds)) {
    $msg = "[超时] 未检测到 Fastboot 设备。请查看手机屏幕：若已显示 PABL-FB 菜单，请确认 USB 线/驱动，并进入 PABL-FB 的 Fastboot；若未进入 PABL-FB，请按 音量下 + 电源 进入原厂 Fastboot。"
    if (-not (Wait-ForManualFastboot $msg)) { exit 3 }
  }
  Write-Host ("重启后状态: " + (Get-FBStateText))
  if (Test-PablRunning) {
    $vb0 = Get-FBVar 'vb-mode'
    if ($vb0 -and ($vb0 -match '^avb2-')) {
      Write-Host "[中止] PABL-FB 已启动但 vb-mode=$vb0：当前 GPT 不是 NO_AVB（vbmeta_a 仍在）。ABL 回退不能解决，请先确认 Fastboot_GPT_both4_A.bin 已写入 partition:4；若当前在 PABL-FB Fastboot，请先 fastboot reboot bootloader 再处理。"
      exit 4
    }
  }
  if ((Test-PablRunning) -and (Test-NoAvbYes)) {
    Write-Host "[OK] 已进入 PABL-FB，noavb-supported=yes，当前 ABL 可用。"
    Write-Host "请继续按 README 操作（接受协议、设置 Primary Boot OS 等）。"
    exit 0
  }
  Write-Host "[!] 当前未满足 PABL-FB 且 noavb-supported=yes；开始 ABL 候选自动回退。"
} else {
  if (-not (Get-FastbootDevices)) {
    if (-not (Wait-FB 5)) {
      if (-not (Wait-ForManualFastboot "未检测到 Fastboot 设备。请让手机进入 Fastboot（PABL-FB 或原厂 Bootloader）。")) { exit 3 }
    }
  }
  Write-Host ("当前状态: " + (Get-FBStateText))
  if (Test-PablRunning) {
    $vb0 = Get-FBVar 'vb-mode'
    if ($vb0 -and ($vb0 -match '^avb2-')) {
      Write-Host "[中止] PABL-FB 正在运行但 vb-mode=$vb0：当前 GPT 不是 NO_AVB（vbmeta_a 仍在），ABL 回退不能解决。请先刷入 NO_AVB GPT。"
      exit 4
    }
  }
  if ((Test-PablRunning) -and (Test-NoAvbYes)) {
    if (-not $Force) {
      if ($NoPrompt) {
        Write-Host "当前 PABL-FB 已正常（noavb-supported=yes）；非强制模式退出。"
        exit 0
      }
      $r = Read-Host "当前 PABL-FB 已正常（noavb-supported=yes），通常无需回退。输入 Y 仍要逐个尝试候选 ABL"
      if ($null -eq $r -or $r.Trim().ToLower() -ne "y") {
        Write-Host "已退出。"
        exit 0
      }
    }
  }
}

if (-not (Get-FastbootDevices)) {
  if (-not (Wait-ForManualFastboot "未检测到 Fastboot 设备。请让手机进入 Fastboot。")) { exit 3 }
}
if (-not (Test-Preconditions)) { exit 3 }

$attemptTotal = 0
foreach ($c in $candidates) {
  if (-not $c.Valid) { continue }
  if ($SkipVersion -and (($c.Version -ieq $SkipVersion) -or ($c.File -ieq $SkipVersion))) { continue }
  $attemptTotal++
}
if ($attemptTotal -eq 0) {
  Write-Host "[错误] 没有可用的候选 ABL 文件（或全部被跳过/哈希不匹配）。"
  exit 2
}

$tried = 0
foreach ($c in $candidates) {
  if (-not $c.Valid) {
    Write-Host ("[跳过] {0}：文件缺失或 SHA-256 不匹配" -f $c.Version)
    continue
  }
  if ($SkipVersion -and (($c.Version -ieq $SkipVersion) -or ($c.File -ieq $SkipVersion))) {
    Write-Host ("[跳过] {0}（刚刚已尝试过）" -f $c.Version)
    continue
  }
  $tried++
  Write-Host ""
  Write-Host ("[{0}/{1}] 尝试候选 ABL：{2}  {3}" -f $tried, $attemptTotal, $c.Version, $c.Note)

  if (-not (Get-FastbootDevices)) {
    if (-not (Wait-FB 5)) {
      if (-not (Wait-ForManualFastboot "未检测到 Fastboot 设备。请让手机进入 Fastboot。")) { exit 3 }
    }
  }
  if (-not (Switch-ToStockBootloader)) { exit 3 }
  if (-not (Test-Preconditions)) { exit 3 }

  Write-Host ("  刷入 {0} ..." -f $c.File)
  $out = Invoke-FB @('flash', 'abl', $c.Path)
  if ($out -match '(?i)FAILED|error') {
    Write-Host "[失败] fastboot flash abl 返回错误："
    Write-Host $out
    exit 3
  }
  Write-Host "  写入成功，重启并等待设备..."
  [void](Invoke-FB @('reboot'))
  if (-not (Wait-DeviceAfterReboot $WaitSeconds)) { exit 3 }

  Write-Host ("重启后状态: " + (Get-FBStateText))
  if (Test-PablRunning) {
    $vb = Get-FBVar 'vb-mode'
    if ($vb -and ($vb -match '^avb2-')) {
      Write-Host "[中止] PABL-FB 已启动但 vb-mode=$vb：当前 GPT 不是 NO_AVB（vbmeta_a 仍在）。ABL 回退不能解决，请先重新刷入 Fastboot_GPT_both4_A.bin；若当前在 PABL-FB Fastboot，请先 fastboot reboot bootloader 再处理。"
      exit 4
    }
  }
  if ((Test-PablRunning) -and (Test-NoAvbYes)) {
    Write-Host ""
    Write-Host ("[OK] 候选 ABL 可用：{0}" -f $c.Version)
    Write-Host ("     文件: {0}" -f $c.File)
    Write-Host ("     SHA-256: {0}" -f $c.Sha)
    Write-Host ("     状态: " + (Get-FBStateText))
    Write-Host "已把 Primary Boot OS 保持为 pabl 以便检测；进入 PABL-FB 后可自行改回 Android (Trailing Boot)。"
    exit 0
  }
  $na = Get-FBVar 'noavb-supported'
  if ($null -eq $na) { $na = "未返回" }
  Write-Host ("  该候选未能进入 PABL-FB/noavb-supported=yes（noavb-supported={0}）；继续下一个候选。" -f $na)
}

Write-Host ""
Write-Host "[失败] 所有候选 ABL 均未能让 PABL-FB 正常启动（noavb-supported=yes）。"
Write-Host "请保持或进入 Fastboot，运行 一键还原原厂.bat 恢复原厂 GPT / boot / ABL；若当前处于 PABL-FB Fastboot，请先执行 fastboot reboot bootloader 切到原厂 Bootloader Fastboot。"
Write-Host "恢复原厂并确认可开机前，不要执行回锁。"
exit 1
