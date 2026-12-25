# authorwrite-bin

[作家助手](https://write.qq.com/)（内部名 `authorwrite`）的非官方 Arch Linux 打包。写手们可以在Arch上愉快地扑街了。  

aur注册还没有开放，没办法传aur。不过本来就是不会太经常维护的东西，大概没关系的吧。  

包名 `authorwrite-bin`，安装后的命令是 `authorwrite`。

本仓库只包含 PKGBUILD、更新脚本和说明，**不包含应用的 `.deb` 或任何应用二进制**。应用及二进制版权归上海阅文信息技术有限公司所有；本仓库不是官方项目，也不代表官方支持。

本仓库不是 AUR 包，也不是 pacman 仓库。它只是把官方 Linux `.deb` 重新打成本地可安装的 Arch 包。

## 打包后做了什么

- 从官方 `.deb` 提取 `data.tar.*`，安装到 `/opt/authorwrite`（上游是 `/opt/作家助手`）。
- 保留上游的桌面项、图标和 `authorwrite://` URL scheme，并把桌面项里的路径改到 `/opt/authorwrite`。
- 创建 `/usr/bin/authorwrite` 符号链接。
- 不运行 Debian 的 `postinst`：不安装 Ubuntu 专用的 AppArmor profile，也不设置 setuid `chrome-sandbox`。
- 将 `resources/package-type` 从 `deb` 改为 `none`，使 electron-updater 退回 `AppImageUpdater`；在非 AppImage 环境下它不会执行更新。这样可避免应用内更新调用 `dpkg`/`apt` 并覆盖 pacman 管理的文件。
- 不提供自动更新。应用内“检查更新”不会安装新版本，后续版本需要下载新 `.deb` 后重新打这个包。

## 要求

- Arch Linux x86_64（Arch 衍生版理论上可用，但未测试）
- `base-devel`（提供 `makepkg`）和 `git`
- 从[官方下载页](https://write.qq.com/download/)下载的 Linux **X64-deb**
- 约 1.5 GB 临时磁盘空间（deb 约 278 MB，展开后约 674 MB）

## 首次安装

```bash
sudo pacman -S --needed base-devel git
git clone https://github.com/Chosroes1/authorwrite-bin.git
cd authorwrite-bin
```

然后：

1. 打开 <https://write.qq.com/download/>，选择 **Linux → X64-deb**，下载官方 `.deb`。
2. 将 `.deb` 放到仓库目录，或记住它的路径。文件名应为 `authorwrite_<version>_amd64.deb`。
3. 更新版本号和校验值（会顺便把 deb 复制到仓库目录、生成 `.SRCINFO`）：

   ```bash
   ./update.sh authorwrite_5.24.0_amd64.deb
   ```

   如果 `.deb` 不在当前目录，也可以直接传路径：

   ```bash
   ./update.sh /path/to/authorwrite_5.24.0_amd64.deb
   ```

   不传参数时，脚本会使用当前目录中唯一的一个 `authorwrite_*_amd64.deb`。
4. 构建并安装：

   ```bash
   makepkg -si
   ```

   不要用 `sudo makepkg`，`makepkg -si` 会在需要时自己调用 sudo 安装依赖和包。
5. 从应用菜单启动，或运行：

   ```bash
   authorwrite
   ```

校验安装：

```bash
pacman -Q authorwrite-bin
```

PKGBUILD 当前已经填好 5.24.0 的校验值；如果下载的是完全相同的 5.24.0 文件，可以跳过 `update.sh`，直接 `makepkg -si`。用 `update.sh` 更稳妥，因为它会重新计算校验值。

## 更新应用

本仓库不会自动跟随上游更新，也不会被 `yay`/`paru` 当作 AUR 包跟踪。

```bash
git pull --ff-only
# 从官方下载页下载新的 Linux X64-deb
./update.sh /path/to/authorwrite_<new-version>_amd64.deb
makepkg -si
```

`git pull` 只更新打包脚本；不会更新已安装的应用。系统库仍然由正常滚动升级维护，但应用版本会停留在当前 PKGBUILD 的 `pkgver`，直到你重新构建。

请**不要**使用应用内的检查更新入口。`resources/package-type=none` 已使内置自更新失效；另外应用里的 `HotUpdateNewVersion` 会尝试写 `/opt/authorwrite/resources/app`，普通用户没有写权限，不要以 root 运行应用。

## 卸载

```bash
sudo pacman -R authorwrite-bin
```

应用的用户数据和日志不会被卸载脚本删除（日志通常位于 `~/.config/authorwrite/logs`）。需要清理时请先备份，再自行删除相应的用户目录。

## 故障排查

- `makepkg: command not found`：安装 `base-devel`。
- 找不到 `.deb`：确认文件名是 `authorwrite_<version>_amd64.deb`，或把路径传给 `./update.sh`。
- 校验失败：下载可能不完整或版本/文件不匹配。重新下载后再次运行 `./update.sh`；不要手动忽略校验。
- 构建时报 `/opt/作家助手` 或 `/opt/authorwrite` 相关错误：上游可能改了目录结构或文件名，需要相应更新 PKGBUILD。
- 登录后浏览器无法回跳到应用：确认桌面项和 `xdg-utils` 已安装，并确认 `authorwrite://` 协议已注册。

## 安全与许可说明

- 上游桌面项使用 `--no-sandbox`；本打包保持这一行为。若你去掉该参数，需要确认系统允许非特权 user namespace，并自行测试；本仓库没有把启用沙箱作为默认配置。
- 本包不安装 AppArmor profile，也不把 `chrome-sandbox` 设为 setuid。
- 下载到的 `.deb` 包内没有可验证的签名；`update.sh` 计算的是你下载文件的 SHA-256，用于固定当前内容，不等于验证上游身份。请只从官方页面获取 `.deb`。
- 上游没有在 deb 中明确提供应用自身的许可证（`License: unknown`）；应用使用条款请以官方为准。本仓库只提供打包脚本。
- 当前 PKGBUILD 使用本地 `.deb` 作为 `source`，适合通过 GitHub 分发；如果将来要提交 AUR，需要改成稳定的 HTTPS 直链并重新生成 `.SRCINFO`。
