# Unplugged

[English](README.en.md)

**点一下 Dock 图标，蓝牙音箱就在「连着 Mac」和「断开、改走有线」之间切换；图标本身就告诉你现在是哪种。**

<p>
  <img src="docs/state_bt.png" width="96" alt="连着蓝牙">
  <img src="docs/state_wired.png" width="96" alt="走有线">
</p>

很多音箱既能连蓝牙、又能插线（AUX）。插着线的时候，只要 Mac 一连上蓝牙，音箱就会切到蓝牙那一路；想用有线，得先去系统设置里断开蓝牙。Unplugged 把这一步变成 Dock 上的一下点击：

- **蓝色徽章** = 正连着这台 Mac；**橙色插头** = 已断开，音箱走有线输入（或者让给手机）。
- 图标用的是 Dock 插件，和「日历」图标显示日期是同一个机制：不占前台、**没有运行小黑点**，在全屏桌面里点它也**不会被拽回主桌面**。
- 全本地，不联网，不需要管理员权限，也不用装 blueutil。

## 安装

需要 macOS 13 以上和 Xcode 命令行工具（`xcode-select --install`）。

```bash
git clone https://github.com/Mikey-Cai/Unplugged.git
cd Unplugged
./install.sh
```

第一次启动会弹窗让你选要切换哪个**已配对**的蓝牙设备，系统还会问一次蓝牙权限。之后开机自动在后台运行（不会自动切换）。

## 快捷操作和设置

以下选项加在 `~/Applications/Unplugged.app/Contents/MacOS/Unplugged` 后面使用，每次选一个。

- `--disconnect` 只断开选中的设备。重复执行也不会重新连上，适合放进「快捷指令」。成功返回 0，失败返回 1，未配置设备返回 2。
- `--list` 列出已配对设备。输出含设备名和地址，请勿公开。
- `--set ADDRESS` 保存新设备。把 `ADDRESS` 换成上一步查到的地址，重启常驻应用后生效。

设备地址保存在本机偏好设置里。`~/Library/Logs/Unplugged.log` 只记录状态，省去设备名和地址。有自己的签名证书时，可以在本地设置 `SIGN_IDENTITY` 再构建。运行 `./uninstall.sh` 可卸载应用并移除登录项。

[AGENTS.md](AGENTS.md) 介绍了程序结构、Dock 配置和常见问题。

## 限制

- 只管 Mac 这一侧的蓝牙连接。音箱正连着手机时，Mac 抢不过来。
- 一次只切换一个设备。

## 许可

MIT。图标由 SF Symbols 现画，不含第三方图片。
