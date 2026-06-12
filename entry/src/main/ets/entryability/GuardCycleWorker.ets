import common from '@ohos.app.ability.common';
import WorkSchedulerExtensionAbility from '@ohos.WorkSchedulerExtensionAbility';
import workScheduler from '@ohos.resourceschedule.workScheduler';
import { StudyStore } from '../services/StudyStore';
import { ScreenGuardController } from '../services/ScreenGuardController';
import { ServiceLogger } from '../services/ServiceLogger';
import { patchStudyState } from '../services/StudyStatePatcher';

export default class GuardCycleWorker extends WorkSchedulerExtensionAbility {
  onWorkStart(workInfo: workScheduler.WorkInfo): void {
    this.ensureUsageStrategy().catch((error: Object) => {
      ServiceLogger.warn('WordMaskGuard', 'handle guard cycle work', error);
    });
  }

  onWorkStop(workInfo: workScheduler.WorkInfo): void {
  }

  private async ensureUsageStrategy(): Promise<void> {
    const store = new StudyStore();
    const state = await store.load(this.context as common.Context);
    if (!state.guardEnabled || state.guardedAppTokens.length === 0) {
      return;
    }

    const status = await ScreenGuardController.lockNow(state.guardedAppTokens);
    await store.save(patchStudyState(state, {
      guardCycleStartedAt: 0
    }));
    ServiceLogger.info('WordMaskGuard', `guard cycle expired: ${status}`);
  }
}
