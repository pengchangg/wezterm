# WezTerm 配置说明（Windows / macOS）

跨平台 WezTerm 配置：共用外观与 `Ctrl+Shift` 快捷键，通过 `platform.lua` 按系统分支处理 Shell、启动菜单与 GPU，通过被 Git 忽略的 `local.lua` 保存本机路径和远程主机。默认禁用 WezTerm 自带快捷键，改用本仓库定义的绑定。

## 文件结构

```
wezterm.lua         # 入口：合并 config + keys，标签标题与模式状态
platform.lua        # 平台检测（Windows / macOS）
config.lua          # 外观、字体、标签栏、Shell、启动菜单、GPU
gpu.lua             # 按平台、电源偏好选择 WebGPU 适配器
keys.lua            # 常用快捷键、Copy/Search 模式；macOS 额外 Cmd 绑定
pwsh-integration.ps1 # PowerShell 的 OSC 133/7/2 上报（可选，需在 local.lua 启用）
local.lua.example   # 本机覆盖模板；复制为 local.lua 后使用
```

加载流程：`wezterm.lua` → `require("config")`（内含 `platform`、`gpu` 和可选的 `local.lua`）→ 合并 `require("keys")` → 返回最终配置表。

## 平台差异（`platform.lua`）

| 项 | Windows | macOS |
|----|---------|-------|
| `default_prog` | PATH 中的 PowerShell 7，可由 `local.lua` 覆盖 | **不设置**，跟随系统登录 Shell |
| 启动菜单 | `Wsl-Arch` + `local.lua` 本机启动项 | `local.lua` 本机启动项（无 WSL） |
| 窗口装饰 | `INTEGRATED_BUTTONS\|RESIZE`（按钮画进标签栏，无原生标题栏） | 同左 |
| 标题按钮 | 仅关闭；`Gnome` 风格，靠右 | 仅关闭；`MacOsNative` 风格，靠左 |
| GPU 后端 | Dx12 → Vulkan → Gl | Metal |
| 快捷键 | `Ctrl+Shift` 等 | 同上 + 常用 `Cmd` 等价绑定 |

## 环境依赖

- WezTerm（建议 nightly 或较新稳定版）
- 字体（两台均需安装同名家族）：
  - **CaskaydiaCove Nerd Font**（主字体）
  - **Symbols Nerd Font**（符号回退）
- Windows：PATH 中有 PowerShell 7 的 `pwsh.exe`；若使用 WSL 启动项，PATH 中需有 `wsl`。`local.lua` 也可改用便携版 `pwsh.exe` 的绝对路径，此时该目录必须存在
- Windows（可选）：启用 `pwsh-integration.ps1` 后，`Ctrl+Shift+U/D` 的提示符跳转与标签标题显示目录才生效
- Windows / macOS：启动菜单中的远程主机命令（`ssh`，或自行配置的 `tssh`）需在 PATH 中

## 外观与行为（`config.lua`）

| 项 | 当前值 |
|----|--------|
| 配色 | `Catppuccin Mocha` |
| 字体 | `CaskaydiaCove Nerd Font` |
| 字号 | `12` |
| 行高 | `1.2` |
| 光标 | `BlinkingBlock`，闪烁 1000ms，反色显示 |
| 标签栏 | 顶部；非 fancy、最大宽度 18 |
| 窗口装饰 | `INTEGRATED_BUTTONS\|RESIZE` |
| 集成标题按钮 | 仅 `Close`；Windows 用 `Gnome` 风格靠右，macOS 用原生风格靠左 |
| 默认目录 | 用户主目录 |
| 关闭确认 | 开启；常见 shell 进程可跳过确认 |
| 渲染 | `WebGpu` |
| 状态栏刷新间隔 | `500` ms |

## GPU（`gpu.lua` + `config.lua`）

- 前端：`WebGpu`
- 高性能适配器优先级：离散卡 → 集显 → Other → CPU
- 低功耗适配器优先级：集显 → Other → 离散卡 → CPU
- 后端优先级：见上方平台表；Linux 等其他平台使用 Vulkan → Gl
- 加载配置时电量低于 35% 使用 `LowPower`，否则使用 `HighPerformance`
- 电量变化不会动态迁移正在使用的渲染器；重载配置或重启 WezTerm 后重新选择

## 状态栏与标签标题（`wezterm.lua`）

状态栏由 `update-status` 事件绘制，按 `status_update_interval`（500ms）刷新，只读取 WezTerm API，不执行外部监控命令。

- **左侧**：当前键位表名（如 `COPY_MODE` / `SEARCH_MODE`），无模式时清空；用于确认 Copy / Search 是否仍处于激活状态。
- **右侧**：有电池时显示 `AC 87%` / `BAT 42%` 形式的电量，充电或满电标记为 `AC`，否则 `BAT`；电量低于 50% 转黄、低于 20% 转红。无电池设备（如台式机）不显示。
- **重载提示**：配置重载成功时右侧临时替换为绿色 `RELOADED`，约 1.5 秒后恢复电池显示；连续重载时以最新一次为准，不会提前清除提示。

标签标题由 `format-tab-title` 自定义为 `序号:名称`：优先使用 `F2` 手动设置的名字，否则取活动窗格标题并去掉 `.exe` 后缀，超宽时右侧截断（retro 标签栏下生效）。

> 右上角只保留关闭按钮：retro 标签栏的绘制高度约 18px，集成的最小化（小点）和最大化（细线）在这个高度下几乎无法辨认，也容易误点。最小化用 `Win+D`，最大化双击标签栏空白处。`window_frame.font` / `integrated_title_button_style` 等选项实测无法改变这两个字形的尺寸，只有换成 fancy 标签栏才会按完整字形绘制。

## 快捷键（`keys.lua`）

已关闭 WezTerm 默认快捷键（`disable_default_key_bindings = true`）。无 Leader 键。进入 Copy / Search 时，左侧状态栏会显示对应模式名。

打开终端里的链接有两条路：鼠标 `Ctrl+单击`（macOS `Cmd+单击`），或键盘 `Ctrl+Shift+O` 高亮所有 URL 后敲提示字母直接打开。`QuickSelectArgs` 的 `patterns` 可自行追加（如 `ssh://`、`file:///`），同时生效于速开。

### 全局常用（两台）

| 快捷键 | 作用 |
|--------|------|
| `Ctrl+Shift+C` / `V` | 复制 / 粘贴 |
| `Shift+Insert` | 粘贴 |
| `Ctrl+Shift+T` / `W` | 新建 / 关闭标签 |
| `F2` | 重命名当前标签 |
| `Ctrl+Shift+PageUp` / `PageDown` | 当前标签左移 / 右移 |
| `Ctrl+Shift+B` | 标签导航（模糊搜索所有标签） |
| `Ctrl+Shift+Q` | 关闭当前窗格 |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | 下一 / 上一标签 |
| `Shift+F1`…`F24` | 切换到对应标签 |
| `Ctrl+Shift+"` | 左右分屏 |
| `Ctrl+Shift+%` | 上下分屏 |
| `Ctrl+Alt+H/J/K/L` | 窗格导航 |
| `Ctrl+Alt+1`…`9` | 跳到当前标签内第 1…9 个窗格 |
| `Ctrl+Alt+R` | 顺时针轮转窗格 |
| `Ctrl+Shift+方向键` | 调整窗格大小 |
| `Ctrl+Shift+E` | 选择窗格（PaneSelect） |
| `Ctrl+Shift+Z` | 窗格缩放切换 |
| `Ctrl+Shift+X` | Copy Mode |
| `Ctrl+Shift+F` | 搜索 |
| `Ctrl+Shift+O` | 快速选择并用默认浏览器打开链接（敲提示字母，支持 `http(s)://` 与 `www.`） |
| `Ctrl+Shift+S` | SSH 远程菜单（`launch_menu`） |
| `Ctrl+=` / `Ctrl+-` / `Ctrl+0` | 字号增大 / 减小 / 重置 |
| `Ctrl+Shift+P` | 命令面板 |
| `Ctrl+Shift+H` | 快捷键速查（列出本配置全部绑定，可模糊过滤） |
| `Ctrl+Shift+R` | 重载配置（成功后右侧显示 `RELOADED` 约 1.5 秒） |
| `Ctrl+Shift+N` | 新窗口 |
| `Ctrl+Shift+A` | 窗口置顶切换 |
| `Ctrl+Shift+G` | 隐藏窗口（任务栏可恢复） |
| `Ctrl+Insert` / `Ctrl+Shift+Insert` | 复制到 / 粘贴自 Primary Selection（仅 X11 生效，Windows / macOS 无作用） |
| `Alt+Enter` | 全屏 |
| `Alt+Shift+T` | Launcher（模糊搜索） |
| `PageUp` / `PageDown` | 按页滚动 |
| `Ctrl+Shift+J` / `K` | 向下 / 向上滚动一行 |
| `Ctrl+Shift+U` / `D` | 跳到上一个 / 下一个提示符（需 shell integration） |
| `Ctrl+单击` | 打开光标下链接（默认单击仍可打开） |

### macOS 额外（Cmd）

| 快捷键 | 作用 |
|--------|------|
| `Cmd+C` / `V` | 复制 / 粘贴 |
| `Cmd+T` / `W` | 新建 / 关闭标签 |
| `Cmd+N` | 新窗口 |
| `Cmd+F` | 搜索 |
| `Cmd+=` / `-` / `0` | 字号增大 / 减小 / 重置 |
| `Cmd+Q` | 关闭当前窗格 |
| `Cmd+单击` | 打开光标下链接 |

### Copy Mode（`Ctrl+Shift+X`）

Vim 风格移动与选择：`h/j/k/l`、`w`/`b`/`e` 词跳转、`f`/`t`/`F`/`T` 字符跳转、`v`/`V`/`Ctrl+v` 字符/行/块选区、`y` 复制并退出。`Esc` 退出。

### Search Mode（`Ctrl+Shift+F`）

| 键 | 作用 |
|----|------|
| `Ctrl+n` / `Ctrl+N` | 下一 / 上一匹配 |
| `Ctrl+R` | 切换匹配类型 |
| `Ctrl+U` | 清空模式 |
| 方向键 / PageUp/Down | 浏览匹配 |
| `Esc` | 退出 |

## Shell Integration（pwsh）

`pwsh-integration.ps1` 是一个最小实现，只在 WezTerm 内生效（检测 `WEZTERM_PANE` / `WEZTERM_EXECUTABLE`），重复 dot-source 也不会叠加。它做三件事：

| 序列 | 作用 |
|------|------|
| OSC 133 `A` / `B` / `D;<退出码>` | 标记提示符开始、输入区开始、上条命令结束。`Ctrl+Shift+U/D` 的提示符跳转依赖它 |
| OSC 7 | 上报当前目录为 `file://` URL，标签标题与 `get_current_working_dir` 更准确 |
| OSC 2 | 把窗口/标签标题设为当前目录名，标签栏不再只显示 `pwsh.exe` |

启用方式（本机已写入 `local.lua`，其他机器照抄并把路径换成本机配置目录）：

```lua
default_prog = {
  "pwsh.exe",
  "-NoLogo",
  "-NoExit",
  "-Command",
  ". 'C:\\Users\\你\\.config\\wezterm\\pwsh-integration.ps1'",
},
```

`-NoExit` 保证脚本执行完仍进入交互模式；脚本会包裹你原有的 `prompt`（若 profile 里自定义过），不会覆盖提示符内容。不需要时把 `-NoExit -Command …` 这几项删掉即可回到纯 `pwsh.exe`。

未启用时：`Ctrl+Shift+U/D` 无效果，标签标题仍是进程名，其余快捷键不受影响。

## 常见修改

- **换配色**：改 `config.lua` 中 `color_scheme`（使用 WezTerm 内置方案名）；状态栏的电池 / 模式色值在 `wezterm.lua` 顶部的 `C` 表里，按需同步调整
- **换 Windows Shell**：在 `local.lua` 中设置 `default_prog`；升级便携版 PowerShell 后记得同步更新其中的绝对路径
- **启用 / 关闭 shell integration**：在 `local.lua` 的 `default_prog` 里加或去掉 `-NoExit -Command ". '<配置目录>\pwsh-integration.ps1'"`，详见上方 Shell Integration 小节
- **换默认目录 / 字号**：在 `local.lua` 中设置 `default_cwd` / `font_size`
- **固定 GPU 策略**：在 `local.lua` 中设置 `webgpu_power_preference` 为 `HighPerformance` 或 `LowPower`
- **换主字体**：改 `config.font` 的 `family`
- **改窗口按钮外观**：在 `config.lua` 调整 `integrated_title_button_style`（`Windows` / `Gnome` / macOS 的 `MacOsNative`）、`integrated_title_button_alignment`（`Left` / `Right`）和 `integrated_title_buttons`（按钮集合与顺序）；把 `window_decorations` 改成 `TITLE|RESIZE` 则退回系统原生标题栏
- **改标签栏样式**：`config.use_fancy_tab_bar` —— `false`（当前，紧凑 retro；按钮会被压扁，所以只保留关闭），`true` 则为 fancy 且最小化/最大化字形完整
- **改快捷键**：改 `keys.lua` 中 `M.keys`（macOS Cmd 段在文件后半）
- **增删 SSH 主机**：改本机 `local.lua` 中的 `launch_menu`，例如 `{ label = "生产机", args = { "ssh", "prod" } }`（需本机 PATH 有对应命令）

首次使用时可复制模板并填写本机配置：

```sh
cp local.lua.example local.lua
```

`local.lua` 支持以下白名单字段：`default_prog`、`default_cwd`、`font_size`、`webgpu_power_preference` 和 `launch_menu`。无此文件时仍可正常启动；格式错误或字段类型错误会写入 WezTerm 日志。

修改后按 `Ctrl+Shift+R` 重载，或重启 WezTerm。

## 配置验证

```sh
wezterm --config-file wezterm.lua show-keys
wezterm --config-file wezterm.lua ls-fonts
```

配置加载错误会写入 WezTerm 日志（`local.lua` 校验失败、找不到 GPU 都会记录）。Debug Overlay 快捷键已移除，需要时可在 `keys.lua` 中自行加回 `Ctrl+Shift+L` → `act.ShowDebugOverlay`。

## 刻意未包含

- Leader / 多级模态快捷键
- 运行时配色 / 字体选择器
- Linux 专用 Shell 和窗口按钮配置
- 工作区 / 项目启动器与会话恢复
