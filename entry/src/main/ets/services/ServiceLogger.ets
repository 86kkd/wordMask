import hilog from '@ohos.hilog';

const LOG_DOMAIN = 0x0000;

export class ServiceLogger {
  static warn(tag: string, action: string, error: Object): void {
    hilog.warn(LOG_DOMAIN, tag, '%{public}s failed: %{public}s', action, ServiceLogger.errorText(error));
  }

  static info(tag: string, message: string): void {
    hilog.info(LOG_DOMAIN, tag, '%{public}s', message);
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
