# wmaker-dotfiles

Dotfiles và script cài đặt WindowMaker trên Arch Linux / CachyOS.

![WindowMaker desktop](screenshots/wmaker.png)

## Cài đặt

```bash
git clone https://github.com/slimulv1/wmaker-dotfiles.git
cd wmaker-dotfiles
./setup-gnustep.sh
```

Script deploy configs vào `~`, cài packages, build WindowMaker từ git master.
Trả lời `y/n` cho từng bước; trả lời `n` để bỏ qua phần tương ứng.
Nếu chưa có AUR helper, script sẽ hỏi cài `yay`.

## Yêu cầu

- Arch Linux hoặc CachyOS
- `sudo`
- AUR helper (`yay`/`paru`) — nếu không có, script hỏi cài `yay`

## Packages

Script cài các gói sau:

- **Core**: `feh rofi dunst conky picom sxhkd fcitx5 kitty scrot xclip playerctl light pacman-contrib fish fastfetch network-manager-applet blueman polkit-gnome thunar zenity xterm python-pywal16`
- **Build WindowMaker**: `git make gcc autoconf automake libtool pkg-config gettext fontconfig giflib imagemagick libexif libjpeg-turbo libpng libtiff libwebp libx11 libxext libxft libxinerama libxmu libxpm libxrandr pango xorg-xset`
- **Dockapps**: `wmclock wmcore wmnet wmnetload wmshutdown wmsystemtray` (official); `wmbutton wmdots wmifs wmifinfo wmmemload wmmixer wmcpuload wmmemfree wmclockmon wmtime wmmon wmagnify libdockapp` (AUR)
- **Icon/Cursor**: `kora-icon-theme` (AUR), `bibata-cursor-theme` (AUR)
- **Nerd fonts**: `ttf-caskaydiacove-nerd ttf-firacode-nerd ttf-hack-nerd`
- **Media**: `ffmpeg chafa` (official); `anifetch-cli` (AUR)
- **Khác**: `light` (sudoers NOPASSWD), `betterlockscreen` (AUR)

### Build từ source

- **WindowMaker**: build từ git master (https://github.com/window-maker/wmaker), cài vào `/usr`. Không dùng package pacman `windowmaker`.
- **snixembed**: bản pacman 0.3.3 có bug icon SNI quá to (vòng lặp ARGB sai + scale không padding). Script build từ git (https://github.com/bbqsrc/snixembed) với patch, cài vào `~/.local/bin`. Cần `vala libdbusmenu-gtk3 gtk3`.
- **wmcirno**: dockapp hoạt hình, build từ git (https://github.com/slimulv1/wmcirno), cài vào `~/.local/bin`. Cần `libdockapp`.

## Sau khi cài

- Đăng nhập lại để áp dụng cursor theme.
- `WPrefs` để tinh chỉnh WindowMaker.
- Super + / để hiển thị keybinds
- Đặt ảnh trong `~/Pictures/Wallpapers/`, chạy `~/GNUstep/scripts/wallpaper.sh` Super + W để đổi wallpaper + đồng bộ màu. Cần `wpg` (wpgtk, AUR): `yay -S wpgtk`.

## Scripts

| Script | Công dụng |
| --- | --- |
| `wallpaper.sh` | Chọn wallpaper + áp màu lên toàn bộ (cần `wpg`) |
| `walgen.py` | Lấy 16 màu từ wallpaper (CIELAB k-means + hue anchors), ghi cache pywal |
| `wmwal.sh`, `dunstwal.sh`, `kittywal.sh`, `xtermwal.sh`, `conkywal.sh` | Đồng bộ màu vào từng app |
| `keybinds.sh` | Bảng phím tắt |
| `screenshot.sh` | Chụp màn hình |
| `controls.sh` | Âm lượng/độ sáng (phím XF86) |
| `set-icon-theme.sh` | Icon theme kora theo sáng/tối |
| `do-wmaker-rebuild.sh` | Rebuild WindowMaker |

## Cấu trúc

```
wmaker-dotfiles/
├── setup-gnustep.sh          # script cài đặt
├── .Xresources               # xterm (Tokyo Night)
├── .config/                  # rofi, dunst, picom, kitty, fish, ...
├── GNUstep/                  # cấu hình WindowMaker
├── scripts/                  # script phụ trợ
└── screenshots/
```

## Lưu ý

- Các file trong `GNUstep/` và `.Xresources` có path `/home/magnus/...`; khi deploy script tự viết lại thành `$HOME`. `.config/fish/fish_variables` và `.config/rofi/wallpaper.rasi` hardcode `/home/magnus`, nếu `$HOME` khác phải sửa tay.
- `sxhkd` và `fcitx5` được cài và khởi động nhưng repo không ship config riêng.
- Không có AUR helper mà trả lời `n` → bỏ qua toàn bộ package AUR.
- Chạy lại lần hai: script dùng `--needed`, không cài lại những gì đã có.
