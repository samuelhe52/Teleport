<div align="center">
  <img src="Resources/teleport-icon.webp" alt="Teleport App 圖示" width="200"/>

  <h1>Teleport</h1>

  <p>在 Mac 上模擬 iOS 裝置定位，支援模擬器，以及透過 USB 或 Wi-Fi 連線的實體裝置。</p>

  <p>
    <img src="https://img.shields.io/badge/platform-macOS%2014%2B-34C759" alt="macOS 14 或以上版本" />
    <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT 授權條款" />
    <a href="https://github.com/samuelhe52/Teleport/releases/latest"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BC%89-%E6%9C%80%E6%96%B0%E7%89%88%E6%9C%AC-007AFF?logo=apple&logoColor=white" alt="下載最新版 Teleport" /></a>
  </p>

  <p><a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="#安裝">安裝</a></p>
</div>

---

不用出門就能測試地理圍欄、導航和移動軌跡。在地圖上點一下，按下「模擬」，iPhone 或模擬器就會以為自己在那裡。

![Teleport – 定位模擬](Resources/screenshot-main.jpg)

## 功能

- **模擬器與實體 iPhone** — 同一個 App，支援 USB 和 Wi-Fi 連線
- **任意選點** — 點按地圖、用名稱搜尋或輸入座標，常用地點可以收藏
- **虛擬搖桿** — 即時移動模擬位置
- **路線** — 在停靠點之間連成直線，或依照 Apple 地圖的開車、步行導航貼合實際道路
- **播放控制** — 依記錄的時間、固定間隔或目標速度播放
- **路線庫與 GPX** — 儲存、重新命名、編輯、複製路線，支援匯入與匯出 GPX
- **介面語言** — 英文、簡體中文、繁體中文，可在設定中切換，不受系統語言影響

![Teleport – 建立路線](Resources/screenshot-route.jpg)

## 系統需求

使用模擬器：

- macOS 14 或以上版本
- 已安裝 Xcode，並至少啟動過一次

實體 iPhone（支援 iOS 27）另外需要：

- iPhone 已開啟開發者模式
- `python3` 和 `pymobiledevice3` 5.0 或以上版本：

  ```sh
  python3 -m pip install --upgrade pymobiledevice3
  ```

- 使用 Wi-Fi 時：先透過 USB 配對一次，之後保持 iPhone 解鎖並連上同一個網路

## 安裝

### Homebrew

```sh
brew tap samuelhe52/teleport
brew trust --cask samuelhe52/teleport/teleport-location
brew install --cask teleport-location
```

### 直接下載

到 [Releases](https://github.com/samuelhe52/Teleport/releases) 下載最新的 `.dmg`，把 `Teleport.app` 拖進「應用程式」資料夾，然後打開。

## 快速上手

1. 選擇裝置，按下「連線」（Connect）。
2. 在地圖上點選、搜尋或輸入座標，決定位置。
3. 按下「模擬」（Simulate），用完後按「停止」（Stop）。

使用實體 iPhone 時，建立連線通道需要輸入 Mac 的管理員密碼。

## 常見問題

**macOS 提示缺少開發者工具**

```sh
xcode-select --install
```

**`xcrun` 指向錯誤的 Xcode**

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

接著啟動一次 Xcode，完成初始設定。

**Teleport 找不到 `pymobiledevice3`**

請安裝到 App 裡顯示的那個 `python3`，App 會提供完整的指令。

**Wi-Fi 下看不到 iPhone**

先用 USB 連線一次，再確認 iPhone 已解鎖，並且和 Mac 連在同一個網路。

**搜尋結果只有中國境內的地點**

在中國大陸，Apple 地圖搜尋通常只會回傳境內地點，搜尋海外地點一般需要 VPN。也可以直接把地圖拖到任何位置，手動選點。

## 從原始碼執行

用 Xcode 打開 `Teleport.xcodeproj`，執行 `Teleport` scheme；或使用命令列：

```sh
make build    # 建置 Debug 版本
make launch   # 建置並（重新）啟動 App
make format   # 用 swift format 格式化程式碼
make lint     # 檢查程式碼格式
```

## 免責聲明

Teleport 僅供開發測試和除錯使用。用於其他用途的風險請自行承擔，App 及其開發者不對任何後果負責。

---

Teleport 以 SwiftUI 和 MapKit 打造，最初名為 iOSAnywhere。
