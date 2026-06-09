import { IndexGuardSlide } from '../components/IndexGuardSlide';
import { IndexMasterySlide } from '../components/IndexMasterySlide';
import { IndexStudySlide } from '../components/IndexStudySlide';
import {
  EMPTY_STATE,
  EntertainmentTarget,
  REQUIRED_CARDS,
  SpeechVoice,
  StudyState,
  uniqueAppend,
  uniqueAppendMany,
  withoutNumber,
  WordItem
} from '../models/StudyModels';
import { isCycleExpired } from '../services/GuardCycleTime';
import { PageRuntime } from '../services/PageRuntime';
import { ScreenGuardController } from '../services/ScreenGuardController';
import { SpeechService } from '../services/SpeechService';
import { normalizeStudyPageIndex, wordIdsOnPage } from '../services/StudyPager';
import { StudyStore } from '../services/StudyStore';
import { clampNumber, patchStudyState } from '../services/StudyStatePatcher';

@Entry
@Component
struct Index {
  @State private state: StudyState = EMPTY_STATE;
  @State private loaded: boolean = false;
  @State private guardStatus: string = '系统防沉迷未检查';
  @State private activePage: number = 0;
  @State private guardBusy: boolean = false;
  @State private guardEnabled: boolean = false;
  @State private speechVoiceOptions: SpeechVoice[] = [];
  @State private speechVoiceStatus: string = '音色未加载';
  @State private voiceBusy: boolean = false;

  private studyStore: StudyStore = new StudyStore();
  private speechService: SpeechService = new SpeechService();
  private loadStateBusy: boolean = false;
  private guardSyncBusy: boolean = false;
  private guardSyncKey: string = '';
  private voicesLoadedOnce: boolean = false;

  aboutToAppear(): void {
    this.loadState();
  }

  onPageShow(): void {
    if (this.loaded) {
      this.loadState();
    }
  }

  private async loadState(): Promise<void> {
    if (this.loadStateBusy) {
      return;
    }

    this.loadStateBusy = true;
    const context = PageRuntime.context(this);
    try {
      const loadedState = await this.studyStore.load(context);
      this.state = this.markPageSeen(loadedState, loadedState.currentIndex);
      if (this.state.seenWordIds.length !== loadedState.seenWordIds.length) {
        await this.studyStore.save(this.state);
      }
      this.loaded = true;
      this.guardEnabled = this.state.guardEnabled;
      this.guardStatus = `系统防沉迷：${this.state.guardEnabled ? '已开启' : '未开启'} · 已选择 ${this.state.guardedAppTokens.length} 个 App`;
      this.refreshGuardStatusQuietly();
      this.enforceGuardIfNeeded(false);
    } catch (error) {
      this.guardStatus = `加载失败：${ScreenGuardController.errorText(error)}`;
      this.loaded = true;
    } finally {
      this.loadStateBusy = false;
    }
  }

  private refreshGuardStatusQuietly(): void {
    ScreenGuardController.refreshStatus(this.state.guardedAppTokens.length)
      .then((status: string) => {
        if (this.guardStatus.indexOf('系统防沉迷') === 0) {
          this.guardStatus = status;
        }
      })
      .catch((error: Object) => {
        if (this.guardStatus.indexOf('系统防沉迷') === 0) {
          this.guardStatus = `系统防沉迷不可用：${ScreenGuardController.errorText(error)}`;
        }
      });
  }

  private async saveState(nextState: StudyState): Promise<void> {
    this.state = nextState;
    await this.studyStore.save(nextState);
  }

  private markPageSeen(state: StudyState, pageIndex: number): StudyState {
    const seenWordIds = uniqueAppendMany(state.seenWordIds, wordIdsOnPage(pageIndex));
    if (seenWordIds.length === state.seenWordIds.length) {
      return state;
    }
    return patchStudyState(state, {
      seenWordIds: seenWordIds
    });
  }

  private async loadSpeechVoices(forceRefresh: boolean = false): Promise<void> {
    if (this.voiceBusy || (!forceRefresh && this.voicesLoadedOnce)) {
      return;
    }

    this.voiceBusy = true;
    this.speechVoiceStatus = '正在加载音色';
    try {
      const voices = await this.speechService.listVoices(forceRefresh);
      this.voicesLoadedOnce = true;
      this.speechVoiceOptions = voices;
      if (voices.length === 0) {
        this.speechVoiceStatus = '未找到可用音色';
      } else {
        this.speechVoiceStatus = `已加载 ${voices.length} 个音色`;
        const selectedIndex = this.speechVoiceOptions.findIndex((voice: SpeechVoice) => voice.key === this.state.speechVoiceKey);
        if (selectedIndex < 0 || !this.isUsableSpeechVoice(this.speechVoiceOptions[selectedIndex])) {
          const preferredVoice = this.preferredSpeechVoice(voices);
          if (preferredVoice !== undefined) {
            await this.selectSpeechVoice(preferredVoice);
          }
        } else {
          this.speechVoiceStatus = `当前音色：${this.speechVoiceOptions[selectedIndex].label}`;
        }
      }
    } catch (error) {
      this.speechVoiceStatus = `音色加载失败：${ScreenGuardController.errorText(error)}`;
    } finally {
      this.voiceBusy = false;
    }
  }

  private async selectSpeechVoice(voice: SpeechVoice): Promise<void> {
    await this.saveState(patchStudyState(this.state, {
      speechVoiceKey: voice.key
    }));
    this.speechVoiceStatus = this.isUsableSpeechVoice(voice) ? `当前音色：${voice.label}` : `当前音色不可用：${voice.label}`;
  }

  private selectedSpeechVoice(): SpeechVoice | undefined {
    const index = this.speechVoiceOptions.findIndex((voice: SpeechVoice) => voice.key === this.state.speechVoiceKey);
    return index >= 0 ? this.speechVoiceOptions[index] : undefined;
  }

  private preferredSpeechVoice(voices: SpeechVoice[]): SpeechVoice | undefined {
    const englishIndex = voices.findIndex((voice: SpeechVoice) => {
      return this.isUsableSpeechVoice(voice) && voice.language.toLowerCase().indexOf('en') === 0;
    });
    if (englishIndex >= 0) {
      return voices[englishIndex];
    }

    const usableIndex = voices.findIndex((voice: SpeechVoice) => this.isUsableSpeechVoice(voice));
    if (usableIndex >= 0) {
      return voices[usableIndex];
    }
    return voices.length > 0 ? voices[0] : undefined;
  }

  private isUsableSpeechVoice(voice: SpeechVoice): boolean {
    return !(voice.online === 1 && voice.status.length > 0 && voice.status !== 'INSTALLED');
  }

  private async changeStudyPage(nextIndex: number): Promise<void> {
    const normalizedIndex = normalizeStudyPageIndex(nextIndex);
    const changed = normalizedIndex !== normalizeStudyPageIndex(this.state.currentIndex);
    await this.saveState(patchStudyState(this.state, {
      currentIndex: normalizedIndex,
      seenWordIds: uniqueAppendMany(this.state.seenWordIds, wordIdsOnPage(normalizedIndex)),
      dailyCount: changed && this.state.dailyCount < REQUIRED_CARDS ? this.state.dailyCount + 1 : this.state.dailyCount
    }));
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
  }

  private async selectTarget(target: EntertainmentTarget): Promise<void> {
    await this.saveState(patchStudyState(this.state, {
      selectedTargetId: target.id
    }));
  }

  private guardSyncKeyValue(): string {
    const tokens = this.state.guardedAppTokens.slice().sort().join('|');
    return `${this.state.guardEnabled}|${tokens}|${this.state.entertainmentPeriodMinutes}|${Math.floor(this.state.guardCycleStartedAt)}`;
  }

  private isGuardCycleExpired(): boolean {
    if (!this.state.guardEnabled || this.state.guardedAppTokens.length === 0 || this.state.guardCycleStartedAt <= 0) {
      return false;
    }
    return isCycleExpired(this.state.entertainmentPeriodMinutes, this.state.guardCycleStartedAt);
  }

  private async enforceGuardIfNeeded(forceSync: boolean = false): Promise<void> {
    if (!this.state.guardEnabled || this.state.guardedAppTokens.length === 0 || this.guardSyncBusy) {
      return;
    }

    const syncKey = this.guardSyncKeyValue();
    if (!forceSync && syncKey === this.guardSyncKey && !this.isGuardCycleExpired()) {
      return;
    }

    this.guardSyncBusy = true;
    try {
      const context = PageRuntime.context(this);
      const status = await ScreenGuardController.enforceUsagePeriodIfNeeded(this.state.guardEnabled, this.state.guardedAppTokens, this.state.entertainmentPeriodMinutes, this.state.guardCycleStartedAt, context);
      if (status !== undefined) {
        this.guardStatus = status;
        this.guardEnabled = true;
        this.guardSyncKey = syncKey;
      }
    } catch (error) {
      this.guardStatus = `同步限制失败：${ScreenGuardController.errorText(error)}`;
    } finally {
      this.guardSyncBusy = false;
    }
  }

  private async chooseGuardApps(): Promise<void> {
    if (this.guardBusy) {
      return;
    }

    this.guardBusy = true;
    try {
      const context = PageRuntime.context(this);
      if (!await ScreenGuardController.hasAuth()) {
        this.guardStatus = await ScreenGuardController.requestAuth(context, this.state.guardedAppTokens.length);
        if (!await ScreenGuardController.hasAuth()) {
          return;
        }
      }

      const tokens = await ScreenGuardController.chooseApps(context, this.state.guardedAppTokens);
      const cycleStartedAt = this.state.guardEnabled ? Date.now() : this.state.guardCycleStartedAt;
      if (this.guardEnabled && this.state.guardedAppTokens.length > 0) {
        await ScreenGuardController.stopGuardStrategyQuietly(this.state.guardedAppTokens, context);
      }
      await this.saveState(patchStudyState(this.state, {
        guardedAppTokens: tokens,
        guardCycleStartedAt: cycleStartedAt
      }));
      if (this.guardEnabled) {
        this.guardStatus = await ScreenGuardController.restartUsagePeriodStrategy(tokens, this.state.entertainmentPeriodMinutes, cycleStartedAt, context);
        this.guardSyncKey = this.guardSyncKeyValue();
      } else {
        this.guardStatus = await ScreenGuardController.refreshStatus(tokens.length);
        this.guardSyncKey = '';
      }
    } catch (error) {
      this.guardStatus = `选择失败：${ScreenGuardController.errorText(error)}`;
    } finally {
      this.guardBusy = false;
    }
  }

  private async setGuardEnabled(enabled: boolean): Promise<void> {
    if (this.guardBusy) {
      return;
    }

    this.guardBusy = true;
    try {
      const context = PageRuntime.context(this);
      const cycleStartedAt = enabled ? Date.now() : this.state.guardCycleStartedAt;
      if (enabled) {
        this.guardStatus = await ScreenGuardController.restartUsagePeriodStrategy(this.state.guardedAppTokens, this.state.entertainmentPeriodMinutes, cycleStartedAt, context);
        this.guardEnabled = this.state.guardedAppTokens.length > 0 && this.guardStatus.indexOf('失败') < 0 && this.guardStatus.indexOf('请先选择') < 0;
      } else {
        this.guardStatus = await ScreenGuardController.stopGuardStrategy(this.state.guardedAppTokens, context);
        this.guardEnabled = false;
      }
      await this.saveState(patchStudyState(this.state, {
        guardEnabled: this.guardEnabled,
        guardCycleStartedAt: this.guardEnabled ? cycleStartedAt : this.state.guardCycleStartedAt
      }));
      this.guardSyncKey = this.guardEnabled ? this.guardSyncKeyValue() : '';
    } catch (error) {
      this.guardStatus = `切换限制失败：${ScreenGuardController.errorText(error)}`;
    } finally {
      this.guardBusy = false;
    }
  }

  private async speakWord(word: string): Promise<void> {
    const status = await this.speechService.speak(word, this.selectedSpeechVoice());
    if (status !== undefined) {
      this.guardStatus = status;
    }
  }

  private openWordDetail(word: WordItem): void {
    PageRuntime.pushWordDetail(this, word.id);
  }

  private openRandomMaskStudy(): void {
    PageRuntime.pushRandomMask(this);
  }
  private async recordMasteryAnswer(word: WordItem, mastered: boolean): Promise<void> {
    await this.saveState(patchStudyState(this.state, {
      knownIds: mastered ? uniqueAppend(this.state.knownIds, word.id) : withoutNumber(this.state.knownIds, word.id),
      unknownIds: mastered ? withoutNumber(this.state.unknownIds, word.id) : uniqueAppend(this.state.unknownIds, word.id),
      seenWordIds: uniqueAppend(this.state.seenWordIds, word.id)
    }));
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
        this.guardSyncKey = this.guardSyncKeyValue();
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

  private pageDotColor(index: number): string {
    return this.activePage === index ? '#171717' : '#D8D2C8';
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
    .backgroundColor('#FAF9F6')
  }

  @Builder
  Content() {
    Column() {
      Swiper() {
        IndexStudySlide({
          currentIndex: this.state.currentIndex,
          onChangeStudyPage: (nextIndex: number): void => {
            this.changeStudyPage(nextIndex);
          },
          onOpenWordDetail: (word: WordItem): void => {
            this.openWordDetail(word);
          },
          onSpeakWord: (word: string): void => {
            this.speakWord(word);
          }
        })

        IndexMasterySlide({
          state: this.state,
          onSubmitMasteryAnswer: (word: WordItem, mastered: boolean): void => {
            this.recordMasteryAnswer(word, mastered);
          },
          onSpeakWord: (word: string): void => {
            this.speakWord(word);
          }
        })

        IndexGuardSlide({
          state: this.state,
          guardStatus: this.guardStatus,
          guardBusy: this.guardBusy,
          guardEnabled: this.guardEnabled,
          speechVoiceOptions: this.speechVoiceOptions,
          speechVoiceStatus: this.speechVoiceStatus,
          voiceBusy: this.voiceBusy,
          onChooseGuardApps: (): void => {
            this.chooseGuardApps();
          },
          onSetGuardEnabled: (enabled: boolean): void => {
            this.setGuardEnabled(enabled);
          },
          onToggleTargetLock: (target: EntertainmentTarget): void => {
            this.toggleTargetLock(target);
          },
          onSelectTarget: (target: EntertainmentTarget): void => {
            this.selectTarget(target);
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
          onLoadSpeechVoices: (forceRefresh: boolean): void => {
            this.loadSpeechVoices(forceRefresh);
          },
          onSelectSpeechVoice: (voice: SpeechVoice): void => {
            this.selectSpeechVoice(voice);
          }
        })
      }
      .index(this.activePage)
      .indicator(false)
      .loop(false)
      .duration(240)
      .onChange((index: number) => {
        this.activePage = index;
        if (index === 2) {
          this.loadSpeechVoices(false);
        }
      })
      .layoutWeight(1)
      .width('100%')

      this.PageDots()
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  PageDots() {
    Row({ space: 8 }) {
      ForEach([0, 1, 2], (index: number) => {
        Text('')
          .width(this.activePage === index ? 18 : 7)
          .height(7)
          .backgroundColor(this.pageDotColor(index))
          .borderRadius(4)
      }, (index: number) => `${index}`)
    }
    .height(28)
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }
}
