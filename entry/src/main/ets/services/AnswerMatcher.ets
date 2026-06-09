import { WordItem } from '../models/StudyModels';

export class AnswerMatcher {
  static matches(answer: string, word: WordItem, expectsEnglish: boolean): boolean {
    if (expectsEnglish) {
      return AnswerMatcher.normalizeEnglish(answer) === AnswerMatcher.normalizeEnglish(word.word);
    }
    return AnswerMatcher.meaningMatches(answer, word.meaning);
  }

  static normalizeEnglish(value: string): string {
    return value.toLowerCase().replace(/[\s\-_'".]/g, '');
  }

  static normalizeMeaning(value: string): string {
    return value.toLowerCase().replace(/[\s,，、;；.。:：!！?？（）()《》"'“”‘’]/g, '');
  }

  private static meaningMatches(answer: string, meaning: string): boolean {
    const normalizedAnswer = AnswerMatcher.normalizeMeaning(answer);
    const normalizedMeaning = AnswerMatcher.normalizeMeaning(meaning);
    if (normalizedAnswer.length === 0) {
      return false;
    }
    if (normalizedAnswer === normalizedMeaning) {
      return true;
    }
    if (normalizedAnswer.length >= 2 && normalizedMeaning.indexOf(normalizedAnswer) >= 0) {
      return true;
    }

    const parts = meaning.split(/[、，,;；]/);
    for (let index = 0; index < parts.length; index++) {
      const part = AnswerMatcher.normalizeMeaning(parts[index]);
      if (part.length > 0 && normalizedAnswer.indexOf(part) >= 0) {
        return true;
      }
    }
    return false;
  }
}
