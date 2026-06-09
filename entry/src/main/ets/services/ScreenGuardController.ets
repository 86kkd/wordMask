import common from '@ohos.app.ability.common';
import { appPicker, guardService } from '@kit.ScreenTimeGuardKit';
import { GUARD_STRATEGY_NAME } from '../models/StudyModels';
import { GuardCycleScheduler } from './GuardCycleScheduler';
import {
  cycleDurationMs,
  cycleDeadline,
  effectiveCycleStartedAt,
  remainingCycleMs,
  remainingMinuteText,
  safeScheduleDelayMs
} from './GuardCycleTime';
import { ServiceLogger } from './ServiceLogger';

export class ScreenGuardController {
  private static lockTimer: number = -1;
  private static runtimeRelockKey: string = '';
  private static ensuredUsagePeriodKey: string = '';

  static async hasAuth(): Promise<boolean> {
    try {
      return await guardService.getUserAuthStatus() === guardService.AuthStatus.AUTH_GRANTED;
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'get screen guard auth status', error);
      return false;
    }
  }

  static async refreshStatus(selectedCount: number): Promise<string> {
    try {
      const status = await guardService.getUserAuthStatus();
      return `系统防沉迷：${ScreenGuardController.authStatusText(status)} · 已选择 ${selectedCount} 个 App`;
    } catch (error) {
      return `系统防沉迷不可用：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async requestAuth(context: common.UIAbilityContext, selectedCount: number): Promise<string> {
    try {
      await guardService.requestUserAuth(context);
      return await ScreenGuardController.refreshStatus(selectedCount);
    } catch (error) {
      return `授权失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async chooseApps(context: common.UIAbilityContext, currentTokens: string[]): Promise<string[]> {
    try {
      return await appPicker.startAppPicker(context, {
        appTokens: currentTokens
      });
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'choose guarded apps', error);
      return currentTokens;
    }
  }

  static async startGuardStrategy(appTokens: string[], context?: common.UIAbilityContext): Promise<string> {
    return await ScreenGuardController.lockNow(appTokens, context);
  }

  static async ensureUsagePeriodStrategy(appTokens: string[], periodMinutes: number, cycleStartedAt: number, context?: common.UIAbilityContext): Promise<string> {
    if (appTokens.length === 0) {
      return '请先选择要限制的 App';
    }

    try {
      const now = Date.now();
      const startedAt = effectiveCycleStartedAt(cycleStartedAt, now);
      const remainingMs = remainingCycleMs(periodMinutes, startedAt, now);
      if (remainingMs <= 0) {
        return await ScreenGuardController.lockNow(appTokens, context);
      }

      const strategyKey = ScreenGuardController.usagePeriodKey(appTokens, periodMinutes, startedAt);
      if (ScreenGuardController.ensuredUsagePeriodKey !== strategyKey) {
        await ScreenGuardController.releaseNow(appTokens);
        await ScreenGuardController.startDeadlineStrategyQuietly(appTokens, periodMinutes, startedAt);
        GuardCycleScheduler.schedule(periodMinutes, startedAt);
        ScreenGuardController.ensuredUsagePeriodKey = strategyKey;
      }
      const remainingText = remainingMinuteText(remainingMs);
      const runtimeStatus = await ScreenGuardController.startRuntimeRelock(context, appTokens, remainingMs, strategyKey);
      return `娱乐周期进行中 · ${remainingText}后锁定 · 已保护 ${appTokens.length} 个 App${runtimeStatus}`;
    } catch (error) {
      return `开启周期失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async restartUsagePeriodStrategy(appTokens: string[], periodMinutes: number, cycleStartedAt: number, context?: common.UIAbilityContext): Promise<string> {
    if (appTokens.length === 0) {
      return '请先选择要限制的 App';
    }

    try {
      ScreenGuardController.clearUsagePeriodCache();
      await ScreenGuardController.releaseNow(appTokens);
      await ScreenGuardController.startDeadlineStrategyQuietly(appTokens, periodMinutes, cycleStartedAt);
      const remainingText = GuardCycleScheduler.schedule(periodMinutes, cycleStartedAt);
      const strategyKey = ScreenGuardController.usagePeriodKey(appTokens, periodMinutes, cycleStartedAt);
      ScreenGuardController.ensuredUsagePeriodKey = strategyKey;
      const runtimeStatus = await ScreenGuardController.startRuntimeRelock(context, appTokens, cycleDurationMs(periodMinutes), strategyKey);
      return `下一娱乐周期已开启 · ${remainingText}后再次锁定${runtimeStatus}`;
    } catch (error) {
      return `开启下一周期失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async stopGuardStrategy(appTokens: string[] = [], context?: common.UIAbilityContext): Promise<string> {
    try {
      await ScreenGuardController.cancelRuntimeRelock(context);
      ScreenGuardController.clearUsagePeriodCache();
      GuardCycleScheduler.cancel();
      if (appTokens.length > 0) {
        await ScreenGuardController.releaseNow(appTokens);
      } else {
        await ScreenGuardController.removeWordMaskStrategies();
      }
      return '限制已临时关闭';
    } catch (error) {
      return `关闭限制失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async stopGuardStrategyQuietly(appTokens: string[], context?: common.UIAbilityContext): Promise<void> {
    if (appTokens.length === 0) {
      return;
    }

    try {
      await ScreenGuardController.cancelRuntimeRelock(context);
      ScreenGuardController.clearUsagePeriodCache();
      GuardCycleScheduler.cancel();
      await ScreenGuardController.releaseNow(appTokens);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'stop guard strategy quietly', error);
    }
  }

  static async enforceIfNeeded(isLocked: boolean, appTokens: string[]): Promise<string | undefined> {
    if (isLocked && appTokens.length > 0) {
      return await ScreenGuardController.lockNow(appTokens);
    }
    return undefined;
  }

  static async enforceUsagePeriodIfNeeded(enabled: boolean, appTokens: string[], periodMinutes: number, cycleStartedAt: number, context?: common.UIAbilityContext): Promise<string | undefined> {
    if (enabled && appTokens.length > 0) {
      return await ScreenGuardController.ensureUsagePeriodStrategy(appTokens, periodMinutes, cycleStartedAt, context);
    }
    return undefined;
  }

  static async lockNow(appTokens: string[], context?: common.UIAbilityContext): Promise<string> {
    if (appTokens.length === 0) {
      return '请先选择要限制的 App';
    }

    try {
      await ScreenGuardController.cancelRuntimeRelock(context);
      ScreenGuardController.clearUsagePeriodCache();
      GuardCycleScheduler.cancel();
      try {
        await ScreenGuardController.removeWordMaskStrategies();
      } catch (error) {
        ServiceLogger.warn('WordMaskGuard', 'remove strategies before lock', error);
      }
      await guardService.setAppsRestriction({
        appTokens: appTokens
      }, guardService.RestrictionType.BLOCKLIST_TYPE);
      return `娱乐周期已结束 · 需要背词解锁 · 已保护 ${appTokens.length} 个 App`;
    } catch (error) {
      return `锁定失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  private static async startRuntimeRelock(_context: common.UIAbilityContext | undefined, appTokens: string[], delayMs: number, strategyKey: string): Promise<string> {
    if (ScreenGuardController.lockTimer >= 0 && ScreenGuardController.runtimeRelockKey === strategyKey) {
      return '';
    }

    await ScreenGuardController.cancelRuntimeRelock();
    const safeDelayMs = safeScheduleDelayMs(delayMs);
    ScreenGuardController.lockTimer = setTimeout(() => {
      ScreenGuardController.lockNow(appTokens);
    }, safeDelayMs);
    ScreenGuardController.runtimeRelockKey = strategyKey;
    return '';
  }

  private static async cancelRuntimeRelock(_context?: common.UIAbilityContext): Promise<void> {
    if (ScreenGuardController.lockTimer >= 0) {
      clearTimeout(ScreenGuardController.lockTimer);
      ScreenGuardController.lockTimer = -1;
    }
    ScreenGuardController.runtimeRelockKey = '';
  }

  static errorText(error: Object): string {
    if (error && typeof error === 'object') {
      const record = error as Record<string, Object>;
      const code = record['code'];
      const message = record['message'];
      if (code !== undefined && message !== undefined) {
        return `${code} ${message}`;
      }
      if (message !== undefined) {
        return `${message}`;
      }
    }
    return '未知错误';
  }

  private static async releaseNow(appTokens: string[]): Promise<void> {
    ScreenGuardController.clearUsagePeriodCache();
    await ScreenGuardController.releaseDirectRestriction(appTokens);
    try {
      await ScreenGuardController.removeWordMaskStrategies();
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'remove strategies after release', error);
    }
  }

  private static async releaseDirectRestriction(appTokens: string[]): Promise<void> {
    try {
      await guardService.releaseAppsRestriction({
        appTokens: appTokens
      }, guardService.RestrictionType.BLOCKLIST_TYPE);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'release direct restriction', error);
    }
  }

  private static authStatusText(status: guardService.AuthStatus): string {
    if (status === guardService.AuthStatus.AUTH_GRANTED) {
      return '已授权';
    }
    if (status === guardService.AuthStatus.AUTH_DENIED) {
      return '未授权';
    }
    return '待授权';
  }

  private static isWordMaskStrategyName(name: string): boolean {
    return name === GUARD_STRATEGY_NAME || name.indexOf(`${GUARD_STRATEGY_NAME}_`) === 0;
  }

  private static async startDeadlineStrategyQuietly(appTokens: string[], periodMinutes: number, cycleStartedAt: number): Promise<void> {
    try {
      const deadline = new Date(cycleDeadline(periodMinutes, cycleStartedAt));
      const timeStrategy: guardService.TimeStrategy = {
        type: guardService.TimeStrategyType.START_END_TIME_TYPE,
        startTime: ScreenGuardController.formatTime(deadline),
        endTime: '23:59',
        repeat: [1, 2, 3, 4, 5, 6, 7]
      };
      const strategy: guardService.GuardStrategy = {
        name: ScreenGuardController.strategyName(cycleStartedAt),
        timeStrategy: timeStrategy,
        appInfo: {
          appTokens: appTokens
        },
        appRestrictionType: guardService.RestrictionType.BLOCKLIST_TYPE
      };
      await guardService.addGuardStrategy(strategy);
      await guardService.startGuardStrategy(strategy.name);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'start deadline guard strategy', error);
    }
  }

  private static usagePeriodKey(appTokens: string[], periodMinutes: number, cycleStartedAt: number): string {
    return `${Math.floor(cycleStartedAt)}|${periodMinutes}|${appTokens.slice().sort().join('|')}`;
  }

  private static clearUsagePeriodCache(): void {
    ScreenGuardController.ensuredUsagePeriodKey = '';
  }

  private static strategyName(cycleStartedAt: number): string {
    const startedAt = cycleStartedAt > 0 ? Math.floor(cycleStartedAt) : Date.now();
    return `${GUARD_STRATEGY_NAME}_${startedAt}`;
  }

  private static formatTime(date: Date): string {
    const hours = date.getHours();
    const minutes = date.getMinutes();
    const hourText = hours < 10 ? `0${hours}` : `${hours}`;
    const minuteText = minutes < 10 ? `0${minutes}` : `${minutes}`;
    return `${hourText}:${minuteText}`;
  }

  private static async removeWordMaskStrategies(): Promise<void> {
    let strategies: guardService.GuardStrategy[] = [];
    try {
      strategies = await guardService.queryGuardStrategies();
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'query guard strategies', error);
      return;
    }

    for (let index = 0; index < strategies.length; index++) {
      const name = strategies[index].name;
      if (ScreenGuardController.isWordMaskStrategyName(name)) {
        try {
          await guardService.stopGuardStrategy(name);
        } catch (error) {
          ServiceLogger.warn('WordMaskGuard', `stop guard strategy ${name}`, error);
        }
        try {
          await guardService.removeGuardStrategy(name);
        } catch (error) {
          ServiceLogger.warn('WordMaskGuard', `remove guard strategy ${name}`, error);
        }
      }
    }
  }
}
