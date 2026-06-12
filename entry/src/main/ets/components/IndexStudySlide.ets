import { WordItem } from '../models/StudyModels';
import { studyRowIndexes, wordAt } from '../services/StudyPager';

@Component
export struct IndexStudySlide {
  @Watch('resetStudyWordIndex')
  @Prop currentIndex: number = 0;
  @State private hideEnglish: boolean = false;
  @State private hideMeaning: boolean = false;
  @State private studyWordIndex: number = 0;

  onOpenStudyPicker: () => void = (): void => {};
  onOpenWordDetail: (word: WordItem) => void = (_word: WordItem): void => {};
  onSpeakWord: (word: string) => void = (_word: string): void => {};

  private resetStudyWordIndex(): void {
    this.studyWordIndex = 0;
  }

  private hiddenText(): string {
    return '••••';
  }

  private todayWords(): WordItem[] {
    const rows = studyRowIndexes(this.currentIndex);
    const words: WordItem[] = [];
    for (let index = 0; index < rows.length; index++) {
      words.push(wordAt(this.currentIndex, rows[index]));
    }
    return words;
  }

  private boundedStudyWordIndex(count: number): number {
    if (count <= 0) {
      return 0;
    }
    if (this.studyWordIndex < 0) {
      return 0;
    }
    if (this.studyWordIndex >= count) {
      return count - 1;
    }
    return this.studyWordIndex;
  }

  private progressText(): string {
    const count = this.todayWords().length;
    if (count <= 0) {
      return '0/0';
    }
    return `${this.boundedStudyWordIndex(count) + 1}/${count}`;
  }

  build() {
    Column() {
      Row() {
        Text('学习')
          .fontSize(14)
          .fontColor('#6E6A60')

        Blank()

        Text(this.progressText())
          .fontSize(14)
          .fontColor('#171717')
          .margin({ right: 12 })

        Button('选词')
          .width(72)
          .height(34)
          .fontSize(13)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.onOpenStudyPicker();
          })
      }
      .width('100%')
      .margin({ bottom: 10 })

      Swiper() {
        ForEach(this.todayWords(), (word: WordItem) => {
          this.WordList(word.id)
        }, (word: WordItem) => `${this.currentIndex}_${word.id}`)
      }
      .index(this.boundedStudyWordIndex(this.todayWords().length))
      .indicator(false)
      .loop(false)
      .vertical(true)
      .duration(160)
      .onChange((index: number) => {
        this.studyWordIndex = index;
      })
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  WordList(activeWordId: number) {
    Column() {
      ForEach(this.todayWords(), (word: WordItem) => {
        this.WordRow(word, word.id === activeWordId)
      }, (word: WordItem) => `${this.currentIndex}_${activeWordId}_${word.id}`)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  WordRow(word: WordItem, active: boolean) {
    Row() {
      Text(this.hideEnglish ? this.hiddenText() : word.word)
        .layoutWeight(1)
        .height(64)
        .fontSize(18)
        .fontWeight(active ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(active ? '#171717' : '#3A362F')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .onClick(() => {
          this.onOpenWordDetail(word);
        })
        .gesture(LongPressGesture().onAction(() => {
          this.hideEnglish = !this.hideEnglish;
        }))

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

      Text(this.hideMeaning ? this.hiddenText() : word.meaning)
        .layoutWeight(1)
        .height(64)
        .fontSize(17)
        .fontWeight(active ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(active ? '#171717' : '#3A362F')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .gesture(LongPressGesture().onAction(() => {
          this.hideMeaning = !this.hideMeaning;
        }))
    }
    .width('100%')
  }
}
