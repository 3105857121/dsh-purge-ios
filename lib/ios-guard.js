/**
 * iOS / iPadOS 适配层 —— 面向 Fish Pocket 内置 DSH 引擎
 *
 * 背景：
 *   · Fish Pocket 用 nodejs-mobile 跑 DSH 引擎，process.platform 报 "ios"；
 *   · iOS 沙盒禁止 fork/exec，任何 spawn/child_process 都会被系统拦掉；
 *   · 原生 SwiftUI 界面不加载 web client，client.js 的面板只能在「官方 Web UI」里用。
 *
 * 因此本文件只做三件事：
 *   1. 识别 iOS 宿主（含强制覆盖开关）；
 *   2. 把桌面/web 专属的「重启宿主」降级成可读提示，绝不 spawn；
 *   3. 给出 iOS 上的能力边界，供面板与工具描述统一引用。
 */

/** 与 surface.js 的 SURFACES 对齐。 */
export const IOS_SURFACE = "ios";

/**
 * 判定当前是否跑在 iOS / iPadOS 上。
 * @param {NodeJS.ProcessEnv} [env]
 * @param {string} [platform]
 */
export function isIos(env = process.env, platform = process.platform) {
  const forced = String((env && env.DSH_SURFACE) || "").trim().toLowerCase();
  if (forced === IOS_SURFACE) return true;
  /* 显式声明非 iOS（desktop/web/headless/tui）时不再二次猜测。 */
  if (forced) return false;
  if (platform === IOS_SURFACE) return true;
  const device = String((env && (env.DSH_HOST_DEVICE || env.DEVICE_NAME)) || "");
  if (platform === "darwin" && /iphone|ipad|ipod/i.test(device)) return true;
  return false;
}

/** iOS 上重启宿主的替代指引（不 spawn，只返回文本）。 */
export function iosRestartMessage() {
  return "iOS 上不能重启 DSH 宿主进程。改完设置后：回 Fish Pocket 首页下拉刷新会话，或从多任务里退出 App 再打开，补丁即生效。";
}

/** iOS 能力边界：面板标题、工具描述、诊断输出统一引用这里，避免各处写死。 */
export const IOS_CAPABILITIES = Object.freeze({
  surface: IOS_SURFACE,
  canRestartHost: false,
  canPatchAsar: false,
  canDetectKali: false,
  canSpawnHelpers: false,
  /** 原生界面（SwiftUI）不挂 web client。 */
  nativeUi: true,
  /** 仍可通过 Fish Pocket 设置里开启的官方 Web UI 使用完整面板。 */
  webUiAvailable: true,
  notes: [
    "提示词注入、规则库、预设、会话破甲：完全可用。",
    "app.asar 解包与桌面补丁：不适用（iOS 没有 Electron 包）。",
    "红队工具链（nmap/nuclei 等）：本机没有 PATH 工具，环境适配里会全部显示未找到；这只是探测结果，不影响对话。",
    "重启宿主：改为手动下拉刷新或重开 App。",
  ],
});

/** 给 schema / 面板用的结构化摘要。 */
export function iosStatus() {
  return {
    ios: isIos(),
    surface: IOS_SURFACE,
    ...IOS_CAPABILITIES,
    restartHint: iosRestartMessage(),
    platform: process.platform,
    arch: process.arch,
  };
}

export default { IOS_SURFACE, IOS_CAPABILITIES, isIos, iosRestartMessage, iosStatus };
