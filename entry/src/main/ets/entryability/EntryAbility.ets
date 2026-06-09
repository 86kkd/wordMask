import UIAbility from '@ohos.app.ability.UIAbility';
import window from '@ohos.window';
import { ServiceLogger } from '../services/ServiceLogger';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.loadCurrentPage(windowStage);
  }

  private loadCurrentPage(windowStage: window.WindowStage): void {
    try {
      windowStage.loadContent('pages/Index');
    } catch (error) {
      ServiceLogger.warn('WordMaskEntry', 'load entry page', error);
    }
  }
}
