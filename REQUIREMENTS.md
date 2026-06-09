# WordMask Product Requirement

Core goal:

- One anti-addiction app manages multiple target apps.
- The user can select apps to lock, such as Douyin, Bilibili, games, and other entertainment apps.
- When a locked app is opened, the user should be redirected to WordMask first.
- WordMask requires vocabulary review before the locked app can continue opening.
- This must be implemented as one maintainable project, not one project per target app.

Implementation boundary:

- A normal HarmonyOS third-party app cannot intercept launches of other apps by itself.
- True "tap locked app -> redirect to WordMask" requires a system-supported control path such as ScreenTimeGuardKit authorization, enterprise/MDM policy, or an officially granted permission.
- The app should still keep the selectable-app lock model so the system-level enforcement can be plugged in once available.

Engineering rules:

- When a system API appears unavailable or behaves unexpectedly, first identify the concrete runtime reason before changing implementation.
- Do not add wrappers, fallback branches, permissions, or UI state as guesswork. Capture the failing API, parameters, error code, device capability, and permission state first.
- Avoid piling unrelated code into the project. Every change must directly explain which user-visible problem it solves.
- For TTS specifically, verify available voices, online/offline mode, required permissions, and runtime callbacks/logs before changing the speech implementation.
- Never hard-code API keys, signing passwords, tokens, or private credentials in ArkTS source files, resources, build profiles, screenshots, logs, or documentation. Use ignored local files such as `.env.local` for development, and use a backend proxy or user-entered local storage for any mobile runtime secret.
