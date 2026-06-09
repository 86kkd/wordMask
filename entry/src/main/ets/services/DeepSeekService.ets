import http from '@ohos.net.http';
import { DeepSeekConfig } from './DeepSeekConfigStore';
import { ServiceLogger } from './ServiceLogger';
import { WordItem } from '../models/StudyModels';

export interface ChatMessage {
  role: string;
  content: string;
}

export interface WordMemoryContent {
  memory: string;
  sentence: string;
}

interface DeepSeekRequestBody {
  model: string;
  messages: ChatMessage[];
  stream: boolean;
  temperature: number;
  max_tokens: number;
}

interface DeepSeekResponseMessage {
  role: string;
  content: string;
}

interface DeepSeekChoice {
  message: DeepSeekResponseMessage;
}

interface DeepSeekChatResponse {
  choices: DeepSeekChoice[];
  error?: DeepSeekError;
}

interface DeepSeekError {
  message: string;
  type?: string;
  code?: string;
}

interface MemoryJson {
  memory: string;
  sentence: string;
}

export class DeepSeekService {
  async generateWordMemory(config: DeepSeekConfig, word: WordItem): Promise<WordMemoryContent> {
    const prompt = [
      `单词：${word.word}`,
      `音标：${word.phonetic}`,
      `中文释义：${word.meaning}`,
      `分类：${word.level}`,
      '',
      '请为考研英语学习者生成记忆内容。',
      '要求：',
      '1. 用中文解释这个词的来源、构词、联想画面、相关故事或使用场景，目标是让人把它和已知经验连接起来。',
      '2. 内容要具体、可视化、有记忆钩子，不要写成词典释义。',
      '3. 再写一个包含该单词的英文幽默句子，适合让用户翻译。',
      '4. 只返回 JSON，不要 Markdown，不要代码块。格式：{"memory":"...","sentence":"..."}'
    ].join('\n');

    const content = await this.chat(config, [
      {
        role: 'system',
        content: '你是严谨但有画面感的考研英语词汇记忆教练。'
      },
      {
        role: 'user',
        content: prompt
      }
    ], 0.75, 900);
    return DeepSeekService.parseMemoryContent(content, word);
  }

  async reviewTranslation(config: DeepSeekConfig, word: WordItem, sentence: string, translation: string): Promise<ChatMessage[]> {
    const messages: ChatMessage[] = [
      {
        role: 'system',
        content: '你是考研英语翻译教练。评价要具体、直接、鼓励但不空泛。'
      },
      {
        role: 'user',
        content: [
          `目标单词：${word.word}`,
          `参考释义：${word.meaning}`,
          `英文句子：${sentence}`,
          `用户翻译：${translation}`,
          '',
          '请评价这次翻译：哪里翻得好，哪里有问题，给出更自然的参考译文。最后用一句话提醒这个单词在句中的意思。'
        ].join('\n')
      }
    ];
    const answer = await this.chat(config, messages, 0.35, 900);
    return messages.concat([{ role: 'assistant', content: answer }]);
  }

  async continueConversation(config: DeepSeekConfig, history: ChatMessage[], userInput: string): Promise<ChatMessage[]> {
    const nextMessages = history.concat([{ role: 'user', content: userInput }]);
    const answer = await this.chat(config, nextMessages, 0.45, 900);
    return nextMessages.concat([{ role: 'assistant', content: answer }]);
  }

  async chat(config: DeepSeekConfig, messages: ChatMessage[], temperature: number, maxTokens: number): Promise<string> {
    if (config.apiKey.trim().length === 0) {
      throw new Error('缺少 DeepSeek API Key');
    }

    const client = http.createHttp();
    try {
      const body: DeepSeekRequestBody = {
        model: config.model,
        messages: messages,
        stream: false,
        temperature: temperature,
        max_tokens: maxTokens
      };
      const response = await DeepSeekService.requestChat(client, `${config.baseUrl}/chat/completions`, config.apiKey, JSON.stringify(body));
      if (response === undefined) {
        throw new Error('DeepSeek 网络请求失败');
      }

      const responseText = typeof response.result === 'string' ? response.result : JSON.stringify(response.result);
      if (response.responseCode < 200 || response.responseCode >= 300) {
        throw new Error(DeepSeekService.httpErrorText(response.responseCode, responseText));
      }

      const parsed = JSON.parse(responseText) as DeepSeekChatResponse;
      if (parsed.error !== undefined) {
        throw new Error(parsed.error.message);
      }
      if (parsed.choices.length === 0 || parsed.choices[0].message.content.length === 0) {
        throw new Error('DeepSeek 没有返回内容');
      }
      return parsed.choices[0].message.content.trim();
    } finally {
      client.destroy();
    }
  }

  private static async requestChat(client: http.HttpRequest, url: string, apiKey: string, body: string): Promise<http.HttpResponse | undefined> {
    try {
      return await client.request(url, {
        method: http.RequestMethod.POST,
        expectDataType: http.HttpDataType.STRING,
        readTimeout: 60000,
        connectTimeout: 20000,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${apiKey}`
        },
        extraData: body
      });
    } catch (error) {
      ServiceLogger.warn('WordMaskDeepSeek', 'request deepseek chat', error);
      return undefined;
    }
  }

  private static parseMemoryContent(content: string, word: WordItem): WordMemoryContent {
    const jsonText = DeepSeekService.stripJsonFence(content);
    try {
      const parsed = JSON.parse(jsonText) as MemoryJson;
      return {
        memory: parsed.memory.length > 0 ? parsed.memory : content,
        sentence: parsed.sentence.length > 0 ? parsed.sentence : `The word "${word.word}" walked into my memory and refused to leave.`
      };
    } catch (error) {
      ServiceLogger.warn('WordMaskDeepSeek', 'parse memory json', error);
      return {
        memory: content,
        sentence: `The word "${word.word}" walked into my memory and refused to leave.`
      };
    }
  }

  private static stripJsonFence(content: string): string {
    let text = content.trim();
    if (text.indexOf('```json') === 0) {
      text = text.substring(7).trim();
    } else if (text.indexOf('```') === 0) {
      text = text.substring(3).trim();
    }
    if (text.lastIndexOf('```') === text.length - 3) {
      text = text.substring(0, text.length - 3).trim();
    }
    return text;
  }

  private static httpErrorText(code: number, body: string): string {
    try {
      const parsed = JSON.parse(body) as DeepSeekChatResponse;
      if (parsed.error !== undefined) {
        return `DeepSeek 请求失败 ${code}：${parsed.error.message}`;
      }
    } catch (error) {
      ServiceLogger.info('WordMaskDeepSeek', 'http error body is not JSON');
    }
    return `DeepSeek 请求失败 ${code}：${body}`;
  }
}
