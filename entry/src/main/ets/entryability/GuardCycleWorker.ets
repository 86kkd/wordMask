import common from '@ohos.app.ability.common';
import WorkSchedulerExtensionAbility from '@ohos.WorkSchedulerExtensionAbility';
import workScheduler from '@ohos.resourceschedule.workScheduler';
import { guardService } from '@kit.ScreenTimeGuardKit';
import { StudyState } from '../models/StudyModels';
import { StudyStore } from '../services/StudyStore';
import { GuardCycleScheduler } from '../services/GuardCycleScheduler';
import { cycleDeadline, effectiveCycleStartedAt } from '../services/GuardCycleTime';
import { ServiceLogger } from '../services/ServiceLogger';

export default class GuardCycleWorker extends WorkSchedulerExtensionAbility {
  onWorkStart(workInfo: workScheduler.WorkInfo): void {
    this.lockIfCycleExpired().catch((error: Object) => {
      ServiceLogger.warn('WordMaskGuard', 'handle guard cycle work', error);
    });
  }

  onWorkStop(workInfo: workScheduler.WorkInfo): void {
  }

  private async lockIfCycleExpired(): Promise<void> {
    const store = new StudyStore();
    const state = await store.load(this.context as common.Context);
    if (!state.guardEnabled || state.guardedAppTokens.length === 0) {
      return;
    }

    const now = Date.now();
    const startedAt = effectiveCycleStartedAt(state.guardCycleStartedAt, now);
    const deadline = cycleDeadline(state.entertainmentPeriodMinutes, startedAt, now);
    if (now + 1000 < deadline) {
      GuardCycleScheduler.schedule(state.entertainmentPeriodMinutes, startedAt);
      return;
    }

    await GuardCycleWorker.lockApps(state);
  }

  private static async lockApps(state: StudyState): Promise<void> {
    try {
      await guardService.setAppsRestriction({
        appTokens: state.guardedAppTokens
      }, guardService.RestrictionType.BLOCKLIST_TYPE);
    } catch (error) {
      ServiceLogger.warn('WordMaskGuard', 'lock apps from worker', error);
    }
  }
}
