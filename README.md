# 嵌入式软件培训 · 作业提交

哈工大航模协会 · 2026 嵌入式软件培训（ESP32）

---

## 学生：怎么交作业（两步，5 分钟）

### 第一步：生出一个属于你自己的仓库（点这个链接）

👉 **<https://github.com/HITMA2026/embedded-training/generate>**

- Repository name 填 `embedded-2026-学号`（例：`embedded-2026-2023000001`），**必须带学号**，助教按这个找你的作业；
- Owner 保持你自己的账号即可；
- **Private** 建议勾上（选 Public 也没问题，但别人能看到你的代码）；
- 点 **Create repository from template**。

生成后仓库里已经有三周作业目录（`lesson01_blink` / `lesson02_serial` / `lesson03_servo`）、
自动编译和自动评分也一并带来了。**你把这块内存下来**，以后每次都在这个仓库里改。

### 第二步：登记（点这个链接，填 4 个空）

👉 **<https://github.com/HITMA2026/embedded-homework/issues/new?template=submit.yml>**

| 填什么 | 例 |
| --- | --- |
| 学号 | `2023000001` |
| 姓名 | 张三 |
| GitHub 用户名 | `zhangsan` |
| 作业仓库链接 | `https://github.com/zhangsan/embedded-2026-2023000001` |

提交后机器人会自动打标签并回复你"已登记"，助教就能看到你的作业了。

> 不想在公开的地方写学号？那就直接把上面 4 个信息发到群里给助教，一样的。

### 之后每周怎么交

不用重新生成仓库、不用重新登记。**就在那个仓库里改对应目录的文件，然后 commit + push**：

```bash
git add .
git commit -m "完成第2周：命令解析"
git push
```

推送后 1–2 分钟打开你仓库的 **Actions** 标签：

- `build`：编译检查，红了就是编译不过（点进去看错误行）
- `GitHub Classroom Workflow`：**自动评分**，点 `Autograding` 看每项 ✓/✗ 和总分

分数不好看就改，改完再 push，可以反复刷。

---

## 提交规矩

| 规矩 | 后果 |
| --- | --- |
| 仓库名必须含学号 | 助教找不到 → 按未提交处理 |
| `.ino` 文件名和所在文件夹同名，不要改目录名 | 评分脚本按目录找文件，改名直接 0 分 |
| 不要提交 `build/`、`.pio/`、`*.bin` | 仓库会爆，助教拉不下来 |
| 每周至少 push 3 次（写完 / 调通 / 改完） | 提交历史占 10% 分，也是你找 bug 的证据 |
| 不允许整段粘贴网上的代码 | 查出来本次 0 分；要用就改成自己的话和变量名 |

## 环境（第一次交之前弄好）

1. 装 **Arduino IDE 2.x**：<https://www.arduino.cc/en/software>
2. `File → Preferences → Additional boards manager URLs` 填
   `https://espressif.github.io/arduino-esp32/package_esp32_index.json`
3. `Tools → Board → Boards Manager` 搜 `esp32`，装 **esp32 by Espressif**（约 300MB，很慢，提前装）
4. `Sketch → Include Library → Manage Libraries` 搜 **ESP32Servo**，安装
5. 板子选 **ESP32 Dev Module**，端口选你的 COM 口

## 卡住了

1. 先看 Actions 里红色那一步的中文报错；
2. 群里发**截图 + 报错原文**，别只说"编译不过"；
3. 每周固定一次线下答疑，带板子和线。

完整图文版：[training 仓库的 student-guide](https://github.com/HITMA2026/embedded-training/blob/main/docs/student-guide.md)
