# c-drive-cleanup

> WorkBuddy skill: Windows C 盘空间扫描、清理和迁移指导技能

## 这是什么

一个用于 [WorkBuddy](https://www.workbuddy.cn/) 的自定义 skill，专门用于分析 Windows C 盘空间占用，识别可安全删除/可迁移/不宜移动的文件，并支持逐项确认后执行清理。

## 功能特点

- **双模式**：支持「只扫描生成报告」和「完整清理」两种模式
- **通用适配**：适用于任何 Windows 电脑，通过动态扫描发现路径和应用数据，不依赖写死路径
- **三分类框架**：可安全删除 / 可迁移（改应用设置）/ 不宜移动
- **逐项确认**：每个删除项单独询问用户，绝不替做决定
- **安全红线**：内置 8 项绝不触碰的系统/应用核心路径
- **12 个应用知识表**：微信、飞书、QQ 音乐、Bilibili、腾讯会议、Chrome、Edge、Obsidian、夸克、钉钉、VS Code、网易云音乐

## 工作流程

```
Phase 1: 扫描（只读）
  ├─ 磁盘总览
  ├─ 用户文件夹重定向检查
  ├─ 用户文件夹大小
  ├─ AppData 扫描
  ├─ Program Files 扫描
  ├─ Temp 文件夹
  ├─ Updater 缓存
  ├─ 大文件搜索
  ├─ 回收站大小
  └─ 系统文件

Phase 2: 分类与报告
  ├─ 第一类：可安全删除
  ├─ 第二类：可迁移（需改应用设置）
  └─ 第三类：不宜移动

Phase 3: 清理执行（逐项确认）
  └─ 逐项询问 → 删除 → 记录结果

Phase 4: 清理后验证
  ├─ 空间对比
  ├─ 回收站检查
  ├─ 结果汇报
  └─ 后续建议
```

## 使用方法

在 WorkBuddy 中安装此 skill 后，对它说以下任一语句即可触发：

- "清理 C 盘"
- "C 盘空间不足"
- "释放磁盘空间"
- "检查 C 盘哪些东西可以移到 D 盘"
- "磁盘空间不足"

## 技术约束

此 skill 在 WorkBuddy 运行环境中开发，包含以下环境特定约束：

1. PowerShell 输出需写入文件再读取（stdout 不直接显示）
2. 禁止使用 COM 对象（被安全策略拦截）
3. safe-delete hook 会拦截 Remove-Item，文件可能进入回收站
4. 运行中程序锁定的文件无法删除，需自动跳过
5. 所有扫描命令需加 `-ErrorAction SilentlyContinue`

## 安装

将 `SKILL.md` 放入 WorkBuddy 的 skills 目录：

```
~/.workbuddy/skills/c-drive-cleanup/SKILL.md
```

## License

MIT
