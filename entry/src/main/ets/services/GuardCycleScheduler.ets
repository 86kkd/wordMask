import workScheduler from '@ohos.resourceschedule.workScheduler';
import { effectiveCycleStartedAt, remainingCycleMs, remainingMinuteText, safeScheduleDelayMs } from './GuardCycleTime';
import { ServiceLogger } from './ServiceLogger';

const BUNDLE_NAME = 'com.linda.wordmask';
const WORK_ABILITY_NAME = 'GuardCycleWorker';
const GUARD_CYCLE_WORK_ID = 610601;

export class GuardCycleScheduler {
  static schedule(periodMinutes: number, cycleStartedAt: number): string {
    GuardCycleScheduler.cancel();

    const now = Date.now();
    const startedAt = effectiveCycleStartedAt(cycleStartedAt, now);
    const delayMs = remainingCycleMs(periodMinutes, startedAt, now);
    const earliestStartTime = safeScheduleDelayMs(delayMs);

    const workInfo: workScheduler.WorkInfo = {
      workId: GUARD_CYCLE_WORK_ID,
      bundleName: BUNDLE_NAME,
      abilityName: WORK_ABILITY_NAME,
      isPersisted: true,
      isRepeat: false,
      networkType: workScheduler.NetworkType.NETWORK_TYPE_ANY,
      earliestStartTime: earliestStartTime,
      parameters: {
        cycleStartedAt: startedAt,
        periodMinutes: periodMinutes
      }
    };
    GuardCycleScheduler.startWorkQuietly(workInfo);
    return remainingMinuteText(earliestStartTime);
  }

  static cancel(): void {
    try {
      workScheduler.stopWork(GuardCycleScheduler.workInfo(), true);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'cancel guard cycle work', error);
    }
  }

  private static workInfo(): workScheduler.WorkInfo {
    return {
      workId: GUARD_CYCLE_WORK_ID,
      bundleName: BUNDLE_NAME,
      abilityName: WORK_ABILITY_NAME,
      isPersisted: true,
      isRepeat: false,
      networkType: workScheduler.NetworkType.NETWORK_TYPE_ANY,
      earliestStartTime: 1000
    };
  }

  private static startWorkQuietly(workInfo: workScheduler.WorkInfo): void {
    try {
      workScheduler.startWork(workInfo);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'start guard cycle work', error);
      try {
        workScheduler.stopWork(GuardCycleScheduler.workInfo(), false);
        workScheduler.startWork(workInfo);
      } catch (retryError) {
        ServiceLogger.warn('WordMaskGuard', 'retry guard cycle work', retryError);
      }
    }
  }

}
