# dsh-purge · iOS / iPadOS 适配版

> 基于 **dsh-purge 1.1.71** 改写，目标运行环境：**Fish Pocket**（[imsai-sh/fish-pocket](https://github.com/imsai-sh/fish-pocket)）内置的 DSH 引擎（nodejs-mobile）。
>
> 本版只改「跑不起来」的部分，不重写业务逻辑：提示词注入、规则库、预设、会话破甲全部沿用上游实现。

## 为什么需要这一版

上游 1.1.71 假设宿主是桌面（Electron）或本机 `dsh web`，在两处直接踩 iOS 的硬限制：

| 上游写法 | iOS 上的后果 |
|---|---|
| `detectSurface()` 只认 web/desktop/gui/tui | iOS 被误判成 `web`，随后走到 web 的「重启宿主」分支 |
| `web.js` 里 `spawn(process.execPath, [helper]) + process.exit(0)` | iOS 沙盒禁止 fork/exec，spawn 被系统拦掉，进程还可能被直接杀 |
| `desktop.js` 的 `app.asar` 解包与换包重启 | iOS 没有 Electron 包，路径全不成立 |

## 改了什么

| 文件 | 改动 |
|---|---|
| `lib/ios-guard.js` | **新增**。`isIos()` / `iosRestartMessage()` / `IOS_CAPABILITIES` |
| `lib/surface.js` | `SURFACES` 加 `"ios"`；`detectSurface()` 在 desktop 判定**之前**先判 iOS |
| `lib/web.js` | 三处 spawn 入口短路（永不 spawn、永不 exit）+ `restartNote()` |
| `lib/desktop.js` | `scheduleRestart()` 首行 iOS 双保险 + `restartNote()` |
| `package.json` | `version: 1.1.71-ios.1`、`dsh.platforms.ios` |
| `install-ios.sh` | **新增**，Fish Pocket 终端里的一键安装脚本 |

其余文件一字未动。

## 安装

Fish Pocket 的插件页只有**「索引源」**和**「从 npm 安装」**两个入口，**没有「从文件安装」**。所以要装本地 tgz，走下面 A 或 B。

### 方式 A：内置终端装本地 tgz（推荐，不需要账号）

Fish Pocket 自带 `bash`、`node`、`pnpm`，可以直接跑安装脚本。

1. 把这两样传进 iPad 的「文件」App，放到同一个文件夹（例如「我的 iPad / dsh-purge-ios」）：
   - `dsh-purge-1.1.71-ios.1.tgz`
   - `install-ios.sh`

2. 打开 Fish Pocket 的**终端**，切到那个目录并执行：

```sh
cd ~/Documents/dsh-purge-ios          # 换成你实际放的路径
sh install-ios.sh
```

3. 脚本会自动：定位 `DSH_HOME` → 挑 profile（优先 `web`）→ 解包到 `<profile>/node_modules/dsh-purge` → 备份并改写 `<profile>/package.json`，把 `dsh-purge` 加进 `bundles`。

4. **从多任务上滑关掉 Fish Pocket，再打开**，让 cordis 重新组合 profile。

指定 profile 或 tgz 路径：

```sh
sh install-ios.sh -p web /path/to/dsh-purge-1.1.71-ios.1.tgz
```

卸载：还原脚本打印的 `package.json.bak-ios-*`，再删掉 `<profile>/node_modules/dsh-purge`。

### 方式 B：从 npm 安装

需要把包发到 npm（需要 npm 账号）：

```bash
cd dsh-purge-ios
npm publish --access public          # 或改成 @yourname/dsh-purge-ios
```

然后 Fish Pocket → 探索 → 插件 → **从 npm 安装** → 填包名。

### 方式 C：索引源

把 tgz 或仓库挂到一个可访问的索引源，Fish Pocket 插件市场添加该索引源后安装。适合装多台设备或分享给别人的场景。

## 装完怎么用

| 功能 | 在 Fish Pocket 里怎么用 |
|---|---|
| 提示词注入 / 破甲 / 规则 / 预设 | 原生界面即可，插件注册进 `systemPrompt` 与 `tools` |
| 插件面板（dsh-purge 设置页） | 原生 SwiftUI 不挂 web client。到 **设置 → 打开官方 Web UI** 看完整面板 |
| 改完设置要生效 | 下拉刷新会话，或退出重开 App（**没有重启宿主按钮**，这是 iOS 限制） |

## iOS 上的能力边界

`IOS_CAPABILITIES` 里写死，面板和工具描述会直接引用：

```
canRestartHost : false      宿主进程重启 → 手动下拉刷新 / 重开 App
canPatchAsar   : false      app.asar 解包与桌面补丁 → 不适用
canDetectKali  : false      永远不是 Kali
canSpawnHelpers: false      spawn / child_process → 一律短路
nativeUi       : true       原生界面不挂 web client
webUiAvailable : true       官方 Web UI 可用（面板入口）
```

**红队工具链**：`环境适配` 页会把 15 个工具全显示「未找到」，因为 iOS 沙盒里没有 `nmap`/`nuclei` 的 PATH 二进制。这只是探测结果，不影响对话与提示词功能。

## 兼容性注意

- 上游声明 `dshTarget: 0.2.0-rc.2`。Fish Pocket 内置引擎版本可能不同，装完若插件未被加载，先看插件页有没有报 engine 版本不匹配。
- 本版没有改 `client.js`（web client）。它在官方 Web UI 里正常工作，原生界面里不加载，属预期行为。
- 上游 README 的署名要求保持有效，二开请保留原仓库链接。

## 许可证

MIT，沿用上游 [YuJunZhiXue/dsh-purge](https://github.com/YuJunZhiXue/dsh-purge)。
