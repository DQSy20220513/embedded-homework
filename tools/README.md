# 助教批量建作业仓库（替代 GitHub Classroom 的后半段）

学生在本仓库开 Issue 登记（标签 `待建仓库`）后运行本脚本：

1. 从模板 `HITMA2026/embedded-training` 生成每个学生的**私有**作业仓库 `embedded-2026-<学号>`，归组织所有；
2. 把学生加为该仓库的 **Admin** 协作者（他能 push，你能看）；
3. 顺便邀请学生加入 `HITMA2026` 组织（Member）；
4. 把仓库链接**回评到对应 Issue**，标签从 `待建仓库` 换成 `已建仓库`；
5. 已经建过的不重复建，失败的不影响其他人。

## 用法

```powershell
# 先登录（只需一次）：把 Personal Access Token 放环境变量，token 需要 repo + org 权限
$env:GH_TOKEN = "ghp_xxx"

powershell -ExecutionPolicy Bypass -File tools\provision-students.ps1            # 处理所有 待建仓库
powershell -ExecutionPolicy Bypass -File tools\provision-students.ps1 -DryRun    # 只看会做什么
powershell -ExecutionPolicy Bypass -File tools\provision-students.ps1 -Issue 12  # 只处理某一条
```

> `-DryRun` 什么都不改，建议第一次先跑它。

参数在文件顶部：`$Org` / `$Template` / `$Hub`。仓库名规则是 `embedded-2026-<学号>`，要改就改 `$RepoNamePattern`。
