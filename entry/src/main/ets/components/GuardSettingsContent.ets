import {
  EMPTY_STATE,
  ENTERTAINMENT_TARGETS,
  EntertainmentTarget,
  StudyState
} from '../models/StudyModels';

@Component
export struct GuardSettingsContent {
  @Prop state: StudyState = EMPTY_STATE;
  @Prop guardStatus: string = '系统防沉迷未检查';
  @Prop lockStatus: string = '抖音和 Bilibili 默认上锁';
  @Prop guardBusy: boolean = false;

  onBack: () => void = (): void => {};
  onRequestGuardAuth: () => void = (): void => {};
  onChooseGuardApps: () => void = (): void => {};
  onStartGuardStrategy: () => void = (): void => {};
  onStopGuardStrategy: () => void = (): void => {};
  onChangeEntertainmentPeriod: (delta: number) => void = (_delta: number): void => {};
  onChangeWordsPerPeriod: (delta: number) => void = (_delta: number): void => {};
  onOpenRandomMaskStudy: () => void = (): void => {};
  onToggleTargetLock: (target: EntertainmentTarget) => void = (_target: EntertainmentTarget): void => {};

  private isTargetLocked(target: EntertainmentTarget): boolean {
    return this.state.lockedTargetIds.indexOf(target.id) >= 0;
  }

  private lockedTargetCount(): number {
    return this.state.lockedTargetIds.filter((id: string) => {
      return ENTERTAINMENT_TARGETS.findIndex((target: EntertainmentTarget) => target.id === id) >= 0;
    }).length;
  }

  private completedPeriodWords(): number {
    const count = this.state.periodCompletedWordIds.length;
    return count > this.state.wordsPerPeriod ? this.state.wordsPerPeriod : count;
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        Column({ space: 4 }) {
          Text('防沉迷设置')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor('#171717')
          Text(`已上锁 ${this.lockedTargetCount()}/${ENTERTAINMENT_TARGETS.length} 个 · 系统已选 ${this.state.guardedAppTokens.length} 个`)
            .fontSize(14)
            .fontColor('#6E6A60')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('返回')
          .width(72)
          .height(36)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#2B2B2B')
          .borderRadius(8)
          .onClick(() => {
            this.onBack();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      this.GuardPanel()
      this.CyclePanel()

      Text(this.lockStatus)
        .width('100%')
        .fontSize(13)
        .fontColor('#6E6A60')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Scroll() {
        Column({ space: 8 }) {
          ForEach(ENTERTAINMENT_TARGETS, (target: EntertainmentTarget) => {
            Row({ space: 10 }) {
              Column({ space: 2 }) {
                Text(target.name)
                  .fontSize(16)
                  .fontColor('#171717')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(target.bundleName)
                  .fontSize(11)
                  .fontColor('#6E6A60')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Button(this.isTargetLocked(target) ? '已上锁' : '未上锁')
                .width(96)
                .height(40)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .backgroundColor(this.isTargetLocked(target) ? '#E94B35' : '#6E6A60')
                .borderRadius(8)
                .onClick(() => {
                  this.onToggleTargetLock(target);
                })
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor('#FFFFFF')
            .borderRadius(8)
          }, (target: EntertainmentTarget) => target.id)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  CyclePanel() {
    Column({ space: 12 }) {
      Text(`娱乐 ${this.state.entertainmentPeriodMinutes} 分钟后锁定 · 解锁需要 ${this.state.wordsPerPeriod} 个词 · 本轮 ${this.completedPeriodWords()}/${this.state.wordsPerPeriod}`)
        .width('100%')
        .fontSize(13)
        .fontColor('#6E6A60')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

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
          .width(90)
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
          .width(90)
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
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
  }

  @Builder
  GuardPanel() {
    Column({ space: 10 }) {
      Text(this.guardStatus)
        .width('100%')
        .fontSize(13)
        .fontColor('#6E6A60')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: 8 }) {
        Button('授权')
          .layoutWeight(1)
          .height(40)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#2B2B2B')
          .borderRadius(8)
          .enabled(!this.guardBusy)
          .onClick(() => {
            this.onRequestGuardAuth();
          })

        Button('选择限制 App')
          .layoutWeight(1)
          .height(40)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#2E8B7D')
          .borderRadius(8)
          .enabled(!this.guardBusy)
          .onClick(() => {
            this.onChooseGuardApps();
          })
      }
      .width('100%')

      Row({ space: 8 }) {
        Button('开启限制')
          .layoutWeight(1)
          .height(40)
          .fontSize(14)
          .fontColor('#171717')
          .backgroundColor('#E8E1D4')
          .borderRadius(8)
          .enabled(!this.guardBusy)
          .onClick(() => {
            this.onStartGuardStrategy();
          })

        Button('临时关闭')
          .layoutWeight(1)
          .height(40)
          .fontSize(14)
          .fontColor('#171717')
          .backgroundColor('#E8E1D4')
          .borderRadius(8)
          .enabled(!this.guardBusy)
          .onClick(() => {
            this.onStopGuardStrategy();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
  }
}
