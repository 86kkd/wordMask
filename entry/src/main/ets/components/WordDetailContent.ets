import { ChatMessage } from '../services/DeepSeekService';
import { DEFAULT_DEEPSEEK_CONFIG, DeepSeekConfig } from '../services/DeepSeekConfigStore';
import { WORDS, WordItem } from '../models/StudyModels';

@Component
export struct WordDetailContent {
  @Prop word: WordItem = WORDS[0];
  @Prop config: DeepSeekConfig = DEFAULT_DEEPSEEK_CONFIG;
  @Prop apiKeyInput: string = '';
  @Prop status: string = '准备中';
  @Prop loadingMemory: boolean = false;
  @Prop sending: boolean = false;
  @Prop memoryContent: string = '';
  @Prop sentence: string = '';
  @Prop userInput: string = '';
  @Prop conversation: ChatMessage[] = [];
  @Prop chatMessages: ChatMessage[] = [];

  onBack: () => void = (): void => {};
  onApiKeyChange: (value: string) => void = (_value: string): void => {};
  onSaveApiKeyAndLoad: () => void = (): void => {};
  onSpeakPhonetic: () => void = (): void => {};
  onUserInputChange: (value: string) => void = (_value: string): void => {};
  onSubmitUserInput: () => void = (): void => {};

  private hasApiKey(): boolean {
    return this.config.apiKey.length > 0;
  }

  private inputPlaceholder(): string {
    return this.conversation.length === 0 ? '输入你对句子的中文翻译' : '继续提问或追问';
  }

  build() {
    Column() {
      this.Header()

      if (!this.hasApiKey()) {
        Scroll() {
          Column({ space: 18 }) {
            this.WordPanel()
            this.ApiKeyPanel()
          }
          .width('100%')
          .padding({ left: 24, right: 24, bottom: 32 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)
      } else {
        Scroll() {
          Column({ space: 18 }) {
            this.WordPanel()
            this.MemoryPanel()
            this.SentencePanel()
            this.ChatPanel()
          }
          .width('100%')
          .padding({ left: 24, right: 24, bottom: 18 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)

        this.ChatComposer()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FAF9F6')
  }

  @Builder
  Header() {
    Row() {
      Button('<')
        .width(46)
        .height(42)
        .fontSize(22)
        .fontColor('#171717')
        .backgroundColor('#ECE7DE')
        .borderRadius(8)
        .onClick(() => {
          this.onBack();
        })

      Blank()

      Text(this.status)
        .fontSize(13)
        .fontColor('#6E6A60')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 34, bottom: 10 })
  }

  @Builder
  WordPanel() {
    Column({ space: 8 }) {
      Text(this.word.word)
        .fontSize(34)
        .fontWeight(FontWeight.Medium)
        .fontColor('#171717')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.word.phonetic)
        .fontSize(17)
        .fontColor('#2E8B7D')
        .onClick(() => {
          this.onSpeakPhonetic();
        })

      Text(this.word.meaning)
        .fontSize(18)
        .fontColor('#3A362F')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 18, bottom: 22 })
  }

  @Builder
  ApiKeyPanel() {
    Column({ space: 12 }) {
      TextInput({ placeholder: 'DeepSeek API Key', text: this.apiKeyInput })
        .type(InputType.Password)
        .height(48)
        .fontSize(14)
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.onApiKeyChange(value);
        })

      Button('保存并生成')
        .width('100%')
        .height(48)
        .fontSize(15)
        .fontColor('#FFFFFF')
        .backgroundColor('#171717')
        .borderRadius(8)
        .onClick(() => {
          this.onSaveApiKeyAndLoad();
        })
    }
    .width('100%')
  }

  @Builder
  MemoryPanel() {
    Column({ space: 10 }) {
      Text(this.loadingMemory ? '生成中' : this.memoryContent)
        .width('100%')
        .fontSize(18)
        .fontColor('#28241F')
        .lineHeight(28)
    }
    .width('100%')
  }

  @Builder
  SentencePanel() {
    Column({ space: 12 }) {
      Text(this.sentence.length > 0 ? this.sentence : '句子生成中')
        .width('100%')
        .fontSize(20)
        .fontColor('#171717')
        .lineHeight(30)

      Text('试着翻译这句话')
        .width('100%')
        .fontSize(14)
        .fontColor('#6E6A60')

      if (this.chatMessages.length === 0) {
        Text('把你的翻译发到下面的输入栏')
          .width('100%')
          .fontSize(14)
          .fontColor('#8A8378')
      }
    }
    .width('100%')
    .margin({ top: 28 })
  }

  @Builder
  ChatPanel() {
    Column({ space: 12 }) {
      ForEach(this.chatMessages, (message: ChatMessage, index: number) => {
        this.ChatBubble(message)
      }, (message: ChatMessage, index: number) => `${index}_${message.role}_${message.content.length}`)

      if (this.sending) {
        Row() {
          Text('正在回复...')
            .constraintSize({ maxWidth: '78%' })
            .fontSize(15)
            .fontColor('#6E6A60')
            .lineHeight(24)
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .backgroundColor('#FFFFFF')
            .borderRadius(8)

          Blank()
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }
    }
    .width('100%')
    .margin({ top: 10 })
  }

  @Builder
  ChatBubble(message: ChatMessage) {
    if (message.role === 'user') {
      Row() {
        Blank()

        Text(message.content)
          .constraintSize({ maxWidth: '78%' })
          .fontSize(15)
          .fontColor('#0F2F28')
          .lineHeight(24)
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor('#CFEFE4')
          .borderRadius(8)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    } else {
      Row() {
        Text(message.content)
          .constraintSize({ maxWidth: '78%' })
          .fontSize(15)
          .fontColor('#28241F')
          .lineHeight(24)
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor('#FFFFFF')
          .borderRadius(8)

        Blank()
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
  }

  @Builder
  ChatComposer() {
    Row({ space: 10 }) {
      TextArea({ placeholder: this.inputPlaceholder(), text: this.userInput })
        .layoutWeight(1)
        .height(52)
        .fontSize(15)
        .fontColor('#171717')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .onChange((value: string) => {
          this.onUserInputChange(value);
        })

      Button(this.conversation.length === 0 ? '提交' : '发送')
        .width(76)
        .height(52)
        .fontSize(15)
        .fontColor('#FFFFFF')
        .backgroundColor(this.sending || this.sentence.length === 0 ? '#8A8378' : '#171717')
        .borderRadius(8)
        .enabled(!this.sending && this.sentence.length > 0)
        .onClick(() => {
          this.onSubmitUserInput();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 14 })
    .backgroundColor('#F0EEE8')
  }
}
