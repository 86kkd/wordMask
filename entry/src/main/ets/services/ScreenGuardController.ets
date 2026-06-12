import common from '@ohos.app.ability.common';
import { appPicker, guardService } from '@kit.ScreenTimeGuardKit';
import { GUARD_STRATEGY_NAME } from '../models/StudyModels';
import { GuardCycleScheduler } from './GuardCycleScheduler';
import { isCycleExpired } from './GuardCycleTime';
import { ServiceLogger } from './ServiceLogger';

const LEGACY_GUARD_STRATEGY_NAME = 'wordmask_entertainment_block';
const MIN_GUARD_PERIOD_MINUTES = 1;
const MAX_GUARD_PERIOD_MINUTES = 180;

export class ScreenGuardController {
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
    const validAppTokens = ScreenGuardController.normalizedAppTokens(appTokens);
    if (validAppTokens.length === 0) {
      return '请先选择要限制的 App';
    }
    const validPeriodMinutes = ScreenGuardController.normalizedPeriodMinutes(periodMinutes);

    if (cycleStartedAt <= 0 || isCycleExpired(validPeriodMinutes, cycleStartedAt)) {
      return await ScreenGuardController.lockNow(validAppTokens, context);
    }

    try {
      GuardCycleScheduler.cancel();
      const strategyKey = ScreenGuardController.usagePeriodKey(validAppTokens, validPeriodMinutes, cycleStartedAt);
      if (ScreenGuardController.ensuredUsagePeriodKey !== strategyKey) {
        await ScreenGuardController.releaseDirectRestriction(validAppTokens);
        await ScreenGuardController.ensureGroupedUsageStrategy(validAppTokens, validPeriodMinutes);
        ScreenGuardController.ensuredUsagePeriodKey = strategyKey;
      }
      const remainingText = GuardCycleScheduler.schedule(validPeriodMinutes, cycleStartedAt);
      return `娱乐额度进行中 · 约 ${remainingText} 后锁定 · 已保护 ${validAppTokens.length} 个 App`;
    } catch (error) {
      return `开启周期失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async restartUsagePeriodStrategy(appTokens: string[], periodMinutes: number, cycleStartedAt: number, context?: common.UIAbilityContext): Promise<string> {
    const validAppTokens = ScreenGuardController.normalizedAppTokens(appTokens);
    if (validAppTokens.length === 0) {
      return '请先选择要限制的 App';
    }
    const validPeriodMinutes = ScreenGuardController.normalizedPeriodMinutes(periodMinutes);

    try {
      ScreenGuardController.clearUsagePeriodCache();
      GuardCycleScheduler.cancel();
      await ScreenGuardController.releaseDirectRestriction(validAppTokens);
      await ScreenGuardController.resetGroupedUsageStrategy(validAppTokens, validPeriodMinutes);
      const strategyKey = ScreenGuardController.usagePeriodKey(validAppTokens, validPeriodMinutes, cycleStartedAt);
      ScreenGuardController.ensuredUsagePeriodKey = strategyKey;
      const remainingText = GuardCycleScheduler.schedule(validPeriodMinutes, cycleStartedAt);
      return `下一娱乐周期已开启 · 约 ${remainingText} 后锁定 · 已保护 ${validAppTokens.length} 个 App`;
    } catch (error) {
      return `开启下一周期失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  static async stopGuardStrategy(appTokens: string[] = [], context?: common.UIAbilityContext): Promise<string> {
    try {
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
    const validAppTokens = ScreenGuardController.normalizedAppTokens(appTokens);
    if (validAppTokens.length === 0) {
      return '请先选择要限制的 App';
    }

    try {
      ScreenGuardController.clearUsagePeriodCache();
      GuardCycleScheduler.cancel();
      try {
        await ScreenGuardController.removeWordMaskStrategies();
      } catch (error) {
        ServiceLogger.warn('WordMaskGuard', 'remove strategies before lock', error);
      }
      await guardService.setAppsRestriction({
        appTokens: validAppTokens
      }, guardService.RestrictionType.BLOCKLIST_TYPE);
      return `娱乐周期已结束 · 需要背词解锁 · 已保护 ${validAppTokens.length} 个 App`;
    } catch (error) {
      return `锁定失败：${ScreenGuardController.errorText(error)}`;
    }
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
    return name === GUARD_STRATEGY_NAME ||
      name.indexOf(`${GUARD_STRATEGY_NAME}_`) === 0 ||
      name === LEGACY_GUARD_STRATEGY_NAME ||
      name.indexOf(`${LEGACY_GUARD_STRATEGY_NAME}_`) === 0;
  }

  private static async ensureGroupedUsageStrategy(appTokens: string[], periodMinutes: number): Promise<void> {
    const existingStrategy = await ScreenGuardController.queryWordMaskStrategy();
    if (existingStrategy !== undefined && ScreenGuardController.sameGroupedUsageStrategy(existingStrategy, appTokens, periodMinutes)) {
      await ScreenGuardController.startStrategyQuietly(existingStrategy.name);
      return;
    }

    await ScreenGuardController.resetGroupedUsageStrategy(appTokens, periodMinutes);
  }

  private static async resetGroupedUsageStrategy(appTokens: string[], periodMinutes: number): Promise<void> {
    await ScreenGuardController.removeWordMaskStrategies();
    const strategy = ScreenGuardController.groupedUsageStrategy(appTokens, periodMinutes);
    try {
      await guardService.addGuardStrategy(strategy);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'add grouped usage guard strategy', error);
      throw new Error(ScreenGuardController.errorText(error));
    }
    await ScreenGuardController.startStrategyQuietly(strategy.name);
  }

  private static groupedUsageStrategy(appTokens: string[], periodMinutes: number): guardService.GuardStrategy {
    const validAppTokens = ScreenGuardController.normalizedAppTokens(appTokens);
    const validPeriodMinutes = ScreenGuardController.normalizedPeriodMinutes(periodMinutes);
    return {
      name: GUARD_STRATEGY_NAME,
      timeStrategy: {
        type: guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE,
        totalDuration: validPeriodMinutes
      },
      appInfo: {
        appTokens: validAppTokens
      },
      appRestrictionType: guardService.RestrictionType.TRUSTLIST_TYPE
    };
  }

  private static normalizedAppTokens(appTokens: string[]): string[] {
    const tokens: string[] = [];
    for (let index = 0; index < appTokens.length; index++) {
      const token = appTokens[index];
      if (token.length > 0 && tokens.indexOf(token) < 0) {
        tokens.push(token);
      }
    }
    return tokens;
  }

  private static normalizedPeriodMinutes(periodMinutes: number): number {
    if (periodMinutes !== periodMinutes) {
      return MIN_GUARD_PERIOD_MINUTES;
    }
    if (periodMinutes < MIN_GUARD_PERIOD_MINUTES) {
      return MIN_GUARD_PERIOD_MINUTES;
    }
    if (periodMinutes > MAX_GUARD_PERIOD_MINUTES) {
      return MAX_GUARD_PERIOD_MINUTES;
    }
    return Math.floor(periodMinutes);
  }

  private static async startStrategyQuietly(strategyName: string): Promise<void> {
    try {
      await guardService.startGuardStrategy(strategyName);
    } catch (error) {
      if (ScreenGuardController.isStrategyAlreadyExecuting(error)) {
        return;
      }
      ServiceLogger.warn('WordMaskGuard', `start guard strategy ${strategyName}`, error);
      throw new Error(ScreenGuardController.errorText(error));
    }
  }

  private static usagePeriodKey(appTokens: string[], periodMinutes: number, cycleStartedAt: number): string {
    return `${Math.floor(cycleStartedAt)}|${periodMinutes}|${appTokens.slice().sort().join('|')}`;
  }

  private static clearUsagePeriodCache(): void {
    ScreenGuardController.ensuredUsagePeriodKey = '';
  }

  private static isStrategyAlreadyExecuting(error: Object): boolean {
    if (error && typeof error === 'object') {
      const code = (error as Record<string, Object>)['code'];
      return code === 1019000007;
    }
    return false;
  }

  private static async queryWordMaskStrategy(): Promise<guardService.GuardStrategy | undefined> {
    let strategies: guardService.GuardStrategy[] = [];
    try {
      strategies = await guardService.queryGuardStrategies();
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'query guard strategies', error);
      return undefined;
    }

    for (let index = 0; index < strategies.length; index++) {
      if (ScreenGuardController.isWordMaskStrategyName(strategies[index].name)) {
        return strategies[index];
      }
    }
    return undefined;
  }

  private static sameGroupedUsageStrategy(strategy: guardService.GuardStrategy, appTokens: string[], periodMinutes: number): boolean {
    return strategy.name === GUARD_STRATEGY_NAME &&
      strategy.timeStrategy.type === guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE &&
      strategy.timeStrategy.totalDuration === periodMinutes &&
      ScreenGuardController.sameTokens(strategy.appInfo.appTokens, appTokens);
  }

  private static sameTokens(left: string[], right: string[]): boolean {
    if (left.length !== right.length) {
      return false;
    }
    const sortedLeft = left.slice().sort();
    const sortedRight = right.slice().sort();
    for (let index = 0; index < sortedLeft.length; index++) {
      if (sortedLeft[index] !== sortedRight[index]) {
        return false;
      }
    }
    return true;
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
