import { textToSpeech } from '@kit.CoreSpeechKit';
import { SpeechVoice } from '../models/StudyModels';
import { ServiceLogger } from './ServiceLogger';

interface SpeechVoiceInfo extends textToSpeech.VoiceInfo {
  status?: string;
}

export class SpeechService {
  private static cachedVoices: SpeechVoice[] = [];
  private static cachedVoicesAt: number = 0;

  private engine?: textToSpeech.TextToSpeechEngine;
  private engineVoiceKey: string = '';

  async listVoices(forceRefresh: boolean = false): Promise<SpeechVoice[]> {
    const now = Date.now();
    if (!forceRefresh && SpeechService.cachedVoices.length > 0 && now - SpeechService.cachedVoicesAt < 10 * 60 * 1000) {
      return SpeechService.cachedVoices;
    }

    const voices: SpeechVoice[] = [];
    await this.appendVoices(voices, 1);
    await this.appendVoices(voices, 0);

    const sortedVoices = SpeechService.sortVoices(voices);
    SpeechService.cachedVoices = sortedVoices;
    SpeechService.cachedVoicesAt = now;
    return sortedVoices;
  }

  async speak(text: string, voice?: SpeechVoice): Promise<string | undefined> {
    const content = text.trim();
    if (content.length === 0) {
      return undefined;
    }

    try {
      const targetVoice = voice !== undefined ? voice : await this.defaultVoice();
      if (targetVoice === undefined) {
        return '发音失败：没有可用音色';
      }
      if (!SpeechService.isUsableVoice(targetVoice)) {
        return `发音失败：音色未安装，请在设置中选择“已安装”音色：${targetVoice.label}`;
      }

      const engine = await this.ensureEngine(targetVoice);
      if (engine.isBusy()) {
        engine.stop();
      }
      engine.speak(content, {
        requestId: `word_${Date.now()}`
      });
      return undefined;
    } catch (error) {
      return `发音失败：${SpeechService.errorText(error)}`;
    }
  }

  private async defaultVoice(): Promise<SpeechVoice | undefined> {
    const voices = await this.listVoices();
    const usableIndex = voices.findIndex((voice: SpeechVoice) => SpeechService.isUsableVoice(voice));
    if (usableIndex >= 0) {
      return voices[usableIndex];
    }
    return voices.length > 0 ? voices[0] : undefined;
  }

  private async appendVoices(voices: SpeechVoice[], online: number): Promise<void> {
    try {
      const queried = await textToSpeech.listVoices({
        requestId: `voices_${online}_${Date.now()}`,
        online: online
      });
      queried.forEach((voiceInfo: textToSpeech.VoiceInfo) => {
        const voice = SpeechService.toSpeechVoice(voiceInfo, online);
        if (voices.findIndex((item: SpeechVoice) => item.key === voice.key) < 0) {
          voices.push(voice);
        }
      });
    } catch (error) {
      ServiceLogger.warn('WordMaskSpeech', `list voices online=${online}`, error);
    }
  }

  private async ensureEngine(voice: SpeechVoice): Promise<textToSpeech.TextToSpeechEngine> {
    if (this.engine !== undefined && this.engineVoiceKey === voice.key) {
      return this.engine;
    }

    if (this.engine !== undefined) {
      try {
        this.engine.shutdown();
      } catch (error) {
        ServiceLogger.warn('WordMaskSpeech', 'shutdown tts engine', error);
      }
    }

    const engine = await this.createEngine(voice);
    if (engine === undefined) {
      throw new Error('TTS 引擎创建失败');
    }

    engine.setListener({
      onStart: (_requestId: string, _response: textToSpeech.StartResponse): void => {
      },
      onComplete: (_requestId: string, _response: textToSpeech.CompleteResponse): void => {
      },
      onStop: (_requestId: string, _response: textToSpeech.StopResponse): void => {
      },
      onError: (_requestId: string, _errorCode: number, _errorMessage: string): void => {
        ServiceLogger.info('WordMaskSpeech', `tts onError ${_errorCode} ${_errorMessage}`);
      }
    });
    this.engine = engine;
    this.engineVoiceKey = voice.key;
    return engine;
  }

  private async createEngine(voice: SpeechVoice): Promise<textToSpeech.TextToSpeechEngine | undefined> {
    try {
      return await textToSpeech.createEngine({
        language: voice.language,
        person: voice.person,
        online: voice.online,
        extraParams: {
          style: voice.style
        }
      });
    } catch (error) {
      ServiceLogger.warn('WordMaskSpeech', 'create tts engine', error);
      return undefined;
    }
  }

  private static toSpeechVoice(voiceInfo: textToSpeech.VoiceInfo, online: number): SpeechVoice {
    const detailedVoice = voiceInfo as SpeechVoiceInfo;
    const style = voiceInfo.style.length > 0 ? voiceInfo.style : 'default';
    const modeText = online === 1 ? '离线' : '在线';
    const status = SpeechService.optionalText(detailedVoice.status);
    const description = voiceInfo.description;
    const statusText = status.length > 0 ? status : 'UNKNOWN';
    const nameText = description.length > 0 ? description : `${voiceInfo.language} ${voiceInfo.person}`;
    const installText = statusText === 'INSTALLED' ? '已安装' : statusText;
    return {
      key: `${online}|${voiceInfo.language}|${voiceInfo.person}|${style}`,
      label: `${nameText} · ${modeText} · ${installText}`,
      language: voiceInfo.language,
      person: voiceInfo.person,
      online: online,
      style: style,
      status: statusText,
      description: nameText
    };
  }

  private static sortVoices(voices: SpeechVoice[]): SpeechVoice[] {
    return voices.sort((left: SpeechVoice, right: SpeechVoice) => {
      const scoreDiff = SpeechService.voiceScore(right) - SpeechService.voiceScore(left);
      if (scoreDiff !== 0) {
        return scoreDiff;
      }
      return left.label.localeCompare(right.label);
    });
  }

  private static voiceScore(voice: SpeechVoice): number {
    let score = 0;
    if (SpeechService.isUsableVoice(voice)) {
      score += 100;
    }
    if (voice.language.toLowerCase().indexOf('en') === 0) {
      score += 10;
    }
    if (voice.online === 1) {
      score += 1;
    }
    return score;
  }

  static isUsableVoice(voice: SpeechVoice): boolean {
    return !(voice.online === 1 && voice.status.length > 0 && voice.status !== 'INSTALLED');
  }

  private static optionalText(value?: string): string {
    return value === undefined ? '' : value;
  }

  private static errorText(error: Object): string {
    if (error && typeof error === 'object') {
      const record = error as Record<string, Object>;
      const code = record['code'];
      const message = record['message'];
      if (code !== undefined && message !== undefined) {
        return `${code} ${message}`;
      }
      if (message !== undefined) {
        return `${message}`;
      }
    }
    return '未知错误';
  }
}
