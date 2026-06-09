# WordMask

HarmonyOS ArkTS/Stage vocabulary app with a generic entertainment-style launcher name and icon.

## Open in DevEco Studio

1. Install DevEco Studio for Windows and the HarmonyOS SDK.
2. Open this folder: `C:\Users\linda\source\WordMask`.
3. Let DevEco Studio sync project dependencies and SDK settings.
4. Run the `entry` module on a HarmonyOS 6.1 device or emulator.

## Local build notes

- DevEco Studio 6.1.1 command line tools are expected at `C:\Users\linda\Downloads\commandline-tools-windows-x64-6.1.1.280\command-line-tools`.
- This project includes HarmonyOS npm registry config in `.npmrc`.
- `build-profile.json5` is a local signing file and is intentionally ignored. Use `build-profile.example.json5` as the shareable template, then fill local signing material in DevEco Studio.
- The verified command-line build on this Windows machine uses DevEco Studio's Node, Hvigor, JBR, and the extracted SDK:

```powershell
$env:DEVECO_SDK_HOME='C:\Users\linda\Downloads\commandline-tools-windows-x64-6.1.1.280\command-line-tools\sdk'
$env:HOS_SDK_HOME=$env:DEVECO_SDK_HOME
$env:OHOS_SDK_HOME=$env:DEVECO_SDK_HOME
$env:Path='C:\Program Files\Huawei\DevEco Studio\jbr\bin;' + $env:Path
& 'C:\Program Files\Huawei\DevEco Studio\tools\node\node.exe' 'C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js' --mode module -p product=default assembleHap --analyze=normal --parallel --incremental --no-daemon
```

- Current `local.properties` points SDK lookup to the extracted HarmonyOS 6.1.1 SDK.

## Project standards

- Repository conventions are documented in `docs/project-standards.md`.
- Commit message rules are documented in `docs/commit-convention.md`.

## Notes

- The launcher label is `每日推荐`.
- The icon is custom and does not use real Bilibili or Douyin trademarks.
- A normal third-party HarmonyOS app cannot hide or manage other installed apps. Use system settings for hiding or locking real entertainment apps.
