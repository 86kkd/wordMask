import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import {
  DEFAULT_ENTERTAINMENT_PERIOD_MINUTES,
  DEFAULT_WORDS_PER_PERIOD,
  EMPTY_STATE,
  MAX_ENTERTAINMENT_PERIOD_MINUTES,
  MAX_WORDS_PER_PERIOD,
  MIN_ENTERTAINMENT_PERIOD_MINUTES,
  MIN_WORDS_PER_PERIOD,
  StudyState,
  isIntegerValue,
  normalizeIndex,
  normalizeIntegerRange,
  normalizeTargetId,
  todayKey
} from '../models/StudyModels';
import { ServiceLogger } from './ServiceLogger';

export class StudyStore {
  private store?: preferences.Preferences;

  async load(context: common.Context): Promise<StudyState> {
    try {
      this.store = await preferences.getPreferences(context, 'study_state');
      const rawState = await this.store.get('state', '');

      if (typeof rawState === 'string' && rawState.length > 0) {
        const parsed = JSON.parse(rawState) as StudyState;
        return this.normalizeState(parsed);
      }
    } catch (error) {
      ServiceLogger.warn('WordMaskStudy', 'load study state', error);
    }

    return this.normalizeState(EMPTY_STATE);
  }

  async save(nextState: StudyState): Promise<void> {
    if (!this.store) {
      return;
    }

    try {
      await this.store.put('state', JSON.stringify(nextState));
      await this.store.flush();
    } catch (error) {
      ServiceLogger.warn('WordMaskStudy', 'save study state', error);
    }
  }

  normalizeState(value: StudyState): StudyState {
    const today = todayKey();
    return {
      currentIndex: normalizeIndex(value.currentIndex),
      knownIds: Array.isArray(value.knownIds) ? value.knownIds : [],
      unknownIds: Array.isArray(value.unknownIds) ? value.unknownIds : [],
      favoriteIds: Array.isArray(value.favoriteIds) ? value.favoriteIds : [],
      seenWordIds: Array.isArray(value.seenWordIds) ? value.seenWordIds : [],
      lockedTargetIds: Array.isArray(value.lockedTargetIds) ? value.lockedTargetIds : EMPTY_STATE.lockedTargetIds,
      guardedAppTokens: Array.isArray(value.guardedAppTokens) ? value.guardedAppTokens : [],
      selectedTargetId: normalizeTargetId(value.selectedTargetId),
      guardEnabled: typeof value.guardEnabled === 'boolean' ? value.guardEnabled : EMPTY_STATE.guardEnabled,
      speechVoiceKey: typeof value.speechVoiceKey === 'string' ? value.speechVoiceKey : EMPTY_STATE.speechVoiceKey,
      dailyCount: value.lastStudyDate === today && isIntegerValue(value.dailyCount) ? value.dailyCount : 0,
      lastStudyDate: today,
      entertainmentPeriodMinutes: normalizeIntegerRange(value.entertainmentPeriodMinutes, DEFAULT_ENTERTAINMENT_PERIOD_MINUTES, MIN_ENTERTAINMENT_PERIOD_MINUTES, MAX_ENTERTAINMENT_PERIOD_MINUTES),
      wordsPerPeriod: normalizeIntegerRange(value.wordsPerPeriod, DEFAULT_WORDS_PER_PERIOD, MIN_WORDS_PER_PERIOD, MAX_WORDS_PER_PERIOD),
      periodCompletedWordIds: Array.isArray(value.periodCompletedWordIds) ? value.periodCompletedWordIds : [],
      guardCycleStartedAt: typeof value.guardCycleStartedAt === 'number' && value.guardCycleStartedAt >= 0 ? Math.floor(value.guardCycleStartedAt) : 0,
      guardCycleCount: isIntegerValue(value.guardCycleCount) ? value.guardCycleCount : 0
    };
  }
}
