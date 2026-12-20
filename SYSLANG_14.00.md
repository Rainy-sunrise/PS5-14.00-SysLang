# PS5 14.00 实测报告：syslang-zh-Hans

日期：2026-12-20
结论：**在 PS5 14.00 日版锁区机上切换系统语言到简体中文成功，机器全程在线。**

![PS5 14.00 实测截图：主界面已为简体中文，右侧状态栏显示 PS5 固件 14.00](assets/14.00-zh-hans-home.jpg)

*实机截图（2026-12-20 15:52）：主界面已显示简体中文「游戏 / 媒体 / 查看产品」，右上角 AniketosHEN 状态栏显示「PS5 固件: 14.00」。*

## 1. 测试环境

| 项 | 值 |
|---|---|
| 主机固件 | 14.00（`0x14000000`） |
| 区域/初始语言 | 日版锁区机；`current_lang=0`（ja） |
| 越狱栈 | MotoSquid 14.00 栈：`probe757` → stock `elfldr-v0.28`（TCP 9021）→ AniketosHEN v0.04w（daemon :9048、util、Toolbox 注入 SceShellUI） |
| SceShellUI | pid=59 |
| 待测目标 | `syslang-zh-Hans.elf`，`LANGUAGE_ID=11`（zh-Hans） |
| 上游 | `owendswang/ps5-syslang` v0.4，commit `4bb19d0`（"Optimization for stability."） |
| 官方 release ELF | `syslang-zh-Hans-v0.4.elf`，192,912 字节，SHA256 `21A76D605CC8637B4D7F12E4CBCCD3B1E5A0EDBDC3E10BE0579819D6F5FDC19D`（未改动版本，本机未采用） |
| 本仓库 ELF | `build/syslang-zh-Hans.elf`，252,288 字节，SHA256 `844f4f912113a02e6c3dba4f7573c324aaa8b8ebf27fefdda33de8c44f995d94` |

## 2. 调试过程（为什么用当前这个 ELF）

1. **官方 release v0.4**：经 9021 发送后 socket 25 秒无 syslang 输出，随后主机表现为卡死。用 AniketosHEN `shutdown_aniketoshen.py`（9048 控制口 ONIO `cmd=1`：停 util → 重启 ShellUI → 退 daemon，kstuff 保留）恢复。事后判断大概率只是语言切换流程重启 ShellUI 并进入 `SystemLanguageChangingScene`，画面停滞十几秒，并非真挂死；但上游日志只走 `printf`，无从确认。
2. **debug1**：`SYSLANG_DEBUG=1` 仅 printf 日志。stdout 只收到 124 字节 SDK 内部 `[SceLncUtil] ... getAppStatus: 0x80940004`，没有 syslang 自身日志。
3. **debug2**：改用 `sceKernelLoadStartModule` + dlsym 动态取 `libSceShellUIUtil` 并写文件日志。日志停在 `resolve_language_args=0` 之后、ShellUIUtil 初始化处（加载模块时 libSceLncUtil 打印了那行 `getAppStatus`），模块退出，机器没死。
4. **debug3（最终采用，即本仓库 ELF）**：恢复与上游一致的直接链接 `libSceShellUIUtil`（通过 `sdk-stub/` 的最小桩库），保留文件日志与检查点。发送后日志完整走通 `user_init=0 → shelluiutil_init=0 → ptrace 注入 → hook status=0 → ready=1 → Home URI result=0`，界面切为简体中文并回到主页。随后重建验证：同一路径同参数重复构建得到完全相同的 SHA256。

## 3. 相对上游的源码改动

完整源码见 `source/`。改动只有两个文件，功能路径与上游一致：

### `source/src/syslang_log.h`

```c
#if SYSLANG_LOGGING
void syslang_dbg_log(const char *fmt, ...);
#define SYSLANG_LOG(...) syslang_dbg_log(__VA_ARGS__)
#define SYSLANG_KLOG(...) syslang_dbg_log(__VA_ARGS__)
#else
...
```

日志改为追加写入主机上的 `/data/kstuff_dbg.log`（打开失败则静默丢弃），因为 9021 的 stdout 看不到 payload 自身 `printf`。

### `source/src/loader.c`

- 新增 `syslang_dbg_log()`（`open("/data/kstuff_dbg.log", O_WRONLY|O_CREAT|O_APPEND, 0666)` → `write` → `fsync` → `close`）。
- `main()` 检查点：`main entry target=…`、`current_lang=…`、`shellui pid=…`、`resolve_language_args=…`、`user_init=…`、`shelluiutil_init=…`。
- `run_language_hook()` 检查点：每次 attach 的 `attempt/pt_attach_event_wait/errno`、`exec_preserved=…`、status 轮询首轮、`hook status=…`、`cleanup_error/read_error`。
- 这些检查点只增日志，不改变原有控制流与注入行为。

### `sdk-stub/`

`ps5-payload-sdk` 预编译包未提供 `libSceShellUIUtil` 链接桩，直接链接会报找不到 `-lSceShellUIUtil`。`sdk-stub/libSceShellUIUtil.c` 导出：

- `sceShellUIUtilInitialize`
- `sceShellUIUtilLaunchByUri`

编译为 SONAME `libSceShellUIUtil.sprx` 的极小共享库放入 `$PS5_PAYLOAD_SDK/target/lib/libSceShellUIUtil.so`。函数体不会被执行——运行时由 SDK crt 的 `rtld_sprx` 机制按符号名 NID 解析到机器上真实 SPRX（`sceShellUIUtilInitialize=-htpXyfaKlM`，`sceShellUIUtilLaunchByUri=Ni6j+eh9Hlk`）。

## 4. 构建记录

环境：Linux 构建机，ps5-payload-sdk 预编译包（含 14.00 `__kernel_init` 分支；crt 源码 `c733146` 已有 `case 0x14000000`），LLVM 18（`clang`/`ld.lld`），带 `-n` 选项的 `xxd`（缺失时用 Python 实现同名包装）。

```sh
export PS5_PAYLOAD_SDK=/path/to/ps5-payload-sdk
export PATH="$HOME/llvm18/bin:$PS5_PAYLOAD_SDK/bin:$PATH"
export LLVM_CONFIG="$HOME/llvm18/bin/llvm-config"

# 链接桩
./sdk-stub/build-stub.sh

# 构建（等价于 scripts/build-syslang-14.00.sh）
cd source
make LANGUAGES="zh-Hans:11" SYSLANG_DEBUG=1 \
  CXXFLAGS="-Wall -Wno-unused-command-line-argument -O0 -DSYSLANG_LOGGING=1 -g -std=c++17 -Isrc -Wno-error" \
  CFLAGS="-Wall -Wno-error -O0 -DSYSLANG_LOGGING=1 -g -Ithird_party/elfldr"
sha256sum build/syslang-zh-Hans.elf
# 844f4f912113a02e6c3dba4f7573c324aaa8b8ebf27fefdda33de8c44f995d94
```

说明：`SYSLANG_DEBUG=1` 时 Makefile 自带 `-O0 -DSYSLANG_LOGGING=1 -g`；上面的 `CXXFLAGS/CFLAGS` 覆盖只是为了在旧 clang 下放宽 `-Werror`（如 `-nostartfiles` unused 告警）。产物调试信息包含构建路径，换路径重建哈希会不同。

## 5. 发送与结果

```sh
python3 scripts/send9021.py build/syslang-zh-Hans.elf --host 192.168.31.155 --wait 15
```

发送后 socket stdout 仅收到 SDK 内部一行：

```text
[SceLncUtil] W:\Build\J03984647\vsh\common_lib\lnc_util\src\lnc_util_ipc_client.cpp(382) getAppStatus: LNC_ISOK::0x80940004
```

（这是加载 ShellUIUtil 时的正常输出，不是错误；payload 日志在文件里。）

读回 `/data/kstuff_dbg.log`（`logcat.elf` 经 9021 发送，会输出整个文件），提取 `[syslang-*]` / `[ps5-syslang-*]` 行保存于 `evidence/14.00-kstuff_dbg-syslang.log`。关键行：

```text
[syslang-loader] main entry target=11          # 目标 zh-Hans (id=11)
[syslang-loader] current_lang=0                # 当前日语（日版锁区默认）
[syslang-loader] shellui pid=59
[syslang-loader] resolve_language_args=0       # 成功解析 mono 语言模块参数
[syslang-loader] user_init=0
[syslang-loader] shelluiutil_init=0
[syslang-ptrace] event wait accepted: pid=59 rip=0x815f5248c attempts=1
[syslang-loader] attempt=0 pt_attach_event_wait=0 errno=0
[syslang-loader] exec_preserved=0
[syslang-loader] hook status=0
[syslang-loader] cleanup_error=0 read_error=0
[ps5-syslang-loader] operation=1 hook_result=0 waiting=6836 ready=0
... （多轮轮询 operation=1 ... waiting=6836 ready=0，期间 ShellUI 在 SystemLanguageChangingScene）
[ps5-syslang-loader] operation=1 hook_result=0 waiting=0 ready=1   # 场景已卸载，语言已切换
[ps5-syslang-loader] Home URI result=0                             # 返回主页成功
```

结果：系统语言变为简体中文，回到主页，9021 / 9048 端口保持在线，未重启/未关机。

备注：读回文件里存在多次发送的历史日志（debug1/debug2/debug3 叠加，相同检查点会重复出现）；`evidence/14.00-kstuff_dbg-syslang.log` 保留了完整筛选结果，末尾一轮完整包含 `ready=1` 与 `Home URI result=0`。

## 6. AniketosHEN Payload Manager 自启动

已把 ELF 与自启动所需文件写入主机（`evidence/14.00-aniketoshen-autostart-setup.log`）：

| 主机路径 | 说明 |
|---|---|
| `/data/AniketosHEN/payloads/syslang-zh-Hans.elf` | 252,288 字节，与 `build/` 一致 |
| `/data/AniketosHEN/payloads/syslang-zh-Hans.elf.auto_start` | 0 字节标记文件（`if_exists` 判定） |
| `/data/AniketosHEN/payloads/syslang-zh-Hans.elf.json` | `{"version":1,"priority":999,"delay_seconds":3}` |
| `/data/AniketosHEN/config.ini` | `[payload_center] autostart_enabled=true`（已核对） |

机制（来自 AniketosHEN v0.04w 源码 `bootstrapper/source/payload_autostart.c`、`main.cpp`）：

1. bootstrapper 主流程在 `wait_toolbox_ready()`（Toolbox 已注入 ShellUI）之后调用 `bootstrap_payload_autostart()`；
2. 需要私有 elfldr `:9020` 可用（`elfldr_remote_onion_available()`），否则跳过；
3. 扫描 `/mnt/usb0..3/AniketosHEN/payloads`、`/mnt/usb0..3/onionhen/payloads`、`/data/AniketosHEN/payloads` 等目录中含同名 `.auto_start` 的 `*.elf`，按 `.json` 里 `priority`（大者先）排序，并等待 `delay_seconds` 秒后加载；
4. syslang 在 ShellUI/mono 已就绪时运行，符合其前提；`delay_seconds=3` 用于给 Toolbox 注入后的 ShellUI 留稳定时间。

注：自启动布置与文件读回已验证写入成功；其“重启后自动生效”的端到端行为以实际重启越狱后的语言显示与日志为准。

## 7. 文件哈希

见 `evidence/SHA256SUMS.txt`。