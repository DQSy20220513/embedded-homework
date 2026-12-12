# 助教批量建作业仓库（替代 GitHub Classroom 的后半段）
# 用法见 tools/README.md；-DryRun 只打印不执行。
param(
  [switch]$DryRun,
  [int]$Issue = 0
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Org      = 'HITMA2026'
$Template = 'HITMA2026/embedded-training'
$Hub      = 'HITMA2026/embedded-homework'
$RepoNamePattern = 'embedded-2026-{0}'
$PendingLabel = '待建仓库'
$DoneLabel = '已建仓库'

# ---- 取 token：优先环境变量，其次 Windows 凭据管理器里 git 存的 ----
$token = $env:GH_TOKEN
if (-not $token -and $env:GITHUB_TOKEN) { $token = $env:GITHUB_TOKEN }
if (-not $token) {
  $cred = "protocol=https`nhost=github.com`n`n" | git credential fill 2>$null
  $token = ($cred | Where-Object { $_ -like 'password=*' }) -replace '^password=', ''
}
if (-not $token) { throw '没有可用的 token：先设置 $env:GH_TOKEN' }

$h = @{ Authorization = "Bearer $token"; 'User-Agent' = 'provision'; 'Accept' = 'application/vnd.github+json' }

function Api {
  param([string]$Method, [string]$Uri, $Body)
  $p = @{ Uri = $Uri; Method = $Method; Headers = $h; UseBasicParsing = $true; ContentType = 'application/json; charset=utf-8' }
  if ($null -ne $Body) { $p['Body'] = [System.Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 10 -Compress)) }
  Invoke-WebRequest @p
}

function TryApi {
  param([string]$Method, [string]$Uri, $Body)
  try { return (Api -Method $Method -Uri $Uri -Body $Body) } catch { return $null }
}

# 从 Issue Form 的 markdown 里取字段
function Get-Field {
  param([string]$Body, [string[]]$Keys)
  $cur = $null; $map = @{}
  foreach ($line in ($Body -split "`n")) {
    $t = $line.TrimEnd()
    if ($t -match '^###\s+(.+?)\s*$') { $cur = $Matches[1].Trim(); $map[$cur] = ''; continue }
    if (-not $cur) { continue }
    $v = $t.Trim()
    if ($v -eq '' -or $v -eq 'No response' -or $v -eq '_No response_') { continue }
    $map[$cur] = if ($map[$cur]) { ($map[$cur] + ' ' + $v).Trim() } else { $v }
  }
  foreach ($k in $Keys) {
    foreach ($name in $map.Keys) { if ($name -like "*$k*") { return $map[$name] } }
  }
  return ''
}

Write-Output "组织: $Org   模板: $Template   台账: $Hub   DryRun=$DryRun"
Write-Output ''

# ---- 找到待处理 Issue ----
if ($Issue -gt 0) {
  $issues = @((Api 'GET' "https://api.github.com/repos/$Hub/issues/$Issue" $null).Content | ConvertFrom-Json)
} else {
  $issues = @((Api 'GET' "https://api.github.com/repos/$Hub/issues?state=open&labels=$([uri]::EscapeDataString($PendingLabel))&per_page=100" $null).Content | ConvertFrom-Json)
}

if ($issues.Count -eq 0) { Write-Output "没有带 '$PendingLabel' 标签的 Issue。"; exit 0 }
Write-Output ("待处理 Issue: {0} 条" -f $issues.Count)

$report = @()

foreach ($is in $issues) {
  $id = Get-Field $is.body @('学号')
  $name = Get-Field $is.body @('姓名')
  $user = (Get-Field $is.body @('GitHub 用户名', '用户名')).TrimStart('@').TrimEnd('/')
  $repoUrl = Get-Field $is.body @('仓库链接', '仓库')

  Write-Output ''
  Write-Output ("--- #{0}  学号={1}  姓名={2}  用户={3}" -f $is.number, $id, $name, $user)

  if ($id -notmatch '^\d{6,12}$') { Write-Output '   跳过：学号不合法'; $report += "跳过 #$($is.number) 学号=$id"; continue }
  if ($user -notmatch '^[A-Za-z0-9][A-Za-z0-9-]{0,38}$') { Write-Output '   跳过：用户名不合法'; $report += "跳过 #$($is.number) 用户名=$user"; continue }
  if ($repoUrl) { Write-Output "   跳过：学生自己已经有仓库 $repoUrl"; $report += "跳过 #$($is.number) 已有仓库"; continue }

  $repoName = $RepoNamePattern -f $id
  $repoFull = "$Org/$repoName"
  $htmlUrl = "https://github.com/$repoFull"

  if ($DryRun) {
    Write-Output "   [DryRun] 会创建 $repoFull（private，来自 $Template）"
    Write-Output "   [DryRun] 会把 @$user 加为 Admin，并邀请进组织"
    continue
  }

  # 1) 生成仓库（幂等）
  $exists = TryApi 'GET' "https://api.github.com/repos/$repoFull" $null
  if ($exists) {
    Write-Output "   仓库已存在：$htmlUrl"
  } else {
    try {
      Api 'POST' "https://api.github.com/repos/$Template/generate" @{
        owner       = $Org
        name        = $repoName
        description = "嵌入式作业仓库 · $id $name"
        private     = $true
        include_all_branches = $false
      } | Out-Null
      Write-Output "   ✔ 已生成 $htmlUrl"
    } catch {
      Write-Output "   ✘ 生成失败：$($_.Exception.Message)"
      $report += "失败 #$($is.number) $id 生成仓库失败"
      continue
    }
  }

  # 2) 加协作者（Admin：能 push、能跑 Actions）
  $collab = TryApi 'PUT' "https://api.github.com/repos/$repoFull/collaborators/$user" @{ permission = 'admin' }
  if ($collab) { Write-Output "   ✔ 已邀请 @$user 为 Admin" } else { Write-Output "   ! 加协作者失败（用户名可能不存在）" }

  # 3) 邀请进组织（失败不阻塞）
  $inv = TryApi 'PUT' "https://api.github.com/orgs/$Org/memberships/$user" @{ role = 'direct_member' }
  if ($inv) { Write-Output "   ✔ 已发组织邀请给 @$user" }

  # 4) 回评到 Issue
  $comment = @"
### 仓库建好了 ✅

| 项 | 值 |
| --- | --- |
| 学号 | $id |
| 仓库（私有） | $htmlUrl |
| 你的权限 | Admin（可以直接 push） |

**下一步**

1. 打开仓库，右上角会有 **接受邀请** 的提示（或者查收邮箱 / GitHub 通知），先接受；
2. 本机执行：
   `````bash
   git clone $htmlUrl.git
   cd $repoName
   `````
3. 改 ``lesson01_blink/lesson01_blink.ino`` → `git push`；
4. 打开仓库的 **Actions**：`build` = 编译检查，`GitHub Classroom Workflow` = 自动评分（看 Autograding 详情）。

作业不要新建仓库、不要 fork，就交在这里。
"@
  Api 'POST' "https://api.github.com/repos/$Hub/issues/$($is.number)/comments" @{ body = $comment } | Out-Null
  TryApi 'POST' "https://api.github.com/repos/$Hub/issues/$($is.number)/labels" @{ labels = @($DoneLabel) } | Out-Null
  TryApi 'DELETE' "https://api.github.com/repos/$Hub/issues/$($is.number)/labels/$([uri]::EscapeDataString($PendingLabel))" $null | Out-Null
  Write-Output "   ✔ 已回评并改标签"
  $report += "成功 #$($is.number) $id -> $htmlUrl"
}

Write-Output ''
Write-Output '===== 汇总 ====='
$report | ForEach-Object { Write-Output "  $_" }
