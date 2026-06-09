# Commit Convention

This repository follows Conventional Commits with a stricter local convention for
scope, body structure, and verification notes.

## Message Shape

```text
<type>(<scope>)<!?>: <summary>

<body>

<trailers>
```

Example:

```text
refactor(app): organize WordMask architecture

1.  重构动机 (Motivation)
- 首页、防沉迷、单词详情和服务层职责曾混在页面文件里，后续排查成本偏高。

2.  结构调整 (Structural Changes)
- 将纯 UI 拆到 components，将状态修补、分页、解锁选词、页面运行时和守护周期时间计算拆到 services。

3. ✅ 行为保持方式 (Behavior Safety)
- 保留原有页面入口、学习状态字段和防沉迷交互语义。

4. ⚠️ 影响与注意事项 (Impact/Notes)
- 已验证 DevEco hvigor assembleHap 构建通过。
```

## Title Rules

Title format:

```text
<type>(<scope>)<!?>: <summary>
```

- `type` uses lowercase English.
- `scope` should normally be present and use short `kebab-case`.
- `summary` uses imperative mood and describes what the commit does.
- Do not end the summary with a period.
- Keep the title within 72 characters when practical.

## Types

| Type | Use Case | Example |
| --- | --- | --- |
| `build` | Build system, SDK, dependency, packaging changes | `build(hvigor): document verified command line build` |
| `ci` | CI workflow or automated checks | `ci(actions): run hvigor build on push` |
| `docs` | Documentation-only changes | `docs(repo): document project standards` |
| `feat` | New user-visible capability | `feat(study): add review mode` |
| `fix` | Bug fix | `fix(unlock): prefer seen words in quiz` |
| `perf` | Performance improvement | `perf(data): reduce word lookup work` |
| `refactor` | Internal restructuring without intended behavior change | `refactor(guard): split cycle timing helpers` |
| `style` | Formatting, comments, naming style with no semantic change | `style(components): normalize builder ordering` |
| `test` | Tests, fixtures, test scripts | `test(study): cover unlock word picker priority` |
| `chore` | Repository maintenance | `chore(repo): ignore local analyzer output` |
| `revert` | Revert an earlier commit | `revert(guard): restore previous strategy cleanup` |
| `bump` | Version or release metadata update | `bump(release): prepare v0.2.0` |

## Common Scopes

| Scope | Applies To |
| --- | --- |
| `app` | Cross-cutting app structure or page flow |
| `pages` | Files under `entry/src/main/ets/pages/*` |
| `components` | Files under `entry/src/main/ets/components/*` |
| `study` | Study state, pager, word selection, quiz logic |
| `guard` | Screen time guard, guard worker, guard scheduler |
| `speech` | TTS and voice selection |
| `deepseek` | DeepSeek config, chat, memory generation |
| `data` | Vocabulary data and generation workflow |
| `build` | hvigor, package metadata, SDK/build documentation |
| `docs` | README and `docs/*` |
| `tests` | Test scripts, fixtures, and test infrastructure |
| `repo` | Ignore rules, repository metadata, maintenance files |

If one behavior spans multiple modules, prefer the scope that best describes the
behavior chain rather than listing every touched module.

## Body Templates

### `refactor`

```text
1.  重构动机 (Motivation)
- Explain the structural problem: coupled responsibilities, duplicated logic, hard-to-test paths, or long files.

2.  结构调整 (Structural Changes)
- Explain which modules were split, moved, merged, or renamed.

3. ✅ 行为保持方式 (Behavior Safety)
- State which public behavior, page entry, data shape, or API contract remains unchanged.

4. ⚠️ 影响与注意事项 (Impact/Notes)
- Include exact verification commands and any known follow-up boundary.
```

### `fix`

```text
1.  问题现象 (Symptoms)
- Describe what the user or developer observes.

2.  根本原因 (Root Cause)
- Explain the state, control-flow, or data issue that caused it.

3.  解决方案 (Solution)
- Explain the changed path and why it fixes the issue.

4. ⚠️ 影响与注意事项 (Impact/Notes)
- Include verification and compatibility notes.
```

### `feat`

```text
1.  目标与动机 (Goal/Motivation)
- Explain the user scenario or product gap.

2. ✨ 用户可见变化 (User-Facing Change)
- Describe what the user can do now.

3.  实现摘要 (Implementation)
- Summarize the key structures and constraints.

4. ⚠️ 影响与注意事项 (Impact/Notes)
- Include validation and known limits.
```

### `docs`

```text
1.  文档目的 (Purpose)
- Explain who the document is for and what gap it closes.

2.  新增 / 调整内容 (Content Added/Changed)
- List the sections, examples, or rules added.

3.  读者影响 (Reader Impact)
- Explain how readers should change their workflow.

4. ⚠️ 影响与注意事项 (Impact/Notes)
- Mention applicability, prerequisites, or related commands.
```

### `test`

```text
1.  覆盖目标 (Coverage Goal)
- Explain which behavior or regression is protected.

2.  测试内容 (Tests Added/Changed)
- Explain the tests, fixtures, or scripts added.

3. ✅ 保护的行为 (Behavior Guarded)
- Explain what a failure indicates.

4. ⚠️ 影响与注意事项 (Impact/Notes)
- Include how to run the tests and any environment requirement.
```

### `build`, `ci`, `perf`, `style`, `chore`, `revert`, `bump`

Use the same principle: explain the goal, the concrete changes, the safety or
compatibility story, and the exact verification performed. Do not force every
commit into a bug report template.

## Breaking Changes

If a commit introduces an incompatible change:

- Add `!` to the title, for example:

```text
refactor(study)!: rename persisted review state fields
```

- Add a `BREAKING CHANGE:` trailer or body section explaining the migration.

## Trailers

Allowed trailers include:

```text
BREAKING CHANGE: ...
Refs: #42
Made-with: Codex
```

## Validation Regex

```regex
^(build|ci|docs|feat|fix|perf|refactor|style|test|chore|revert|bump)(\([a-z0-9][a-z0-9-]*\))?(!)?: [^\n\r]+$
```

Repository practice is stricter than the regex:

- Code commits should include a scope.
- Non-trivial commits should include a structured body.
- Verification commands should be concrete.

## Best Practices

1. One commit should do one coherent thing.
2. Write the title as an action, not a result comment.
3. Use the body to explain the decision chain, not just the file list.
4. Keep verification specific.
5. Use repository terms consistently: `study`, `guard`, `DeepSeek`, `speech`, `page`, `component`, `cycle`.
