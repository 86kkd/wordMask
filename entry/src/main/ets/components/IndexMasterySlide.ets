import { EMPTY_STATE, StudyState, WORDS, WordItem } from '../models/StudyModels';
import { AnswerMatcher } from '../services/AnswerMatcher';
import { wordById } from '../services/StudyPager';

@Component
export struct IndexMasterySlide {
  @Prop state: StudyState = EMPTY_STATE;
  @State private quizOffset: number = 0;
  @State private maskEnglish: boolean = true;
  @State private answer: string = '';
  @State private feedback: string = '从已看过的单词里抽查';
  @State private submitted: boolean = false;

  onSubmitMasteryAnswer: (word: WordItem, mastered: boolean) => void =
    (_word: WordItem, _mastered: boolean): void => {};
  onSpeakWord: (word: string) => void = (_word: string): void => {};

  private seenWords(): WordItem[] {
    const words: WordItem[] = [];
    for (let index = 0; index < this.state.seenWordIds.length; index++) {
      const word = wordById(this.state.seenWordIds[index]);
      if (word !== undefined) {
        words.push(word);
      }
    }
    return words;
  }

  private currentIndex(count: number): number {
    if (count <= 0) {
      return 0;
    }
    const normalized = this.quizOffset % count;
    return normalized < 0 ? normalized + count : normalized;
  }

  private currentWord(): WordItem {
    const words = this.seenWords();
    if (words.length === 0) {
      return WORDS[0];
    }
    return words[this.currentIndex(words.length)];
  }

  private rowWords(): WordItem[] {
    const words = this.seenWords();
    const rows: WordItem[] = [];
    if (words.length === 0) {
      return rows;
    }

    let start = this.currentIndex(words.length) - 2;
    if (start < 0) {
      start = 0;
    }
    if (start + 5 > words.length) {
      start = words.length - 5;
    }
    if (start < 0) {
      start = 0;
    }

    for (let index = start; index < words.length && rows.length < 5; index++) {
      rows.push(words[index]);
    }
    return rows;
  }

  private isCurrentWord(word: WordItem): boolean {
    return word.id === this.currentWord().id;
  }

  private hiddenText(): string {
    return '••••';
  }

  private englishText(word: WordItem): string {
    return this.isCurrentWord(word) && this.maskEnglish ? this.hiddenText() : word.word;
  }

  private meaningText(word: WordItem): string {
    return this.isCurrentWord(word) && !this.maskEnglish ? this.hiddenText() : word.meaning;
  }

  private answerPlaceholder(): string {
    return this.maskEnglish ? '输入英文单词' : '输入中文释义';
  }

  private feedbackColor(): string {
    return this.feedback.indexOf('未掌握') >= 0 || this.feedback.indexOf('巩固') >= 0 ? '#B15545' : '#6E6A60';
  }

  private submitAnswer(): void {
    const words = this.seenWords();
    if (words.length === 0 || this.submitted) {
      return;
    }

    const content = this.answer.trim();
    if (content.length === 0) {
      this.feedback = '先填写答案，或者点不会';
      return;
    }

    const word = this.currentWord();
    const mastered = AnswerMatcher.matches(content, word, this.maskEnglish);
    this.submitted = true;
    this.feedback = mastered ? `正确，已掌握 ${word.word}` : `未掌握：${word.word} · ${word.meaning}`;
    this.onSubmitMasteryAnswer(word, mastered);
  }

  private markUnknown(): void {
    const words = this.seenWords();
    if (words.length === 0 || this.submitted) {
      return;
    }

    const word = this.currentWord();
    this.submitted = true;
    this.feedback = `已加入巩固：${word.word} · ${word.meaning}`;
    this.onSubmitMasteryAnswer(word, false);
  }

  private nextQuestion(): void {
    const words = this.seenWords();
    if (words.length === 0) {
      return;
    }

    if (words.length === 1) {
      this.quizOffset++;
    } else {
      let nextIndex = Math.floor(Math.random() * words.length);
      if (nextIndex === this.currentIndex(words.length)) {
        nextIndex = (nextIndex + 1) % words.length;
      }
      this.quizOffset = nextIndex;
    }
    this.maskEnglish = Math.random() < 0.5;
    this.answer = '';
    this.submitted = false;
    this.feedback = '从已看过的单词里抽查';
  }

  build() {
    Column() {
      if (this.seenWords().length === 0) {
        this.EmptyState()
      } else {
        this.QuizContent()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  EmptyState() {
    Column({ space: 12 }) {
      Text('先学习几个单词')
        .fontSize(22)
        .fontColor('#171717')
        .fontWeight(FontWeight.Medium)

      Text('滑回单词页看过的内容会进入这里，检测页只抽查已出现过的单词。')
        .width('100%')
        .fontSize(14)
        .fontColor('#6E6A60')
        .lineHeight(22)
        .textAlign(TextAlign.Center)
    }
    .layoutWeight(1)
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  QuizContent() {
    Column() {
      Column() {
        ForEach(this.rowWords(), (word: WordItem) => {
          this.WordRow(word)
        }, (word: WordItem) => `${word.id}_${this.currentWord().id}_${this.maskEnglish}`)
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)

      TextInput({ placeholder: this.answerPlaceholder(), text: this.answer })
        .height(50)
        .fontSize(16)
        .fontColor('#171717')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.answer = value;
        })
        .margin({ bottom: 12 })

      if (this.submitted) {
        Button('下一题')
          .width('100%')
          .height(48)
          .fontSize(15)
          .fontColor('#FFFFFF')
          .backgroundColor('#171717')
          .borderRadius(8)
          .onClick(() => {
            this.nextQuestion();
          })
      } else {
        Row({ space: 10 }) {
          Button('不会')
            .layoutWeight(1)
            .height(48)
            .fontSize(15)
            .fontColor('#171717')
            .backgroundColor('#ECE7DE')
            .borderRadius(8)
            .onClick(() => {
              this.markUnknown();
            })

          Button('提交')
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
      }

      Text(this.feedback)
        .width('100%')
        .fontSize(14)
        .fontColor(this.feedbackColor())
        .lineHeight(21)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 14 })
    }
    .height('100%')
    .width('100%')
  }

  @Builder
  WordRow(word: WordItem) {
    Row() {
      Text(this.englishText(word))
        .layoutWeight(1)
        .height(64)
        .fontSize(18)
        .fontColor('#3A362F')
        .fontWeight(FontWeight.Regular)
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .onClick(() => {
          if (!this.maskEnglish || !this.isCurrentWord(word)) {
            this.onSpeakWord(word.word);
          }
        })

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
        .fontColor('#3A362F')
        .fontWeight(FontWeight.Regular)
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
  }
}
