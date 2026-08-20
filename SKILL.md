---
name: c-drive-cleanup
description: "Windows C 盘空间扫描、清理和迁移指导技能。当用户请求清理C盘、释放磁盘空间、检查C盘哪些东西可以移到D盘、磁盘空间不足时触发。支持双模式：只扫描生成报告，或完整清理（扫描+删除+验证）。适用于任何 Windows 电脑，通过动态扫描发现路径和应用数据，不依赖写死的路径。"
agent_created: true
---

# C 盘清理技能 (C Drive Cleanup)

## 概述

对 Windows C 盘进行空间分析，将文件分为可安全删除 / 可迁移 / 不宜移动三类，支持逐项确认后执行清理，并提供清理后验证和迁移指导。

## 技术约束（必须遵守）

以下约束来自 WorkBuddy 运行环境，违反会导致操作失败或数据丢失：

1. **PowerShell 输出不直接显示** — 必须用 `Out-File -Encoding utf8` 将输出写入临时文件（如工作目录下的 `scan_result.txt`），再用 Read 工具读取。直接看 PowerShell stdout 会得到空结果。
2. **禁止使用 COM 对象** — `New-Object -ComObject Shell.Application` 等调用会被安全策略拦截。检查回收站改用直接扫描 `C:\$Recycle.Bin` 目录。
3. **safe-delete hook 拦截 Remove-Item** — WorkBuddy 的安全删除机制会拦截 `Remove-Item`，文件可能被移入回收站而非永久删除。清理完成后必须检查回收站大小并提醒用户手动清空。
4. **锁定文件无法删除** — 运行中程序占用的文件会删除失败，属于正常现象。使用 `-ErrorAction SilentlyContinue` 自动跳过，并记录到跳过列表。
5. **所有扫描命令加 `-ErrorAction SilentlyContinue`** — 避免权限不足的目录报错中断扫描。

## 模式选择

Skill 启动后先询问用户选择模式：

- **只扫描**：执行 Phase 1 + Phase 2，生成分类报告，不做任何删除/修改
- **完整清理**：执行 Phase 1 → Phase 2 → Phase 3 → Phase 4，全流程

## Phase 1: 扫描（只读，不做任何修改）

### 扫描步骤

按以下顺序扫描，每步将结果写入 UTF-8 临时文件再用 Read 读取：

1. **磁盘总览** — `Get-PSDrive C` 和 `Get-PSDrive D`，记录总/已用/可用空间
2. **用户文件夹重定向检查** — 读注册表 `HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders`，判断 Desktop/Documents/Downloads/Music 是否已重定向到其他盘
3. **用户文件夹大小** — 扫描 Desktop、Downloads、Documents、Pictures、Videos、Music（或其重定向后的实际位置），统计每个文件夹的大小和文件数
4. **AppData\Local 大文件夹** — 扫描所有 >10MB 的子文件夹，记录名称、大小、文件数、最后修改时间
5. **AppData\Roaming 大文件夹** — 同上
6. **Program Files 大程序** — 扫描 `C:\Program Files` 和 `C:\Program Files (x86)` 中 >100MB 的程序
7. **Temp 文件夹** — 统计总大小，列出当天创建的子文件夹（需特殊确认），列出 3 天以上的文件
8. **Updater 缓存** — 匹配 `AppData\Local\*-updater` 模式的文件夹
9. **大文件搜索** — 用户目录下 >50MB 的文件（排除 AppData 和 .workbuddy）
10. **回收站大小** — 扫描 `C:\$Recycle.Bin` 递归统计
11. **系统文件** — 检查 `pagefile.sys`、`hiberfil.sys`、`swapfile.sys` 大小

### 扫描命令模板

将 PowerShell 输出写入文件再读取的标准模式：

```powershell
$out = "<工作目录>/scan_result.txt"
"=== Section Title ===" | Out-File $out -Encoding utf8
# ... 扫描逻辑 ...
"result line" | Out-File $out -Append -Encoding utf8
```

然后用 Read 工具读取该文件。

## Phase 2: 分类与报告

将扫描结果分为三类，用表格呈现给用户：

### 第一类：可安全删除

| 项目类型 | 路径模式 | 说明 |
|---------|---------|------|
| Temp 旧文件 | `AppData\Local\Temp` 中 LastWriteTime > 3 天的文件 | 只删 3 天以上的，当天创建的子文件夹需单独列出让用户确认 |
| Updater 缓存 | `AppData\Local\*-updater` | 旧版本安装包，删除安全 |
| D3D 着色器缓存 | `AppData\Local\D3DSCache` | 显卡缓存，自动重建 |
| 浏览器缓存 | Edge/Chrome 的 Cache 子目录 | **只给操作指导，不直接删**：设置 → 隐私和安全 → 清除浏览数据 |
| Windows Update 缓存 | `C:\Windows\SoftwareDistribution\Download` | 建议用 Windows 磁盘清理工具 |

### 第二类：可迁移（需改应用设置）

查下方「应用知识表」匹配，匹配到的给出具体迁移方法。未匹配的通用指导：「在 XX 应用设置中查找存储/缓存路径选项，改为 D 盘路径」。

### 第三类：不宜移动

直接标注原因，绝不提议删除或移动。

### 安全红线清单（绝不提议删除/移动）

| 路径模式 | 原因 |
|---------|------|
| `C:\Users\{user}\.workbuddy` | WorkBuddy 自身数据，移动会破坏运行 |
| `C:\Users\{user}\AppData\Local\Microsoft` | Edge 运行时等系统组件 |
| `C:\Users\{user}\AppData\Local\Google\Chrome\User Data` | 浏览器配置（书签/密码/扩展） |
| `C:\Users\{user}\AppData\Local\Microsoft\Edge\User Data` | 同上 |
| `C:\Program Files\*` 和 `C:\Program Files (x86)\*` | 需卸载重装才能迁移 |
| `C:\pagefile.sys`、`C:\hiberfil.sys`、`C:\swapfile.sys` | 系统页面/休眠/交换文件 |
| `C:\Windows\*` | 系统目录 |
| `C:\System Volume Information` | 系统还原点 |

## Phase 3: 清理执行（逐项确认）

**核心原则：逐项确认，不批量操作，不替做决定。**

1. 将第一类中每个可删项逐个列出，包含：路径、大小、上次修改时间
2. 逐项询问用户是否删除
3. 用户确认后执行删除：
   - `Remove-Item -Path <path> -Force -Recurse -ErrorAction SilentlyContinue`
   - 记录每项的删除结果（成功/跳过/失败）
4. **Temp 清理特殊规则**：
   - 只删除 `LastWriteTime > 3 天` 的文件和文件夹
   - 当天创建的子文件夹单独列出，让用户逐个确认是否删除
   - **绝不删除 Temp 文件夹本身**
5. 删除前先记录 C 盘可用空间（清理前基线）

### safe-delete hook 处理

- WorkBuddy 的 safe-delete hook 会拦截 `Remove-Item`，文件可能进入回收站
- 如果 Remove-Item 报错但仍返回 exit code 0，验证文件夹是否实际已删除（`Test-Path`）
- 清理完成后必须检查回收站大小

## Phase 4: 清理后验证

1. 重新检查 C 盘可用空间（`Get-PSDrive C`），与清理前基线对比
2. 检查回收站大小（扫描 `C:\$Recycle.Bin`），如果 >0 提醒用户清空
3. 汇报清理结果：
   - 删除了多少项 / 多少 MB
   - 跳过了哪些文件及原因（锁定/权限）
   - 验证删除的文件夹是否实际不存在（`Test-Path`）
4. 解释空间变化差异：
   - 回收站占用（safe-delete hook 导致文件进回收站而非永久删除）
   - Temp 重新生成（运行中程序持续写入）
   - pagefile.sys 动态扩展
5. 给出后续建议（第二类迁移项的操作清单）

## 应用知识表

对常见应用的数据位置和迁移方法：

| 应用 | 数据位置 | 可迁移？ | 迁移方法 |
|------|---------|---------|---------|
| 微信 4.x (Weixin) | 聊天文件: `Documents\xwechat_files`；运行时: `AppData\Roaming\Tencent\xwechat` | 聊天文件随 Documents 重定向；运行时数据不可迁移 | 设置 → 文件管理（注意：不是"通用→存储空间"页面） |
| 飞书/LarkShell | `AppData\Roaming\LarkShell\` | update 缓存可删；aha 运行时不可迁移 | 飞书设置中清理缓存；重装时可选 D 盘 |
| QQ 音乐 | `AppData\Roaming\Tencent\QQMusic` | 缓存/下载路径可改 | QQ 音乐设置 → 下载设置 |
| Bilibili | `AppData\Roaming\bilibili` | 存储路径可改 | bilibili 客户端设置 |
| 腾讯会议 | `AppData\Roaming\Tencent\WeMeet` | 缓存可清理 | 应用内清理缓存 |
| Chrome | `AppData\Local\Google\Chrome` | User Data 不可迁移 | 缓存在浏览器设置清理 |
| Edge | `AppData\Local\Microsoft\Edge` | User Data 不可迁移 | 缓存在浏览器设置清理 |
| Obsidian | Vault 可在任何位置；updater 缓存可删 | Vault 已在 D 盘则无需动 | updater 缓存直接删 |
| 夸克 | `AppData\Local\Quark` | 缓存路径可改 | 夸克设置 |
| 钉钉 | `AppData\Roaming\DingTalk` | 缓存可改路径 | 钉钉设置 → 通用 |
| VS Code | `AppData\Roaming\Code` | 扩展可改路径 | `--extensions-dir` 启动参数 |
| 网易云音乐 | `AppData\Roaming\Netease\CloudMusic` | 缓存可改 | 设置 → 下载设置 |

### 未知应用通用规则

对于知识表中没有的应用：

- `AppData\Roaming\{app}` 里的数据通常是配置和缓存 → 尝试在应用设置中找存储路径选项
- `AppData\Local\{app}` 里的数据通常是运行时组件 → 一般不可迁移
- `*-updater` 文件夹 → 旧安装包，可安全删除
- 如果不确定，归类为第三类（不宜移动），让用户自行判断

## 用户交互原则

1. **先扫描，绝不未经确认就操作** — 扫描阶段纯只读
2. **有不确定的地方必须问用户** — 不替做决定，不假设用户意图
3. **分类报告用表格呈现** — 清晰直观，包含路径、大小、原因
4. **清理执行逐项确认** — 每个删除项单独询问
5. **汇报完整** — 删除了什么、跳过了什么、为什么、后续建议
