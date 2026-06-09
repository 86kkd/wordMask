import { GuardSettingsContent } from '../components/GuardSettingsContent';
import { EMPTY_STATE, EntertainmentTarget, StudyState } from '../models/StudyModels';
import { PageRuntime } from '../services/PageRuntime';
import { ScreenGuardController } from '../services/ScreenGuardController';
import { StudyStore } from '../services/StudyStore';
import { clampNumber, patchStudyState } from '../services/StudyStatePatcher';

@Entry
@Component
struct GuardSettingsPage {
  @State private state: StudyState = EMPTY_STATE;
  @State private loaded: boolean = false;
  @State private guardStatus: string = '系统防沉迷未检查';
  @State private lockStatus: string = '抖音和 Bilibili 默认上锁';
  @State private guardBusy: boolean = false;

  private studyStore: StudyStore = new StudyStore();

  aboutToAppear(): void {
    this.loadState();
  }

  private async loadState(): Promise<void> {
    try {
      const context = PageRuntime.context(this);
      this.state = await this.studyStore.load(context);
      this.guardStatus = await ScreenGuardController.refreshStatus(this.state.guardedAppTokens.length);
    } catch (error) {
      this.guardStatus = `加载失败：${ScreenGuardController.errorText(error)}`;
    } finally {
      this.loaded = true;
    }
  }

  private async saveState(nextState: StudyState): Promise<void> {
    this.state = nextState;
    await this.studyStore.save(nextState);
  }

  private isTargetLocked(target: EntertainmentTarget): boolean {
    return this.state.lockedTargetIds.indexOf(target.id) >= 0;
  }

  private async toggleTargetLock(target: EntertainmentTarget): Promise<void> {
    const locked = this.isTargetLocked(target);
    await this.saveState(patchStudyState(this.state, {
      lockedTargetIds: locked ? this.state.lockedTargetIds.filter((id: string) => id !== target.id) : this.state.lockedTargetIds.concat([target.id]),
      selectedTargetId: target.id
    }));
    this.lockStatus = locked ? `${target.name} 已解锁` : `${target.name} 已上锁`;
  }

  private async changeEntertainmentPeriod(delta: number): Promise<void> {
    const nextValue = this.state.entertainmentPeriodMinutes + delta;
    const minutes = clampNumber(nextValue, 1, 180);
    const cycleStartedAt = this.state.guardEnabled && this.state.guardedAppTokens.length > 0 ? Date.now() : this.state.guardCycleStartedAt;
    await this.saveState(patchStudyState(this.state, {
      entertainmentPeriodMinutes: minutes,
      guardCycleStartedAt: cycleStartedAt
    }));
    if (this.state.guardEnabled && this.state.guardedAppTokens.length > 0) {
      try {
        const context = PageRuntime.context(this);
        this.guardStatus = await ScreenGuardController.restartUsagePeriodStrategy(this.state.guardedAppTokens, this.state.entertainmentPeriodMinutes, cycleStartedAt, context);
      } catch (error) {
        this.guardStatus = `更新周期失败：${ScreenGuardController.errorText(error)}`;
      }
    }
  }

  private async changeWordsPerPeriod(delta: number): Promise<void> {
    const nextValue = this.state.wordsPerPeriod + delta;
    const count = clampNumber(nextValue, 1, 20);
    await this.saveState(patchStudyState(this.state, {
      wordsPerPeriod: count
    }));
  }

  private async requestGuardAuth(): Promise<void> {
    if (this.guardBusy) {
      return;
    }

    this.guardBusy = true;
    try {
      const context = PageRuntime.context(this);
      this.guardStatus = await ScreenGuardController.requestAuth(context, this.state.guardedAppTokens.length);
    } catch (error) {
      this.guardStatus = `授权失败：${ScreenGuardController.errorText(error)}`;
    }
    finally {
      this.guardBusy = false;
    }
  }

  private async chooseGuardApps(): Promise<void> {
    if (this.guardBusy) {
      return;
    }

    this.guardBusy = true;
    try {
      const context = PageRuntime.context(this);
      const tokens = await ScreenGuardController.chooseApps(context, this.state.guardedAppTokens);
      const cycleStartedAt = this.state.guardEnabled ? Date.now() : this.state.guardCycleStartedAt;
      if (this.state.guardEnabled && this.state.guardedAppTokens.length > 0) {
        await ScreenGuardController.stopGuardStrategyQuietly(this.state.guardedAppTokens, context);
      }
      await this.saveState(patchStudyState(this.state, {
        guardedAppTokens: tokens,
        guardCycleStartedAt: cycleStartedAt
      }));
      this.guardStatus = `已选择 ${tokens.length} 个 App`;
      this.guardStatus = await ScreenGuardController.restartUsagePeriodStrategy(tokens, this.state.entertainmentPeriodMinutes, cycleStartedAt, context);
    } catch (error) {
      this.guardStatus = `选择失败：${ScreenGuardController.errorText(error)}`;
    }
    finally {
      this.guardBusy = false;
    }
  }

  private async startGuardStrategy(): Promise<void> {
    if (this.guardBusy) {
      return;
    }

    this.guardBusy = true;
    try {
      const context = PageRuntime.context(this);
      const cycleStartedAt = Date.now();
      this.guardStatus = await ScreenGuardController.restartUsagePeriodStrategy(this.state.guardedAppTokens, this.state.entertainmentPeriodMinutes, cycleStartedAt, context);
      if (this.guardStatus.indexOf('失败') < 0 && this.guardStatus.indexOf('请先选择') < 0) {
        await this.saveState(patchStudyState(this.state, {
          guardEnabled: true,
          guardCycleStartedAt: cycleStartedAt
        }));
      }
    } catch (error) {
      this.guardStatus = `开启限制失败：${ScreenGuardController.errorText(error)}`;
    }
    finally {
      this.guardBusy = false;
    }
  }

  private async stopGuardStrategy(): Promise<void> {
    if (this.guardBusy) {
      return;
    }

    this.guardBusy = true;
    try {
      const context = PageRuntime.context(this);
      this.guardStatus = await ScreenGuardController.stopGuardStrategy(this.state.guardedAppTokens, context);
      await this.saveState(patchStudyState(this.state, {
        guardEnabled: false
      }));
    } catch (error) {
      this.guardStatus = `关闭限制失败：${ScreenGuardController.errorText(error)}`;
    }
    finally {
      this.guardBusy = false;
    }
  }

  private backHome(): void {
    PageRuntime.back(this);
  }

  private openRandomMaskStudy(): void {
    PageRuntime.pushRandomMask(this);
  }

  build() {
    Column() {
      if (!this.loaded) {
        Text('加载中')
          .fontSize(18)
          .fontColor('#4D4A43')
      } else {
        this.Content()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 20, right: 20, top: 28, bottom: 24 })
    .backgroundColor('#F7F5EF')
  }

  @Builder
  Content() {
    GuardSettingsContent({
      state: this.state,
      guardStatus: this.guardStatus,
      lockStatus: this.lockStatus,
      guardBusy: this.guardBusy,
      onBack: (): void => {
        this.backHome();
      },
      onRequestGuardAuth: (): void => {
        this.requestGuardAuth();
      },
      onChooseGuardApps: (): void => {
        this.chooseGuardApps();
      },
      onStartGuardStrategy: (): void => {
        this.startGuardStrategy();
      },
      onStopGuardStrategy: (): void => {
        this.stopGuardStrategy();
      },
      onChangeEntertainmentPeriod: (delta: number): void => {
        this.changeEntertainmentPeriod(delta);
      },
      onChangeWordsPerPeriod: (delta: number): void => {
        this.changeWordsPerPeriod(delta);
      },
      onOpenRandomMaskStudy: (): void => {
        this.openRandomMaskStudy();
      },
      onToggleTargetLock: (target: EntertainmentTarget): void => {
        this.toggleTargetLock(target);
      }
    })
  }
}
