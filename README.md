# 手机远程访问本机 Claude Code 会话

一套部署，Windows 和 macOS 通用。方案是 **CloudCLI 1.37.11**（开源项目 [siteboon/claudecodeui](https://github.com/siteboon/claudecodeui)，约 1.5 万 star）加 **Tailscale**。

CloudCLI 直接读写 `~/.claude`（Windows 上是 `%USERPROFILE%\.claude`），所以 Claude 桌面版里每个项目的会话都能在手机上看到并继续。模型仍走电脑上现有的智谱（GLM）配置，不经过任何第三方服务器。

## 仓库结构

| 路径 | 作用 |
|---|---|
| `cloudcli/package.json` | 两台电脑共用的版本锁定，装什么版本只在这里改 |
| `windows/` | Windows 的启动、停止、开机自启脚本 |
| `macos/` | macOS 的启动、停止、开机自启脚本 |
| `logs/` | 运行日志，不提交 |

换一台新电脑：装好 Node.js 和 Tailscale，克隆本仓库，执行 `npm install --prefix ./cloudcli`（国内慢的话加 `--registry=https://registry.npmmirror.com`），然后按下面对应系统的说明运行一次自启安装脚本。首次打开网页时注册的账号就是唯一的账号，之后不再接受注册；密码记到仓库根目录的 `LOGIN.txt` 里，这个文件不会提交。

## Windows

部署于 2026-12-07，2026-12-08 补齐开机自启。

### 手机上怎么用

1. 打开手机上的 Tailscale App，确认已连接。
2. 用浏览器打开 `http://<本机 Tailscale 地址>:3001`。地址在电脑上运行 `tailscale ip -4` 可以查到，启动脚本启动时也会打印。
3. 登录：部署时注册的账号，密码见仓库根目录的 `LOGIN.txt`（不提交到仓库）。
4. 点左上角菜单：**Projects** 按项目查看会话，**Conversations** 列出最近的所有会话。点开任意一个即可查看记录并继续对话。
5. 点右上角设置，把 Language 改成「简体中文」。
6. 建议用浏览器的「添加到主屏幕」，以后一键进入。

前提是电脑开着且已登录 Windows；服务会随登录自动在后台启动。

### 锁屏、切后台时任务照常运行

消息一旦发到电脑，任务就在电脑上跑，和手机是否保持连接无关。手机锁屏、浏览器切到后台或断网都不会打断任务；回到网页后会自动重连，任务还在进行就接着显示进度，已经结束就直接显示结果。这三种情况都已实测通过：

- 发完立刻断线，20 秒后回来，回答已完整生成并存盘。
- 任务里有一条 40 秒的命令，发完就断线，中途回来，能看到任务继续进行直到结束。
- 多次断开重连，服务端日志里没有一次断开导致任务被取消。

从手机发起的会话运行在**自动模式**（和电脑上的默认设置一致）：命令由分类器自动放行，不需要在手机上点审批；被分类器拦下的操作会直接被拒绝，不会一直等待。

### 电脑上怎么启停

脚本都在 `windows` 文件夹里。

| 要做的事 | 操作 |
|---|---|
| 服务是否在运行 | 浏览器打开 `http://<本机 Tailscale 地址>:3001/health`，返回 `"status":"ok"` 即在运行 |
| 手动启动 | 双击 `windows\start-cloudcli.cmd`，运行期间窗口保持打开 |
| 停止 | 双击 `windows\stop-cloudcli.cmd` |
| 立即启动一次自启任务 | 命令行运行 `schtasks /run /tn "CloudCLI Remote"` |
| 取消开机自启 | 双击 `windows\uninstall-autostart.cmd` |
| 恢复开机自启 | 双击 `windows\install-autostart.cmd` |
| 查看日志 | `logs\cloudcli.log`（每次启动会清空重写） |

开机自启是一个名为 `CloudCLI Remote` 的计划任务，每次登录 Windows 后在后台启动服务，登录时可能闪一下 PowerShell 窗口；服务异常退出时会在 1 分钟后自动重试。服务只监听本机的 Tailscale 地址（脚本每次启动时自动读取，地址变了也不用改），局域网和公网都访问不到。

### 注意事项

- 你的 Git 全局用户名和邮箱原本就没有设置。要用 CloudCLI 的 Source Control 面板提交，需要先设置。
- 如果 Windows 弹出「Windows 安全中心警报」（Node.js JavaScript Runtime），请点「允许访问」。点「取消」会生成拦截规则，导致手机连不上。

### 打不开时

1. 确认手机的 Tailscale 已连接，电脑的 Tailscale 在线。
2. 在电脑浏览器打开 `http://<本机 Tailscale 地址>:3001/health`，应返回 `"status":"ok"`。没有返回就运行 `schtasks /run /tn "CloudCLI Remote"`，或双击 `windows\start-cloudcli.cmd`。
3. 仍然不行，在**管理员** PowerShell 里放行 Node.js，然后重试：

   ```powershell
   New-NetFirewallRule -DisplayName "CloudCLI (Tailscale)" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 3001 -Program "C:\Program Files\nodejs\node.exe"
   ```

### 更新

在仓库根目录执行，Windows 和 macOS 相同：

```powershell
npm install --prefix ./cloudcli @cloudcli-ai/cloudcli@<新版本号> --save-exact
```

执行后 `cloudcli/package.json` 会锁定到新版本，把它一起提交。

npm 12 默认不执行依赖包的安装脚本，所以更新或重装之后 `better-sqlite3` 的原生文件会丢失，服务起不来。补回的方法二选一：

- 在 `cloudcli` 目录运行 `npm install-scripts approve better-sqlite3`，再运行 `npm rebuild better-sqlite3`；
- 或者从 [better-sqlite3 官方 Release](https://github.com/WiseLibs/better-sqlite3/releases) 下载对应 Node 版本的预编译包，核对 SHA-256 后把 `better_sqlite3.node` 放到 `cloudcli\node_modules\better-sqlite3\build\Release\`。

### 卸载

1. 双击 `windows\uninstall-autostart.cmd`。
2. 双击 `windows\stop-cloudcli.cmd`。
3. 删除本文件夹。
4. 删除 `%USERPROFILE%\.cloudcli`（CloudCLI 的账号数据库）。

## macOS

部署于 2026-12-08，在一台 MacBook Air（Apple 芯片，Node 26）上验证。

### 手机上怎么用

1. 打开手机上的 Tailscale App，确认已连接。
2. 用浏览器打开 `http://<本机 Tailscale 地址>:3001`。地址在电脑上运行 `tailscale ip -4` 可以查到（Tailscale 菜单栏图标里也能看到），也会写进 `logs/cloudcli.log`。
3. 登录：部署时注册的账号，密码见本机的 `~/.cloudcli/LOGIN.txt`。
4. 首次登录有一页引导要填 Git 名字和邮箱，用于给手机端做的提交署名。
5. 进入后点侧栏的齿轮图标，把需要的工具打开：CloudCLI 里 Claude 的读写文件、执行命令等工具**默认全部禁用**，不开就只能对话、不能干活。

### 切后台时任务照常运行

和 Windows 一样，任务在 Mac 上跑，手机切后台、断网都不打断任务，回到网页后约 3 秒自动重连并显示结果。Mac 上实测过一次：发完消息立刻断开连接，任务在没有客户端连着的情况下跑完，完整回复写进了会话文件。

- **不要合盖。** 服务运行期间会阻止 Mac 闲置休眠，但合上盖子仍会休眠，手机发起的任务会停住。
- **权限提示会等待。** 如果任务触发了需要确认的权限提示，Mac 会一直等你在手机上点同意。想和 Windows 一样不用点，在对话的权限模式里选自动模式。

### 电脑上怎么启停

脚本都在 `macos` 文件夹里。

| 要做的事 | 操作 |
|---|---|
| 服务是否在运行 | 浏览器打开 `http://<本机 Tailscale 地址>:3001/health`，返回 `"status":"ok"` 即在运行 |
| 手动启动 | 终端运行 `./macos/start-cloudcli.sh`，按 Ctrl-C 停止 |
| 停止后台服务 | 运行 `./macos/stop-cloudcli.sh` |
| 重启后台服务 | `launchctl kickstart -k gui/$(id -u)/com.cloudcli.server` |
| 取消开机自启 | 运行 `./macos/uninstall-autostart.sh` |
| 恢复开机自启 | 运行 `./macos/install-autostart.sh` |
| 查看日志 | `logs/cloudcli.log`（追加写入） |

开机自启是一个名为 `com.cloudcli.server` 的 launchd 代理，登录后自动在后台启动，服务退出后会在 1 分钟内自动重启。它通过 `caffeinate` 阻止 Mac 闲置休眠。服务只监听本机的 Tailscale 地址（脚本每次启动时自动读取），局域网和公网都访问不到。

`claude` 命令行默认从 `~/.local/bin` 和 Homebrew 目录查找；如果装在别的地方，改 `macos/start-cloudcli.sh` 里的 `PATH`。

### 打不开时

1. 确认手机的 Tailscale 已连接，Mac 的 Tailscale 在线。
2. 打开 `http://<本机 Tailscale 地址>:3001/health`，应返回 `"status":"ok"`。没有返回就重启服务：`launchctl kickstart -k gui/$(id -u)/com.cloudcli.server`。
3. 仍然不行，看 `logs/cloudcli.log` 末尾的报错。

### 更新

按上面 Windows 一节的命令在仓库根目录执行（国内慢的话加 `--registry=https://registry.npmmirror.com`），然后重启服务。Mac 上安装后原生模块可直接加载，不需要 Windows 那一步补回操作。

### 卸载

1. 运行 `./macos/uninstall-autostart.sh`。
2. 运行 `./macos/stop-cloudcli.sh`。
3. 删除本文件夹。
4. 删除 `~/.cloudcli`（CloudCLI 的账号数据库和 `LOGIN.txt`）。

## 和桌面版同步

- 手机和桌面版读写的是同一份会话文件，数据只有一份。
- 桌面版会给最近用过的会话保留后台进程。这类会话从手机继续之后，桌面版要**重新加载**才会显示新内容：在该会话上归档，再从已归档列表恢复，然后重新打开。桌面上显示的"最后活动时间"可能仍是旧时间，以打开后的内容为准。
- 手机端新建的会话不会出现在 Claude 桌面版的会话列表里，桌面版只列出它自己创建的会话。
- 同一个会话不要同时在桌面版和手机上操作。

## 安全提醒

- **密码等同于本机 Claude Code 的完整执行权限。** 同一个 Tailscale 网络里的所有设备都能打开这个页面，其中可能有别人的设备，不要把地址和密码发给他人。
- 地址是普通 HTTP，手机浏览器里「添加到主屏幕」只能当书签用，不能装成独立应用，也没有完成通知。
- 这个仓库是公开的。登录密码只放在本机被 `.gitignore` 忽略的 `LOGIN.txt` 里，不要写进 README 或任何脚本。

## 为什么选 CloudCLI

- 参考方案里的 `npx rvc` 包名有误：npm 上的 `rvc` 是一个无关的 Ractive 组件包，那些参数实际来自 CloudCLI，而且当前版本已经没有 `--https`/`--ducky` 了。
- 星数最高的 [T3 Code](https://github.com/pingdotgg/t3code)（约 9.2 万 star）不列出 Claude 桌面版已有会话，手机端还依赖它的原生 App 或中继服务，所以没有采用。
- Happy 走第三方中继服务器，`sugyan/claude-code-webui` 已停止维护。
