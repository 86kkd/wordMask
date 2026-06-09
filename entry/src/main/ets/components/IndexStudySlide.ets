import { WordItem } from '../models/StudyModels';
import { normalizeStudyPageIndex, studyRowIndexes, wordAt } from '../services/StudyPager';

@Component
export struct IndexStudySlide {
  @Prop currentIndex: number = 0;
  @State private hideEnglish: boolean = false;
  @State private hideMeaning: boolean = false;
  @State private studyWindowSlot: number = 1;

  onChangeStudyPage: (nextIndex: number) => void = (_nextIndex: number): void => {};
  onOpenWordDetail: (word: WordItem) => void = (_word: WordItem): void => {};
  onSpeakWord: (word: string) => void = (_word: string): void => {};

  private hiddenText(): string {
    return '••••';
  }

  build() {
    Column() {
      Swiper() {
        ForEach([-1, 0, 1], (offset: number) => {
          this.WordList(normalizeStudyPageIndex(this.currentIndex + offset))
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
          this.studyWindowSlot = 1;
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
  WordList(pageIndex: number) {
    Column() {
      ForEach(studyRowIndexes(pageIndex), (offset: number) => {
        Row() {
          Text(this.hideEnglish ? this.hiddenText() : wordAt(pageIndex, offset).word)
            .layoutWeight(1)
            .height(64)
            .fontSize(18)
            .fontWeight(FontWeight.Regular)
            .fontColor('#3A362F')
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .onClick(() => {
              this.onOpenWordDetail(wordAt(pageIndex, offset));
            })
            .gesture(LongPressGesture().onAction(() => {
              this.hideEnglish = !this.hideEnglish;
            }))

          Text(wordAt(pageIndex, offset).phonetic)
            .layoutWeight(1)
            .height(64)
            .fontSize(14)
            .fontWeight(FontWeight.Regular)
            .fontColor('#6E6A60')
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .onClick(() => {
              this.onSpeakWord(wordAt(pageIndex, offset).word);
            })

          Text(this.hideMeaning ? this.hiddenText() : wordAt(pageIndex, offset).meaning)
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
      }, (offset: number) => `${pageIndex}_${offset}`)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
