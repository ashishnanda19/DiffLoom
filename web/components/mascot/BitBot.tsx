import type { CSSProperties } from "react";

/**
 * Bit's body: an original pixel critter (32 by 27 art pixels). A rounded violet block with an
 * ink outline, an antenna whose bulb takes the section's colour, shiny eyes, blush, a cat mouth,
 * stubby arms and two chunky feet. Pure drawing; BitGuide moves it and mascot.css animates it.
 */
const px = (x: number, y: number, w = 1, h = 1) => <rect key={`${x}-${y}-${w}-${h}`} x={x} y={y} width={w} height={h} />;

const ink: CSSProperties = { fill: "var(--bot-ink)" };
const body: CSSProperties = { fill: "var(--bot-body)" };
const light: CSSProperties = { fill: "var(--bot-light)" };
const deep: CSSProperties = { fill: "var(--bot-deep)" };

export function BitBot() {
  return (
    <svg viewBox="0 0 32 27" shapeRendering="crispEdges" className="bot-art">
      {/* Antenna: the bulb glows in the current section's colour. */}
      <g className="bot-antenna">
        <g style={ink}>{[px(15, 3, 2, 4), px(14, 0, 4, 3)]}</g>
        <g className="bot-bulb">{px(15, 1, 2, 1)}</g>
      </g>

      {/* Two chunky feet that take turns stepping. */}
      <g className="bot-foot bot-foot-l">
        <g style={ink}>{px(8, 21, 6, 6)}</g>
        <g style={deep}>{px(9, 22, 4, 4)}</g>
      </g>
      <g className="bot-foot bot-foot-r">
        <g style={ink}>{px(18, 21, 6, 6)}</g>
        <g style={deep}>{px(19, 22, 4, 4)}</g>
      </g>

      {/* Stubby arms; the right one swaps for two waving frames on hover. */}
      <g style={ink}>{px(3, 14, 3, 4)}</g>
      <g style={body}>{px(4, 15, 1, 2)}</g>
      <g className="bot-arm">
        <g style={ink}>{px(26, 14, 3, 4)}</g>
        <g style={body}>{px(27, 15, 1, 2)}</g>
      </g>
      <g className="bot-wave bot-wave-a">
        <g style={ink}>{[px(26, 10, 3, 5), px(27, 8, 3, 3)]}</g>
        <g style={body}>{[px(27, 11, 1, 3), px(28, 9, 1, 2)]}</g>
      </g>
      <g className="bot-wave bot-wave-b">
        <g style={ink}>{[px(26, 11, 4, 4), px(28, 9, 2, 3)]}</g>
        <g style={body}>{[px(27, 12, 2, 2), px(28, 10, 1, 1)]}</g>
      </g>

      {/* The rounded block. */}
      <g style={ink}>{[px(7, 7, 18, 16), px(6, 8, 20, 14), px(5, 9, 22, 12)]}</g>
      <g style={body}>{[px(7, 8, 18, 14), px(6, 9, 20, 12)]}</g>
      <g style={light}>{[px(8, 9, 9, 1), px(7, 10, 1, 3)]}</g>
      <g style={deep}>{[px(7, 20, 18, 1), px(6, 19, 20, 1)]}</g>

      {/* Face: eyes follow the pointer, wander on touch screens, and blink. */}
      <g className="bot-eyes">
        <g className="bot-eyes-wander">
          <g className="bot-eyes-open">
            <g style={ink}>{[px(11, 12, 3, 4), px(18, 12, 3, 4)]}</g>
            <g fill="#fff">{[px(11, 12), px(18, 12), px(13, 15), px(20, 15)]}</g>
          </g>
          <g className="bot-eyes-happy" style={ink}>
            {[px(11, 14), px(12, 13), px(13, 14), px(18, 14), px(19, 13), px(20, 14)]}
          </g>
        </g>
      </g>
      <g className="bot-blush" fill="#f3a3c0" opacity="0.75">{[px(8, 16, 2, 1), px(22, 16, 2, 1)]}</g>
      <g className="bot-mouth" style={ink}>{[px(13, 17), px(14, 18), px(15, 17, 2, 1), px(17, 18), px(18, 17)]}</g>
      <g className="bot-smile">
        <g style={ink}>{[px(13, 17, 6, 1), px(14, 18), px(17, 18)]}</g>
        <g fill="#ff6f9a">{px(15, 18, 2, 1)}</g>
      </g>
    </svg>
  );
}
