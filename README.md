# wmaker-dotfiles

Dotfiles + script cài đặt cho **WindowMaker** trên **Arch Linux / CachyOS**.

Repo này gồm cấu hình WindowMaker, dotfile cho một số ứng dụng, và một script cài
đặt tự động. Bạn **chỉ cần clone repo và chạy** `setup-gnustep.sh` — script tự cài
packages, build WindowMaker từ git master và deploy configs vào `~`.

![WindowMaker desktop](screenshots/wmaker.png)

## Mục lục

1. [Tính năng](#tính-năng)
2. [Yêu cầu hệ thống](#yêu-cầu-hệ-thống)
3. [Cài đặt nhanh](#cài-đặt-nhanh)
4. [Sau khi cài](#sau-khi-cài)
5. [Scripts phụ trợ](#scripts-phụ-trợ)
6. [Cấu trúc repo](#cấu-trúc-repo)
7. [Các package script sẽ cài](#các-package-script-sẽ-cài)
8. [Khắc phục sự cố](#khắc-phục-sự-cố)
9. [Ghi chú](#ghi-chú)

## Tính năng

- **WindowMaker mới nhất từ git master** — tự build từ nguồn, không dùng package pacman
- **Pywal đồng bộ màu** — wallpaper + theme áp dụng qua WM style, dunst, kitty, xterm, conky
- **Tray đầy đủ** — icon loa (pasystray) và app SNI-only (Equibop, Discord) qua snixembed
- **Nhiều dockapps** — wmclock, wmcore, wmnet, wmsystemtray, wmcirno (animated), ...
- **Chạy lại an toàn** — kiểm tra `--needed`, không cài lại những gì đã có

## Yêu cầu hệ thống

- Arch Linux hoặc CachyOS (pacman)
- Một AUR helper (`yay` hoặc `paru`) — script tự phát hiện; nếu chưa có sẽ hỏi cài `yay`
- Quyền `sudo`

## Cài đặt nhanh

```bash
git clone https://github.com/slimulv1/wmaker-dotfiles.git
cd wmaker-dotfiles
./setup-gnustep.sh
```

Script sẽ:

1. **Deploy configs** — copy `.config/*`, `GNUstep/`, `.Xresources` vào `~`, và
   `scripts/` vào `~/GNUstep/scripts/` (ghi đè file trùng tên — nên backup trước
   khi chạy). Các path tuyệt đối `/home/magnus` trong `GNUstep/` và `.Xresources`
   được tự viết lại thành `$HOME`; riêng `.config/` copy nguyên trạng.
2. **Cài core packages**, dockapps, nerd fonts, icon/cursor theme, media tools.
3. **Build & cài WindowMaker** từ git master.
4. **Verify** cấu hình WindowMaker và syntax của các script.

Bạn chỉ cần trả lời `y/n` cho từng bước; trả lời `n` sẽ bỏ qua phần tương ứng
(ví dụ không có AUR helper thì các package AUR bị bỏ qua). Trả lời `y` khi được hỏi
cài `yay` sẽ clone AUR và `makepkg -si` (tốn vài phút, cần `git` + `base-devel`).

*Thuật ngữ:* **dockapp** = tiện ích nhỏ gắn trong dock của WindowMaker;
**SNI** = StatusNotifierItem (còn gọi AppIndicator) — giao thức icon tray mới mà
WindowMaker không hiểu trực tiếp; **pywal/wal** = tool tạo bảng màu từ wallpaper,
còn **wpg (wpgtk)** = GUI wrapper quanh pywal dùng để áp wallpaper.

## Sau khi cài

- Khởi động lại X hoặc đăng nhập lại để áp dụng cursor theme & WindowMaker.
- `WPrefs` (từ root menu) để tinh chỉnh WindowMaker.
- `~/GNUstep/scripts/wallpaper.sh` để set wallpaper (đặt ảnh trong
  `~/Pictures/Wallpapers/`). *(Cần `wpg`/wpgtk — chưa được cài bởi setup, xem [Ghi chú](#ghi-chú).)*
- `~/GNUstep/scripts/keybinds.sh` để xem phím tắt.

## Scripts phụ trợ

| Script | Công dụng |
| --- | --- |
| `wallpaper.sh` | Chọn wallpaper + áp theme pywal lên toàn bộ app (cần `wpg`) |
| `wmwal.sh` | Áp palette wal vào WindowMaker style |
| `dunstwal.sh`, `kittywal.sh`, `xtermwal.sh`, `conkywal.sh` | Đồng bộ màu wal vào từng app |
| `keybinds.sh` | Bảng phím tắt (rofi launcher) |
| `screenshot.sh` | Chụp màn hình |
| `controls.sh` | Điều khiển âm lượng/độ sáng (phím XF86) |
| `fehbg.sh` | Set wallpaper với feh (được cập nhật bởi `wallpaper.sh`) |
| `set-icon-theme.sh` | Chọn icon theme kora theo sáng/tối |
| `update-opencode-theme.sh` | Tạo opencode theme từ màu wal hiện tại |
| `notify.sh` | Gửi thông báo (dùng bởi opencode background) |
| `do-wmaker-rebuild.sh` | Rebuild WindowMaker từ git master |
| `check-wmaker-update.sh` | Kiểm tra commit mới của WindowMaker |
| `Cachy-Update-Checker` | Kiểm tra cập nhật (chạy từ autostart) |
| `wm-build-lib.sh` | Thư viện dùng chung cho build WindowMaker |

## Cấu trúc repo

```
wmaker-dotfiles/
├── setup-gnustep.sh          # script cài đặt (chạy từ thư mục repo)
├── .Xresources               # Tokyo Night theme cho xterm + fix clipboard/backspace
├── .config/                  # dotfiles các ứng dụng
│   ├── rofi/                 #   launcher menu
│   ├── dunst/                #   notification daemon
│   ├── fastfetch/            #   system info
│   ├── picom/                #   compositor
│   ├── kitty/                #   terminal
│   └── fish/                 #   shell
├── GNUstep/                  # cấu hình WindowMaker
│   ├── Defaults/             #   WindowMaker, WMRootMenu, WPrefs, ...
│   └── Library/WindowMaker/  #   autostart, styles, icons, themes
├── screenshots/              # ảnh minh hoạ cho README
└── scripts/                  # script phụ trợ (xem bảng ở trên)
```

## Các package script sẽ cài

| Nhóm | Kho | Package |
| --- | --- | --- |
| Core | official | `feh rofi dunst conky picom sxhkd fcitx5 kitty scrot xclip playerctl light pacman-contrib fish fastfetch network-manager-applet blueman polkit-gnome thunar zenity xterm python-pywal16` |
| Build deps WindowMaker | official | `git make gcc autoconf automake libtool pkg-config gettext fontconfig giflib imagemagick libexif libjpeg-turbo libpng libtiff libwebp libx11 libxext libxft libxinerama libxmu libxpm libxrandr pango xorg-xset` |
| Dockapps | official | `wmclock wmcore wmnet wmnetload wmshutdown wmsystemtray` |
| Tray helpers | official | `pasystray snixembed` (bản pacman cài làm dependency; bản patched ở `~/.local/bin` thắng) |
| Dockapps | AUR | `wmbutton wmdots wmifs wmifinfo wmmemload wmmixer wmcpuload wmmemfree wmclockmon wmtime wmmon wmagnify libdockapp` |
| Icon theme | AUR | `kora-icon-theme` |
| Cursor theme | AUR | `bibata-cursor-theme` (default: `Bibata-Modern-Ice`) |
| Nerd fonts | official | `ttf-caskaydiacove-nerd ttf-firacode-nerd ttf-hack-nerd` |
| Media & fetch | official + AUR | `ffmpeg chafa` (official); `anifetch-cli` (AUR) |
| Khác | official + AUR | `light` (sudoers NOPASSWD), `betterlockscreen` (AUR) |

> **WindowMaker** tự được build từ source (https://github.com/window-maker/wmaker,
> git master), cài vào `/usr`. Không dùng package pacman `windowmaker`. Build mất
> vài phút; script tự cài đủ build dependencies.

### snixembed (patched source build)

snixembed 0.3.3 ở pacman có 2 bug khiến icon SNI (Equibop/Discord) hiện **quá to,
đầy cả 24px slot** so với các icon GTK (~14-16px):

1. Vòng lặp ARGB→RGBA chạy `i += 3` thay vì `i += 4` — hỏng alpha, glyph thành blob đặc.
2. `scale_pixbuf()` kéo giãn icon lấp kín slot, không padding.

Setup script build từ git (https://github.com/bbqsrc/snixembed), **tự áp patch rồi**
build, và cài vào `~/.local/bin` (đứng trước `/usr/bin` trong PATH) nên binary
patched luôn được dùng. Build cần `vala`, `libdbusmenu-gtk3`, `gtk3` — script chỉ
kiểm tra (báo lỗi) chứ không tự cài, nên nếu thiếu hãy `sudo pacman -S vala libdbusmenu-gtk3 gtk3`.

### wmcirno (source build)

Dockapp Cirno (nhân vật Touhou) hoạt hình, build từ git
(https://github.com/slimulv1/wmcirno), cài vào `~/.local/bin`. Cần `libdockapp`
(AUR) và các X dev libs.

## Khắc phục sự cố

**Icon Equibop quá to trong tray** — do bug snixembed 0.3.3 ở pacman; cài bản
patched (xem mục [snixembed](#snixembed-patched-source-build)). Sau khi thay,
kill snixembed cũ và khởi động lại Equibop để nó đăng ký lại.

**Không thấy icon tray** — `wmsystemtray` chỉ nhận icon qua giao thức **XEmbed**,
không hỗ trợ StatusNotifierItem (SNI/AppIndicator). App SNI-only phải chạy *sau* khi
`snixembed` đã đăng ký watcher — autostart đã sắp `snixembed` trước.

**Cursor không đổi trong khung cửa sổ WindowMaker** — WindowMaker không hỗ trợ
Xcursor; cursor (Bibata) chỉ hiện trong các ứng dụng client.

## Ghi chú

- **Path tuyệt đối**: các file trong `GNUstep/` và `.Xresources` có path
  `/home/magnus/...`; khi deploy script tự viết lại thành `$HOME`. Riêng `.config/`
  được copy nguyên trạng — `.config/fish/fish_variables` và
  `.config/rofi/wallpaper.rasi` vẫn hardcode `/home/magnus`; nếu `$HOME` của bạn
  khác, sửa tay hai file đó.
- **`sxhkd` và `fcitx5`** được cài và khởi động trong autostart nhưng repo không ship
  config riêng cho chúng.
- **`wallpaper.sh`** cần `wpg` (wpgtk, **AUR-only**) để áp wallpaper, nhưng setup
  chưa cài nó — cài thủ công (`yay -S wpgtk`) nếu cần dùng script này.
- **Không có AUR helper?** Trả lời `n` sẽ bỏ qua toàn bộ package AUR (dockapps,
  kora/bibata, anifetch-cli, betterlockscreen).
- **Chạy lại lần hai** — script kiểm tra `--needed`, không cài lại những gì đã có.
