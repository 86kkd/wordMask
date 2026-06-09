import { EMPTY_STATE, StudyState, WORDS, WordItem, uniqueAppend } from '../models/StudyModels';
import { PageRuntime } from '../services/PageRuntime';
import { ScreenGuardController } from '../services/ScreenGuardController';
import { StudyStore } from '../services/StudyStore';
import { patchStudyState } from '../services/StudyStatePatcher';
import { UnlockWordPicker } from '../services/UnlockWordPicker';

@Entry
@Component
struct RandomMaskPage {
  @State private state: StudyState = EMPTY_STATE;
  @State private loaded: boolean = false;
  @State private word: WordItem = WORDS[0];
  @State private maskEnglish: boolean = true;
  @State private answer: string = '';
  @State private feedback: string = '填写被遮住的部分';
  @State private guardStatus: string = '';
  @State private completed: boolean = false;
  @State private busy: boolean = false;

  private studyStore: StudyStore = new StudyStore();

  aboutToAppear(): void {
    this.loadState();
  }

  onBackPress(): boolean {
    PageRuntime.back(this);
    return true;
  }

  private async loadState(): Promise<void> {
    try {
      const context = PageRuntime.context(this);
      this.state = await this.studyStore.load(context);
      this.loaded = true;
      this.completed = false;
      this.feedback = '填写被遮住的部分';
      this.pickQuestion();
    } catch (error) {
      this.loaded = true;
      this.feedback = `加载失败：${ScreenGuardController.errorText(error)}`;
    }
  }

  private async saveState(nextState: StudyState): Promise<void> {
    this.state = nextState;
    await this.studyStore.save(nextState);
  }

  private pickQuestion(): void {
    this.word = UnlockWordPicker.pick(this.state);
    this.maskEnglish = Math.random() < 0.5;
    this.answer = '';
  }

  private completedCount(): number {
    const count = this.state.periodCompletedWordIds.length;
    return count > this.state.wordsPerPeriod ? this.state.wordsPerPeriod : count;
  }

  private promptText(): string {
    return this.maskEnglish ? '根据中文写英文' : '根据英文写中文';
  }

  private visibleText(): string {
    return this.maskEnglish ? this.word.meaning : this.word.word;
  }

  private answerPlaceholder(): string {
    return this.maskEnglish ? '输入英文单词' : '输入中文意思';
  }

  private async submitAnswer(): Promise<void> {
    if (this.busy || this.completed) {
      return;
    }

    const content = this.answer.trim();
    if (content.length === 0) {
      this.feedback = '先填答案';
      return;
    }

    if (!this.isCorrect(content)) {
      this.feedback = this.maskEnglish ? `不对，答案是 ${this.word.word}` : `不对，意思是 ${this.word.meaning}`;
      return;
    }

    this.busy = true;
    try {
      const nextCompletedIds = uniqueAppend(this.state.periodCompletedWordIds, this.word.id);
      const nextKnownIds = uniqueAppend(this.state.knownIds, this.word.id);
      const nextSeenWordIds = uniqueAppend(this.state.seenWordIds, this.word.id);
      const hasFinishedPeriod = nextCompletedIds.length >= this.state.wordsPerPeriod;

      if (hasFinishedPeriod) {
        const context = PageRuntime.context(this);
        const cycleStartedAt = Date.now();
        const status = await ScreenGuardController.restartUsagePeriodStrategy(this.state.guardedAppTokens, this.state.entertainmentPeriodMinutes, cycleStartedAt, context);
        await this.saveState(patchStudyState(this.state, {
          knownIds: nextKnownIds,
          seenWordIds: nextSeenWordIds,
          dailyCount: this.state.dailyCount + 1,
          periodCompletedWordIds: [],
          guardCycleStartedAt: cycleStartedAt,
          guardCycleCount: this.state.guardCycleCount + 1
        }));
        this.guardStatus = status;
        this.completed = true;
        this.feedback = '本轮完成';
      } else {
        await this.saveState(patchStudyState(this.state, {
          knownIds: nextKnownIds,
          seenWordIds: nextSeenWordIds,
          dailyCount: this.state.dailyCount + 1,
          periodCompletedWordIds: nextCompletedIds
        }));
        this.feedback = `正确，已完成 ${this.completedCount()}/${this.state.wordsPerPeriod}`;
        this.pickQuestion();
      }
    } catch (error) {
      this.feedback = `提交失败：${ScreenGuardController.errorText(error)}`;
    } finally {
      this.busy = false;
    }
  }

  private isCorrect(content: string): boolean {
    if (this.maskEnglish) {
      return RandomMaskPage.normalizeEnglish(content) === RandomMaskPage.normalizeEnglish(this.word.word);
    }
    return RandomMaskPage.meaningMatches(content, this.word.meaning);
  }

  private static normalizeEnglish(value: string): string {
    return value.toLowerCase().replace(/[\s\-_'".]/g, '');
  }

  private static normalizeMeaning(value: string): string {
    return value.toLowerCase().replace(/[\s,，、;；.。:：!！?？（）()《》"'“”‘’]/g, '');
  }

  private static meaningMatches(answer: string, meaning: string): boolean {
    const normalizedAnswer = RandomMaskPage.normalizeMeaning(answer);
    const normalizedMeaning = RandomMaskPage.normalizeMeaning(meaning);
    if (normalizedAnswer.length === 0) {
      return false;
    }
    if (normalizedAnswer === normalizedMeaning) {
      return true;
    }
    if (normalizedAnswer.length >= 2 && normalizedMeaning.indexOf(normalizedAnswer) >= 0) {
      return true;
    }

    const parts = meaning.split(/[、，,;；]/);
    for (let index = 0; index < parts.length; index++) {
      const part = RandomMaskPage.normalizeMeaning(parts[index]);
      if (part.length > 0 && normalizedAnswer.indexOf(part) >= 0) {
        return true;
      }
    }
    return false;
  }

  private backHome(): void {
    PageRuntime.back(this);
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
      Row() {
        Button('<')
          .width(46)
          .height(42)
          .fontSize(22)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.backHome();
          })

        Blank()

        Text(`${this.completedCount()}/${this.state.wordsPerPeriod}`)
          .fontSize(14)
          .fontColor('#6E6A60')
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 34, bottom: 12 })

      Column({ space: 18 }) {
        Text(this.completed ? '已开启下一娱乐周期' : this.promptText())
          .width('100%')
          .fontSize(22)
          .fontColor('#171717')
          .fontWeight(FontWeight.Medium)

        Text(this.completed ? this.guardStatus : this.visibleText())
          .width('100%')
          .fontSize(this.completed ? 18 : 32)
          .fontColor('#28241F')
          .lineHeight(this.completed ? 28 : 42)
          .textAlign(TextAlign.Center)
          .padding({ top: 36, bottom: 36 })
          .backgroundColor('#FFFFFF')
          .borderRadius(8)

        if (!this.completed) {
          TextInput({ placeholder: this.answerPlaceholder(), text: this.answer })
            .height(52)
            .fontSize(17)
            .fontColor('#171717')
            .backgroundColor('#FFFFFF')
            .borderRadius(8)
            .padding({ left: 12, right: 12 })
            .onChange((value: string) => {
              this.answer = value;
            })

          Button('提交')
            .width('100%')
            .height(48)
            .fontSize(15)
            .fontColor('#FFFFFF')
            .backgroundColor(this.busy ? '#8A8378' : '#171717')
            .borderRadius(8)
            .enabled(!this.busy)
            .onClick(() => {
              this.submitAnswer();
            })
        } else {
          Button('返回')
            .width('100%')
            .height(48)
            .fontSize(15)
            .fontColor('#FFFFFF')
            .backgroundColor('#171717')
            .borderRadius(8)
            .onClick(() => {
              this.backHome();
            })
        }

        Text(this.feedback)
          .width('100%')
          .fontSize(14)
          .fontColor(this.feedback.indexOf('不对') >= 0 ? '#B15545' : '#6E6A60')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .padding({ left: 24, right: 24, bottom: 60 })
    }
    .width('100%')
    .height('100%')
  }
}
