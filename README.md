# iPhone 无线投屏到 Windows

在 Windows 10/11 x64 上用这个启动脚本安装并打开免费、开源的 AirPlay 接收器 uxplay-windows。

1. 从仓库的 **Code → Download ZIP** 下载并解压，双击 `Start-iPhone-AirPlay.cmd`。
2. 首次运行会从上游 GitHub 下载约 96 MB 的安装包，按 SHA-256 校验后打开 Windows 安装程序。安装完成后可用同一个脚本启动。
3. 让 iPhone 和电脑连接同一局域网，在手机的「控制中心 → 屏幕镜像」选择这台 Windows 电脑的名称。接收器图标位于 Windows 任务栏右下角。

自动下载失败时，可从 [上游 2.0.0.1736 发布页](https://github.com/leapbtw/uxplay-windows/releases/tag/2.0.0.1736) 下载 `uxplaywindows-installer.msi`，放在脚本旁边后重新运行。脚本校验的是该固定版本。

## 区分多台电脑

首次使用此版脚本时，投屏列表直接显示 Windows 电脑名。旧版用户可在托盘设置的 **Edit UxPlay Arguments (Advanced)** 中把 `-n` 后紧跟的名称改成电脑名，并添加或保留 `-nh`。也可自定义简短名称，例如 `-n AirPlay-Li -nh`。保存后从托盘重启接收器。

## 启动时报 DLL 入口错误

在部分较旧的 Windows 上，上游 2.0.0.1736 随附的 `d3dcompiler_47.dll` 会导致应用启动报错。启动脚本检测到该版本的副本时，会校验系统 DLL 的签名，再把程序自带的副本改名为 `d3dcompiler_47.dll.bak`。写入安装目录时，Windows 可能会弹出管理员授权。 [上游问题记录](https://github.com/leapbtw/uxplay-windows/issues/48)

也可以退出接收器，在 `C:\Program Files\uxplay-windows` 内把 `d3dcompiler_47.dll` 改名为 `d3dcompiler_47.dll.bak`，再打开接收器。Windows 会加载系统目录中的版本。

## 音画同步设置

启动脚本默认使用最新版设置。它向 iPhone 请求最高 60 帧/秒，保留按时间戳播放，并在屏幕镜像模式下将音频延后 130 毫秒。画面使用 D3D11，播放时间偏移设为提前 100 毫秒。这组设置在原测试电脑上通过了对白口型、滑动流畅度和声音连续性的检查。实际效果随设备和网络而变。

如果这台电脑使用过旧版脚本，双击新版会保留已有配置。要迁移到最新版设置，请先右键托盘图标选择 **Quit**，再在解压后的目录中运行以下命令。脚本会在 `%APPDATA%\leapbtw\uxplay-windows` 中备份原来的 `arguments.txt`，再应用新设置并启动接收器。

```powershell
.\Start-iPhone-AirPlay.cmd --apply-settings
```

平时双击脚本启动即可。脚本为这组设置选择 **Auto** 渲染模式，由配置指定 D3D11，并关闭 **Force Fullscreen**。可以用投屏窗口右上角的最大化按钮铺满屏幕，保留最小化、最大化和关闭按钮。

不同电脑上如果声音仍偏早或偏晚，可在托盘设置的 **Edit UxPlay Arguments (Advanced)** 中小幅调整 `-vsync 130` 的数值。增大数值会让声音更晚播放，修改后从托盘退出并重新运行脚本。 [uxplay-windows 设置说明](https://github.com/leapbtw/uxplay-windows/wiki/2.-Configuration) · [UxPlay 参数说明](https://github.com/FDH2/UxPlay#usage)

本仓库提供投屏启动脚本。AirPlay 接收器本身由 [leapbtw/uxplay-windows](https://github.com/leapbtw/uxplay-windows) 提供。此方案支持镜像显示，手机操作仍在 iPhone 上完成。
