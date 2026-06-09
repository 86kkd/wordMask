import {
  EMPTY_STATE,
  ENTERTAINMENT_TARGETS,
  EntertainmentTarget,
  SpeechVoice,
  StudyState
} from '../models/StudyModels';

@Component
export struct IndexGuardSlide {
  @Prop state: StudyState = EMPTY_STATE;
  @Prop guardStatus: string = '';
  @Prop guardBusy: boolean = false;
  @Prop guardEnabled: boolean = false;
  @Prop speechVoiceOptions: SpeechVoice[] = [];
  @Prop speechVoiceStatus: string = '音色未加载';
  @Prop voiceBusy: boolean = false;

  onChooseGuardApps: () => void = (): void => {};
  onSetGuardEnabled: (enabled: boolean) => void = (_enabled: boolean): void => {};
  onToggleTargetLock: (target: EntertainmentTarget) => void = (_target: EntertainmentTarget): void => {};
  onSelectTarget: (target: EntertainmentTarget) => void = (_target: EntertainmentTarget): void => {};
  onChangeEntertainmentPeriod: (delta: number) => void = (_delta: number): void => {};
  onChangeWordsPerPeriod: (delta: number) => void = (_delta: number): void => {};
  onOpenRandomMaskStudy: () => void = (): void => {};
  onLoadSpeechVoices: (forceRefresh: boolean) => void = (_forceRefresh: boolean): void => {};
  onSelectSpeechVoice: (voice: SpeechVoice) => void = (_voice: SpeechVoice): void => {};

  private completedPeriodWords(): number {
    const count = this.state.periodCompletedWordIds.length;
    return count > this.state.wordsPerPeriod ? this.state.wordsPerPeriod : count;
  }

  private cycleSummaryText(): string {
    return `娱乐 ${this.state.entertainmentPeriodMinutes} 分钟 · 解锁 ${this.state.wordsPerPeriod} 个词 · 本轮 ${this.completedPeriodWords()}/${this.state.wordsPerPeriod}`;
  }

  private isTargetLocked(target: EntertainmentTarget): boolean {
    return this.state.lockedTargetIds.indexOf(target.id) >= 0;
  }

  private selectedTarget(): EntertainmentTarget {
    const index = ENTERTAINMENT_TARGETS.findIndex((target: EntertainmentTarget) => target.id === this.state.selectedTargetId);
    return index >= 0 ? ENTERTAINMENT_TARGETS[index] : ENTERTAINMENT_TARGETS[0];
  }

  private isSelectedTarget(target: EntertainmentTarget): boolean {
    return this.state.selectedTargetId === target.id;
  }

  private isSelectedSpeechVoice(voice: SpeechVoice): boolean {
    return this.state.speechVoiceKey === voice.key;
  }

  private isUsableSpeechVoice(voice: SpeechVoice): boolean {
    return !(voice.online === 1 && voice.status.length > 0 && voice.status !== 'INSTALLED');
  }

  private speechVoiceMarker(voice: SpeechVoice): string {
    if (this.isSelectedSpeechVoice(voice)) {
      return '已选';
    }
    return this.isUsableSpeechVoice(voice) ? '' : '未安装';
  }

  build() {
    Column() {
      Row() {
        Text('防沉迷')
          .fontSize(14)
          .fontColor('#6E6A60')
        Blank()
        Text(this.selectedTarget().name)
          .fontSize(14)
          .fontColor('#171717')
      }
      .width('100%')

      Text(this.guardStatus)
        .width('100%')
        .fontSize(13)
        .fontColor('#6E6A60')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 22 })

      Text(this.cycleSummaryText())
        .width('100%')
        .fontSize(13)
        .fontColor('#3A362F')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 8 })

      Button('选择 App')
        .width('100%')
        .height(48)
        .fontSize(15)
        .fontColor('#FFFFFF')
        .backgroundColor('#171717')
        .borderRadius(8)
        .enabled(!this.guardBusy)
        .onClick(() => {
          this.onChooseGuardApps();
        })
        .margin({ top: 16 })

      Row() {
        Text('限制')
          .fontSize(18)
          .fontColor('#171717')

        Blank()

        Toggle({ type: ToggleType.Switch, isOn: this.guardEnabled })
          .selectedColor('#0A84FF')
          .enabled(!this.guardBusy)
          .onChange((isOn: boolean) => {
            this.onSetGuardEnabled(isOn);
          })
      }
      .width('100%')
      .height(64)
      .padding({ left: 22, right: 18 })
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .margin({ top: 14 })

      Scroll() {
        Column({ space: 8 }) {
          this.GuardCycleSection()
          this.SpeechVoiceSection()
          this.TargetList()
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .margin({ top: 24 })
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  TargetList() {
    ForEach(ENTERTAINMENT_TARGETS, (target: EntertainmentTarget) => {
      Row() {
        Text(target.name)
          .layoutWeight(1)
          .fontSize(16)
          .fontColor(this.isSelectedTarget(target) ? '#171717' : '#6E6A60')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Button(this.isTargetLocked(target) ? '已上锁' : '未上锁')
          .width(88)
          .height(36)
          .fontSize(13)
          .fontColor('#FFFFFF')
          .backgroundColor(this.isTargetLocked(target) ? '#E94B35' : '#8A8378')
          .borderRadius(8)
          .onClick(() => {
            this.onToggleTargetLock(target);
          })
      }
      .width('100%')
      .height(44)
      .onClick(() => {
        this.onSelectTarget(target);
      })
    }, (target: EntertainmentTarget) => target.id)
  }

  @Builder
  GuardCycleSection() {
    Column({ space: 12 }) {
      Row() {
        Text('娱乐周期')
          .fontSize(16)
          .fontColor('#171717')

        Blank()

        Button('-')
          .width(42)
          .height(34)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.onChangeEntertainmentPeriod(-1);
          })

        Text(`${this.state.entertainmentPeriodMinutes} 分钟`)
          .width(86)
          .fontSize(14)
          .fontColor('#171717')
          .textAlign(TextAlign.Center)

        Button('+')
          .width(42)
          .height(34)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.onChangeEntertainmentPeriod(1);
          })
      }
      .width('100%')

      Row() {
        Text('每周期背词')
          .fontSize(16)
          .fontColor('#171717')

        Blank()

        Button('-')
          .width(42)
          .height(34)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.onChangeWordsPerPeriod(-1);
          })

        Text(`${this.state.wordsPerPeriod} 个`)
          .width(86)
          .fontSize(14)
          .fontColor('#171717')
          .textAlign(TextAlign.Center)

        Button('+')
          .width(42)
          .height(34)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.onChangeWordsPerPeriod(1);
          })
      }
      .width('100%')

      Button('本轮背词解锁')
        .width('100%')
        .height(42)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .backgroundColor('#171717')
        .borderRadius(8)
        .onClick(() => {
          this.onOpenRandomMaskStudy();
        })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .margin({ bottom: 16 })
  }

  @Builder
  SpeechVoiceSection() {
    Column() {
      Row() {
        Text('音色')
          .fontSize(16)
          .fontColor('#171717')

        Blank()

        Button('刷新')
          .width(72)
          .height(34)
          .fontSize(13)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .enabled(!this.voiceBusy)
          .onClick(() => {
            this.onLoadSpeechVoices(true);
          })
      }
      .width('100%')
      .height(42)

      Text(this.speechVoiceStatus)
        .width('100%')
        .fontSize(12)
        .fontColor('#6E6A60')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ bottom: 6 })

      if (this.speechVoiceOptions.length === 0) {
        Text('暂无可选音色')
          .width('100%')
          .height(40)
          .fontSize(14)
          .fontColor('#8A8378')
          .textAlign(TextAlign.Center)
      } else {
        ForEach(this.speechVoiceOptions, (voice: SpeechVoice) => {
          Row() {
            Text(voice.label)
              .layoutWeight(1)
              .fontSize(14)
              .fontColor(this.isSelectedSpeechVoice(voice) ? '#171717' : (this.isUsableSpeechVoice(voice) ? '#6E6A60' : '#AAA39A'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            Text(this.speechVoiceMarker(voice))
              .width(50)
              .fontSize(12)
              .fontColor(this.isSelectedSpeechVoice(voice) ? '#2E8B7D' : '#B15545')
              .textAlign(TextAlign.End)
          }
          .width('100%')
          .height(42)
          .padding({ left: 12, right: 12 })
          .backgroundColor(this.isSelectedSpeechVoice(voice) ? '#E7F3EF' : (this.isUsableSpeechVoice(voice) ? '#FFFFFF' : '#F4F0EA'))
          .borderRadius(8)
          .onClick(() => {
            this.onSelectSpeechVoice(voice);
          })
        }, (voice: SpeechVoice) => voice.key)
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 12 })
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .margin({ bottom: 16 })
  }
}
