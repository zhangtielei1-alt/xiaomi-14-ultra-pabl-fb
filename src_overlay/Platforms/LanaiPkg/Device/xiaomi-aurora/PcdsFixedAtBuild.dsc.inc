[PcdsFixedAtBuild.common]
  gArmTokenSpaceGuid.PcdSystemMemorySize|0x300000000        # 12GB baseline (RamPartitionDxe probes full RAM)

  # Xiaomi 14 Ultra (aurora) 1440x3200 LTPO CMD-Mode OLED (Panel_N1_42_02_0a_ltpo_dsc_cmd)
  gAndromedaPkgTokenSpaceGuid.PcdMipiFrameBufferWidth|1440
  gAndromedaPkgTokenSpaceGuid.PcdMipiFrameBufferHeight|3200

  # Display Caller
  gAndromedaPkgTokenSpaceGuid.PcdDisplayCallerExitDisableDisplay|TRUE
  gAndromedaPkgTokenSpaceGuid.PcdDisplayCallerStallBeforeEnable|1000

  # SMBIOS Info (Xiaomi 14 Ultra / aurora)
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemBrand|"Xiaomi"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemRetailSku|"24031PN0DC"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemRetailModel|"Xiaomi 14 Ultra"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemModel|"Xiaomi 14 Ultra"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosBoardModel|"aurora"

  gAndromedaPkgTokenSpaceGuid.PcdABLProduct|"aurora"
  gAndromedaPkgTokenSpaceGuid.PcdBootHwWdogGuard|TRUE

  # Top safe-area inset for centered punch-hole camera cutout (1440x3200)
  gQcomTokenSpaceGuid.PcdPablTopSafeAreaPx|120

[PcdsDynamicDefault.common]
  gEfiMdeModulePkgTokenSpaceGuid.PcdVideoHorizontalResolution|1440
  gEfiMdeModulePkgTokenSpaceGuid.PcdVideoVerticalResolution|3200
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupVideoHorizontalResolution|1440
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupVideoVerticalResolution|3200
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupConOutColumn|180  # 1440 / 8
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupConOutRow|168     # 3200 / 19
  gEfiMdeModulePkgTokenSpaceGuid.PcdConOutColumn|180       # 1440 / 8
  gEfiMdeModulePkgTokenSpaceGuid.PcdConOutRow|168          # 3200 / 19
