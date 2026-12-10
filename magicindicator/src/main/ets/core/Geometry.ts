export class IndicatorRect {
  left: number;
  top: number;
  right: number;
  bottom: number;

  constructor(left: number = 0, top: number = 0, right: number = 0, bottom: number = 0) {
    this.left = left;
    this.top = top;
    this.right = right;
    this.bottom = bottom;
  }

  get width(): number { return this.right - this.left; }
  get height(): number { return this.bottom - this.top; }
  get centerX(): number { return (this.left + this.right) / 2; }
  get centerY(): number { return (this.top + this.bottom) / 2; }

  translated(x: number, y: number = 0): IndicatorRect {
    return new IndicatorRect(this.left + x, this.top + y, this.right + x, this.bottom + y);
  }

  equals(other: IndicatorRect): boolean {
    return this.left === other.left && this.top === other.top && this.right === other.right && this.bottom === other.bottom;
  }
}

export class PositionData {
  outer: IndicatorRect;
  content: IndicatorRect;

  constructor(outer: IndicatorRect, content: IndicatorRect = outer) {
    this.outer = outer;
    this.content = content;
  }
}

/** Extends the first or last tab by its own width for overshoot frames. */
export function positionAt(items: PositionData[], index: number): PositionData {
  if (items.length === 0) {
    return new PositionData(new IndicatorRect());
  }
  const edge = Math.min(Math.max(index, 0), items.length - 1);
  const item = items[edge];
  if (index === edge) {
    return item;
  }
  const dx = (index - edge) * item.outer.width;
  return new PositionData(item.outer.translated(dx), item.content.translated(dx));
}

export function lerp(from: number, to: number, t: number): number {
  return from + (to - from) * t;
}

/** Android's evaluator truncates the signed delta before adding the start channel. */
export function blendArgb(from: number, to: number, t: number): number {
  let color = 0;
  for (let shift = 0; shift <= 24; shift += 8) {
    const start = (from >>> shift) & 255;
    const end = (to >>> shift) & 255;
    color |= (start + Math.trunc((end - start) * t)) << shift;
  }
  return color >>> 0;
}

export function cssColor(argb: number): string {
  const r = (argb >>> 16) & 255;
  const g = (argb >>> 8) & 255;
  const b = argb & 255;
  return 'rgba(' + r + ',' + g + ',' + b + ',' + (argb >>> 24) / 255 + ')';
}

export function arkColor(argb: number): string {
  return '#' + (argb >>> 0).toString(16).padStart(8, '0');
}
