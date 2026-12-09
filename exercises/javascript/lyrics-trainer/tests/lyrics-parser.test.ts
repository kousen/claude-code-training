import { describe, it, expect } from 'vitest'
import { processLyricsText } from '../src/lyrics-parser'

describe('processLyricsText', () => {
  it('trims lines, drops blank lines, and keeps case and order', () => {
    const text = '  Zebra LINE  \n\n\t\napple line\n   \nMiddle Line\t';
    expect(processLyricsText(text)).toEqual(['Zebra LINE', 'apple line', 'Middle Line']);
  });
});
