# WordMask ACL 权限申请材料

## 申请目标

- 应用名称：WordMask
- Bundle Name：com.linda.wordmask
- 应用版本：1.0.0
- HarmonyOS SDK：6.1
- 申请权限：ohos.permission.MANAGE_SCREEN_TIME_GUARD
- 对应用途：Screen Time Guard Kit / 屏幕时间守护 / 防沉迷应用限制

## AGC 提交流程

1. 打开 AppGallery Connect 控制台：
   https://developer.huawei.com/consumer/cn/service/josp/agc/index.html

2. 登录并完成开发者实名认证。

3. 创建或进入项目，创建 HarmonyOS 应用，包名填写：
   com.linda.wordmask

4. 进入对应应用的项目设置或开放能力管理，找到：
   ACL 权限申请 / 受限权限申请 / 管理华为开放能力

5. 申请权限时填写：
   ohos.permission.MANAGE_SCREEN_TIME_GUARD

6. 如果页面要求选择 Kit 或能力类型，选择：
   Screen Time Guard Kit

7. 提交后重新下载 Profile / p7b，并在 DevEco Studio 签名配置里替换旧 Profile。

## 申请理由

WordMask 是一款个人防沉迷与学习自律工具。用户主动选择需要限制的娱乐类应用，例如短视频、视频社区和游戏应用。当用户尝试打开被限制的应用时，WordMask 会先要求用户完成指定数量的英语单词复习任务，完成后才允许继续打开目标应用。

该权限仅用于实现用户主动配置的屏幕时间守护和应用启动前学习任务，不用于静默限制系统应用，不用于远程控制设备，不用于商业化监控，不采集或上传用户的应用使用明细。

## 功能场景说明

1. 用户在 WordMask 中进入“选择限制 App”。
2. 用户主动选择需要限制的娱乐类应用。
3. WordMask 通过 Screen Time Guard Kit 为这些应用创建限制策略。
4. 当用户未完成当日学习任务时，被限制应用无法直接打开。
5. 用户完成 3 张单词卡片后，WordMask 临时关闭对应限制并允许继续打开目标应用。
6. 用户可在 WordMask 内随时调整限制应用列表或临时关闭限制。

## 权限使用边界

- 只限制用户主动选择的应用。
- 不限制电话、短信、设置、支付、相机、系统安全相关应用。
- 不采集联系人、短信、位置、相册等隐私数据。
- 不上传应用使用记录。
- 不做后台静默控制。
- 用户可以在应用内关闭或修改限制策略。

## 审核补充说明

本应用用于个人自我管理、学生学习自律和家庭防沉迷场景。核心目标是减少娱乐应用过度使用，并以英语单词复习作为打开娱乐应用前的正向学习任务。

若审核需要演示材料，可说明当前 Demo 已实现：

- 多应用锁定列表。
- 打开锁定应用前先展示背单词页面。
- 完成指定单词卡数量后显示继续打开娱乐应用按钮。
- 使用 ScreenTimeGuardKit 作为系统级限制方案。

## 邮件模板

收件人可根据 AGC 页面提示填写；如果页面要求邮件沟通，可使用以下模板。

主题：申请 ACL 权限 ohos.permission.MANAGE_SCREEN_TIME_GUARD - WordMask

正文：

您好，

我正在开发 HarmonyOS 应用 WordMask，Bundle Name 为 com.linda.wordmask，应用场景为个人防沉迷与学习自律。

应用需要使用 Screen Time Guard Kit 对用户主动选择的娱乐类应用进行限制。当用户打开受限应用前，WordMask 会要求用户完成指定数量的英语单词复习任务，完成后再允许继续打开目标应用。

本应用申请以下 ACL 权限：

ohos.permission.MANAGE_SCREEN_TIME_GUARD

权限用途：

1. 获取用户授权状态。
2. 让用户选择需要限制的应用。
3. 创建、启动、停止用户主动配置的屏幕时间守护策略。
4. 在用户完成学习任务后临时放行目标应用。

隐私与安全承诺：

1. 不采集或上传用户应用使用明细。
2. 不限制电话、短信、设置、支付、相机等关键系统应用。
3. 不做后台静默控制。
4. 用户可在应用内随时修改或关闭限制。

请协助审核并开通该 ACL 权限。

谢谢。

