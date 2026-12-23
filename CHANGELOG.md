# Changelog

本文件记录 **本仓库自身**（`agent-ready`）的变更。
生成的新项目另有一份 `CHANGELOG.md`（位于 `template/CHANGELOG.md`），那份用于记录该项目自己的变更。

本项目遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 与
[语义化版本](https://semver.org/lang/zh-CN/)。

> 条目一行说清「改了什么」，一条一事，单条不超过 150 字符（CI 断言）。取舍只在非显而易见时
> 在条目末尾用「（理由：…）」附**一句话**，多数条目不带理由；不写破折号插入语与推导叙事。
> 本仓库不维护工具层 ADR，重大决策写进条目或 `ROADMAP.md` 的「已知取舍」。

## [Unreleased]

### 新增

- 工具层新增 `.agents/roadmap/README.md`：约定单项方案写作与归档，根 `ROADMAP.md` 保留为唯一状态源，第 1 至 20 条终态行移入 `archive/roadmap.md`（理由：方案按需阅读，状态与归档分开）
- 模板新增 `template/.agents/roadmap/README.md`：复杂事项才写单项方案，根 `ROADMAP.md` 仍是唯一状态源并增加「方案」列，旧归档骨架移到 `.agents/roadmap/archive/roadmap.md`（理由：状态与归档分开，方案按需阅读）
- 新增 `template/.agents/lessons/` 修复经验库：修 bug 前按症状查索引，命中先用已验证做法，成功后同提交补录；`check-fast.sh` 校验结构、占位符与索引链接（理由：修复经验散落在日志或规格，下次任务无法按症状命中）
- onboarding 第 10 步与 `template/scripts/detect-toolchain.sh`：开工时按技术栈探测本机开发工具，把项目选型登记进 `.agents/local-tooling.md`，后续 AI 据此知道可用工具（理由：工具可得性此前只能靠用户口头告知，登记后同一项目的新会话不必重复探测；脚本只做 `command -v`、不写文件，模板保持技术栈中性）
- `scripts/tests/`：门禁回归场景套件（ADR 七场景 / 产物死链注入 / 技术栈中性注入 / 命令引用注入），挂进 check-all 与 CI（理由：验证门禁行为的场景脚本此前用完即丢，改门禁没有回归兜底）
- `template/tools/README.md`：AI 自测辅助工具的收留约定（收什么、不收什么、升格为门禁断言的路径），随模板进产物（理由：自测小工具此前没有固定落点，散落即丢、复跑全靠重写；放产物根而非 tests/ 下，避免被测试检测误判）
- `template/.agents/ROADMAP-archive.md`：功能清单的历史归档骨架，随模板预置为空表
- `template-init.sh` 新增 `--ask-license`：`LICENSE` 写为「许可证待选定」通知，由 AI 按 `template/AGENTS.md` 与开工 skill 先问用户再整份替换；默认仍为 MIT

### 变更

- 目录约定收敛到 `architecture.md` §1 单一事实源，`configuration.md` §3 改为指针、只留配置类目录（理由：两份文件各列一份目录表会漂移；architecture 讲代码怎么组织，configuration 讲代码之外配什么）
- 仓库更名为 `agent-ready`（理由：`template-repository` 是 GitHub 模板仓库的功能术语而本仓库用克隆加脚本生成，`ai-` 前缀也易误读为只服务 AI 项目）；README 标题、目录树与克隆地址、`AGENTS.md`、`ROADMAP.md`、`TEMPLATE.md` 同步
- `template/.gitignore` 忽略 `.agents/worktrees/`，`template/AGENTS.md` 标明其为本地临时工作树，`template/scripts/check-fast.sh` 路由扫描跳过该目录（理由：AI 协作工具的临时工作树会混入文档检查）

### 修复

- `check-product` / `check-example` 对独立 git 仓的门禁显式指定 `CHECK_FAST_DIFF_BASE=HEAD`（理由：工具层 CI 的 merge-base 只对工具层仓库有效，泄进产物或场景仓会误判基准不可解析）
- `template/scripts/check-fast.sh` 的 ADR 基准校验改用 `rev-parse <基准>^{commit}` 判存在（理由：`--verify` 对完整 40 位哈希只验语法不验对象存在，外部仓库的基准经环境变量泄入产物会静默假绿）
- 清除 payload 内指向工具层 `example/` 的死指引（8 个文件、11 处），改为项目内自足说明或删除（理由：生成的新项目没有 `example/`，这些引用对新项目读者不可达）
- ROADMAP 归档落点由 `docs/archive/roadmap.md` 改为 `.agents/ROADMAP-archive.md`，消除与「模板一个字都不往 docs 放」的冲突（理由：docs 全归使用者；归档文件改随模板预置并进路由表，归档动作不再让新项目门禁变红）

## [0.8.0] - 2026-12-15

### 新增

- `template/.github/pull_request_template.md` 增「验收用例核对」：`baseline` 模块改动的 PR 每条 AC 单独一行、作者本人勾选，勾不出回退 `draft`
- `check-fast.sh` 新增断言：`baseline` 规格「对应测试」列指向的测试必须真实存在（解析 `文件::测试名`，核对文件与名字），此前只判该列非空
- `check-example.sh` 固化对应负向用例：把被引用的测试改名后，门禁必须按预期变红
- `check-fast.sh` 新增红线同步断言：根 `AGENTS.md` §4 条目数 ≥ payload 条数减 2 条专属，此前只判章节标题存在
- `template/scripts/check-fast.sh` 新增断言：已接受 ADR 只增不改（删正文 / 整删 / 改名即红，状态行改被取代与纯新增放行），基准取 `CHECK_FAST_DIFF_BASE` 或 `HEAD`
- `.githooks/pre-commit` 末尾加本机增强调用段：按存在性执行 `~/.config/ai-hooks/{common,pre-commit}.sh`，缺失静默跳过，`AI_HOOKS_DISABLE=1` 关闭
- 新增 `.githooks/pre-push`：只挂本机增强（覆盖率、依赖方向、语言 lint 等重活），仓库内断言不重复；根仓库同构新增
- 新增 `.agents/local-tooling.md`：入库与留本地的四条判据、本机 hook 目录布局、本机脚本六条契约

### 变更

- `template/.agents/spec-draft.conf` 改为四键空模板：语言默认值与样例移入 `example/`；`spec-draft.sh` 不再内置语言默认值，缺值报错退出，`check-fast.sh` 配置断言改为「键必须存在」
- `template/.agents/test-cmd`、`lint-cmd` 去掉语言命令样例；`check-all.sh` 提示、`spec-draft.sh` 用法与注释、`spec-template.md` 测试路径样例改为语言无关
- `template/.gitignore` 只留技术栈无关项，语言规则由项目追加；`template/.agents/local-tooling.md` 参考形态去语言与工具名
- `template/scripts/check-fast.sh` 删去命令引用的解释器前缀白名单（不再认语言解释器名）
- 根 `scripts/check-fast.sh` 新增「template/ 技术栈中性」断言（全树扫描、无豁免）；`CONTRIBUTING.md` 中性自检一节改为指向该断言并删掉 `spec-draft.conf` 例外
- `template/.agents/workflow.md` §5/§7/§8、`definition-of-done.md`、`template/AGENTS.md` §5 DoD 同步 PR 级 AC 核对；根 `AGENTS.md` §8 矩阵补 PR 模板同步面
- 根 `AGENTS.md` §4 补「含糊需求先提问」「上下文是预算」两条能力：payload 早有，工具层漏同步
- `ci.yml` 与 `template/.github/workflows/build.yml` 传 PR 的 merge-base 作 ADR 比对基准（浅克隆取不到），`checkout` 改 `fetch-depth: 0`
- `TEMPLATE.md` / `payload.txt` / 两份 `AGENTS.md` / `configuration.md` / `extension-points.md` / `README.md` / `CONTRIBUTING.md` 同步钩子两段式与本地增强边界
- `check-product.sh` 与工具层 `check-fast.sh` 的清单、布局、可执行位断言补上新钩子与 `local-tooling.md`

### 修复

- `check-fast.sh` 的 ADR 断言在无「已接受」记录时不再报 ✓：改为跳过（不算通过），空转绿与「永远绿等于没有检查」同病
- `template-init.sh --dry-run` 不再创建父目录：先解析路径再判断，只有实际生成才 mkdir；`check-product.sh` 补「不落盘」断言
- `template-init.sh` 占位符替换跳过 `.git` 与二进制文件（`grep -I`）；`--force` 复用无变更时不再因 `git commit` 无内容而失败
- `log-archive.sh` 拒绝归档未跟踪 / 有未提交改动的日志（退出码 5），保证删除分文件前原文已在 git 历史；`check-example.sh` 补正反用例
- `template/scripts/check-fast.sh` 的 CHANGELOG 字符计数改为探测可用 UTF-8 locale，不再硬编码 `C.UTF-8`，修复 macOS 按字节误报
- `README.md` 数据层描述去掉已移除的 `docs/`，改列 `.agents/` 与 `scripts/`
- `spec-draft.sh` 先写临时文件再 `mv`，失败或中断不再留下半成品阻断下次重跑
- `template/scripts/check-fast.sh` 抽出 `spec_status()` 去重状态解析、重排小节编号；「对应测试」名改 `grep -qwF` 字面整词匹配
- `log-archive.sh` 不再拼接文件列表，日志文件名含空格也能正常归档与删除；收尾提示不再误称原日志未提交
- `check-example.sh` 测试计数文案改为「测试方法」（此前写「断言行」）
- `ci.yml` 与 `build.yml` 的对比基准覆盖 push：取事件前提交（退回 `HEAD^`），ADR 只增不改断言直推也生效
- `template-init.sh` 新建目标在复制或 git 初始化失败时回滚清理，不留半成品；`check-product.sh` 模拟提交失败断言
- `log-archive.sh` 归档先写临时文件再 `mv`，中断不再留下半成品阻断重跑；`spec-draft.sh` 与它补齐信号中断清理
- `template/scripts/check-fast.sh` 提示级按整行读 diff 路径、规格同步改按精确路径判定：空格文件名不拆词，`.md.bak` 不算规格
- `context-budget.sh` 拒绝 0 预算（与「正整数」契约一致）；`check-ready.sh` 注释里的 §7 坐标表订正为 §8

## [0.7.0] - 2026-12-11

### 新增

- `template/.agents/skills/project-onboarding/SKILL.md`：模板预置的第一个流程型 skill，按开工清单填到 `check-ready.sh` 全绿
- `scripts/check-fast.sh` 新增 `--root <目录>`：可对 `example/` 等任意目录跑同一份断言
- `scripts/check-fast.sh` 新增两条断言：模块清单与规格文件双向一致；skill 正文 ≤80 行且引用路径存在
- `example/python` 补 `domain` 模块的真实规格、归档日志与第三条验收用例：演示 baseline 模块与两个 vibe 模块共存的填满状态
- `example/rust-slint` 补 `counter` 模块的真实规格与归档日志：Rust 侧也有 baseline 样板，验收用例指向 `src/main.rs` 的单元测试

### 变更

- 产物死链检查改按写法判定：Markdown 链接一律要求存在，反引号里的举例放行（`src/` `tests/` `logs/` 开头与目录）；不再按前缀整段豁免
- `template/scripts/context-budget.sh` 输出改为「行数在前」的两列，中文标题不再错位
- `TEMPLATE.md` 的维护与自检细节迁入 `CONTRIBUTING.md`：279 → 190 行，自检入口只剩 `./scripts/check-all.sh` 一条
- `check-example.sh` 追加一步：`example/python`、`example/rust-slint` 各自通过结构门禁（此前示例完全不在门禁内）
- `template/.agents/spec-draft.conf` 增加第四个键 `test_block_prefix`，草稿不再把 `#[cfg(test)]` 内联测试当契约候选
- `template/.agents/skills/README.md` 口径改为「只预置流程型 skill」，并补正文行数与引用校验
- `check-fast.sh` 的路由豁免不再放过 `skills/`：一份 skill 就是一篇要被路由到的文档
- 两个示例补 `CHANGELOG.md`、`THIRD-PARTY.md` 与 `.agents/spec-draft.conf`，消掉「文档要求同步 CHANGELOG 但示例没有该文件」

### 修复

- 产物死链检查的 Markdown 链接一条在改写中失效（正则多了一层反斜杠），已修并补测：链接指向缺失文件、目录均能判出
- `symbol_re` 漏抽 `pub fn` / `pub(crate) struct`：改用 `[(]` / `[)]` 写法，避免反斜杠被 awk 吞掉
- `check-ready.sh` 判 `build.yml` 改看占位正文（含「尚未填实」）而非 step 名，改名绕不过；同时把提示里的「§7 坐标表」订正为 §8

## [0.6.0] - 2026-12-10

### 新增

- `template-init.sh --branch <名称>`：新项目默认分支名可指定，`main`（默认）与 `master` 都支持，非法分支名直接拒绝
- `template/ROADMAP.md` 增加「模块」列：写改动的落点，多任务并行时按它切分工作面
- `template/.agents/releasing.md` 增加升位判据表：按 `CHANGELOG` 分类判定 patch / minor / major
- `template/scripts/check-fast.sh` 新增断言：`AGENTS.md` §2 命令引用的脚本必须存在（理由：文档指向不存在的脚本，AI 只会照抄失败或谎报已跑过）

### 变更

- 分支名不再写死 `main`：根 `ci.yml` 与 `template/.github/workflows/build.yml` 的 push 触发同时监听 `main` / `master`
- 模板文档统一按「默认分支（`main` 或 `master`）」表述：两份 `AGENTS.md`、`CONTRIBUTING.md`、`README.md`、`configuration.md`、`releasing.md`
- `template/AGENTS.md`：§0 增加术语与旧称槽位，§7 改为「能力 → 唯一入口」表，§6 补聚合文件由主线串行预填
- `ci.yml` smoke test 断言 `--branch master` 生效，并断言非法分支名被拒绝
- `template/.agents/workflow.md`：模块三阶段（vibe / draft / baseline）的判定依据、停止条件与回退路径
- `template/.agents/spec-template.md` 与 `.agents/specs/README.md`：规格四节契约与人工维护的模块清单
- `logs/README.md` 与 `template/scripts/log-archive.sh`：探索日志三节格式，升 baseline 时合并归档收口
- `template/scripts/spec-draft.sh` 与 `.agents/spec-draft.conf`：规格草稿只搬运素材，探测规则走配置（理由：硬编码会把模板绑死在某一种语言上）
- `template/scripts/check-all.sh` 与 `.agents/test-cmd`、`.agents/lint-cmd`：一条命令跑完门禁 / 测试 / Lint，有测试无命令判失败
- `template/scripts/check-ready.sh`：就绪检查与结构门禁分工，骨架未填实时必然红
- `template/scripts/context-budget.sh`：算一次任务的最小读取集与行数，标注别读哪些
- `template/.agents/adr/0002-spec-draft-script.md`：草稿脚本只搬运不判断的取舍
- 工具层 `scripts/check-product.sh`、`scripts/check-example.sh`、`scripts/check-all.sh`：产物结构、死链与共存示例验证
- `example/coexist/overlay` 与 `example/walkthrough.md`：同一仓库内 vibe 与 baseline 共存的可运行示例与讲解
- `template/AGENTS.md` §1 增「读取预算」、`architecture.md` 增「参考实现索引」，`.agents/*.md` 体积提示阈值 200 → 250

### 变更

- `template/AGENTS.md`：§3 先判模块状态、§4 增「不得绕过规格」、§5 DoD 与 §8 坐标表补规格维度、§9 矩阵补升基线 / 用例 / 归档
- `template/scripts/check-fast.sh`：新增规格四节、状态枚举、baseline 用例、日志三节、探测配置断言，并输出不阻断的提示级检查
- `template/.github/workflows/build.yml`：安装依赖 step 由警告改为硬失败，门禁改调 `scripts/check-all.sh`（理由：绿的必是测过的）
- `template/.agents/configuration.md`：新增 §4.1 脚本分工与提示级检查说明，CI 段顺延为 §4.2 / §4.3
- `template/.agents/definition-of-done.md`：增加「按模块状态的差异」，伪完成补两条
- `template/ROADMAP.md` 加「阶段」列；`template/.agents/releasing.md` 发版步骤补规格基线同步
- 根 `ci.yml`：template job 只调用 `scripts/check-all.sh`，内联的 smoke 与死链断言搬进脚本（理由：只写在 CI 里的断言本地复现不了）
- 删除 `template/scripts/.gitkeep`：该目录已有真实脚本

### 修复

- `template/scripts/check-ready.sh` 的示例行判定改为前缀匹配，`THIRD-PARTY.md` 的「（示例）libfoo」不再被当成已登记

## [0.5.0] - 2026-11-01

### 新增

- `.agents/` 取代 `docs/engineering/`：工程文档与 AI 工作区合并，`docs` 全归使用者（理由：两类文档的读者与加载时机相反，混住必然杂糅）
- `template/AGENTS.md` §1 改为任务路由表，`.agents/` 下文档漏登记即被 `scripts/check-fast.sh` 拦下
- `.agents/extension-points.md`：「要加 X 改哪里」，覆盖规则 / 文档 / CI 检查 / 决策 / skill / 换技术栈
- `.agents/skills/` 插槽：契约加 frontmatter 校验，不预置具体 skill 与厂商目录
- `scripts/check-fast.sh` 与 `.githooks/pre-commit`：本地钩子与 CI 共用一份断言，不重复实现
- `build.yml` 新增 `Release guard`：tag 推送时校验 CHANGELOG 版本节存在、ROADMAP 无 in-progress
- 根 `payload.txt`：payload 唯一机器清单，`ci.yml` 里硬编码的 CHECKLIST 改为读它
- `ci.yml` 新增能力同步断言：`template/AGENTS.md` 有而根缺失的能力块会红
- `scripts/check-fast.sh` 新增工具层文档断言：反引号里的 `template/<路径>` 必须存在，豁免 CHANGELOG 与 ROADMAP 的 done / dropped 行（理由：那两类是历史记录，改了等于篡改历史）

### 变更

- 工具层门禁收敛：行数、CHANGELOG 条目、索引模式、清单一致性等断言从 `ci.yml` 移入 `scripts/check-fast.sh`
- `configuration.md` §6 重写：工程文档移出 `docs` 后，文档站误发布的问题消失，改为提示 `docs` 内容全部公开
- `TEMPLATE.md` 三张表与自检断言同步新路径；产物断言新增「不得存在 `docs/`」

### 修复

- 产物死链检查：`.claude/`、`.cursor/` 属外部工具约定路径，加豁免避免 skill 文档必然报死链
- payload 文档里 `docs/` 写成带斜杠的 token，产物无该目录会判死链，改为不带斜杠

## [0.4.0] - 2026-11-01

### 新增

- CHANGELOG 条目体积断言进 CI：两层 workflow 断言单条 ≤ 150 字符

- 发版前置补版本节复核：Release 正文取自版本节，发版前过一遍 §4 写作负面清单

### 变更

- CHANGELOG 条目写法收紧：「（理由：…）」一句话、只给非显而易见取舍，多数条目不带理由，不写破折号插入语（理由：0.3.0 发布说明曾整节辩护墙化）

## [0.3.0] - 2026-10-28

### 新增

- 测试质量基线进 DoD：`template/docs/engineering/definition-of-done.md` 新增「测试质量基线」一节（断言行为而非实现、测试名说清场景、拒绝空转断言），伪完成信号补「恒真断言凑数」，两层 `AGENTS.md` §5 同步

- 「并发协作实机制」「性能基线」两项记入 `ROADMAP.md`「已知取舍」，各附原因与代价

- 两层 `AGENTS.md` 增补「决策即时沉淀」提醒级红线：重要取舍随改动记 `CHANGELOG.md` 条目理由或新增 ADR，不依赖会话记忆

- example/python 示范依赖方向门禁：拆成入口 / 业务逻辑 / 基础设施三层（main / domain / storage），import-linter 分层合同与纯净合同接入 CI，`architecture.md` §2 加坐标指向

- 常驻上下文体积阈值进 CI：两层 `AGENTS.md` 各不超过 200 行，超限先拆详细版下沉详细文档，规则写入两层 `AGENTS.md` §4 提醒级红线（理由：200 给实际项目填实留余量，150 会在填实阶段误伤）

- `template/docs/engineering/configuration.md` 新增 §5「依赖更新与漏洞防护」，原 §5–§7 顺延，`THIRD-PARTY.md` 补版本同步与漏洞响应规则（理由：许可证登记只覆盖合规，依赖的漏洞与版本维护此前无任何机制）

- 「文档写给人看」条目扩充负面清单：破折号插入语成墙、编号癖与巨型长条目、辩护式长括号、虚构历史、拟人化修辞、营销式标题、过程叙事（理由：只写正面要求时「什么算 AI 味」没有判据）

- CI 按改动范围触发 example 检查：新增 Change detection job，PR 只跑改动涉及的示例，push 到 main 全量兜底，断言与检查命令不变（理由：Rust 示例含全量 cargo 构建，未改动的示例白跑拖慢每个 PR）

## [0.2.0] - 2026-10-28

### 新增

- `template/THIRD-PARTY.md`：第三方依赖许可证登记，引入直接依赖时登记许可证（SPDX）、用途与是否随分发
- `template/.github/pull_request_template.md`：PR 描述骨架，含 CHANGELOG 检查项
- `template/docs/engineering/releasing.md`：发版流程文档，覆盖前置条件、命名、步骤与常见错误
- `template/.github/workflows/build.yml` 新增 `Changelog gate`：feat/fix 改了代码没更新 CHANGELOG 就拦在合并前
- 交付物内容边界纪律：PR、CHANGELOG、文档、注释只写项目内容，不写 AI 运行环境与执行过程
- 写作纪律与小决策留痕：文档写给人看，小决策的理由记在 CHANGELOG 条目末尾
- `template/ROADMAP.md` 归档规则：done/dropped 行累计约 20 条移入 docs/archive/
- `TEMPLATE.md` 开工清单把 `AGENTS.md` §8 坐标表列为硬前置，并加就绪门槛
- `architecture.md` §2 加依赖方向门禁要求，新增 §7 腐化信号与重构触发
- 根 `AGENTS.md` §3 发版流程、§8 同改矩阵：`template/` 的能力改动须同步回根仓库
- 工具层对齐 template 能力：根 ROADMAP 归档规则、CHANGELOG 附理由约定、红线分阻断级/提醒级、根 PR 模板（理由：核心约定要求 template/ 能力同步回根仓库，此前只同步了一部分；坐标表等四项有意不同步，见 PR #29）

### 变更

- 模板预置文档移入 `template/docs/engineering/`，`docs/` 根层留给项目自己的文档（理由：两类文档可变性相反，且 configuration.md 会与产品「配置参考」页撞名）
- `template/AGENTS.md` 把 CHANGELOG 接进工作流、DoD 与同改矩阵
- 发版命名三要素：tag 带 v、Release title 与 tag 相同、CHANGELOG 版本节不带 v
- `template/AGENTS.md` §3 新增发版小节，红线把打 tag、推 tag、建 Release 与 commit/push 一并禁止
- `template/AGENTS.md` §8 版本号坐标行改为可填指引，§9 发版行指向 `docs/engineering/releasing.md`
- `template/README.md` 去模板化，AI 入口移至 `template/CONTRIBUTING.md`
- 发版能力同步到工具层：根 AGENTS §4/§5、两份 CONTRIBUTING 发版入口、`example/` 两份 AGENTS 补发版条目
- 社区健康文件不再预置，仓库公开时从 GitHub Community Standards 套官方模板（理由：预置只能得到 TODO 存根）
- `template/docs/engineering/configuration.md` 新增「文档站与静态发布」一节（理由：docs/ 直接当发布源会把 engineering/ 一并公网可见）

### 修复

- 修 `configuration.md` 一处从未生效的引用：「见 §3」改为「见 §2「行尾」」
- 补齐 `releasing.md` 引入后漏同步的清单枚举
- `Changelog gate` 的 diff 基准改用 merge-base，修掉 main 前进时的假绿，`build.yml` 同名 job 同步修正
- 占位符残留检查精确到 `{{PROJECT_NAME}}` / `{{YEAR}}`，不再误伤 GitHub Actions 的 `${{ }}`

## [0.1.0] - 2026-10-05

### Added

- `ci.yml` 新增「产物内文档死链检查」step：解析产物里 Markdown 链接与反引号路径引用，验证目标存在，防止新增文档引入死链
- `ci.yml` 新增「payload 索引模式」与「仓库结构自检」两个 step，守住「根目录是工具层、`template/` 是数据层」这个核心性质
- `ci.yml` 新增「开工清单与 payload 一致性」step：双向校验 payload 权威清单与 `template/` 实际内容，把 `ROADMAP` 第 4 项的人工核对固化为门禁
- 工具层补齐 `LICENSE` / `CONTRIBUTING` / `ROADMAP` / `CHANGELOG`，避免根文档出现死链
- `template/AGENTS.md` 融入 FluxDown 式 AI 约束：§4 红线拆「阻断级/提醒级」两级、新增 §8 单一事实源坐标与 §9 同改矩阵、§1 补反漂移提醒

### Changed

- **仓库改为两层结构**：根目录是工具层（介绍 + 生成器 + 维护说明 + 活文档示例），`template/` 是数据层（纯 payload，会被整目录复制进新项目）
- `scripts/template-init.sh` 的复制规则由**黑名单改为白名单** —— 新增工具层文件或 payload 文件都不再需要改脚本
- `scripts/template-init.sh` 的路径变量拆成 `REPO_ROOT`（安全检查基准）与 `TPL_DIR`（复制源）。混用会放过「把新项目写进仓库内部」的误操作，在仓库里生成嵌套 git 仓库
- `TEMPLATE.md` 的「维护模板仓库自身」章节改为白名单语义，原「若新增自用文件，记得同步脚本排除逻辑」的维护负担归零
- 根 `README.md` 与 `AGENTS.md` 改为描述本仓库自身，不再是模板骨架；根 `AGENTS.md` §2 填入本仓库真实命令

### Fixed

- `template/docs/engineering/configuration.md` 删掉对 `TEMPLATE.md` 的引用 —— 该文件属工具层、不随模板复制，此前在每个生成出来的项目里都是死链
- `ci.yml` 的 smoke test 补上**正向断言**：原断言全是否定式，复制阶段整体失效、产物为空时四条全过

### Removed

- 移除 `main` 分支保护里的 `test` 这一项 required status check。它是旧 `build.yml` 的 job id，该文件只是打印警告的空壳（恒绿），随重构移入 `template/` 后不再运行，导致 PR 长期 `BLOCKED`
- 关闭仓库的 GitHub Template 标记。GitHub 打包整个仓库，走「Use this template」会把工具层文件一起带进新项目；白名单只对脚本生效
- 删除冗余的 `docs/.gitkeep`（该目录已有真实文件）
- 多技术栈模板变体（`--variant`）暂不实现。素材现成（`example/` 下已有 Python 与 Rust 两份填好的骨架），但需先定「变体怎么组织 / 支持哪几个技术栈 / `example/` 定位是否变」三个决策，与无争议的补缺口类改动分开

### 兼容性

- **BREAKING**：手抄模板（不用脚本）的用户需改为复制 `template/` 目录，而非仓库根目录
