# AGENTS.md — 给 AI 编码助手的行为规则（维护本仓库时）

> 本文件是**工具层**规则，约束的是「改动本模板仓库」这件事。
> 生成的新项目里另有一份 `AGENTS.md`（位于 `template/AGENTS.md`），那份约束的是
> 「开发新项目」。**两者内容不同，不要互相覆盖。**

## 0. 本项目

`agent-ready` —— 一个「面向 AI 协作开发」的项目模板，由两层组成：

- **工具层**（仓库根）：本文件、README、TEMPLATE.md、生成脚本、CI、活文档示例
- **数据层**（`template/`）：项目骨架，会被整目录复制进新项目

术语：**工具层** = 仓库根，不进产物；**数据层** = `template/`，整目录复制；**payload** = 数据层里的文件；**产物** = 生成的整套项目。对外只用这四个词，不用「模板文件」「脚手架」这类别称。

## 1. 上下文入口（按此顺序阅读）

1. `AGENTS.md`（本文件）— 工具层的规则与红线
2. `README.md` — 仓库自述与目录结构
3. `TEMPLATE.md` — 模板使用手册：开工清单、哪些文件不能改
4. `CONTRIBUTING.md` — 维护自检命令
5. `payload.txt` — payload 权威清单，唯一机器清单（门禁与 CI 都读它）
6. `template/AGENTS.md` — **生成物**里的规则与路由表（改模板时看它，别改它）
7. 与任务相关的源码与测试

> 事实以源码为准：用 `read` 看结构、`grep` 查事实，文档只给坐标。
>
> 路线图与单项方案：先用 `ROADMAP.md` 查当前事项与状态；写或查单项方案时读 `.agents/roadmap/README.md`；旧终态行在 `.agents/roadmap/archive/roadmap.md`。

## 2. 常用命令（可直接复制执行）

| 目的 | 命令 |
|------|------|
| 安装依赖 | 无（仅需 POSIX `sh` + Git ≥ 2.28；Windows 用 Git Bash） |
| 安装提交钩子 | `git config core.hooksPath .githooks`（每个 clone 一次） |
| 运行 | `./scripts/template-init.sh --dry-run ../demo`（只打印不落盘） |
| 全量验证（与 CI 同一条命令） | `./scripts/check-all.sh`（门禁 → 产物结构 → 共存示例 → 门禁回归场景 → shellcheck） |
| 结构类门禁 | `./scripts/check-fast.sh`（本地钩子与 CI 共用同一份） |
| 产物结构 / 死链 | `./scripts/check-product.sh` |
| 共存示例（规格 / 日志 / 辅助脚本） | `./scripts/check-example.sh` |
| 人工核对清单 | 见 [CONTRIBUTING.md](CONTRIBUTING.md)「本地检查」 |
| Lint | `shellcheck scripts/*.sh scripts/tests/*.sh template/scripts/*.sh .githooks/* template/.githooks/*` |
| 格式化检查 | 无（仓库统一 LF，由 `.gitattributes` 强制） |

Python / Rust 示例的真实检查命令见 `ci.yml` 的 `python-example` / `rust-example` job。

## 3. 工作流

- 保护分支 `main`，禁止直接推送。
- 主分支名不写死：本仓库是 `main`，生成的项目可用 `--branch master`；模板文档统一按「默认分支」表述，`ci.yml` 与 `build.yml` 的 push 触发同时监听 `main` / `master`。
- 一个功能 = 一个 `feature/<名称>` 分支 = 一个 PR。
- 本机增强（外部 skill / MCP / 重工具链）走 `~/.config/ai-hooks/`，不入库；钩子里只留调用段。判据与契约见 `template/.agents/local-tooling.md`。
- 生成项目的 `.agents/worktrees/` 是 AI 协作工具的本地临时工作树，不入库、不算工程文档；`template/.gitignore` 忽略它，`template/scripts/check-fast.sh` 路由扫描跳过它。
- 工具层只在 `.agents/roadmap/` 维护路线图单项方案；该目录属工具层，不随模板进新项目。`.agents/worktrees/` 是本机临时工作树；其余 `.agents/` 文档属 payload。
- **推 commit 前先 `gh pr view <n> --json state` 确认 PR 仍 OPEN**；已 merge 就不要再往旧分支 push（commit 会成孤儿、不进 main）。
- 提交：Conventional Commits，type 用英文前缀（`feat`/`fix`/`docs`/`test`/`chore`/`refactor`/`ci`）；描述可用中文；标题总长 ≤ 72 字符。
- 本仓库的架构决策只记在 `CHANGELOG.md`；**不维护工具层 ADR**（`template/.agents/adr/` 属生成物，不随工具层维护）。
- 本仓库同样**不维护工具层规格与探索日志**：`template/.agents/specs/` 与 `template/logs/` 属 payload，根目录不放同名目录。工具层的一次改动是否「做完」由 §5 DoD 与 CI 判定。
- 本仓库不维护工具层修复经验库：`.agents/lessons/` 属 payload（`template/.agents/lessons/`），根目录不放同名目录；本仓库重要取舍的历史写在 `CHANGELOG.md`。

### 发版（打 tag / 建 Release）

> 本仓库自身也发版（已有 `v0.1.0`）。这份能力与 `template/.agents/releasing.md` 对齐 —— 但工具层不产生 payload、不复制 `releasing.md`，所以要点直接写在这里。

- **前置**：`ci.yml` 全绿；`ROADMAP.md` 无 `in-progress` 行；根 `CHANGELOG.md` 的 `[Unreleased]` 已写全。推送 tag 时 `ci.yml` 的 `Release guard` 会再校验一次版本节与 ROADMAP 状态。
- **命名**（三处必须一致）：tag 用 `vX.Y.Z`（带 `v`）；Release title 与 tag 完全相同；根 `CHANGELOG.md` 版本节写 `[X.Y.Z] - 日期`（**不带** `v`）。
- **版本号事实源**：本仓库不维护独立版本号文件，版本只由根 `CHANGELOG.md` 的版本节定义 —— 这是 `template/AGENTS.md` §8 坐标表「版本号」一行在工具层的对应答法。
- **顺序**：改根 `CHANGELOG.md` → 提 PR 合入 `main`（type 用 `chore`）→ **在 `main` 上**打 tag → 建 Release，说明正文取自根 `CHANGELOG.md` 的对应版本节，不另写一套。
- **正文复核**：Release 正文原样出自版本节，发版前按 §4 负面清单过一遍该节（CI 只拦条目长度，辩护墙 / 破折号这类文风靠这一步）。
- 未经明确要求，不得 `git tag` / 推送 tag / 建 Release —— 见 §4 红线第 5 条。

## 4. 红线（违反即回滚）

红线分两级：**阻断级**是底线，触碰即回滚；**提醒级**是默认做法，偏离须在 PR 说明里写明理由。

**阻断级（不可触碰）**

1. 不得删除 / 跳过 / 弱化 `ci.yml` 与 `scripts/check-*.sh` 里的任何断言（含 `shellcheck`、产物结构断言、死链检查、共存示例、两个 example 的 lint/test），不得让检查变绿。断言搬家不等于可以删。
2. **不得把 payload 文件放回仓库根目录。** 放错位置会让新项目静默混入工具层文件 —— 这正是本次重构要消除的缺陷。
3. **不得修改 `template/` 内的占位符语义，也不得引入第三个占位符。** `{{PROJECT_NAME}}` 与 `{{YEAR}}` 是生成物的唯一替换源，`template-init.sh` 只替换这两个；新增 `{{XXX}}` 会原样留在每个新项目里（`template/.agents/spec-template.md` 因此用「（模块名）」文本而非占位符）。把这两个占位符字面写进 `template/` 以外的文件是安全的。
4. **不得让 `template/` 缺失。** `template-init.sh` 在该目录缺失时以退出码 5 硬失败；新增工具层文件时请确认没误删 `template/`。
5. 不得擅自 `git commit` / `push` / `push --tags` / `tag` / `rebase` / `reset` / `--force`、创建 Release、切分支或改远程；仅在明确要求时执行。**发版尤其如此**：tag 与 Release 对外可见、发布后撤不干净，规则见 §3「发版」。
6. 不得为了让检查「变绿」而修改 CI、hook、lint 配置或断言阈值。
7. 不得提交密钥 / token / 私钥 / `.env`。

**提醒级（须写明理由）**

8. 只改与任务相关的文件，不做无关重构、不顺手改格式。
9. 含糊需求先提问，不要猜着改；同一问题连续 2 次修复失败，停下说明现状并求助。
10. 面向读者的交付物只写与项目相关的内容。PR 描述、CHANGELOG、文档、代码注释等提交进仓库的文件，只承载与本项目或本次改动直接相关的事实（做了什么、为什么、影响、验证结论）。**不得写入**本地执行环境、工具链限制、沙箱 / 网络 / 认证等 Agent 自身运行问题、AI 的执行过程等元信息——这类内容与使用者无关，只会污染协作记录。若必须留痕，只在对话或内部工作日志中讲，不进任何仓库文件。
11. 文档写给人看。每节先给结论，句子短，用具体名词。不写元话语，不写「值得注意的是」「众所周知」
    这类填充语。负面清单，命中即改：破折号插入语成墙；①②③④ 编号癖和多事项巨型长条目；辩护式长括号；
    无对应提交的「原先/之前」虚构历史；拟人化修辞对比；营销式分区标题；面向 AI 的过程说明与验证过程叙事。
12. 常驻上下文文档控体积：`AGENTS.md`（工具层）与 `template/AGENTS.md`（生成物）各不超过 200 行
    （`ci.yml` 行数断言）。超限先拆：细节下沉详细文档（工具层进 `TEMPLATE.md` / `CONTRIBUTING.md`；
    生成物进 `.agents/` 详细版），本文件只留入口指针与红线。
13. 决策即时沉淀：重要取舍 / 非显而易见的决定，落仓库即生效，不依赖会话记忆——
    随改动记根 `CHANGELOG.md` 条目「（理由：一句话）」，重大决策可另记 `ROADMAP.md`「已知取舍」
    （本仓库不维护工具层 ADR，见 §3）。对话会消失，仓库才是记忆。
14. 上下文是预算，不是仓库：不整目录读 `template/`、不 `cat` 全部 `example/`、不为改一行脚本翻完
    `CHANGELOG.md`。按 §1 的坐标读对应那一段，拿不准再看 `TEMPLATE.md` / `CONTRIBUTING.md` 的
    同名小节。读得越多，能用于改代码的注意力越少。

## 5. 完成定义（DoD）

- [ ] `template-init.sh` 能真实生成新项目，产物结构与 `TEMPLATE.md` 描述一致
- [ ] 产物**不含**任何工具层文件（`template/`、`TEMPLATE.md`、`payload.txt`、`example/`、`scripts/`、`.githooks/`、`.github/workflows/ci.yml`）
- [ ] 产物**不含** `.gitkeep`，`src/` `tests/` 目录都在
- [ ] 产物不预置 `docs/`：工程文档在 `.agents/`，`docs` 全归使用者
- [ ] 产物无残留 `{{PROJECT_NAME}}` / `{{YEAR}}` 占位符，默认分支与 `--branch` 一致（默认 `main`）
- [ ] 根 `.gitattributes` 与 `template/.gitattributes` 内容一致
- [ ] `./scripts/check-fast.sh` 通过（工具层 + payload 门禁）
- [ ] 产物在初始状态下能跑通自己的 `./scripts/check-all.sh`
- [ ] 产物在初始状态下 `./scripts/check-ready.sh` **必须红**（未填实的骨架不该显示为就绪；永远绿的检查等于没有检查）
- [ ] `payload.txt` 已登记新增的 payload 文件，`template/scripts/*.sh` 索引模式为 `100755`
- [ ] `shellcheck scripts/*.sh scripts/tests/*.sh template/scripts/*.sh .githooks/* template/.githooks/*` 通过
- [ ] 改动了 `example/` 的测试符合测试质量基线：断言行为而非实现、测试名说清场景、拒绝空转断言（详见 `template/.agents/definition-of-done.md`）
- [ ] 改动了 `template/` 就已同步 `TEMPLATE.md` 中受影响的路径描述
- [ ] 改动了 `template/` 的**规则或能力**（红线 / DoD / 工作流 / 矩阵），已同步到根 `AGENTS.md` 的对应章节 —— 见 §8
- [ ] `CHANGELOG.md` 的 `Unreleased` 已记录

## 6. 并发协作

- 一个分支只由一个执行者写入；动手前先 `git fetch`。
- 聚合文件（`payload.txt`、目录结构清单、两份 `AGENTS.md` 的路径描述）由主线串行改，功能分支只加自己那一行，不并行改写同一处。
- 遇到冲突立即停止并说明，不要擅自 `--force`。

## 7. 安全

- 绝不提交密钥 / token / 私钥。
- `template/` 下的文件会被复制到用户项目里，**写入其中的任何内容都会被用户看到**。不要在 payload 里写本仓库的内部信息、路径或凭据。
- 约束写成「必须经过 X」而不是「注意 Y」：结构门禁只写 `scripts/check-fast.sh`，提交入口只挂 `.githooks/pre-commit`，CI 只调用不复制断言 —— 可执行的调用点比形容词管用。

## 8. 同改矩阵

> 对应 `template/AGENTS.md` §9。适用本仓库的**核心约定**：约束新建项目以 `template/` 下的文档为准；`template/` 更新后，**能力必须同步回根仓库** —— 本仓库没有理由不遵守它教人遵守的规则。

| 改了什么 | 同一回合必须过一遍 |
|---|---|
| `template/` 里新增 / 删除 payload 文件 | `payload.txt`（唯一机器清单，漏了门禁会红）+ `TEMPLATE.md`「模板包含什么」表 + `ci.yml` 的 smoke 正向断言 |
| `template/` 里 payload 文件的**路径变化**（改名 / 移动） | 除上面一行外，还要过：`TEMPLATE.md`「新项目开工清单」与「哪些文件不要改」表、`TEMPLATE.md` 自检正向断言列表、`ci.yml` 的「仓库结构自检」；**payload 文档内的相对链接**（层级一变，`../x` 就会指空，由「产物内文档死链检查」判定）；以及根 `AGENTS.md` / `CONTRIBUTING.md` / `ROADMAP.md` / `CHANGELOG.md` 里的引用 —— 工具层这侧的引用由 `scripts/check-fast.sh` 机械判定，漏改会红 |
| `template/` 里的**规则 / 能力**（红线 / DoD / 工作流 / 矩阵） | 根 `AGENTS.md` 的对应章节；根 `CHANGELOG.md` 记录 |
| `template/.agents/lessons/` 的复用流程、条目契约或校验 | 模板的 lessons README / template、`workflow.md` §9、`AGENTS.md` 路由与工作流、DoD、PR 模板、`check-fast.sh`、`scripts/tests/lessons-scenarios.sh`；根 README 目录说明与 CHANGELOG |
| `template/` 里的路径描述 | `TEMPLATE.md`「新项目开工清单」与「哪些文件不要改」 |
| 根工具层文件的增 / 删 / 改名 | `README.md` 目录结构、`TEMPLATE.md`「不在你的项目里」；`scripts/check-product.sh` 的产物结构断言 |
| 工具层路线图的事项、状态或单项方案 | 根 `ROADMAP.md`、`.agents/roadmap/README.md` 的约定；归档移动同步 `.agents/roadmap/archive/roadmap.md`；重要结论写入 `CHANGELOG.md` |
| `template/.agents/workflow.md` 的**状态定义或流程** | `template/AGENTS.md` §3/§4、`template/.agents/definition-of-done.md` 的「按模块状态的差异」、`logs/README.md` 的归档规则、`template/ROADMAP.md` 的「阶段」列、`template/.github/pull_request_template.md` 的「验收用例核对」 |
| `template/.agents/spec-draft.conf` 的键名或语义 | `template/scripts/spec-draft.sh`、`template/scripts/check-fast.sh` 的配置断言、`template/.agents/extension-points.md` 的「换技术栈时改哪里」、`example/*/.agents/spec-draft.conf` 的样例值 |
| 脚本行为或选项 | `README.md` + `TEMPLATE.md` + `CONTRIBUTING.md` 三处描述一致 |
| `scripts/check-fast.sh` / `check-product.sh` / `check-example.sh` 或 `.githooks/` | 两侧同步：工具层的做工具层检查、payload 的只做技术栈无关检查；断言不得复制进 `ci.yml`，那里只调用 `scripts/check-all.sh` |
| `.githooks/` 的本地调用段或 `.agents/local-tooling.md` | 根与 `template/` 两侧薄壳保持同构（common → 事件名，存在才调用）；根 `AGENTS.md` §3 已写明本机增强不入库 |
| 本地检查命令或门禁 | `CONTRIBUTING.md`「本地检查」→ `scripts/check-all.sh` → `.github/workflows/ci.yml`，三处必须一致 |
| 发版（打 tag / 建 Release） | §3「发版」；根 `CHANGELOG.md` 的 `[Unreleased]` 改名为 `[X.Y.Z] - 日期`（不带 v）并补回空节点。`template/.agents/releasing.md` 是同一能力的详细版，**两处不得打架** |
| 章节标题 / 编号 | 全仓扫一遍按「§N」引用本文件的地方（根 `AGENTS.md`、`CONTRIBUTING.md`、`TEMPLATE.md`） |

三条边界：

- **同步是单向的**：只从 `template/` 流向根仓库。工具层专属红线（「不得把 payload 文件放回仓库根目录」「不得让 `template/` 缺失」「占位符语义不可改」等）只对本仓库有意义，**不写进 `template/`**。
- **同步的是「能力」，不是逐字复制**：两份 `AGENTS.md` 受众不同（根 = 维护本仓库，`template/` = 开发新项目），同一能力在两边用各自视角表述。开头的「两者内容不同，不要互相覆盖」指的是**不要互相覆盖文件**，不排斥能力同步。
- **检查也是分层的**：工具层 `scripts/check-fast.sh` 比 payload 那份多一条「文档里的 `template/<路径>` 必须存在」。`template/` 这个前缀只在维护本仓库时存在，写进 payload 会让新项目对本不存在的路径报错，**不下沉**。回报是它替本仓库挡掉了目录移动后的残留旧路径。
