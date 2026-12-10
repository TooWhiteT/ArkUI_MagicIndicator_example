import { MagicIndicatorController, NavigatorHelper, PagerCurves, PagerScrollState, Interpolator, TitleListener } from '../core/Pager';
import { blendArgb, cssColor, lerp } from '../core/Geometry';
import { PagerNavigator } from './CommonNavigator';

@ObservedV2
export class CircleNavigator extends PagerNavigator {
  circleCount: number;
  radius: number = 3;
  circleColor: number = 0;
  strokeWidth: number = 1;
  circleSpacing: number = 8;
  leftPadding: number = 0;
  rightPadding: number = 0;
  followTouch: boolean = true;
  touchable: boolean = false;
  startInterpolator: Interpolator = PagerCurves.linear;
  onCircleClick?: (index: number) => void;

  constructor(count: number = 0) {
    super();
    this.circleCount = count;
  }

  intrinsicWidth(): number {
    return this.leftPadding + this.rightPadding + this.circleCount * 2 * this.radius +
      Math.max(0, this.circleCount - 1) * this.circleSpacing + 2 * this.strokeWidth;
  }

  centerX(index: number, _width: number): number {
    return this.leftPadding + this.radius + this.strokeWidth / 2 + index * (2 * this.radius + this.circleSpacing);
  }

  indexAt(x: number, width: number): number {
    if (this.circleCount < 1) return -1;
    const step = this.centerX(1, width) - this.centerX(0, width);
    if (step <= 0) return 0;
    // Equal distances belong to the lower index, as in the upstream nearest-center scan.
    return Math.min(this.circleCount - 1, Math.max(0, Math.ceil((x - this.centerX(0, width)) / step - 0.5)));
  }

  draw(ctx: CanvasRenderingContext2D, width: number, height: number): void {
    if (!this.circleCount) return;
    ctx.strokeStyle = cssColor(this.circleColor);
    ctx.fillStyle = cssColor(this.circleColor);
    ctx.lineWidth = this.strokeWidth;
    for (let i = 0; i < this.circleCount; ++i) {
      ctx.beginPath();
      ctx.arc(this.centerX(i, width), height / 2, this.radius, 0, Math.PI * 2);
      ctx.stroke();
    }
    const last = this.circleCount - 1;
    const selected = Math.min(last, Math.max(0, this.selectedIndex));
    let x = this.centerX(selected, width);
    if (this.followTouch) {
      const a = Math.min(last, Math.max(0, this.position));
      const b = Math.min(last, Math.max(0, this.position + 1));
      x = lerp(this.centerX(a, width), this.centerX(b, width), this.startInterpolator(this.offset));
    }
    ctx.beginPath();
    ctx.arc(x, height / 2, this.radius, 0, Math.PI * 2);
    ctx.fill();
  }
}

@ObservedV2
export class DummyCircleNavigator extends CircleNavigator {
  constructor(count: number = 0) {
    super(count);
    this.followTouch = false;
  }

  centerX(index: number, width: number): number {
    const step = 2 * this.radius + this.circleSpacing;
    return (width - Math.max(0, this.circleCount - 1) * step) / 2 + index * step;
  }
}

@ObservedV2
export class ScaleCircleNavigator extends CircleNavigator implements TitleListener {
  minRadius: number = 3;
  maxRadius: number = 5;
  normalColor: number = 0;
  selectedColor: number = 0;
  skimOver: boolean = true;
  private radii: Map<number, number> = new Map<number, number>();
  private helper: NavigatorHelper = new NavigatorHelper(this);

  intrinsicWidth(): number {
    if (this.circleCount === 0) return this.leftPadding + this.rightPadding;
    return this.leftPadding + this.rightPadding + 2 * this.maxRadius +
      (this.circleCount - 1) * (2 * this.minRadius + this.circleSpacing);
  }

  centerX(index: number, _width: number): number {
    return this.leftPadding + this.maxRadius + index * (2 * this.minRadius + this.circleSpacing);
  }

  onAttachToMagicIndicator(controller: MagicIndicatorController): void {
    super.onAttachToMagicIndicator(controller);
    this.helper.setTotalCount(this.circleCount);
  }

  notifyDataSetChanged(): void {
    this.helper.setTotalCount(this.circleCount);
    this.radii.clear();
    this.controller?.replay(this);
    super.notifyDataSetChanged();
  }

  onPageScrolled(position: number, offset: number, pixels: number): void {
    super.onPageScrolled(position, offset, pixels);
    this.helper.skimOver = this.skimOver;
    this.helper.onPageScrolled(position, offset, pixels);
  }

  onPageSelected(index: number): void {
    super.onPageSelected(index);
    this.helper.onPageSelected(index);
  }

  onPageScrollStateChanged(state: PagerScrollState): void {
    super.onPageScrollStateChanged(state);
    this.helper.onPageScrollStateChanged(state);
  }

  onEnter(index: number, _count: number, t: number, _forward: boolean): void {
    if (this.followTouch) this.radii.set(index, lerp(this.minRadius, this.maxRadius, this.startInterpolator(t)));
  }

  onLeave(index: number, _count: number, t: number, _forward: boolean): void {
    if (this.followTouch) this.radii.set(index, lerp(this.maxRadius, this.minRadius, this.startInterpolator(t)));
  }

  onSelected(index: number, _count: number): void {
    if (!this.followTouch) this.radii.set(index, this.maxRadius);
  }

  onDeselected(index: number, _count: number): void {
    if (!this.followTouch) this.radii.set(index, this.minRadius);
  }

  draw(ctx: CanvasRenderingContext2D, width: number, height: number): void {
    for (let i = 0; i < this.circleCount; ++i) {
      const radius = this.radii.get(i) ?? this.minRadius;
      const difference = this.maxRadius - this.minRadius;
      const t = difference === 0 ? Number(i === this.selectedIndex) : (radius - this.minRadius) / difference;
      ctx.fillStyle = cssColor(blendArgb(this.normalColor, this.selectedColor, t));
      ctx.beginPath();
      ctx.arc(this.centerX(i, width), height / 2, Math.max(0, radius), 0, Math.PI * 2);
      ctx.fill();
    }
  }
}
