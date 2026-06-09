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

## Guard Backtest Standard

Screen-time guard changes must be verified against real device behavior, not
only ArkTS compilation or UI layout. The user-visible requirement is:

```text
Selected entertainment apps share one entertainment quota.
After the quota is exhausted, HarmonyOS blocks those apps at the system layer.
After the user completes the required word task, the next quota cycle is opened.
```

Current guard implementation expectations:

- Guarded apps are selected through ScreenTimeGuard AppPicker and persisted as `guardedAppTokens`.
- System restriction code belongs in `ScreenGuardController`.
- Shared entertainment quota uses one `guardService.GuardStrategy` containing all selected `appTokens`.
- The grouped quota strategy must use `TimeStrategyType.INCLUSIVE_DURATION_TYPE` with `totalDuration` in minutes.
- Do not create one strategy per entertainment app when the desired behavior is shared quota.
- Direct hard-lock behavior uses `guardService.setAppsRestriction(..., BLOCKLIST_TYPE)`.
- Unlocking a new cycle must release direct restrictions, remove or replace stale WordMask strategies, then create/start the grouped usage strategy again.
- Legacy strategies with old WordMask names must be removed so old clock-based policies cannot continue affecting the device.

Minimum manual backtest for guard changes:

1. Build and install the signed HAP on the connected HarmonyOS device.
2. Confirm the device is unlocked, USB debugging is authorized, and ScreenTimeGuard permission is granted.
3. Select at least two real entertainment apps through the app picker, for example Douyin and Bilibili.
4. Turn on guard protection and set the entertainment period to a small value, preferably `1` minute for backtest.
5. Complete the unlock word task from `RandomMaskPage`; verify the UI reports that the next entertainment quota is open.
6. Open one selected entertainment app and keep it in foreground until part of the quota is consumed.
7. Open a second selected entertainment app and confirm the quota is shared across both apps, not counted independently per app.
8. After the shared quota is exhausted, tap each selected entertainment app from the launcher.
9. Passing behavior is that the target app does not enter foreground and the foreground bundle becomes the system control surface, typically `com.huawei.hmos.parentcontrol`.
10. Complete the word task again and verify a selected entertainment app can enter foreground immediately after unlock.

Minimum automated backtest behavior, when a command-line script is available:

- Use `hdc shell aa start` or a dedicated debug route to force a locked state.
- Tap a selected launcher icon with `uitest uiInput click`.
- Poll `aa dump -l` until either the target package or the system parent-control package is foreground.
- Assert locked state blocks the target package.
- Trigger the app's unlock-complete path without manual word input.
- Tap the same target package again and assert it can enter foreground immediately.
- Force or simulate quota exhaustion.
- Tap the target package again and assert the system blocks it.

Expected pass markers should be equivalent to:

```text
PASS: target is blocked while locked
PASS: target opens immediately after unlock
PASS: target is blocked again after quota exhaustion
```

Backtest scripts must not rely on visual screenshots alone. They should inspect
foreground bundle state through `hdc shell aa dump -l`. Screenshots or layout
dumps are useful only as supporting evidence for UI regressions.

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
