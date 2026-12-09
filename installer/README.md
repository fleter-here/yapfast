# Yapfast untuk macOS — cara install

Ini Yapfast yang sudah dibuild, tinggal dipakai. **Tidak perlu Rust, tidak perlu
build dari source** di Mac temanmu.

**Berjalan di:** Mac Apple Silicon (M1 / M2 / M3 / M4 / M5) dengan macOS 11 ke atas.
Tidak jalan di Mac Intel, dan tidak jalan di Windows/Linux.

File di folder ini:

| File | Untuk apa |
| --- | --- |
| `Yapfast-0.5.0-macOS-arm64.dmg` | Installer-nya. Ini yang dikirim ke teman. |
| `SHA256SUMS` | Cek isi file nggak rusak pas dikirim. Opsional. |
| `build-installer.sh` | Buat kamu: bikin ulang `.dmg` ini setelah ubah kode. |
| `yapfast.icns` | Aset ikon yang dipakai script. |

---

## Cara install di Mac teman (3 langkah)

1. **Buka** `Yapfast-0.5.0-macOS-arm64.dmg` (double-click). Dia "mount" seperti
   flashdisk dan muncul jendela berisi ikon **Yapfast** dan shortcut **Applications**.

2. **Seret** ikon Yapfast ke Applications. Selesai — aplikasinya sekarang ada di
   Launchpad / `/Applications`.

3. **Buka pertama kali** — baca bagian Gatekeeper di bawah, karena macOS akan
   menolaknya di awal. (Ini normal, bukan error.)

> Kirim file-nya lewat apa saja (AirDrop, Google Drive, flashdisk) tetap jalan.
> AirDrop paling gampang. Kalau mau, cek dulu:
> `shasum -a 256 Yapfast-0.5.0-macOS-arm64.dmg` hasilnya harus sama dengan isi
> `SHA256SUMS`.

---

## Gatekeeper: "tidak bisa dibuka" / "damaged"

Aplikasi ini ditandatangani secara *ad-hoc* (bukan beli sertifikat Apple
Developer, belum di-notarize). Jadi macOS akan bilang **"Yapfast is damaged and
can't be opened"** atau **"developer cannot be verified"** saat pertama dibuka.

**Cara paling ampuh — jalankan sekali di Terminal** (Applications → Utilities → Terminal):

```sh
xattr -dr com.apple.quarantine /Applications/Yapfast.app
```

Itu melepas "stempel karantina" yang nempel karena file-nya diterima dari
komputer lain. Setelah itu Yapfast terbuka normal, dan cukup sekali saja.

Cara alternatif, kalau tidak mau Terminal:

- Coba **control-click** (klik kanan) ikon Yapfast → **Open** → **Open**. Ini hanya
  berhasil di macOS 14 ke bawah.
- Di **macOS 15 (Sequoia) ke atas** cara itu sudah tidak ada. Coba buka Yapfast
  sekali (pasti ditolak), lalu buka **System Settings → Privacy & Security**,
  scroll ke bawah, klik **"Open Anyway"** / **"Still Open"** di baris Yapfast.
- Kalau dua-duanya gagal, pakai cara Terminal di atas — itu paling pasti.

Tidak ada password admin, tidak ada yang di-install ke sistem selain copy app-nya
sendiri.

---

## Kalau mau dicoba tanpa login Discord

Yapfast bisa jalan dengan data contoh (mode preview), buat lihat tampilannya
dulu:

```sh
open -a /Applications/Yapfast.app --args --preview
```

---

## Yang perlu teman tahu soal versi ini

- ✅ Tampilan, login Discord, server, DM, baca & kirim chat, GIF, tema.
- ✅ **Panggilan suara (voice) sudah jalan** — mic & speaker lewat AudioQueue
  Apple. Saat pertama join, macOS akan minta izin mikrofon: klik **OK / Allow**.
  Kalau keburu ditolak: System Settings → Privacy & Security → Microphone →
  aktifkan Yapfast, lalu jalankan lagi perintah `xattr` di atas.
- ✅ **Notifikasi desktop sudah jalan** — banner muncul saat ada pesan, klik
  membuka percakapannya. Izin diminta sekali saat notifikasi pertama (hanya
  kalau app ada di /Applications, yang memang langkah install di atas).
- ⚠️ Video call / kamera dan share layar dengan suara aplikasi **belum** di build ini.
- ⚠️ Ikon menu bar, auto-start, dan keybind global baru jalan saat jendela fokus.

Simpelnya: chat aman, nelpon sudah bisa, meeting kamera belum.

---

## Untuk kamu (yang build), bikin ulang setelah ubah kode

Di folder `yapfast-main`, build dulu biner-nya sekali:

```sh
cargo build --locked --profile fast
```

Lalu bikin ulang installer:

```sh
bash installer/build-installer.sh
```

Script itu mengambil `target/fast/yapfast`, membungkusnya jadi `.app`, sign, dan
menulis `Yapfast-<versi>-macOS-arm64.dmg` baru di folder `installer/`. Versi dibaca
dari `Cargo.toml`.

> Catatan: ini khusus **arm64** (Apple Silicon). Build untuk Intel Mac butuh
> `libwebrtc` arsip `mac-x64` yang belum tersedia di sumber yang dipakai proyek
> ini (LiveKit belum publish arsip x64 untuk revisi yang di-pin), jadi tidak
> dibundel. Kalau temanmu Mac Intel, kabari — perlu jalur arsip lain.
