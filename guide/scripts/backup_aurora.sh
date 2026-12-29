#!/system/bin/sh
B=/sdcard/Download/aurora_backup
mkdir -p "$B" || exit 1
for p in boot_a boot_b init_boot_a init_boot_b vendor_boot_a vendor_boot_b dtbo_a dtbo_b vbmeta_a vbmeta_b vbmeta_system_a vbmeta_system_b abl_a abl_b xbl_a xbl_b uefi_a uefi_b persist modemst1 modemst2 fsg fsc devinfo; do
  if [ -e "/dev/block/by-name/$p" ]; then
    echo "backup $p"
    dd if="/dev/block/by-name/$p" of="$B/$p.img" 2>/dev/null
  fi
done
echo DONE
