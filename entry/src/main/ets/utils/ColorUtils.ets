export class ColorUtils {
  static answerColor(correct: boolean, streak: number): string {
    if (streak <= 0) {
      return '#FAF9F6';
    }
    return correct ?
      ColorUtils.interpolate('#C8E6C9', '#1B5E20', ColorUtils.streakRatio(streak)) :
      ColorUtils.interpolate('#FFCDD2', '#B71C1C', ColorUtils.streakRatio(streak));
  }

  static answerTextColor(correct: boolean, streak: number): string {
    if (streak < 4) {
      return '#171717';
    }
    return correct ? '#FFFFFF' : '#FFFFFF';
  }

  private static streakRatio(streak: number): number {
    if (streak <= 1) {
      return 0;
    }
    if (streak >= 5) {
      return 1;
    }
    return (streak - 1) / 4;
  }

  private static interpolate(start: string, end: string, ratio: number): string {
    const r = ColorUtils.interpolateChannel(ColorUtils.channel(start, 1), ColorUtils.channel(end, 1), ratio);
    const g = ColorUtils.interpolateChannel(ColorUtils.channel(start, 3), ColorUtils.channel(end, 3), ratio);
    const b = ColorUtils.interpolateChannel(ColorUtils.channel(start, 5), ColorUtils.channel(end, 5), ratio);
    return `#${ColorUtils.hex(r)}${ColorUtils.hex(g)}${ColorUtils.hex(b)}`;
  }

  private static channel(value: string, start: number): number {
    return parseInt(value.substring(start, start + 2), 16);
  }

  private static interpolateChannel(start: number, end: number, ratio: number): number {
    return Math.round(start + (end - start) * ratio);
  }

  private static hex(value: number): string {
    const text = value.toString(16).toUpperCase();
    return text.length === 1 ? `0${text}` : text;
  }
}
