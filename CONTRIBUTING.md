# 贡献指南

> 本文件属于**工具层**，约束的是「改动本模板仓库」这件事。
> 生成的新项目另有一份 `CONTRIBUTING.md`（位于 `template/CONTRIBUTING.md`），那份约束的是「开发新项目」。**两者内容不同，不要互相覆盖。**

## 分支策略

- `main` 为保护分支，不要直接推送。
- 从 `main` 切 `feature/<名称>` 分支，一个功能一个分支。
- 本仓库用 `main`；生成的项目默认分支可由 `template-init.sh --branch` 指定为 `master`，模板文档一律按「默认分支」表述，不写死 `main`。

## 提交规范

- Conventional Commits，type 用英文前缀：
  `feat:`（新功能）`fix:`（修复）`docs:`（文档）`test:`（测试）`chore:`（杂项）`refactor:`（重构）`ci:`（CI）。
- 描述可用中文，简明；标题总长 ≤ 72 字符。
- 本仓库的架构决策只记在 `CHANGELOG.md`，不维护工具层 ADR（`template/.agents/adr/` 属生成物）。

## CHANGELOG 条目写法

条目即 Release 正文（发版时原样取自版本节），受机械断言与负面清单双重约束：

- 一条一事，单行写完，单条 ≤ 150 字符（`check-fast.sh` 断言）。
- 「（理由：…）」只给非显而易见的取舍，一句话说完；多数条目不带理由。
- 不用破折号插入语展开条目，不写推导叙事与元叙述。行文负面清单见 [AGENTS.md](AGENTS.md) §4。

## 改动该放哪

仓库分两层，**放错位置会被静默复制进用户的新项目**：

| 想做的事 | 放哪 | 是否需要改脚本 |
|---------|------|----------------|
| 让文件进新项目 | `template/` 下 | 否 |
| 只服务于本仓库 | 仓库根目录；工具层单项方案放 `.agents/roadmap/` | 否 |

复制是白名单：新增任何一层的文件都**不需要**改 `scripts/template-init.sh`。根目录的 `README.md`、`AGENTS.md`、`CONTRIBUTING.md`、`ROADMAP.md`、`CHANGELOG.md`、`LICENSE`、`.gitignore`、`.gitattributes`、`TEMPLATE.md`、`payload.txt`、`scripts/`、`.githooks/`、`example/`、`.agents/roadmap/`、`.github/workflows/ci.yml`、`.github/pull_request_template.md` 全部是工具层，物理上不在 `template/` 里。

> **改了 `template/` 的规则，别忘了回同步根仓库。** 约束新建项目以 `template/` 下的文档为准；而 `template/` 里的红线 / DoD / 工作流一旦变动，**能力必须同步到根 `AGENTS.md`**（见其 §8 同改矩阵）。本仓库没有理由不遵守它教人遵守的规则。

## 仓库必须保持的性质

| 性质 | 原因 | 检查 |
|------|------|------|
| 通用文件不绑定具体技术栈 | 本模板对所有技术栈通用；语言 / 工具的具体示例**只放 `example/`**，不写进 `template/` 下的任何文件。通用文件里只写"该填什么"，不写"用什么填" | 见下节「通用文件技术栈中性自检」 |
| 库内一律 LF | Windows 检出脚本变 CRLF 会导致 `bad interpreter` | `git check-attr eol -- scripts/template-init.sh` → `eol: lf` |
| 两份 `.gitattributes` 内容一致 | 根那份**递归覆盖** `template/**`（已实测），内容一致时属性无歧义 | `./scripts/check-fast.sh` 的「两份 .gitattributes 一致」一项 |
| `scripts/*.sh` 与 `.githooks/pre-commit` 索引模式 `100755` | 否则 `./scripts/x.sh` 报 `Permission denied`，钩子被 git 静默忽略（Windows 上 `core.filemode=false`，本地测不出） | `git ls-files -s scripts/ .githooks/`；`check-fast.sh` 判的是 `template/` 侧 |
| `template/` 下索引模式：脚本与钩子 755，其余 644 | 可执行位会跟着进新项目 | `./scripts/check-fast.sh` 的「索引模式」一项 |
| `build.yml` 只在 `template/` 下 | 留在根上会让本仓库跑一个「只打 warning」的空壳 job，门禁形同虚设 | `ls .github/workflows/` → 只有 `ci.yml` |
| 交付文件里不写占位符字面 | 生成新项目时，**`template/` 下的所有文件**都会参与占位符替换，文档里写占位符字面会被改写 | `./scripts/check-product.sh` 的占位符断言（它查的是产物） |

权限位丢了用这条补回：

```bash
git update-index --chmod=+x scripts/*.sh .githooks/pre-commit \
  template/scripts/*.sh template/.githooks/pre-commit
# 新增脚本若已被跟踪但模式不对，单独补：
git update-index --chmod=+x template/scripts/detect-toolchain.sh
```

## 通用文件技术栈中性自检

`template/` 是给任意技术栈新项目的能力，不得出现具体语言 / 工具链的硬编码（文档、脚本、配置、钩子、忽略规则都算）；语言相关的样例只放 `example/`。

- 机械断言：`scripts/check-fast.sh` 的「技术栈中性」一段扫描 `template/` 全树（无豁免），命中即红，`./scripts/check-all.sh` 会跑。
- 手工定位某条命中：`grep -rn <词> template/`。
- 仓库根不受此约束：根 `AGENTS.md` §2 与 `ci.yml` 列的是本仓库 CI 的真实命令，属正当。

## 本地检查

一条命令跑完所有能自动跑的检查，与 CI 同源：

```bash
./scripts/check-all.sh
```

断言全部住在脚本里（`check-fast.sh` / `check-product.sh` / `check-example.sh` / `tests/` 场景套件），本文不抄第二份 —— 两处必然漂移。门禁回归场景（`scripts/tests/`，测的是门禁脚本自身的行为：ADR 七场景、产物死链、技术栈中性、命令引用、修复经验校验）随第四步自动跑，也可单跑某一套：`sh scripts/tests/adr-scenarios.sh`。

本机没装 `shellcheck` 时，最后一步会明示跳过；**跳过不算通过**，提交说明里要标「静态检查未验证」，或者装一个再跑。

脚本判不了的三件事，改完模板手工过一遍：

1. **技术栈中性**：见上节。
2. **索引可执行位**：`git ls-files -s scripts/ template/scripts/ .githooks/ template/.githooks/`，`.sh` 与钩子应为 `100755`。
3. **产物人工抽查**：生成一个临时项目，看顶层「该有的有、工具层的没有」：

   ```bash
   T=$(mktemp -d) && ./scripts/template-init.sh "$T/proj"
   find "$T/proj" -maxdepth 1 -mindepth 1 -not -name '.git' | sort
   ```

钩子分两段：前段跑仓库内断言，后段按存在性调用 `~/.config/ai-hooks/{common,pre-commit,pre-push}.sh`（本机增强，实现不入库；判据见 `template/.agents/local-tooling.md`）。没有本地脚本时后段静默跳过。

克隆后安装一次钩子，让 `git commit` 自动跑结构门禁（`--no-verify` 能绕过，不要用）：

```bash
git config core.hooksPath .githooks
```

期望：产物里**没有** `template/`、`TEMPLATE.md`、`example/`、`scripts/template-init.sh`、`.github/workflows/ci.yml`，但**有** `README.md`、`AGENTS.md`、`LICENSE`、`.github/workflows/build.yml`、`scripts/check-all.sh`、`logs/README.md`、`.agents/workflow.md`，且无 `.gitkeep`、保留 `src/` `tests/` 两个空目录。

产物在初始状态下 `./scripts/check-ready.sh` **必须红**（骨架未填实）；它转绿才说明可以开始开发。

CI 对 `example/` 的 lint/test 按改动范围触发：PR 只跑改动涉及的示例（改 `ci.yml` 本身则两个都跑），push 到默认分支（`main` / `master`）全量。

## 发版

本仓库自身也发版（已发布多个版本，最近一次见根 `CHANGELOG.md` 顶部版本节）。发版**单独走一个 PR**，不要混进功能 PR：改根 `CHANGELOG.md` 的 `[Unreleased]` → 合入 `main` → 在 `main` 上打 tag → 建 Release。

命名三要素：tag 用 `vX.Y.Z`（带 `v`）、Release title 与 tag 相同、`CHANGELOG.md` 版本节写 `[X.Y.Z] - 日期`（不带 `v`）。完整规则见 [AGENTS.md](AGENTS.md) §3「发版」；生成项目的同项能力见 `template/.agents/releasing.md`。

## 红线与完成定义

- 提交前请阅读 [AGENTS.md](AGENTS.md) 的「红线」。
- 改动是否算完成，以 [AGENTS.md](AGENTS.md) §5 为准。

## 许可证

本项目采用 MIT 许可证，详见 [LICENSE](LICENSE)。
