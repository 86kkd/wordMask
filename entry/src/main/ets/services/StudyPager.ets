import { WORDS, WordItem } from '../models/StudyModels';

export const WORDS_PER_PAGE: number = 8;

export function studyPageCount(): number {
  const count = Math.ceil(WORDS.length / WORDS_PER_PAGE);
  return count > 0 ? count : 1;
}

export function normalizeStudyPageIndex(value: number): number {
  if (Math.floor(value) !== value) {
    return 0;
  }
  const count = studyPageCount();
  const normalized = value % count;
  return normalized < 0 ? normalized + count : normalized;
}

export function studyRowIndexes(pageIndex: number): number[] {
  const indexes: number[] = [];
  const startIndex = normalizeStudyPageIndex(pageIndex) * WORDS_PER_PAGE;
  const remaining = WORDS.length - startIndex;
  const count = remaining < WORDS_PER_PAGE ? remaining : WORDS_PER_PAGE;
  for (let index = 0; index < count; index++) {
    indexes.push(index);
  }
  return indexes;
}

export function wordIdsOnPage(pageIndex: number): number[] {
  const ids: number[] = [];
  const rows = studyRowIndexes(pageIndex);
  for (let index = 0; index < rows.length; index++) {
    ids.push(wordAt(pageIndex, rows[index]).id);
  }
  return ids;
}

export function wordById(id: number): WordItem | undefined {
  const index = WORDS.findIndex((word: WordItem) => word.id === id);
  return index >= 0 ? WORDS[index] : undefined;
}

export function wordAt(pageIndex: number, rowIndex: number): WordItem {
  const normalizedPage = normalizeStudyPageIndex(pageIndex);
  return WORDS[normalizedPage * WORDS_PER_PAGE + rowIndex];
}
