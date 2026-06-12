import {
  EMPTY_STATE,
  REQUIRED_CARDS,
  StudyState,
  uniqueAppendMany,
  WordItem
} from '../models/StudyModels';
import { PageRuntime } from '../services/PageRuntime';
import { normalizeStudyPageIndex, studyPageCount, studyRowIndexes, wordAt, wordIdsOnPage } from '../services/StudyPager';
import { StudyStore } from '../services/StudyStore';
import { patchStudyState } from '../services/StudyStatePatcher';

@Entry
@Component
struct StudyPickerPage {
  @State private state: StudyState = EMPTY_STATE;
  @State private selectedPageIndex: number = 0;
  @State private loaded: boolean = false;
  @State private busy: boolean = false;
  @State private status: string = '';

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
      const loadedState = await this.studyStore.load(context);
      this.state = loadedState;
      this.selectedPageIndex = normalizeStudyPageIndex(loadedState.currentIndex);
      this.loaded = true;
    } catch (error) {
      this.status = `加载失败：${error}`;
      this.loaded = true;
    }
  }

  private selectedPageLabel(): string {
    return `${this.selectedPageIndex + 1}/${studyPageCount()}`;
  }

  private selectedCountLabel(): string {
    return `已选 ${studyRowIndexes(this.selectedPageIndex).length} 词`;
  }

  private startButtonLabel(): string {
    return this.busy ? '保存中' : `开始学习 ${studyRowIndexes(this.selectedPageIndex).length} 个词`;
  }

  private changeSelectedPage(delta: number): void {
    this.selectedPageIndex = normalizeStudyPageIndex(this.selectedPageIndex + delta);
  }

  private launchedFromIndex(): boolean {
    const params = PageRuntime.params(this);
    return params['fromIndex'] === true;
  }

  private finishPicker(): void {
    if (this.launchedFromIndex()) {
      PageRuntime.back(this);
      return;
    }
    PageRuntime.replaceIndex(this);
  }

  private async startStudy(): Promise<void> {
    if (this.busy) {
      return;
    }

    this.busy = true;
    try {
      const normalizedIndex = normalizeStudyPageIndex(this.selectedPageIndex);
      const changed = normalizedIndex !== normalizeStudyPageIndex(this.state.currentIndex);
      const nextState = patchStudyState(this.state, {
        currentIndex: normalizedIndex,
        seenWordIds: uniqueAppendMany(this.state.seenWordIds, wordIdsOnPage(normalizedIndex)),
        dailyCount: changed && this.state.dailyCount < REQUIRED_CARDS ? this.state.dailyCount + 1 : this.state.dailyCount
      });
      this.state = nextState;
      await this.studyStore.save(nextState);
      this.finishPicker();
    } catch (error) {
      this.status = `保存失败：${error}`;
    } finally {
      this.busy = false;
    }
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
    .padding({ left: 24, right: 24, top: 42, bottom: 24 })
  }

  @Builder
  Content() {
    Column() {
      Row() {
        Text('选词')
          .fontSize(14)
          .fontColor('#6E6A60')

        Blank()

        Text(`第 ${this.selectedPageLabel()} 组`)
          .fontSize(14)
          .fontColor('#171717')
      }
      .width('100%')

      Text(this.selectedCountLabel())
        .width('100%')
        .fontSize(30)
        .fontWeight(FontWeight.Medium)
        .fontColor('#171717')
        .margin({ top: 18, bottom: 10 })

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
          .enabled(!this.busy)
          .onClick(() => {
            this.changeSelectedPage(-1);
          })

        Button(this.startButtonLabel())
          .layoutWeight(2)
          .height(48)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(this.busy ? '#8A8378' : '#171717')
          .borderRadius(8)
          .enabled(!this.busy)
          .onClick(() => {
            this.startStudy();
          })

        Button('>')
          .layoutWeight(1)
          .height(48)
          .fontSize(18)
          .fontColor('#171717')
          .backgroundColor('#ECE7DE')
          .borderRadius(8)
          .enabled(!this.busy)
          .onClick(() => {
            this.changeSelectedPage(1);
          })
      }
      .width('100%')

      if (this.status.length > 0) {
        Text(this.status)
          .width('100%')
          .fontSize(13)
          .fontColor('#B15545')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 12 })
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  WordList(pageIndex: number) {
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
      Text('✓')
        .width(28)
        .height(64)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#171717')
        .textAlign(TextAlign.Center)

      Text(word.word)
        .layoutWeight(1)
        .height(64)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor('#171717')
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

      Text(word.meaning)
        .layoutWeight(1)
        .height(64)
        .fontSize(17)
        .fontWeight(FontWeight.Regular)
        .fontColor('#3A362F')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
  }
}
