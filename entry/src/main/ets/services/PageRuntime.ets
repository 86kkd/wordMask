import common from '@ohos.app.ability.common';
import { UIContext } from '@ohos.arkui.UIContext';
import { ServiceLogger } from './ServiceLogger';

interface WordDetailParams {
  wordId: number;
}

interface PageComponent {
  getUIContext(): UIContext;
}

export class PageRuntime {
  static context(component: PageComponent): common.UIAbilityContext {
    const hostContext = component.getUIContext().getHostContext();
    if (hostContext === undefined) {
      throw new Error('页面上下文不可用');
    }
    return hostContext as common.UIAbilityContext;
  }

  static params(component: PageComponent): Record<string, Object> {
    return component.getUIContext().getRouter().getParams() as Record<string, Object>;
  }

  static pushWordDetail(component: PageComponent, wordId: number): void {
    try {
      component.getUIContext().getRouter().pushUrl({
        url: 'pages/WordDetailPage',
        params: {
          wordId: wordId
        } as WordDetailParams
      }).catch((error: Object) => {
        ServiceLogger.warn('WordMaskPage', 'open word detail page', error);
      });
    } catch (error) {
      ServiceLogger.warn('WordMaskPage', 'open word detail page', error);
    }
  }

  static pushRandomMask(component: PageComponent): void {
    try {
      component.getUIContext().getRouter().pushUrl({
        url: 'pages/RandomMaskPage'
      }).catch((error: Object) => {
        ServiceLogger.warn('WordMaskPage', 'open random mask page', error);
      });
    } catch (error) {
      ServiceLogger.warn('WordMaskPage', 'open random mask page', error);
    }
  }

  static back(component: PageComponent): void {
    try {
      component.getUIContext().getRouter().back();
    } catch (error) {
      ServiceLogger.warn('WordMaskPage', 'go back', error);
    }
  }
}
