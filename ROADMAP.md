# 本仓库功能路线（ROADMAP）

> 本文件属于**工具层**，记录 `agent-ready` 自身的待办。
> 生成的新项目另有一份 `ROADMAP.md`（位于 `template/ROADMAP.md`），那份用于记录该项目的功能清单。

> 状态取值：`planned` / `in-progress` / `done` / `dropped`。
> 「验收标准」须**可判定**（能被命令或明确检查验证）。未完成事项按表内顺序排优先级；暂缓事项保持 `planned`，在事项名称后注明「以后再说」。
>
> **归档规则**：`done` / `dropped` 行累计约 20 条时，把最旧的移入 `.agents/roadmap/archive/roadmap.md`（移动而非删除，历史可追溯）；本表保留未完成行与最近完成项。单项方案随对应行归档到 `.agents/roadmap/archive/`；归档不改写行内容与验收标准。
>
> 单个事项的方案与目录约定见 [`.agents/roadmap/README.md`](.agents/roadmap/README.md)；本表是唯一状态源。

| # | 功能 | 状态 | 验收标准 | 方案 |
|---|------|------|----------|------|
| 21 | 补「验收用例 → 测试」存在性断言，让 baseline 名副其实 | done | 删掉被引用的测试后 `check-fast.sh` 报「找不到」并退出 1（负向用例固化在 `check-example.sh`）；两个示例的 baseline 规格照旧通过 | - |
| 22 | 本机增强薄壳：钩子调本机脚本，能力不入库 | done | 钩子四态实测（无本地脚本静默 / 返回 1 阻断 / `AI_HOOKS_DISABLE=1` 放行 / pre-push 只挂本地）；`local-tooling.md` 进路由表、payload 与产物正向断言；覆盖率闸以本机脚本实测通过 100%、未覆盖代码在阈值 100 下阻断 | - |
| 23 | 制度化 review：`baseline` 改动的 PR 逐条勾验收用例 | done | `template/.github/pull_request_template.md` 含「验收用例核对」节（AC 逐条 + 作者勾选 + 未改动勾项）；`workflow.md` §5 硬约定、§7 对账时机、§8 禁 AI 代勾；DoD 差异与伪完成清单同步 | - |
| 24 | template/ 技术栈中性清查：语言硬编码清零 + 机械断言 | done | 宽口径扫描 0 命中；新断言注入 `pytest` 实测变红、还原转绿；空模板 conf 在产物里 `spec-draft` 报错退出 rc=2、`check-all` 仍绿 | - |
| 25 | 新增 lessons 修复经验库，让同类修 bug 优先复用成功经验 | done | template/.agents/lessons 含索引与模板并进 payload；AGENTS 路由、workflow §9、DoD、PR 模板接入先查后记；check-fast 拦字段缺失、残留占位符、非法文件名与索引断链（场景套件验证）；生成产物门禁通过 | - |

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
