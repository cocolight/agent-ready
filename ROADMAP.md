# 本仓库功能路线（ROADMAP）

> 本文件属于**工具层**，记录 `agent-ready` 自身的待办。
> 生成的新项目另有一份 `ROADMAP.md`（位于 `template/ROADMAP.md`），那份用于记录该项目的功能清单。

> 状态取值：`planned` / `in-progress` / `done` / `dropped`。
> 「验收标准」须**可判定**（能被命令或明确检查验证）。
>
> **归档规则**：`done` / `dropped` 行累计约 20 条时，把最旧的移入 `.agents/ROADMAP-archive.md`（文件已随模板预置，直接追加）
> （移动而非删除，历史可追溯）；本表保留未完成行与最近完成项。
> 归档不改写任何行的内容与验收标准。

| # | 功能 | 状态 | 验收标准 |
|---|------|------|----------|
| 1 | 引入 `template/` 目录，复制改为白名单 | done | 产物不含任何工具层文件、含全部 payload 文件；由 `ci.yml` 的 smoke test 判定 |
| 2 | 工具层文档去占位化 | done | `CHANGELOG.md` 的 `Unreleased` 为本仓库真实记录；其余文档无「待填 / TODO / 待补充」。**注**：`README.md` / `AGENTS.md` / `TEMPLATE.md` 里的 `{{PROJECT_NAME}}` 是描述占位符机制的说明文字，**不属占位符残留，不得删除** |
| 3 | 修 `template/docs/engineering/configuration.md` 引用 `TEMPLATE.md` 的死链 | done | 产物内文档引用全部可达；由 `ci.yml` 的「产物内文档死链检查」判定 |
| 4 | 开工清单的路径与 `template/` 实际保持一致 | done | 由第 5 项的 CI step 持续保证（2026-10-05 首次人工核对：AGENTS / README / ROADMAP / CONTRIBUTING / build.yml / architecture / configuration 共 7 个文件均在 `template/` 下） |
| 5 | 清单与仓库现状的自动一致性检查 | done | `ci.yml` 的「开工清单与 payload 一致性」step 双向校验：payload 权威清单里的文件都存在，且 `template/` 下每个非 `.gitkeep` 文件都在清单里 |
| 6 | 多技术栈模板变体（`--variant`） | dropped | 2026-10-05 决定暂不做。素材现成（`example/` 下已有 Python 与 Rust 两份填好的骨架），但需先定「变体怎么组织 / 支持哪几个技术栈 / `example/` 定位是否变」三个决策。优先做无争议的补缺口类改动 |
| 7 | 补齐发版（tag / Release）约束，并明确 `template/` → 根仓库的能力同步约定 | done | `template/AGENTS.md` §3「发版」/ §4 红线 / §8 坐标表 / §9 矩阵 + 新增 `template/docs/engineering/releasing.md`，覆盖前置条件、命名三要素、步骤顺序、常见错误；根 `AGENTS.md` §3「发版」与新增 §8「同改矩阵」承载同一能力（工具层视角）。由 `ci.yml` 的「开工清单与 payload 一致性」和「产物内文档死链检查」判定不引入回归 |
| 8 | 产物文档分层：工程协作文档收进 `docs/engineering/`，`docs/` 根层让给项目文档 | done | `template/docs/` 下除 `engineering/` 外无模板预置文件；`docs/` 下任一位置的引用均可达（由「产物内文档死链检查」判定）；`ci.yml` 的 payload 权威清单与 `template/` 内容双向一致；`TEMPLATE.md` 的「模板包含什么」表与自检正向断言列表同步；产物 `README.md` 与 `AGENTS.md` §1 中含这条分工 |
| 9 | 工程文档与 AI 工作区合并为 `.agents/`，`docs` 全归使用者 | done | 产物不含 `docs/`；`.agents/` 下每篇文档都在 `AGENTS.md` §1 路由表内（`scripts/check-fast.sh` 判定）；产物初始状态能跑通自身门禁 |
| 10 | 提交前门禁与发版守卫 | done | `scripts/check-fast.sh` 在本地钩子与 CI 共用同一份，断言不复制进 `ci.yml`；`build.yml` 的 `Release guard` 在 tag 推送时校验版本节与 ROADMAP 状态 |
| 11 | payload 清单独立为 `payload.txt` | done | 门禁与 `ci.yml` 都读同一份清单，`CHECKLIST` 不再硬编码在 workflow 里 |
| 12 | 工具层文档对 payload 的路径引用纳入门禁 | done | 根 `scripts/check-fast.sh` 判定：反引号内 `template/<路径>` 必须存在；CHANGELOG 全篇与 ROADMAP 的 `done` / `dropped` 行豁免（历史记录不改写）。注入旧路径实测返回 `exit=1` |
| 13 | 吸收「vibe → spec」三阶段流程（workflow / 规格模板 / 探索日志） | done | `template/.agents/workflow.md` 在 `AGENTS.md` §1 路由表内；`scripts/check-example.sh` 断言 vibe 与 baseline 在同一产物内共存；`payload.txt` 双向一致 |
| 14 | 门禁分层：check-all / check-ready / 提示级检查 | done | 产物初始状态通过 `check-all.sh`、`check-ready.sh` 必红（由 `check-product.sh` 判定）；`--no-hints` 能关闭提示级 |
| 15 | 断言从 CI 搬进脚本，本地可复现 | done | 根 `ci.yml` 的 template job 只调用 `scripts/check-all.sh`，不再内联 smoke 与死链断言；`scripts/check-*.sh` 覆盖全部断言 |
| 16 | `example/python` 补真实规格，作为三阶段样板 | done | `.agents/specs/domain.md` 的 3 条验收用例均指向 `tests/test_domain.py` 的具体测试；`pytest` 5 项通过、`ruff` 与 `lint-imports` 通过；`specs/README.md` 模块清单与 `ROADMAP.md`「阶段」列一致 |
| 17 | `example/rust-slint` 补真实规格，Rust 侧也有 baseline 样板 | done | `.agents/specs/counter.md` 的 3 条用例均指向 `src/main.rs::tests::*`；`cargo fmt --check` / `cargo clippy` / `cargo test` 通过；`specs/README.md` 与 `ROADMAP.md`「阶段」列一致 |
| 18 | 门禁覆盖示例、模块清单与 skill 契约 | done | `check-example.sh` 让 `example/python`、`example/rust-slint` 各自通过结构门禁；清单与规格头部不一致、skill 引用断裂均实测能红 |
| 19 | 预置第一个流程型 skill：项目开工 | done | `template/.agents/skills/project-onboarding/SKILL.md` 在 `AGENTS.md` §1 路由表内；`check-fast.sh` 断言正文 ≤80 行且引用路径存在；payload 双向一致 |
| 20 | 收拾审计剩下的 P2：死链豁免、预算对齐、TEMPLATE 体积 | done | 死链检查对「链接」与「反引号举例」分别判定，负向实测三种情形均按预期；`context-budget` 中文不再错位；`TEMPLATE.md` 279 → 190 行，维护细节在 `CONTRIBUTING.md` |
| 21 | 补「验收用例 → 测试」存在性断言，让 baseline 名副其实 | done | 删掉被引用的测试后 `check-fast.sh` 报「找不到」并退出 1（负向用例固化在 `check-example.sh`）；两个示例的 baseline 规格照旧通过 |
| 22 | 本机增强薄壳：钩子调本机脚本，能力不入库 | done | 钩子四态实测（无本地脚本静默 / 返回 1 阻断 / `AI_HOOKS_DISABLE=1` 放行 / pre-push 只挂本地）；`local-tooling.md` 进路由表、payload 与产物正向断言；覆盖率闸以本机脚本实测通过 100%、未覆盖代码在阈值 100 下阻断 |
| 23 | 制度化 review：`baseline` 改动的 PR 逐条勾验收用例 | done | `template/.github/pull_request_template.md` 含「验收用例核对」节（AC 逐条 + 作者勾选 + 未改动勾项）；`workflow.md` §5 硬约定、§7 对账时机、§8 禁 AI 代勾；DoD 差异与伪完成清单同步 |
| 24 | template/ 技术栈中性清查：语言硬编码清零 + 机械断言 | done | 宽口径扫描 0 命中；新断言注入 `pytest` 实测变红、还原转绿；空模板 conf 在产物里 `spec-draft` 报错退出 rc=2、`check-all` 仍绿 |
| 25 | 新增 lessons 修复经验库，让同类修 bug 优先复用成功经验 | done | template/.agents/lessons 含索引与模板并进 payload；AGENTS 路由、workflow §9、DoD、PR 模板接入先查后记；check-fast 拦字段缺失、残留占位符、非法文件名与索引断链（场景套件验证）；生成产物门禁通过 |

## 已知取舍

| 取舍 | 原因 |
|------|------|
| `docs` 全归使用者，工程文档进 `.agents/` | 取代 0.2.0 的 `docs/engineering/` 方案。判据只有一条：不读它 AI 会做错事吗？会 → `.agents/`，不会 → `docs`。规则比「模板在 `docs` 下只占一个目录」更强：模板一个字都不往 `docs` 放。代价：`.agents/` 是点目录，`grep` 默认搜不到，寻址只能靠 `AGENTS.md` §1 路由表 |
| 只预置流程型 skill，内容型仍留给项目自建 | 流程型（`project-onboarding`）只是编排已有脚本与清单，判据是 `check-ready.sh`，不会与文档打架；内容型（某语言 / 框架的最佳实践）必须依赖项目信息，预置只会得到写着 TODO 的存根。用 `check-fast.sh` 的行数上限与引用可达兜住「skill 变成第二份文档」这个退化 |
| 不维护工具层 ADR | ADR 整体属 payload（`template/.agents/adr/`）；本仓库的架构决策记在 `CHANGELOG.md` |
| 关闭 GitHub Template 标记 | GitHub 打包整个仓库，「Use this template」会把工具层文件带进新项目；白名单只对 `template-init.sh` 生效。代价是失去「网页一键生成」 |
| `example/` 与 `template/` 的内容同步靠人工 | 二者要展示「填空前后」的差异，不适合自动生成 |
| `template/` → 根仓库的能力同步靠人工 | 两份 `AGENTS.md` 受众不同，同一能力需按各自视角表述，不适合逐字复制。机器只能兜住最低一层：`ci.yml` 的 changelog 门禁要求改 `template/` 必须记根 `CHANGELOG.md`；「是否已同步规则」由根 `AGENTS.md` §8 同改矩阵约束 |
| 不做并发协作的实机制（写锁 / 责任分配自动化） | 「一分支一写入者 + 动手前 fetch + 冲突即停」的约定已覆盖单人加 AI 的主流场景；真做锁机制需要 bot 或状态文件这类基础设施，复杂度与收益不匹配。代价：多执行者高度并行写同一文件时仍靠人工协调 |
| 规格草稿的探测规则做成配置文件（`template/.agents/spec-draft.conf`），且出厂是空模板 | 「通用文件不绑技术栈」与「草稿要能自动搬运」直接冲突。配置化但把语言样例放 `example/`：模板保持零语言硬编码，项目按所选技术栈填四键；代价是新项目首次提炼前要多填一份配置，未填时脚本报错退出（不生成空草稿），缺键由 `check-fast.sh` 拦 |
| 提示级文档体积阈值 250 行（`.agents/*.md`） | 200 行是按 `AGENTS.md` 常驻上下文定的；`.agents/` 是按需读取的查阅文档，`configuration.md` 211 行未超出注意力预算。代价：提示触发得更晚 |
| 不做性能基线与性能门禁 | 性能指标因项目而异（延迟 / 吞吐 / 内存，阈值各不相同），模板预置阈值没有普适意义；各项目应在 `ROADMAP.md` 验收标准里按需自定可判定的性能条件。代价：性能回退无机械兜底，靠验收标准与人工发现 |
