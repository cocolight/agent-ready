# 已归档的功能路线

本文件保存从根 [ROADMAP.md](../../../ROADMAP.md) 移出的终态行。状态为归档时的最终状态，原内容与验收标准不改写。单项方案归档在同目录的 `<编号>-<短名>.md`。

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
