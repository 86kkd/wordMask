import common from '@ohos.app.ability.common';
import preferences from '@ohos.data.preferences';
import { ServiceLogger } from './ServiceLogger';

export interface DeepSeekConfig {
  apiKey: string;
  baseUrl: string;
  model: string;
}

export const DEFAULT_DEEPSEEK_CONFIG: DeepSeekConfig = {
  apiKey: '',
  baseUrl: 'https://api.deepseek.com',
  model: 'deepseek-v4-flash'
};

export class DeepSeekConfigStore {
  private store?: preferences.Preferences;

  async load(context: common.UIAbilityContext): Promise<DeepSeekConfig> {
    try {
      this.store = await preferences.getPreferences(context, 'deepseek_config');
      const rawConfig = await this.store.get('config', '');
      if (typeof rawConfig === 'string' && rawConfig.length > 0) {
        return DeepSeekConfigStore.normalizeConfig(JSON.parse(rawConfig) as DeepSeekConfig);
      }
    } catch (error) {
      ServiceLogger.warn('WordMaskDeepSeek', 'load deepseek config', error);
    }
    return DEFAULT_DEEPSEEK_CONFIG;
  }

  async save(config: DeepSeekConfig): Promise<void> {
    if (this.store === undefined) {
      return;
    }
    try {
      await this.store.put('config', JSON.stringify(DeepSeekConfigStore.normalizeConfig(config)));
      await this.store.flush();
    } catch (error) {
      ServiceLogger.warn('WordMaskDeepSeek', 'save deepseek config', error);
    }
  }

  private static normalizeConfig(config: DeepSeekConfig): DeepSeekConfig {
    const baseUrl = typeof config.baseUrl === 'string' && config.baseUrl.trim().length > 0 ? config.baseUrl.trim() : DEFAULT_DEEPSEEK_CONFIG.baseUrl;
    const model = typeof config.model === 'string' && config.model.trim().length > 0 ? config.model.trim() : DEFAULT_DEEPSEEK_CONFIG.model;
    return {
      apiKey: typeof config.apiKey === 'string' ? config.apiKey.trim() : '',
      baseUrl: baseUrl.replace(/\/+$/, ''),
      model: model
    };
  }
}
