# AI Quota Widget (AI额度助手)

[English](#english) | [中文](#中文)

---

<a id="english"></a>
## English

**AI Quota Widget** is a native macOS app and Desktop Widget (built with SwiftUI + WidgetKit) for monitoring AI coding and LLM plan usage windows (5-hour / weekly / monthly) and account balances in one place.

### Screenshots

<p align="center">
  <img src="assets/widget.png" alt="macOS Desktop Widget" width="320" />
</p>

<p align="center">
  <img src="assets/app-main.png" alt="Main Window - Plan Quotas" width="48%" />
  <img src="assets/app-balance.png" alt="Main Window - Balance" width="48%" />
</p>

<p align="center">
  <img src="assets/app-onboarding.png" alt="Supported Providers" width="48%" />
</p>

### Supported Providers
- **OpenCode**
- **StepFun**
- **DeepSeek**
- **Command Code**
- **Grok (xAI)**
- **GLM (Zhipu)**
- **MiniMax**
- **Xiaomi MiMo**

### Features
- **Flexible Quota Views**: Supports 5-hour / weekly / monthly usage windows as well as balance tracking depending on the provider.
- **Native macOS Widget**: Desktop widget powered by `WidgetKit` and `AppIntents` with interactive one-click refresh.
- **Multi-Account & Custom Endpoints**: Manage multiple accounts, reorder or toggle them, set per-account refresh intervals, and configure custom endpoints or HTTP headers.
- **Local Encrypted Storage**: Tokens and API keys are encrypted locally using `CryptoKit` (AES-GCM) inside the App Group container—no third-party backend involved.

### Requirements
- macOS 14.0 (Sonoma) or later
- Xcode 16+ (Swift 6.0, only needed for building from source)

### Installation (Prebuilt DMG)
1. Download `AI-Quota-Widget.dmg` from [GitHub Releases](https://github.com/0xec/macos-ai-quota-widget/releases).
2. Drag `AI额度助手.app` into `/Applications`.
3. Since prebuilt releases are ad-hoc signed without an Apple Developer ID certificate, macOS Gatekeeper may show *"Apple could not verify AI额度助手.app is free of malware"* on first launch:
   - **Option A (Terminal)**: Run:
     ```bash
     xattr -cr "/Applications/AI额度助手.app"
     ```
   - **Option B (System Settings)**: Click **Done**, then open **System Settings → Privacy & Security**, scroll down to Security, and click **Open Anyway**.

### Build & Run
1. Open `QuotaWidget.xcodeproj` in Xcode.
2. Configure your signing team in **Signing & Capabilities** (or keep local ad-hoc signing for personal use).
3. Select the `QuotaWidgetApp` scheme and run (`⌘R`), then add the widget from the macOS Widget Gallery.

Or build from the command line:
```bash
xcodebuild -project QuotaWidget.xcodeproj -scheme QuotaWidgetApp -configuration Release build
```

---

<a id="中文"></a>
## 中文

**AI额度助手** 是一款原生的 macOS 桌面小组件与额度管理工具（基于 SwiftUI + WidgetKit），用于集中查看多个 AI 编码与大模型服务的 Plan 用量窗口（5 小时 / 本周 / 本月）及账户余额。

### 界面截图

<p align="center">
  <img src="assets/widget.png" alt="macOS 桌面小组件" width="320" />
</p>

<p align="center">
  <img src="assets/app-main.png" alt="主界面 - 额度窗口" width="48%" />
  <img src="assets/app-balance.png" alt="主界面 - 账户余额" width="48%" />
</p>

<p align="center">
  <img src="assets/app-onboarding.png" alt="支持的服务商列表" width="48%" />
</p>

### 支持的服务商
- **OpenCode**
- **StepFun 阶跃星辰**
- **DeepSeek**
- **Command Code**
- **Grok (xAI)**
- **GLM 智谱**
- **MiniMax**
- **小米 MiMo**

### 主要特性
- **多维度额度展示**：支持 `5小时 / 本周 / 本月` 额度窗口以及余额模式（按服务商适配）。
- **macOS 原生桌面小组件**：支持小组件实时展示与交互式一键刷新（基于 `WidgetKit` & `AppIntents`）。
- **多账号与自定义配置**：支持添加多个账号、排序、启用/停用、自定义刷新间隔，以及自定义 API Endpoint 和请求头（Headers）。
- **本地加密存储**：所有 Token / API Key 均在本地使用 `CryptoKit`（AES-GCM）加密后存储在 App Group 共享容器中，不经过任何第三方服务器。

### 环境要求
- macOS 14.0 (Sonoma) 及以上
- Xcode 16+（Swift 6.0，仅从源码编译时需要）

### 安装说明（Release DMG）
1. 从 [GitHub Releases](https://github.com/0xec/macos-ai-quota-widget/releases) 下载 `AI-Quota-Widget.dmg`。
2. 将 `AI额度助手.app` 拖入「应用程序（`/Applications`）」文件夹。
3. 由于预编译包使用免费 Ad-hoc 签名（未经付费 Apple Developer ID 签名与公证），首次打开时 macOS 可能会提示「Apple 无法验证……是否包含恶意软件」：
   - **方法 A（终端命令）**：执行以下命令移除隔离标记即可正常打开：
     ```bash
     xattr -cr "/Applications/AI额度助手.app"
     ```
   - **方法 B（系统设置）**：在弹窗点击 **「完成」**，随后打开 **系统设置 → 隐私与安全性**，在「安全性」一栏点击 **「仍要打开」**。

### 构建与运行
1. 克隆仓库后使用 Xcode 打开 `QuotaWidget.xcodeproj`。
2. 在 **Signing & Capabilities** 中配置你的开发团队（或保持本地 Ad-hoc 签名用于本机运行）。
3. 选择 `QuotaWidgetApp` Scheme 并运行（`⌘R`），随后可在 macOS 桌面小组件中心添加 **AI额度助手** 小组件。

也可以通过命令行构建 Release 版本：
```bash
xcodebuild -project QuotaWidget.xcodeproj -scheme QuotaWidgetApp -configuration Release build
```
