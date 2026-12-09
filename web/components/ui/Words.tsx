import type { CSSProperties } from "react";

/**
 * A line of text where each word rises out of its own mask, one after another.
 * `start` offsets the stagger so a second line carries on from the first.
 * Spaces stay real text, so reading, copying and searching are unchanged.
 */
export function Words({ text, start = 0 }: { text: string; start?: number }) {
  const words = text.split(" ");
  return (
    <>
      {words.map((word, i) => (
        <span key={`${word}-${i}`}>
          <span className="word">
            <span className="word-in" style={{ "--i": start + i } as CSSProperties}>
              {word}
            </span>
          </span>
          {i < words.length - 1 ? " " : null}
        </span>
      ))}
    </>
  );
}
