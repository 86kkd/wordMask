import { StudyState, todayKey } from '../models/StudyModels';

export interface StudyStatePatch {
  currentIndex?: number;
  knownIds?: number[];
  unknownIds?: number[];
  favoriteIds?: number[];
  seenWordIds?: number[];
  lockedTargetIds?: string[];
  guardedAppTokens?: string[];
  selectedTargetId?: string;
  guardEnabled?: boolean;
  speechVoiceKey?: string;
  dailyCount?: number;
  lastStudyDate?: string;
  entertainmentPeriodMinutes?: number;
  wordsPerPeriod?: number;
  periodCompletedWordIds?: number[];
  guardCycleStartedAt?: number;
  guardCycleCount?: number;
}

export function patchStudyState(state: StudyState, patch: StudyStatePatch): StudyState {
  return {
    currentIndex: patch.currentIndex !== undefined ? patch.currentIndex : state.currentIndex,
    knownIds: patch.knownIds !== undefined ? patch.knownIds : state.knownIds,
    unknownIds: patch.unknownIds !== undefined ? patch.unknownIds : state.unknownIds,
    favoriteIds: patch.favoriteIds !== undefined ? patch.favoriteIds : state.favoriteIds,
    seenWordIds: patch.seenWordIds !== undefined ? patch.seenWordIds : state.seenWordIds,
    lockedTargetIds: patch.lockedTargetIds !== undefined ? patch.lockedTargetIds : state.lockedTargetIds,
    guardedAppTokens: patch.guardedAppTokens !== undefined ? patch.guardedAppTokens : state.guardedAppTokens,
    selectedTargetId: patch.selectedTargetId !== undefined ? patch.selectedTargetId : state.selectedTargetId,
    guardEnabled: patch.guardEnabled !== undefined ? patch.guardEnabled : state.guardEnabled,
    speechVoiceKey: patch.speechVoiceKey !== undefined ? patch.speechVoiceKey : state.speechVoiceKey,
    dailyCount: patch.dailyCount !== undefined ? patch.dailyCount : state.dailyCount,
    lastStudyDate: patch.lastStudyDate !== undefined ? patch.lastStudyDate : todayKey(),
    entertainmentPeriodMinutes: patch.entertainmentPeriodMinutes !== undefined ? patch.entertainmentPeriodMinutes : state.entertainmentPeriodMinutes,
    wordsPerPeriod: patch.wordsPerPeriod !== undefined ? patch.wordsPerPeriod : state.wordsPerPeriod,
    periodCompletedWordIds: patch.periodCompletedWordIds !== undefined ? patch.periodCompletedWordIds : state.periodCompletedWordIds,
    guardCycleStartedAt: patch.guardCycleStartedAt !== undefined ? patch.guardCycleStartedAt : state.guardCycleStartedAt,
    guardCycleCount: patch.guardCycleCount !== undefined ? patch.guardCycleCount : state.guardCycleCount
  };
}

export function clampNumber(value: number, min: number, max: number): number {
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}
