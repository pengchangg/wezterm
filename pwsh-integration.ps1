# WezTerm + PowerShell 的最小化 Shell Integration
#
# 作用：
#   1. 在提示符前后发送 OSC 133 标记（A/B/D），Ctrl+Shift+U/D 的「跳提示符」依赖它；
#   2. 用 OSC 7 上报当前目录，标签标题与 get_current_working_dir 更准确；
#   3. 用 OSC 2 把窗口标题设为当前目录名，标签栏不再只显示 pwsh.exe。
#
# 用法：在 WezTerm 内启动 pwsh 时 dot-source 本文件，例如
#   default_prog = { "pwsh.exe", "-NoLogo", "-NoExit", "-Command", ". 'C:\\Users\\你\\.config\\wezterm\\pwsh-integration.ps1'" }
# 不在 WezTerm 内运行时会直接返回，不影响普通终端。

if (-not $env:WEZTERM_PANE -and -not $env:WEZTERM_EXECUTABLE) { return }
if ($global:__WezTerm_Integrated) { return }
$global:__WezTerm_Integrated = $true

$script:__wtEsc = [char]27
$script:__wtBel = [char]7

# 保存用户已有的 prompt（若 profile 里自定义过），稍后包裹它
$global:__WezTerm_PromptBlock = $null
if (Test-Path Function:\prompt) {
    $global:__WezTerm_PromptBlock = (Get-Item Function:\prompt).ScriptBlock
}

function global:prompt {
    $code = 0
    if ($global:LASTEXITCODE -ne $null -and $global:LASTEXITCODE -ne 0) {
        $code = $global:LASTEXITCODE
    } elseif (-not $?) {
        $code = 1
    }

    $path = $ExecutionContext.SessionState.Path.CurrentLocation.Path
    if (-not $path) { $path = $global:PWD.Path }
    $uriPath = $path -replace '\\', '/'
    if (-not $uriPath.StartsWith('/')) { $uriPath = '/' + $uriPath }
    $uri = 'file://' + $env:COMPUTERNAME + $uriPath

    $title = Split-Path -Leaf $path
    if (-not $title) { $title = $path }

    # 上一条命令结束 / 上报目录 / 提示符开始
    Write-Host -NoNewline ("{0}]133;D;{1}{2}" -f $script:__wtEsc, $code, $script:__wtBel)
    Write-Host -NoNewline ("{0}]7;{1}{2}" -f $script:__wtEsc, $uri, $script:__wtBel)
    Write-Host -NoNewline ("{0}]2;{1}{2}" -f $script:__wtEsc, $title, $script:__wtBel)
    Write-Host -NoNewline ("{0}]133;A{1}" -f $script:__wtEsc, $script:__wtBel)

    if ($global:__WezTerm_PromptBlock) {
        # 原 prompt 可能返回字符串（默认实现如此），也可能自己 Write-Host；
        # 统一把返回值写到控制台，避免提示符消失。
        Write-Host -NoNewline (& $global:__WezTerm_PromptBlock)
    } else {
        Write-Host -NoNewline ("PS {0}> " -f $path)
    }

    # 提示符结束：此后用户输入的命令开始执行
    Write-Host -NoNewline ("{0}]133;B{1}" -f $script:__wtEsc, $script:__wtBel)
    return ''
}
