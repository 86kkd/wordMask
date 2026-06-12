import { WordItem, WORDS } from '../models/StudyModels';
import { AnswerMatcher } from '../services/AnswerMatcher';
import { normalizeStudyPageIndex, studyRowIndexes, wordAt } from '../services/StudyPager';
import { ColorUtils } from '../utils/ColorUtils';

@Component
export struct IndexMasterySlide {
  @Watch('onIndexChanged')
  @Prop currentIndex: number = 0;
  @State private activeWordId: number = -1;
  @State private answer: string = '';
  @State private feedback: string = '';
  @State private wordResults: Record<number, number> = {};
  @State private wordStreak: Record<number, number> = {};

  onSubmitMasteryAnswer: (word: WordItem, mastered: boolean) => void =
    (_word: WordItem, _mastered: boolean): void => {};
  onSpeakWord: (word: string) => void = (_word: string): void => {};

  private onIndexChanged(): void {
    this.activeWordId = -1;
    this.answer = '';
    this.feedback = '';
  }

  private hiddenText(): string {
    return '••••';
  }

  private pageWords(): WordItem[] {
    const rows = studyRowIndexes(this.currentIndex);
    const words: WordItem[] = [];
    for (let index = 0; index < rows.length; index++) {
      words.push(wordAt(this.currentIndex, rows[index]));
    }
    return words;
  }

  private activeWord(): WordItem | undefined {
    const words = this.pageWords();
    for (let index = 0; index < words.length; index++) {
      if (words[index].id === this.activeWordId) {
        return words[index];
      }
    }
    return undefined;
  }

  private resultFor(word: WordItem): number {
    const value = this.wordResults[word.id];
    if (value === 1 || value === -1) {
      return value;
    }
    return 0;
  }

  private streakFor(word: WordItem): number {
    const value = this.wordStreak[word.id];
    return value > 0 ? value : 0;
  }

  private masteredCount(): number {
    const words = this.pageWords();
    let count = 0;
    for (let index = 0; index < words.length; index++) {
      if (this.resultFor(words[index]) === 1) {
        count++;
      }
    }
    return count;
  }

  private progressText(): string {
    return `${this.masteredCount()}/${this.pageWords().length}`;
  }

  private meaningText(word: WordItem): string {
    return this.resultFor(word) === 0 ? this.hiddenText() : word.meaning;
  }

  private meaningBackground(word: WordItem): string {
    const result = this.resultFor(word);
    if (result === 1) {
      return ColorUtils.answerColor(true, this.streakFor(word));
    }
    if (result === -1) {
      return ColorUtils.answerColor(false, this.streakFor(word));
    }
    return '#FAF9F6';
  }

  private meaningTextColor(word: WordItem): string {
    const result = this.resultFor(word);
    if (result === 1) {
      return ColorUtils.answerTextColor(true, this.streakFor(word));
    }
    if (result === -1) {
      return ColorUtils.answerTextColor(false, this.streakFor(word));
    }
    return '#3A362F';
  }

  private copyResults(): Record<number, number> {
    const next: Record<number, number> = {};
    for (let index = 0; index < WORDS.length; index++) {
      const value = this.wordResults[WORDS[index].id];
      if (value === 1 || value === -1) {
        next[WORDS[index].id] = value;
      }
    }
    return next;
  }

  private copyStreak(): Record<number, number> {
    const next: Record<number, number> = {};
    for (let index = 0; index < WORDS.length; index++) {
      const value = this.wordStreak[WORDS[index].id];
      if (value > 0) {
        next[WORDS[index].id] = value;
      }
    }
    return next;
  }

  private openAnswer(word: WordItem): void {
    this.activeWordId = word.id;
    this.answer = '';
    this.feedback = '';
  }

  private cancelAnswer(): void {
    this.activeWordId = -1;
    this.answer = '';
  }

  private submitAnswer(): void {
    const word = this.activeWord();
    const content = this.answer.trim();
    if (word === undefined || content.length === 0) {
      return;
    }

    const mastered = AnswerMatcher.matches(content, word, false);
    const nextResults = this.copyResults();
    const nextStreak = this.copyStreak();
    const result = mastered ? 1 : -1;
    const previous = this.resultFor(word);
    nextResults[word.id] = result;
    nextStreak[word.id] = previous === result ? this.streakFor(word) + 1 : 1;
    this.wordResults = nextResults;
    this.wordStreak = nextStreak;
    this.feedback = mastered ? `正确！${word.word}  ${word.meaning}` : `错误：${word.word}  ${word.meaning}`;
    this.answer = '';
    this.onSubmitMasteryAnswer(word, mastered);
  }

  build() {
    Column() {
      Row() {
        Text('掌握检测')
          .fontSize(14)
          .fontColor('#6E6A60')

        Blank()

        Text(`掌握 ${this.progressText()}`)
          .fontSize(14)
          .fontColor('#171717')
      }
      .width('100%')
      .margin({ bottom: 10 })

      Column() {
        ForEach(this.pageWords(), (word: WordItem) => {
          this.WordRow(word)
        }, (word: WordItem) => `${normalizeStudyPageIndex(this.currentIndex)}_${word.id}`)
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)

      if (this.activeWord() !== undefined) {
        this.InputPanel()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  WordRow(word: WordItem) {
    Row() {
      Text(word.word)
        .layoutWeight(1)
        .height(64)
        .fontSize(18)
        .fontWeight(FontWeight.Regular)
        .fontColor('#3A362F')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(word.phonetic)
        .layoutWeight(1)
        .height(64)
        .fontSize(14)
        .fontWeight(FontWeight.Regular)
        .fontColor('#6E6A60')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .onClick(() => {
          this.onSpeakWord(word.word);
        })

      Text(this.meaningText(word))
        .layoutWeight(1)
        .height(64)
        .fontSize(17)
        .fontWeight(FontWeight.Regular)
        .fontColor(this.meaningTextColor(word))
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .backgroundColor(this.meaningBackground(word))
        .borderRadius(8)
        .onClick(() => {
          this.openAnswer(word);
        })
    }
    .width('100%')
  }

  @Builder
  InputPanel() {
    Column() {
      TextInput({ placeholder: '输入中文释义', text: this.answer })
        .height(50)
        .fontSize(16)
        .fontColor('#171717')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.answer = value;
        })

      Row({ space: 10 }) {
        Button('取消')
          .layoutWeight(1)
          .height(48)
          .fontSize(15)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.cancelAnswer();
          })

        Button('确认')
          .layoutWeight(1)
          .height(48)
          .fontSize(15)
          .fontColor('#FFFFFF')
          .backgroundColor('#171717')
          .borderRadius(8)
          .onClick(() => {
            this.submitAnswer();
          })
      }
      .width('100%')
      .margin({ top: 10 })

      if (this.feedback.length > 0) {
        Text(this.feedback)
          .width('100%')
          .fontSize(14)
          .fontColor('#6E6A60')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 10 })
      }
    }
    .width('100%')
  }
}
