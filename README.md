# TWRP 3.7 — OPPO A3s (CPH1803 / PBAM00)

Self-contained device tree for building **TWRP 3.7** against the **twrp-9.0** minimal
manifest. The phone is A-only (no `super`), has a dedicated `dtbo` partition, and
uses a stock 4.9.82 prebuilt kernel.

## 1. Sumber & kecocokan

| Item | Nilai |
|---|---|
| SoC | Qualcomm Snapdragon 450 (`msm8953`) |
| Stock OS | Android 8.1.0 / ColorOS V5.2.1 (`PBAM00_11_A.30_200722`) |
| Kernel | 4.9.82-perf+ (prebuilt `Image.gz` dari `boot_0`) |
| Resolusi | 720x1520, 320 dpi |
| Boot / recovery | 64 MiB masing-masing (mmcblk0p27 / p28) |
| dtbo | 8 MiB (mmcblk0p25) — prebuilt stock (2 entry) |
| Enkripsi | FDE (forceencrypt=footer) — **dimatikan di TWRP** (crypto off) |

## 2. Isi folder ini

```
twrp/device/oppo/cph1803/
├── Android.bp
├── AndroidProducts.mk
├── BoardConfig.mk
├── omni_cph1803.mk
├── device.mk
├── recovery.fstab
├── prebuilt/
│   ├── Image.gz     (kernel stock, 11.623.379 byte)
│   └── dtbo.img     (dtbo stock, 3.033.090 byte)
└── README.md
```

## 3. Cara build (Linux, bukan Windows)

```bash
# 1. Sync TWRP minimal manifest (twrp-9.0)
mkdir -p ~/twrp && cd ~/twrp
repo init -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_omni.git -b twrp-9.0
repo sync -c -j8

# 2. Salin device tree
cp -r /path/ke/twrp/device/oppo/cph1803  device/oppo/

# 3. Build
source build/envsetup.sh
lunch omni_cph1803-eng
mka recoveryimage -j$(nproc)
```

Output: `out/target/product/cph1803/recovery.img`

## 4. Cara flash (setelah bootloader unlock)

```bash
adb reboot bootloader
fastboot flash recovery recovery.img
fastboot flash dtbo prebuilt/dtbo.img   # kalau partisi dtbo ter-overwrite
fastboot reboot recovery
```

Atau boot langsung tanpa flash:

```bash
fastboot boot recovery.img
```

## 5. Catatan penting

- `TW_INCLUDE_CRYPTO := false` — TWRP tidak akan decrypt `/data` yang FDE.
  Untuk pasang custom ROM, **format /data** dari TWRP (Wipe → Format Data) dulu;
  ini juga menghapus enkripsi.
- Panel/touch: stock kernel sudah berisi driver panel + touch, jadi tidak perlu
  patch apa pun untuk boot TWRP. Jika layar blank, coba ganti
  `TARGET_RECOVERY_PIXEL_FORMAT` ke `"ABGR_8888"`.
- `TW_INPUT_BLACKLIST := "hbtp_vm"` supaya touch event dari hbtp tidak dobel.
- Jika `fastboot boot` ditolak ("not allowed") karena bootloader masih locked,
  lihat bagian unlock di bawah.

## 6. Unlock bootloader — temuan dari firmware & aboot

### Bukti yang sudah terverifikasi dari `aboot_0` (Little Kernel)

- `ro.oem_unlock_supported: true`
- `ro.boot.flash.locked: 1`, `ro.boot.vbmeta.device_state: locked`,
  `ro.boot.verifiedbootstate: green`, `ro.boot.veritymode: enforcing`
- `sys.oem_unlock_allowed: 0`
- String di `aboot_0` menunjukkan **LK mendukung unlock penuh**:
  - `get_unlock_ability: %d`
  - `oem unlock is not allowed` (error kalau ability=0)
  - `Press the Volume keys to select whether to unlock the bootloader, then the Power Button to continue.`
  - `UNLOCK THE BOOTLOADER` / `DO NOT UNLOCK THE BOOTLOADER`
  - `Device unlocked: %s`, `Device critical unlocked: %s`
  - `reset_device_info called.`, `DeviceInfo not initalized`
- Artinya: kalau ability=1, `fastboot flashing unlock` akan memunculkan dialog
  konfirmasi di layar (volume up/down + power).

### Langkah yang harus dijalankan dulu (read-only, aman)

```bash
adb reboot bootloader
fastboot oem device-info
fastboot flashing get_unlock_ability
fastboot getvar all
```

- `get_unlock_ability: 1` → langsung jalankan:
  ```bash
  fastboot flashing unlock
  # lalu konfirmasi di layar HP (Volume Up = unlock, Power = OK)
  fastboot flashing unlock_critical   # opsional, untuk flash critical partition
  ```
- `get_unlock_ability: 0` → toggle "OEM unlocking" harus diaktifkan dulu.
  Di ColorOS 5.2 opsi itu **disembunyikan** di Settings. Kemungkinan jalan:
  1. Cek **Settings → Additional Settings → Developer Options** — kalau "OEM unlocking"
     ada (meski jarang), nyalakan.
  2. Kalau tidak ada, coba aktifkan lewat ADB (kadang berhasil di firmware ini):
     ```bash
     adb shell settings put global oem_unlock_allowed 1
     adb reboot bootloader
     fastboot flashing get_unlock_ability
     ```
  3. Kalau tetap 0, opsi terakhir adalah **EDL mode + signed firehose programmer**
     OPPO (msm8953, `prog_emmc_firehose_8953_ddr.mbn` + `rawprogram0.xml` yang sudah
     ada di paket firmware). Dengan EDL kita bisa tulis `devinfo_0` (1 MiB, mmcblk0p29)
     — partisi ini saat ini **all zero** ("DeviceInfo not initialized"), yang justru
     menyebabkan ability=0. Menulis devinfo yang sudah di-set "unlockable" via EDL
     bisa mengaktifkan unlock.

### Peringatan

- Unlock bootloader **menghapus semua data** di `/data` (factory reset otomatis).
- Setelah unlock, `ro.boot.verifiedbootstate` jadi `orange`, AVB verity non-enforcing.
- **Backup dulu** seluruh partisi (terutama `persist`, `modemst1/2`, `fsg`, `oem`,
  `oppodycnvbk`, `oppostanvbk`, `vm-*`) ke PC sebelum EDL; kalau devinfo/oem
  tertimpa salah, HP bisa brick.
- Secure boot aktif (verifiedbootstate green) → EDL **butuh programmer OPPO yang
  ditandatangani**; programmer generik Qualcomm tidak akan lolos autentikasi
  pada device ini. Paket firmware ini tidak menyertakan `.mbn`, jadi EDL hanya
  bisa dipakai kalau Anda punya OPPO MSM Download Tool / programmer OPPO.

### Rekomendasi urutan

1. Jalankan 3 perintah diagnostik fastboot di atas (aman, read-only).
2. Laporkan hasilnya (ability=0/1 dan output `oem device-info`).
3. Kalau ability=1 → unlock via dialog (mudah).
4. Kalau ability=0 → coba ADB toggle → EDL (dengan programmer OPPO) → atau
   layanan unlock berbayar yang memakai programmer OPPO.

---
Status: device tree siap build; menunggu (a) unlock bootloader, (b) mesin Linux
dengan TWRP minimal manifest twrp-9.0.