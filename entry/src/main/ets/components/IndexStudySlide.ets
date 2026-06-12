import { WordItem } from '../models/StudyModels';
import { normalizeStudyPageIndex, studyPageCount, studyRowIndexes, wordAt } from '../services/StudyPager';

@Component
export struct IndexStudySlide {
  @Prop currentIndex: number = 0;
  @State private hideEnglish: boolean = false;
  @State private hideMeaning: boolean = false;
  @State private studyWindowSlot: number = 1;
  @State private choosingToday: boolean = true;
  @State private selectedPageIndex: number = 0;

  onChangeStudyPage: (nextIndex: number) => void = (_nextIndex: number): void => {};
  onOpenWordDetail: (word: WordItem) => void = (_word: WordItem): void => {};
  onSpeakWord: (word: string) => void = (_word: string): void => {};

  aboutToAppear(): void {
    this.selectedPageIndex = normalizeStudyPageIndex(this.currentIndex);
  }

  private hiddenText(): string {
    return '••••';
  }

  private selectedPageLabel(): string {
    return `${this.selectedPageIndex + 1}/${studyPageCount()}`;
  }

  private changeSelectedPage(delta: number): void {
    this.selectedPageIndex = normalizeStudyPageIndex(this.selectedPageIndex + delta);
  }

  private startTodayStudy(): void {
    this.onChangeStudyPage(this.selectedPageIndex);
    this.studyWindowSlot = 1;
    this.choosingToday = false;
  }

  build() {
    Column() {
      if (this.choosingToday) {
        this.TodayPicker()
      } else {
        this.StudySwiper()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  TodayPicker() {
    Column() {
      Row() {
        Text('今日')
          .fontSize(14)
          .fontColor('#6E6A60')

        Blank()

        Text(this.selectedPageLabel())
          .fontSize(14)
          .fontColor('#171717')
      }
      .width('100%')

      Column() {
        this.WordList(this.selectedPageIndex)
      }
      .layoutWeight(1)
      .width('100%')

      Row({ space: 10 }) {
        Button('<')
          .layoutWeight(1)
          .height(48)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.changeSelectedPage(-1);
          })

        Button('开始')
          .layoutWeight(2)
          .height(48)
          .fontSize(15)
          .fontColor('#FFFFFF')
          .backgroundColor('#171717')
          .borderRadius(8)
          .onClick(() => {
            this.startTodayStudy();
          })

        Button('>')
          .layoutWeight(1)
          .height(48)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .onClick(() => {
            this.changeSelectedPage(1);
          })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  StudySwiper() {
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
