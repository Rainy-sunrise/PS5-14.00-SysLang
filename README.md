<p align="center">
  <img src="https://img.shields.io/badge/platform-PS5-003791?style=for-the-badge&logo=playstation&logoColor=white" alt="platform">
  <img src="https://img.shields.io/badge/firmware-14.00-2ea44f?style=for-the-badge" alt="firmware">
  <img src="https://img.shields.io/badge/status-tested%20on%20device-8957e5?style=for-the-badge" alt="status">
  <img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue?style=for-the-badge" alt="license">
</p>

# PS5 14.00 SysLang（简体中文系统语言切换）

在 **PS5 14.00 日版锁区机** 上实测通过的 `syslang-zh-Hans` 插件发布仓库：包含测试成功的 ELF、对应的修改版源码（带文件日志检查点）、PS5 Payload SDK 缺失的 `libSceShellUIUtil` 链接桩，以及完整的实测证据日志。

上游项目：[`owendswang/ps5-syslang`](https://github.com/owendswang/ps5-syslang)（v0.4，`4bb19d0`，GPL-3.0-or-later）。本仓库是基于该版本的 14.00 实测构建与调试记录。

> ## 实测结果：14.00 日版锁区机切换简体中文成功
>
> **2026-12-20**，在 PS5 14.00（系统语言原为 `0 = ja` 日语）上，通过 MotoSquid 14.00 栈（`probe757` → stock `elfldr-v0.28` TCP 9021 → AniketosHEN v0.04w）发送
> `build/syslang-zh-Hans.elf`（252,288 字节，SHA256 `844f4f912113a02e6c3dba4f7573c324aaa8b8ebf27fefdda33de8c44f995d94`）：
> ShellUI（pid=59）ptrace 注入一次通过，`hook_result=0`，等待 `SystemLanguageChangingScene` 卸载后 `ready=1`，
> `pshomeui:navigateToHome` 返回 `0`（回到主页），系统语言切换为**简体中文（zh-Hans，id=11）**，机器全程在线（9021 / 9048 未断开）。
>
> 证据日志：[evidence/14.00-kstuff_dbg-syslang.log](evidence/14.00-kstuff_dbg-syslang.log)

<p align="center">
  <img src="assets/14.00-zh-hans-home.jpg" alt="PS5 14.00 实测截图：主界面已为简体中文，右上角显示系统固件 14.00" width="85%">
</p>
<p align="center"><sub>实机截图（2026-12-20 15:52，PS5 固件 14.00）：切换后主界面为简体中文「游戏 / 媒体 / 查看产品」，右侧为 AniketosHEN 实时状态栏（PS5 固件: 14.00）。</sub></p>

## 仓库内容

| 路径 | 说明 |
|---|---|
| `build/syslang-zh-Hans.elf` | **14.00 实测通过的可直接发送 ELF**（与桌面存放版逐字节一致） |
| `assets/14.00-zh-hans-home.jpg` | 14.00 实机截图（简体中文主界面 + 固件 14.00 状态栏） |
| `source/` | 对应的完整修改版 `ps5-syslang` 源码树（v0.4 + 调试检查点 / 文件日志） |
| `sdk-stub/` | `ps5-payload-sdk` 缺少的 `libSceShellUIUtil.so` 链接桩源码与构建脚本 |
| `scripts/build-syslang-14.00.sh` | 复现 `build/syslang-zh-Hans.elf` 的构建脚本 |
| `scripts/send9021.py` | 通过 TCP 9021 发送 ELF 并回收 stdout 的发送工具 |
| `evidence/` | 实测发送日志、`/data/kstuff_dbg.log` 读回（syslang 相关行）、AniketosHEN 自启动布置记录 |
| `SYSLANG_14.00.md` | 14.00 实测报告：环境、改动、检查点、构建步骤、日志逐项解读 |

## 固件支持

| 固件 | 状态 | 备注 |
|---|---|---|
| `14.00` | ✅ 本机实测通过 | 日版锁区机，ja → zh-Hans；AniketosHEN v0.04w 栈 + elfldr TCP 9021 |
| 其它 | ➖ 未验证 | ELF 内含上游对多固件的 `__kernel_init` 分支；本仓库只对 14.00 负责 |

## 快速使用

方式一：经 TCP 9021 手动发送（与实测流程一致）

```sh
python3 scripts/send9021.py build/syslang-zh-Hans.elf --host <PS5_IP> --wait 15
```

发送后 ShellUI 会进入语言切换场景（画面可能停滞十几秒，属于正常流程），随后自动回主页并显示简体中文。机器不会重启，也不会掉线。

方式二：AniketosHEN Payload Manager 自启动

1. 把 `build/syslang-zh-Hans.elf` 放到 `/data/AniketosHEN/payloads/`。
2. 同目录创建空标记文件 `syslang-zh-Hans.elf.auto_start`。
3. （可选）同目录创建 `syslang-zh-Hans.elf.json`：

```json
{
  "version": 1,
  "priority": 999,
  "delay_seconds": 3
}
```

4. 确认 `/data/AniketosHEN/config.ini` 中 `[payload_center] autostart_enabled=true`（默认即 true）。

之后每次越狱注入 bootstrapper，等待 Toolbox 注入 ShellUI 完成后，会经私有 `:9020` elfldr 自动加载 syslang。详细机制与布置日志见 [SYSLANG_14.00.md](SYSLANG_14.00.md#aniketoshen-payload-manager-自启动)。

> **注意**：按上游 README，日版锁区机重启后系统语言会回退为日语，因此每次重启并重新越狱后需要再执行一次（自启动就是为此准备的）。

## 调试构建与原始 release 的区别

上游官方 release `syslang-zh-Hans-v0.4.elf`（192,912 字节）在 14.00 上通过 9021 发送后 stdout 只有一行 SDK 内部 `libSceLncUtil` 输出、没有 syslang 自身日志，难以判断卡在哪个阶段（表现为“卡死”）。本仓库的 `syslang-zh-Hans.elf` 是 `SYSLANG_DEBUG=1` 构建：

- `SYSLANG_LOG` / `SYSLANG_KLOG` 从 `printf` 改为追加写入 PS5 上的 `/data/kstuff_dbg.log`（前缀 `[syslang-loader]`、`[syslang-ptrace]`、`[syslang-inject]`、`[ps5-syslang-loader]`）；
- `src/loader.c` 在 `main()` 与 `run_language_hook()` 的关键步骤加了检查点日志（参数解析、ptrace 附加、注入、清理、等待场景卸载、回主页等）；
- 功能逻辑与上游一致（直连 `libSceShellUIUtil` 桩的方式与上游相同，只是不依赖缺失的 SDK 桩库）。

如果不需要调试日志，可以在 `source/` 里用 `SYSLANG_DEBUG=0` 重新 `make`，得到不带文件日志的紧凑版本。

## 构建（复现 ELF）

依赖：[`ps5-payload-dev/sdk`](https://github.com/ps5-payload-dev/sdk)（带 14.00 `__kernel_init` 分支的版本，crt 提交 `c733146` 之后）以及 LLVM 18（`clang` / `ld.lld`）。

```sh
# 1) 给 SDK 补 libSceShellUIUtil 链接桩（只需一次）
PS5_PAYLOAD_SDK=/path/to/ps5-payload-sdk ./sdk-stub/build-stub.sh

# 2) 构建测试版 ELF
PS5_PAYLOAD_SDK=/path/to/ps5-payload-sdk ./scripts/build-syslang-14.00.sh
```

实测环境里 SDK 预编译包没有 `target/lib/libSceShellUIUtil.so`，`sdk-stub/` 用最小桩（导出 `sceShellUIUtilInitialize`、`sceShellUIUtilLaunchByUri`，SONAME `libSceShellUIUtil.sprx`）解决链接；运行时由 SDK crt 的 `rtld_sprx` 按符号名 NID 解析到机器上真实的 `libSceShellUIUtil.sprx`。

**可复现性**：在原始构建目录（`.../syslang`）以相同源码与参数重建，产物 SHA256 与仓库中的 ELF 完全一致（`844f4f91…5fdc`）。改动到其它路径会因调试信息中的路径不同而哈希变化，属正常现象。

## 原理简述

1. 经 9021 载入 loader ELF；找到 `SceShellUI` 进程，用 ptrace 在其 `sceKernelWaitEventFlag` 系统调用返回点暂停（运行时字节扫描定位，不依赖固定偏移）。
2. 注入内嵌 hook ELF，调用 ShellUI mono 的 `ReactNative.Modules.ShellUI.Settings.LanguageModule.ChangeSystemLanguage(langId, Promise)`，`langId=11`（zh-Hans）。
3. 轮询等待 `SystemLanguageChangingScene` 卸载，再调用 `sceShellUIUtilLaunchByUri("pshomeui:navigateToHome?bootCondition=psButton")` 回到主页。

## 证据摘要（14.00 实测）

```text
[syslang-loader] main entry target=11
[syslang-loader] current_lang=0
[syslang-loader] shellui pid=59
[syslang-loader] resolve_language_args=0
[syslang-loader] user_init=0
[syslang-loader] shelluiutil_init=0
[syslang-ptrace] event wait accepted: pid=59 rip=0x815f5248c attempts=1
[syslang-loader] exec_preserved=0
[syslang-loader] hook status=0
[syslang-loader] cleanup_error=0 read_error=0
[ps5-syslang-loader] operation=1 hook_result=0 waiting=6836 ready=0
...
[ps5-syslang-loader] operation=1 hook_result=0 waiting=0 ready=1
[ps5-syslang-loader] Home URI result=0
```

完整说明与时间线见 [SYSLANG_14.00.md](SYSLANG_14.00.md)。

## 致谢

- **[owendswang/ps5-syslang](https://github.com/owendswang/ps5-syslang)**：插件原作者，本仓库的上游；GPL-3.0-or-later。
- **[MotoSquid/PS5-14.00-Debug-Menu](https://github.com/MotoSquid/PS5-14.00-Debug-Menu)**：PS5 14.00 用户态/内核链、`probe757` + stock `elfldr-v0.28` TCP 9021 加载器与 AniketosHEN 14.00 适配参考。
- **[AniketosHEN](https://github.com/xS3Cx/AniketosHEN)**：Payload Manager 自启动宿主。
- 上游 README 列出的 **[etaHEN](https://github.com/etaHEN/etaHEN)**、**[ps5-payload-dev/elfldr](https://github.com/ps5-payload-dev/elfldr)**、**[ps5-payload-dev/sdk](https://github.com/ps5-payload-dev/sdk)**。

## License

[GPL-3.0-or-later](LICENSE)。`source/third_party/elfldr` 的上游版权与修改说明见其 [NOTICE.md](source/third_party/elfldr/NOTICE.md)。