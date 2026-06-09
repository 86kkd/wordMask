import { WordDetailContent } from '../components/WordDetailContent';
import { ChatMessage, DeepSeekService, WordMemoryContent } from '../services/DeepSeekService';
import { DEFAULT_DEEPSEEK_CONFIG, DeepSeekConfig, DeepSeekConfigStore } from '../services/DeepSeekConfigStore';
import { PageRuntime } from '../services/PageRuntime';
import { SpeechService } from '../services/SpeechService';
import { WORDS, WordItem } from '../models/StudyModels';

@Entry
@Component
struct WordDetailPage {
  @State private word: WordItem = WORDS[0];
  @State private config: DeepSeekConfig = DEFAULT_DEEPSEEK_CONFIG;
  @State private apiKeyInput: string = '';
  @State private status: string = '准备中';
  @State private loadingMemory: boolean = false;
  @State private sending: boolean = false;
  @State private memoryContent: string = '';
  @State private sentence: string = '';
  @State private userInput: string = '';
  @State private conversation: ChatMessage[] = [];
  @State private chatMessages: ChatMessage[] = [];

  private configStore: DeepSeekConfigStore = new DeepSeekConfigStore();
  private deepSeek: DeepSeekService = new DeepSeekService();
  private speechService: SpeechService = new SpeechService();

  aboutToAppear(): void {
    this.loadPage();
  }

  onBackPress(): boolean {
    PageRuntime.back(this);
    return true;
  }

  private async loadPage(): Promise<void> {
    try {
      this.loadWordFromParams();
      const context = PageRuntime.context(this);
      this.config = await this.configStore.load(context);
      this.apiKeyInput = this.config.apiKey;
      if (this.config.apiKey.length === 0) {
        this.status = '输入 DeepSeek API Key 后开始';
        return;
      }
      await this.loadMemory();
    } catch (error) {
      this.status = `加载失败：${WordDetailPage.errorText(error)}`;
    }
  }

  private loadWordFromParams(): void {
    const params = PageRuntime.params(this);
    const rawId = params['wordId'];
    const id = typeof rawId === 'number' ? rawId : 1;
    const index = WORDS.findIndex((item: WordItem) => item.id === id);
    this.word = index >= 0 ? WORDS[index] : WORDS[0];
  }

  private async saveApiKeyAndLoad(): Promise<void> {
    const nextConfig: DeepSeekConfig = {
      apiKey: this.apiKeyInput.trim(),
      baseUrl: this.config.baseUrl,
      model: this.config.model
    };
    try {
      const context = PageRuntime.context(this);
      await this.configStore.load(context);
      await this.configStore.save(nextConfig);
      this.config = nextConfig;
      await this.loadMemory();
    } catch (error) {
      this.status = `保存失败：${WordDetailPage.errorText(error)}`;
    }
  }

  private async loadMemory(): Promise<void> {
    if (this.loadingMemory || this.config.apiKey.length === 0) {
      return;
    }

    this.loadingMemory = true;
    this.status = 'DeepSeek 正在生成联想内容';
    this.memoryContent = '';
    this.sentence = '';
    this.conversation = [];
    this.chatMessages = [];
    try {
      const result: WordMemoryContent = await this.deepSeek.generateWordMemory(this.config, this.word);
      this.memoryContent = result.memory;
      this.sentence = result.sentence;
      this.status = '已生成';
    } catch (error) {
      this.status = `生成失败：${WordDetailPage.errorText(error)}`;
    } finally {
      this.loadingMemory = false;
    }
  }

  private async speakPhonetic(): Promise<void> {
    await this.speechService.speak(this.word.word);
  }

  private async submitUserInput(): Promise<void> {
    const content = this.userInput.trim();
    if (content.length === 0 || this.sending || this.config.apiKey.length === 0) {
      return;
    }

    this.sending = true;
    this.status = 'DeepSeek 正在回复';
    this.userInput = '';
    this.chatMessages = this.chatMessages.concat([{ role: 'user', content: content }]);
    try {
      if (this.conversation.length === 0) {
        const nextConversation = await this.deepSeek.reviewTranslation(this.config, this.word, this.sentence, content);
        const assistantReply = WordDetailPage.lastAssistantMessage(nextConversation);
        this.conversation = nextConversation;
        this.chatMessages = this.chatMessages.concat([{ role: 'assistant', content: assistantReply }]);
      } else {
        const nextConversation = await this.deepSeek.continueConversation(this.config, this.conversation, content);
        const assistantReply = WordDetailPage.lastAssistantMessage(nextConversation);
        this.conversation = nextConversation;
        this.chatMessages = this.chatMessages.concat([{ role: 'assistant', content: assistantReply }]);
      }
      this.status = '对话中';
    } catch (error) {
      const errorText = WordDetailPage.errorText(error);
      this.status = `发送失败：${errorText}`;
      this.chatMessages = this.chatMessages.concat([{ role: 'assistant', content: `发送失败：${errorText}` }]);
    } finally {
      this.sending = false;
    }
  }

  private backHome(): void {
    PageRuntime.back(this);
  }

  private static errorText(error: Object): string {
    if (error && typeof error === 'object') {
      const record = error as Record<string, Object>;
      const message = record['message'];
      if (message !== undefined) {
        return `${message}`;
      }
    }
    return '未知错误';
  }

  private static lastAssistantMessage(messages: ChatMessage[]): string {
    for (let index = messages.length - 1; index >= 0; index--) {
      const message = messages[index];
      if (message.role === 'assistant') {
        return message.content;
      }
    }
    return '';
  }

  build() {
    Column() {
      WordDetailContent({
        word: this.word,
        config: this.config,
        apiKeyInput: this.apiKeyInput,
        status: this.status,
        loadingMemory: this.loadingMemory,
        sending: this.sending,
        memoryContent: this.memoryContent,
        sentence: this.sentence,
        userInput: this.userInput,
        conversation: this.conversation,
        chatMessages: this.chatMessages,
        onBack: (): void => {
          this.backHome();
        },
        onApiKeyChange: (value: string): void => {
          this.apiKeyInput = value;
        },
        onSaveApiKeyAndLoad: (): void => {
          this.saveApiKeyAndLoad();
        },
        onSpeakPhonetic: (): void => {
          this.speakPhonetic();
        },
        onUserInputChange: (value: string): void => {
          this.userInput = value;
        },
        onSubmitUserInput: (): void => {
          this.submitUserInput();
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}
