import { WordItem } from '../models/StudyModels';
import { normalizeStudyPageIndex, studyPageCount, studyRowIndexes, wordAt } from '../services/StudyPager';

@Component
export struct IndexStudySlide {
  @Watch('onIndexChanged')
  @Prop currentIndex: number = 0;
  @State private hideEnglish: boolean = false;
  @State private hideMeaning: boolean = false;
  @State private studyWindowSlot: number = 1;

  onChangeStudyPage: (nextIndex: number) => void = (_nextIndex: number): void => {};
  onOpenStudyPicker: () => void = (): void => {};
  onOpenWordDetail: (word: WordItem) => void = (_word: WordItem): void => {};
  onSpeakWord: (word: string) => void = (_word: string): void => {};

  private onIndexChanged(): void {
    setTimeout(() => {
      this.studyWindowSlot = 1;
    }, 0);
  }

  private hiddenText(): string {
    return '••••';
  }

  private progressText(): string {
    return `${normalizeStudyPageIndex(this.currentIndex) + 1}/${studyPageCount()}`;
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
        ForEach([-1, 0, 1], (offset: number) => {
          this.WordPage(normalizeStudyPageIndex(this.currentIndex + offset))
        }, (offset: number) => `${this.currentIndex}_${offset}`)
      }
      .index(this.studyWindowSlot)
      .indicator(false)
      .loop(false)
      .vertical(true)
      .duration(160)
      .onChange((index: number) => {
        const delta = index - 1;
        if (delta !== 0) {
          this.onChangeStudyPage(this.currentIndex + delta);
        }
      })
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  WordPage(pageIndex: number) {
    Column() {
      ForEach(studyRowIndexes(pageIndex), (offset: number) => {
        this.WordRow(wordAt(pageIndex, offset))
      }, (offset: number) => `${pageIndex}_${offset}`)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  WordRow(word: WordItem) {
    Row() {
      Text(this.hideEnglish ? this.hiddenText() : word.word)
        .layoutWeight(1)
        .height(64)
        .fontSize(18)
        .fontWeight(FontWeight.Regular)
        .fontColor('#3A362F')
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
        .fontWeight(FontWeight.Regular)
        .fontColor('#3A362F')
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
