# Project Standards

This document fixes the working conventions for WordMask. Keep it updated when
the project structure, build flow, or review expectations change.

## Project Shape

- `entry/src/main/ets/pages/*` owns page lifecycle, state loading, persistence calls, and navigation callbacks.
- `entry/src/main/ets/components/*` owns ArkUI rendering and local UI-only helpers.
- `entry/src/main/ets/services/*` owns reusable behavior, system API wrappers, data normalization, logging, and pure helpers.
- `entry/src/main/ets/models/*` owns shared types, constants, and generated vocabulary exports.
- `third_party/*` keeps upstream source data and licenses.
- `docs/*` keeps repository conventions and developer-facing workflow notes.

## Page And Component Rules

- Pages should stay thin. If a page grows because of pure UI builders, move those builders into a component.
- Components should receive data and callbacks through props or callback fields. They should not load preferences or call system services directly.
- Page navigation must go through `PageRuntime`, not direct router imports.
- Keep page busy/loading/sending flags inside `try/catch/finally` flows so failures cannot leave controls stuck.

## Service Rules

- Screen time guard API access belongs in guard services, not pages.
- DeepSeek network calls belong in `DeepSeekService`.
- TTS and voice selection belong in `SpeechService`.
- Study state normalization belongs in `StudyStore` and state changes should use `patchStudyState` when only a subset of fields changes.
- Pure time and paging logic should remain in small pure helper modules such as `GuardCycleTime` and `StudyPager`.

## Error Handling And Logging

- Do not use empty `catch` blocks.
- Expected fallback paths should still log through `ServiceLogger` unless the error is intentionally user-facing and already shown.
- User-facing pages should display concise status text and keep technical details in logs.
- Avoid throwing out of background worker entry points without a top-level `.catch`.

## Security And Local Files

- Never commit real API keys, signing passwords, certificates, profiles, keystores, p12/p7b files, device IDs, or build products.
- `build-profile.json5`, `verify-profile.json`, `signing/`, `entry/build/`, `.appanalyzer/`, and local dependency backups are ignored.
- `build-profile.example.json5` may contain placeholders only.
- Runtime DeepSeek API keys are user-provided local configuration. For a public release, prefer a backend proxy or an explicit user-risk model.

## Vocabulary Data

- `KaoyanWords.ets` is generated-style vocabulary data and is intentionally large today.
- Do not hand-edit large vocabulary blocks casually.
- Future data changes should prefer a reproducible source-data or generation workflow from `third_party/*`.
- If the vocabulary format changes, document the migration and verify study paging, word lookup, and unlock selection.

## Testing Expectations

The current project has limited automated tests. New logic should be written so
it can be tested as pure functions where possible.

Highest-value test targets:

- `UnlockWordPicker`: seen-word priority and fallback order.
- `StudyPager`: page normalization, row indexing, and word lookup boundaries.
- `StudyStatePatcher`: partial state updates preserve untouched fields.
- `GuardCycleTime`: deadline, remaining time, schedule delay, and expiration calculations.

Until a formal test runner is added, every non-trivial code change must at least
run the verified hvigor build command from the README.

## Build Verification

Verified local build command on this Windows machine:

```powershell
$env:DEVECO_SDK_HOME='C:\Users\linda\Downloads\commandline-tools-windows-x64-6.1.1.280\command-line-tools\sdk'
$env:HOS_SDK_HOME=$env:DEVECO_SDK_HOME
$env:OHOS_SDK_HOME=$env:DEVECO_SDK_HOME
$env:Path='C:\Program Files\Huawei\DevEco Studio\jbr\bin;' + $env:Path
& 'C:\Program Files\Huawei\DevEco Studio\tools\node\node.exe' 'C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js' --mode module -p product=default assembleHap --analyze=normal --parallel --incremental --no-daemon
```

Expected result:

```text
BUILD SUCCESSFUL
```

## Commit And Review Rules

- Follow `docs/commit-convention.md`.
- Code commits should include a scoped Conventional Commit title.
- Non-trivial commits should include structured body sections and exact verification commands.
- Review should focus first on behavior, persistence shape, system API boundaries, security, and missing tests.
