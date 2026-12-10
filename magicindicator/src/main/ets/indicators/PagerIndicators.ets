import { blendArgb, cssColor, IndicatorRect, lerp, PositionData, positionAt } from '../core/Geometry';
import { Interpolator, PagerCurves, PagerListener, PagerScrollState } from '../core/Pager';

export class IndicatorFrame {
  items: PositionData[] = [];
  position: number = 0;
  offset: number = 0;
  selectedIndex: number = 0;
  height: number = 0;
  contentWidth: number = 0;

  get current(): PositionData { return positionAt(this.items, this.position); }
  get next(): PositionData { return positionAt(this.items, this.position + 1); }
}

/** All coordinates use vp in the title strip, before its horizontal scroll offset. */
export abstract class PagerIndicator implements PagerListener {
  onPageScrolled(_position: number, _offset: number, _pixels: number): void {}
  onPageSelected(_index: number): void {}
  onPageScrollStateChanged(_state: PagerScrollState): void {}
  onPositionDataProvide(_items: PositionData[]): void {}
  abstract draw(context: CanvasRenderingContext2D, frame: IndicatorFrame): void;
}

export enum IndicatorWidthMode { MatchEdge, WrapContent, Exactly }

function paletteColor(colors: number[], f: IndicatorFrame): string {
  if (colors.length === 0) {
    return cssColor(0xff000000);
  }
  const left = colors[Math.abs(f.position) % colors.length];
  const right = colors[Math.abs(f.position + 1) % colors.length];
  return cssColor(blendArgb(left, right, f.offset));
}

function fillRoundRect(ctx: CanvasRenderingContext2D, rect: IndicatorRect, radius: number): void {
  if (rect.width <= 0 || rect.height <= 0) {
    return;
  }
  ctx.beginPath();
  ctx.roundRect(rect.left, rect.top, rect.width, rect.height,
    Math.min(Math.max(0, radius), rect.width / 2, rect.height / 2));
  ctx.fill();
}

function horizontalBounds(data: PositionData, mode: IndicatorWidthMode, width: number, inset: number): IndicatorRect {
  if (mode === IndicatorWidthMode.Exactly) {
    return new IndicatorRect(data.outer.centerX - width / 2, 0, data.outer.centerX + width / 2, 0);
  }
  const box = mode === IndicatorWidthMode.WrapContent ? data.content : data.outer;
  return new IndicatorRect(box.left + inset, box.top, box.right - inset, box.bottom);
}

export class LinePagerIndicator extends PagerIndicator {
  mode: IndicatorWidthMode = IndicatorWidthMode.MatchEdge;
  lineHeight: number = 3;
  lineWidth: number = 10;
  xOffset: number = 0;
  yOffset: number = 0;
  roundRadius: number = 0;
  startInterpolator: Interpolator = PagerCurves.linear;
  endInterpolator: Interpolator = PagerCurves.linear;
  colors: number[] = [];

  bounds(f: IndicatorFrame): IndicatorRect {
    const a = horizontalBounds(f.current, this.mode, this.lineWidth, this.xOffset);
    const b = horizontalBounds(f.next, this.mode, this.lineWidth, this.xOffset);
    const bottom = f.height - this.yOffset;
    return new IndicatorRect(lerp(a.left, b.left, this.startInterpolator(f.offset)), bottom - this.lineHeight,
      lerp(a.right, b.right, this.endInterpolator(f.offset)), bottom);
  }

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    ctx.fillStyle = paletteColor(this.colors, f);
    fillRoundRect(ctx, this.bounds(f), this.roundRadius);
  }
}

export class WrapPagerIndicator extends PagerIndicator {
  horizontalPadding: number = 10;
  verticalPadding: number = 6;
  fillColor: number = 0;
  roundRadius?: number;
  startInterpolator: Interpolator = PagerCurves.linear;
  endInterpolator: Interpolator = PagerCurves.linear;

  bounds(f: IndicatorFrame): IndicatorRect {
    const a = f.current.content;
    const b = f.next.content;
    return new IndicatorRect(lerp(a.left, b.left, this.endInterpolator(f.offset)) - this.horizontalPadding,
      a.top - this.verticalPadding, lerp(a.right, b.right, this.startInterpolator(f.offset)) + this.horizontalPadding,
      a.bottom + this.verticalPadding);
  }

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    const rect = this.bounds(f);
    ctx.fillStyle = cssColor(this.fillColor);
    fillRoundRect(ctx, rect, this.roundRadius ?? rect.height / 2);
  }
}

function circle(ctx: CanvasRenderingContext2D, x: number, y: number, r: number): void {
  ctx.beginPath();
  ctx.arc(x, y, Math.max(0, r), 0, 2 * Math.PI);
  ctx.fill();
}

export class BezierPagerIndicator extends PagerIndicator {
  maxCircleRadius: number = 3.5;
  minCircleRadius: number = 2;
  yOffset: number = 1.5;
  startInterpolator: Interpolator = PagerCurves.accelerate;
  endInterpolator: Interpolator = PagerCurves.decelerate;
  colors: number[] = [];

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    const start = this.startInterpolator(f.offset);
    const end = this.endInterpolator(f.offset);
    const a = f.current.outer.centerX;
    const b = f.next.outer.centerX;
    const left = lerp(a, b, start);
    const right = lerp(a, b, end);
    const r1 = lerp(this.maxCircleRadius, this.minCircleRadius, end);
    const r2 = lerp(this.minCircleRadius, this.maxCircleRadius, start);
    const y = f.height - this.yOffset - this.maxCircleRadius;
    const middle = (left + right) / 2;
    ctx.fillStyle = paletteColor(this.colors, f);
    circle(ctx, left, y, r1);
    circle(ctx, right, y, r2);
    ctx.beginPath();
    ctx.moveTo(right, y);
    ctx.lineTo(right, y - r2);
    ctx.quadraticCurveTo(middle, y, left, y - r1);
    ctx.lineTo(left, y + r1);
    ctx.quadraticCurveTo(middle, y, right, y + r2);
    ctx.closePath();
    ctx.fill();
  }
}

export class TriangularPagerIndicator extends PagerIndicator {
  lineHeight: number = 3;
  lineColor: number = 0;
  triangleHeight: number = 8;
  triangleWidth: number = 14;
  yOffset: number = 0;
  reverse: boolean = false;
  startInterpolator: Interpolator = PagerCurves.linear;

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    const x = lerp(f.current.outer.centerX, f.next.outer.centerX, this.startInterpolator(f.offset));
    const bottom = f.height - this.yOffset;
    const top = bottom - this.triangleHeight;
    const base = this.reverse ? top : bottom;
    ctx.fillStyle = cssColor(this.lineColor);
    ctx.fillRect(0, this.reverse ? top : bottom - this.lineHeight, f.contentWidth, this.lineHeight);
    ctx.beginPath();
    ctx.moveTo(x - this.triangleWidth / 2, base);
    ctx.lineTo(x, this.reverse ? bottom : top);
    ctx.lineTo(x + this.triangleWidth / 2, base);
    ctx.closePath();
    ctx.fill();
  }
}

export class TestPagerIndicator extends PagerIndicator {
  outerColor: number = 0xffff0000;
  innerColor: number = 0xff00ff00;

  private outline(ctx: CanvasRenderingContext2D, a: IndicatorRect, b: IndicatorRect, t: number, color: number): void {
    ctx.strokeStyle = cssColor(color);
    ctx.strokeRect(lerp(a.left, b.left, t), lerp(a.top, b.top, t), lerp(a.width, b.width, t), lerp(a.height, b.height, t));
  }

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    this.outline(ctx, f.current.outer, f.next.outer, f.offset, this.outerColor);
    this.outline(ctx, f.current.content, f.next.content, f.offset, this.innerColor);
  }
}

export class DotPagerIndicator extends PagerIndicator {
  radius: number = 3;
  yOffset: number = 3;
  color: number = 0xffffffff;

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    ctx.fillStyle = cssColor(this.color);
    circle(ctx, positionAt(f.items, f.selectedIndex).outer.centerX, f.height - this.yOffset - this.radius, this.radius);
  }
}

export type IndicatorDrawable = (ctx: CanvasRenderingContext2D, bounds: IndicatorRect) => void;

export class CommonPagerIndicator extends PagerIndicator {
  mode: IndicatorWidthMode = IndicatorWidthMode.MatchEdge;
  width: number = 0;
  height: number = 0;
  xOffset: number = 0;
  yOffset: number = 0;
  startInterpolator: Interpolator = PagerCurves.linear;
  endInterpolator: Interpolator = PagerCurves.linear;
  drawable: IndicatorDrawable;

  constructor(drawable: IndicatorDrawable) {
    super();
    this.drawable = drawable;
  }

  draw(ctx: CanvasRenderingContext2D, f: IndicatorFrame): void {
    const a = horizontalBounds(f.current, this.mode, this.width, this.xOffset);
    const b = horizontalBounds(f.next, this.mode, this.width, this.xOffset);
    let top = this.yOffset;
    let bottom = f.height - this.yOffset;
    if (this.mode === IndicatorWidthMode.WrapContent) {
      top = a.top - this.yOffset;
      bottom = a.bottom + this.yOffset;
    } else if (this.mode === IndicatorWidthMode.Exactly) {
      top = bottom - this.height;
    }
    this.drawable(ctx, new IndicatorRect(lerp(a.left, b.left, this.startInterpolator(f.offset)), top,
      lerp(a.right, b.right, this.endInterpolator(f.offset)), bottom));
  }
}
