import { KAOYAN_WORDS } from './KaoyanWords';

export interface WordItem {
  id: number;
  word: string;
  phonetic: string;
  meaning: string;
  example: string;
  exampleMeaning: string;
  level: string;
}

export interface StudyState {
  currentIndex: number;
  knownIds: number[];
  unknownIds: number[];
  favoriteIds: number[];
  seenWordIds: number[];
  lockedTargetIds: string[];
  guardedAppTokens: string[];
  selectedTargetId: string;
  guardEnabled: boolean;
  speechVoiceKey: string;
  dailyCount: number;
  lastStudyDate: string;
  entertainmentPeriodMinutes: number;
  wordsPerPeriod: number;
  periodCompletedWordIds: number[];
  guardCycleStartedAt: number;
  guardCycleCount: number;
}

export interface SpeechVoice {
  key: string;
  label: string;
  language: string;
  person: number;
  online: number;
  style: string;
  status: string;
  description: string;
}

export interface EntertainmentTarget {
  id: string;
  name: string;
  bundleName: string;
  abilityName: string;
  color: string;
}

export const REQUIRED_CARDS = 3;
export const DEFAULT_ENTERTAINMENT_PERIOD_MINUTES = 10;
export const DEFAULT_WORDS_PER_PERIOD = 3;
export const MIN_ENTERTAINMENT_PERIOD_MINUTES = 1;
export const MAX_ENTERTAINMENT_PERIOD_MINUTES = 180;
export const MIN_WORDS_PER_PERIOD = 1;
export const MAX_WORDS_PER_PERIOD = 20;
export const GUARD_STRATEGY_NAME = 'wordmask_entertainment_usage';

export const ENTERTAINMENT_TARGETS: EntertainmentTarget[] = [
  {
    id: 'douyin',
    name: '抖音',
    bundleName: 'com.ss.hm.ugc.aweme',
    abilityName: 'MainAbility',
    color: '#111111'
  },
  {
    id: 'bili',
    name: 'Bilibili',
    bundleName: 'yylx.danmaku.bili',
    abilityName: 'EntryAbility',
    color: '#00A1D6'
  },
  {
    id: 'kuaishou',
    name: '快手',
    bundleName: 'com.kuaishou.hmapp',
    abilityName: 'EntryAbility',
    color: '#F36D21'
  },
  {
    id: 'xiaohongshu',
    name: '小红书',
    bundleName: 'com.xingin.xhs',
    abilityName: 'EntryAbility',
    color: '#E60023'
  },
  {
    id: 'weibo',
    name: '微博',
    bundleName: 'com.sina.weibo.hm',
    abilityName: 'EntryAbility',
    color: '#F5A623'
  },
  {
    id: 'honorofkings',
    name: '王者荣耀',
    bundleName: 'com.tencent.tmgp.sgame',
    abilityName: 'EntryAbility',
    color: '#7755CC'
  },
  {
    id: 'gameforpeace',
    name: '和平精英',
    bundleName: 'com.tencent.tmgp.pubgmhd',
    abilityName: 'EntryAbility',
    color: '#3D6FB6'
  }
];

export const WORDS: WordItem[] = KAOYAN_WORDS;

export const EMPTY_STATE: StudyState = {
  currentIndex: 0,
  knownIds: [],
  unknownIds: [],
  favoriteIds: [],
  seenWordIds: [],
  lockedTargetIds: ['douyin', 'bili'],
  guardedAppTokens: [],
  selectedTargetId: 'douyin',
  guardEnabled: false,
  speechVoiceKey: '',
  dailyCount: 0,
  lastStudyDate: '',
  entertainmentPeriodMinutes: DEFAULT_ENTERTAINMENT_PERIOD_MINUTES,
  wordsPerPeriod: DEFAULT_WORDS_PER_PERIOD,
  periodCompletedWordIds: [],
  guardCycleStartedAt: 0,
  guardCycleCount: 0
};

export function todayKey(): string {
  const date = new Date();
  const monthValue = date.getMonth() + 1;
  const dayValue = date.getDate();
  const month = monthValue < 10 ? `0${monthValue}` : `${monthValue}`;
  const day = dayValue < 10 ? `0${dayValue}` : `${dayValue}`;
  return `${date.getFullYear()}-${month}-${day}`;
}

export function isIntegerValue(value: number): boolean {
  return typeof value === 'number' && value >= 0 && value < 1000000 && Math.floor(value) === value;
}

export function normalizeIntegerRange(value: number, fallback: number, min: number, max: number): number {
  if (!isIntegerValue(value)) {
    return fallback;
  }
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}

export function normalizeIndex(value: number): number {
  if (!isIntegerValue(value)) {
    return 0;
  }
  return value % WORDS.length;
}

export function uniqueAppend(values: number[], id: number): number[] {
  return values.indexOf(id) >= 0 ? values : values.concat([id]);
}

export function uniqueAppendMany(values: number[], ids: number[]): number[] {
  let nextValues = values;
  for (let index = 0; index < ids.length; index++) {
    nextValues = uniqueAppend(nextValues, ids[index]);
  }
  return nextValues;
}

export function withoutNumber(values: number[], id: number): number[] {
  return values.filter((value: number) => value !== id);
}

export function normalizeTargetId(value: string): string {
  const index = ENTERTAINMENT_TARGETS.findIndex((target: EntertainmentTarget) => target.id === value);
  return index >= 0 ? value : EMPTY_STATE.selectedTargetId;
}

