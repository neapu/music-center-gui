# music-center-gui

运行在树莓派（Raspberry Pi OS Lite / `eglfs`）上的音乐中心触屏面板，专为[微雪 5.5 寸 1440×2560 LCD](https://docs.waveshare.net/5.5inch_1440x2560_LCD/)（534 PPI，横屏 2560×1440）优化。

## 生产发布（在开发容器中打包 Release）

为了避免在树莓派上耗费数小时编译 Qt，生产环境采用**开发容器交叉编译 + 自动裁剪 Qt 运行时 + Release 预编译包分发**方案：

```bash
# 在开发容器内执行（自动交叉编译、ELF 依赖闭包裁剪 Qt 运行时并生成 SHA-256 校验）
bash scripts/package_rpi.sh --version v1.0.0
```

产出位于 `dist/`：
- `music-center-gui-v1.0.0-linux-aarch64.tar.gz`
- `music-center-gui-v1.0.0-linux-aarch64.tar.gz.sha256`

将上述两个文件上传至 GitHub / Gitee Release（对应 Tag 如 `v1.0.0`）即可。

## 树莓派一键部署与升级（零编译）

在树莓派（64 位 Raspberry Pi OS Lite）上直接执行：

```bash
# 从 GitHub Release 安装最新版本（默认）
curl -fsSL https://raw.githubusercontent.com/neapu/music-center-gui/master/scripts/deploy.sh | bash

# 从 Gitee Release 安装指定版本
curl -fsSL https://gitee.com/neapu/music-center-gui/raw/master/scripts/deploy.sh | bash -s -- --source gitee --version v1.0.0

# 使用本地预编译包离线安装或预发布测试
bash scripts/deploy.sh --tarball ./music-center-gui-v1.0.0-linux-aarch64.tar.gz
```

部署脚本会自动完成：
1. 下载预编译压缩包并校验 SHA-256；
2. 解压至 `~/.local/share/music-center-gui/releases/<version>/` 并原子切换 `current` 软链（保留上一版本用于一键回滚）；
3. 生成持久化环境配置 `~/.config/music-center-gui/env`（支持自定义 `MUSIC_CENTER_URL`、`ROTATE` 等，升级不覆盖）；
4. 检查 `video`/`render`/`input` 用户组权限，注册并启动系统级 `music-center-gui.service`（独占 `tty1` 与 DRM，开机免登录直达全屏触控界面）。

## 常用运维命令

```bash
# 查看运行状态与实时日志
sudo systemctl status music-center-gui.service
journalctl -u music-center-gui.service -f

# 重启界面
sudo systemctl restart music-center-gui.service

# 一键回滚到上一个版本
bash scripts/deploy.sh --rollback

# 安全卸载（保留个人主题/背景配置；加 --purge 可彻底清理）
bash scripts/uninstall.sh
```

## 真机开发调试

开发阶段仍可直接从开发容器一键增量推送并运行：

```bash
./scripts/debug_rpi.sh
```
