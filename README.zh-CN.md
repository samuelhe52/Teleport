<div align="center">
  <img src="Resources/teleport-icon.webp" alt="Teleport 应用图标" width="200"/>

  <h1>Teleport</h1>

  <p>在 Mac 上模拟 iOS 设备定位，支持模拟器及通过 USB 或 Wi-Fi 连接的实体设备。</p>

  <p>
    <img src="https://img.shields.io/badge/platform-macOS%2014%2B-34C759" alt="macOS 14 或更高版本" />
    <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT 许可证" />
    <a href="https://github.com/samuelhe52/Teleport/releases/latest"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-%E6%9C%80%E6%96%B0%E7%89%88%E6%9C%AC-007AFF?logo=apple&logoColor=white" alt="下载最新版 Teleport" /></a>
  </p>

  <p><a href="README.md">English</a> · <a href="README.zh-TW.md">繁體中文</a> · <a href="#安装">安装</a></p>
</div>

---

不用出门就能测试地理围栏、导航和运动轨迹。在地图上点一下，按下 Simulate，iPhone 或模拟器就以为自己在那里。

![Teleport – 定位模拟](Resources/screenshot-main.jpg)

## 功能

- **模拟器与实体 iPhone** — 同一个应用，支持 USB 和 Wi-Fi 连接
- **任意选点** — 点击地图、按名称搜索或输入坐标，常用地点可以收藏
- **虚拟摇杆** — 实时移动模拟位置
- **路线** — 在停靠点之间连直线，或按 Apple 地图的驾车、步行导航贴合真实道路
- **回放控制** — 按记录的时间、固定间隔或目标速度回放
- **路线库与 GPX** — 保存、重命名、编辑、复制路线，支持 GPX 导入与导出
- **界面语言** — 英文、简体中文、繁体中文，可在设置中切换，不受系统语言影响

![Teleport – 路线构建](Resources/screenshot-route.jpg)

## 环境要求

使用模拟器：

- macOS 14 或更高版本
- 已安装 Xcode，并至少启动过一次

实体 iPhone（支持 iOS 27）还需要：

- iPhone 已开启开发者模式
- `python3` 和 `pymobiledevice3` 5.0 或更高版本：

  ```sh
  python3 -m pip install --upgrade pymobiledevice3
  ```

- 使用 Wi-Fi 时：先通过 USB 配对一次，然后保持 iPhone 解锁并连接同一网络

## 安装

### Homebrew

```sh
brew tap samuelhe52/teleport
brew trust --cask samuelhe52/teleport/teleport-location
brew install --cask teleport-location
```

### 直接下载

从 [Releases](https://github.com/samuelhe52/Teleport/releases) 下载最新 `.dmg`，将 `Teleport.app` 拖入应用程序文件夹，然后启动。

## 快速上手

1. 选择设备，点击 `Connect`。
2. 在地图上点选、搜索或输入坐标，确定位置。
3. 点击 `Simulate`，用完后点击 `Stop`。

使用实体 iPhone 时，建立连接隧道需要输入 Mac 的管理员密码。

## 常见问题

**macOS 提示缺少开发者工具**

```sh
xcode-select --install
```

**`xcrun` 指向了错误的 Xcode**

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

然后启动一次 Xcode，完成初始化。

**Teleport 找不到 `pymobiledevice3`**

请安装到应用中显示的那个 `python3` 下，应用会给出完整的命令。

**Wi-Fi 下看不到 iPhone**

先用 USB 连接一次，再确认 iPhone 已解锁，并与 Mac 处于同一网络。

**搜索结果只有中国境内的地点**

在中国大陆，Apple 地图搜索通常只返回境内地点，搜索海外地点一般需要 VPN。也可以直接把地图拖到任意位置手动选点。

## 从源码运行

用 Xcode 打开 `Teleport.xcodeproj`，运行 `Teleport` scheme；或使用命令行：

```sh
make build    # 构建 Debug 版本
make launch   # 构建并（重新）启动应用
make format   # 用 swift format 格式化代码
make lint     # 检查代码格式
```

## 免责声明

Teleport 仅用于开发测试和调试。其他用途风险自负，应用及其开发者对任何后果不承担责任。

---

Teleport 基于 SwiftUI 和 MapKit 构建，最初叫做 iOSAnywhere。
