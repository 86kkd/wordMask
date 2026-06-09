import { StudyState, WORDS, WordItem } from '../models/StudyModels';
import { wordById, wordIdsOnPage } from './StudyPager';

export class UnlockWordPicker {
  static pick(state: StudyState): WordItem {
    const seenCandidates = UnlockWordPicker.wordsFromIds(state.seenWordIds, state.periodCompletedWordIds);
    if (seenCandidates.length > 0) {
      return UnlockWordPicker.randomWord(seenCandidates);
    }

    const pageCandidates = UnlockWordPicker.wordsFromIds(wordIdsOnPage(state.currentIndex), state.periodCompletedWordIds);
    if (pageCandidates.length > 0) {
      return UnlockWordPicker.randomWord(pageCandidates);
    }

    const repeatSeenCandidates = UnlockWordPicker.wordsFromIds(state.seenWordIds, []);
    if (repeatSeenCandidates.length > 0) {
      return UnlockWordPicker.randomWord(repeatSeenCandidates);
    }

    const fallbackCandidates = WORDS.filter((word: WordItem) => state.periodCompletedWordIds.indexOf(word.id) < 0);
    return UnlockWordPicker.randomWord(fallbackCandidates.length > 0 ? fallbackCandidates : WORDS);
  }

  private static wordsFromIds(ids: number[], excludedIds: number[]): WordItem[] {
    const words: WordItem[] = [];
    for (let index = 0; index < ids.length; index++) {
      if (excludedIds.indexOf(ids[index]) >= 0) {
        continue;
      }

      const word = wordById(ids[index]);
      if (word !== undefined && words.findIndex((item: WordItem) => item.id === word.id) < 0) {
        words.push(word);
      }
    }
    return words;
  }

  private static randomWord(words: WordItem[]): WordItem {
    const index = Math.floor(Math.random() * words.length);
    return words[index];
  }
}
