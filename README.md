# wmaker-dotfiles

Dotfiles + setup script cho **WindowMaker** trên **Arch Linux / CachyOS**.

Repo này gồm cấu hình WindowMaker, các dotfile cho một số ứng dụng, và một
script cài đặt tự động. Bạn **chỉ cần clone repo, cd vào, và chạy** `setup-gnustep.sh`
— script tự cài packages, build WindowMaker từ git và deploy configs vào `~`.

![WindowMaker desktop](screenshots/wmaker.png)

## Cài đặt nhanh

```bash
git clone https://github.com/slimulv1/wmaker-dotfiles.git
cd wmaker-dotfiles
./setup-gnustep.sh
```

Script sẽ:

1. **Deploy configs** — copy `.config/*`, `GNUstep/`, `.Xresources`, `scripts/` vào `~`
   (tự thay `/home/magnus` bằng `$HOME` của bạn).
2. **Cài core packages**, dockapps, nerd fonts, icon/cursor theme, media tools.
3. **Build & cài WindowMaker** từ git master (không dùng package pacman).
4. Verify config và syntax scripts.

Bạn chỉ cần trả lời `y/n` cho từng bước.

## Yêu cầu hệ thống

- Arch Linux hoặc CachyOS (pacman)
- Một AUR helper (`yay` hoặc `paru`) — script tự phát hiện; nếu chưa có sẽ hỏi cài `yay`
- Quyền `sudo`

## Các package script sẽ cài

### Core (official repo)
```
feh rofi dunst conky picom sxhkd fcitx5 kitty scrot xclip playerctl light
pacman-contrib fish fastfetch network-manager-applet blueman polkit-gnome
thunar zenity xterm python-pywal16
```

### WindowMaker build dependencies (official repo)
```
git make gcc autoconf automake libtool pkg-config gettext fontconfig giflib
imagemagick libexif libjpeg-turbo libpng libtiff libwebp libx11 libxext libxft
libxinerama libxmu libxpm libxrandr pango xorg-xset
```

> **WindowMaker** tự được build từ source:
> https://github.com/window-maker/wmaker (git master), cài vào `/usr`.
> Không dùng package pacman `windowmaker`.

### Dockapps (official repo)
```
wmclock wmcore wmnet wmnetload wmshutdown wmsystemtray
```

### System tray helpers (official repo)
`wmsystemtray` chỉ nhận icon qua giao thức **XEmbed** — không hỗ trợ
StatusNotifierItem (SNI/AppIndicator). Hai helper cần cài thêm:
```
pasystray   # icon loa (volume) cho tray — native libpulse, GTK3 StatusIcon → XEmbed
snixembed   # proxy SNI → XEmbed, để app SNI-only (Equibop, Discord) hiện trong tray
```
Cả hai được khởi động trong `autostart` (snixembed chạy trước các app SNI để chúng
phát hiện watcher và dùng đường SNI).

### snixembed (patched source build)
snixembed 0.3.3 ở pacman có 2 bug khiến icon SNI (Equibop/Discord) hiện **quá to,
đầy cả 24px slot** so với các icon GTK (~14-16px):
1. Vòng lặp ARGB→RGBA chạy `i += 3` thay vì `i += 4` — hỏng alpha, glyph thành blob đặc.
2. `scale_pixbuf()` kéo giãn icon lấp kín slot, không padding.

Setup script build bản đã vá từ git (https://github.com/bbqsrc/snixembed) và cài vào
`~/.local/bin` (đứng trước `/usr/bin` trong PATH), nên binary patched luôn được dùng.


### Dockapps (AUR)
```
wmbutton wmdots wmifs wmifinfo wmmemload wmmixer wmcpuload wmmemfree
wmclockmon wmtime wmmon wmagnify
libdockapp
```

### wmcirno (source build)
Animated Cirno dockapp, built from git (https://github.com/slimulv1/wmcirno) —
install into `~/.local/bin`. Requires `libdockapp` (AUR) + X dev libs.

### Icon theme (AUR)
```
kora-icon-theme
```

### Cursor theme (AUR)
```
bibata-cursor-theme     # default: Bibata-Modern-Ice
```

### Nerd fonts (official repo)
```
ttf-caskaydiacove-nerd ttf-firacode-nerd ttf-hack-nerd
```

### Media & terminal fetch (official repo + AUR)
```
ffmpeg chafa            # official repo
anifetch-cli            # AUR — animated terminal fetch (github.com/Notenlish/anifetch)
```

### Khác
- `light` — nhận sudoers rule `NOPASSWD` để điều chỉnh độ sáng
- `python-pywal16` — dùng bởi wal/pywal cho wallpaper & theme
- `betterlockscreen` (AUR) — lock screen, keybind `Mod4+Delete` (`betterlockscreen -l blur`)

## Cấu trúc repo

```
wmaker-dotfiles/
├── setup-gnustep.sh          # ← script cài đặt (chạy từ đây, không cần vào thư mục con)
├── .Xresources               # config xterm
├── .config/                  # dotfiles các ứng dụng
│   ├── rofi/
│   ├── dunst/
│   ├── fastfetch/
│   ├── picom/
│   ├── kitty/
│   └── fish/
├── GNUstep/                  # cấu hình WindowMaker
│   ├── Defaults/             #   WindowMaker, WMRootMenu, WPrefs, ...
│   └── Library/WindowMaker/  #   autostart, styles, icons, themes
├── screenshots/              # ảnh minh hoạ cho README
└── scripts/                  # script phụ trợ (wallpaper, keybinds, wal, ...)
    └── wm-build-lib.sh       #   thư viện dùng chung cho build WindowMaker
```

## Sau khi cài

- Khởi động lại X hoặc đăng nhập lại để áp dụng cursor theme & WindowMaker
- `WPrefs` (từ root menu) để tinh chỉnh WindowMaker
- `wallpaper.sh` để set wallpaper với pywal
- `scripts/keybinds.sh` để tùy chỉnh phím tắt

## Scripts phụ trợ (trong `scripts/`)

| Script | Công dụng |
| --- | --- |
| `wallpaper.sh` | Set wallpaper + tạo theme với pywal |
| `wmwal.sh` | Áp palette wal vào WindowMaker style |
| `dunstwal.sh`, `kittywal.sh`, `xtermwal.sh`, `conkywal.sh` | Đồng bộ màu wal vào từng app |
| `keybinds.sh` | Phím tắt |
| `screenshot.sh` | Chụp màn hình |
| `controls.sh` | Điều khiển âm lượng/độ sáng |
| `do-wmaker-rebuild.sh` | Rebuild WindowMaker từ git master |
| `check-wmaker-update.sh` | Kiểm tra commit mới của WindowMaker |

## Ghi chú

- Các file config trong repo có path tuyệt đối `/home/magnus/...`; khi deploy,
  script tự viết lại thành `$HOME` của máy bạn.
- WindowMaker không hỗ trợ Xcursor, nên cursor (Bibata) hiện trong các ứng dụng
  client chứ không phải khung cửa sổ WindowMaker.
- Nếu chạy script lần hai, nó sẽ kiểm tra `--needed` và không cài lại những gì
  đã có.
