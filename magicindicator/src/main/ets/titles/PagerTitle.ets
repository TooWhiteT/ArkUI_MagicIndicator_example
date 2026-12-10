import { arkColor, blendArgb, IndicatorRect, PositionData } from '../core/Geometry';
import { TitleListener } from '../core/Pager';

export enum TitleStyle { Simple, ColorTransition, Clip, Dummy, Custom, ScaleTransition, ColorFlip }
export enum BadgeKind { Dot, Count, Custom }
export enum HorizontalAnchor { Left, Right, ContentLeft, ContentRight, Center, LeftEdgeCenter, RightEdgeCenter }
export enum VerticalAnchor { Top, Bottom, ContentTop, ContentBottom, Center, TopEdgeCenter, BottomEdgeCenter }

export class PagerBadge {
  kind: BadgeKind;
  text: string = '';
  xAnchor: HorizontalAnchor = HorizontalAnchor.Left;
  yAnchor: VerticalAnchor = VerticalAnchor.Top;
  xOffset: number = 0;
  yOffset: number = 0;
  autoCancel: boolean = true;
  color: number = 0xffcc0000;

  constructor(kind: BadgeKind = BadgeKind.Dot) {
    this.kind = kind;
  }

  x(w: number, content: IndicatorRect): number {
    let anchor = 0;
    switch (this.xAnchor) {
      case HorizontalAnchor.Right: anchor = w; break;
      case HorizontalAnchor.ContentLeft: anchor = content.left; break;
      case HorizontalAnchor.ContentRight: anchor = content.right; break;
      case HorizontalAnchor.Center: anchor = w / 2; break;
      case HorizontalAnchor.LeftEdgeCenter: anchor = content.left / 2; break;
      case HorizontalAnchor.RightEdgeCenter: anchor = (content.right + w) / 2; break;
    }
    return anchor + this.xOffset;
  }

  y(h: number, content: IndicatorRect): number {
    let anchor = 0;
    switch (this.yAnchor) {
      case VerticalAnchor.Bottom: anchor = h; break;
      case VerticalAnchor.ContentTop: anchor = content.top; break;
      case VerticalAnchor.ContentBottom: anchor = content.bottom; break;
      case VerticalAnchor.Center: anchor = h / 2; break;
      case VerticalAnchor.TopEdgeCenter: anchor = content.top / 2; break;
      case VerticalAnchor.BottomEdgeCenter: anchor = (content.bottom + h) / 2; break;
    }
    return anchor + this.yOffset;
  }
}

export type ContentBoundsProvider = (localBounds: IndicatorRect) => IndicatorRect;

export class PagerTitle {
  key: string;
  text: string;
  style: TitleStyle;
  normalColor: number = 0;
  selectedColor: number = 0;
  fontSize: number = 14;
  fontFamily?: string;
  horizontalPadding: number = 10;
  minScale: number = 0.75;
  changePercent: number = 0.5;
  weight: number = 1;
  badge?: PagerBadge;
  listener?: TitleListener;
  contentBounds?: ContentBoundsProvider;

  constructor(key: string, text: string, style: TitleStyle = TitleStyle.Simple) {
    this.key = key;
    this.text = text;
    this.style = style;
    if (style === TitleStyle.Clip) {
      this.fontSize = 16;
    }
  }
}

@ObservedV2
export class PagerTitleState {
  readonly title: PagerTitle;
  readonly index: number;
  readonly viewKey: string;
  @Trace selected: boolean = false;
  @Trace fraction: number = 0;
  @Trace clipFromLeft: boolean = true;
  @Trace color: string = '';
  @Trace badge?: PagerBadge;
  @Trace localContent: IndicatorRect = new IndicatorRect();
  @Trace bounds: IndicatorRect = new IndicatorRect();
  hasLayout: boolean = false;
  private textWidth?: number;
  private textHeight?: number;
  private explicitContent?: IndicatorRect;
  private changed: () => void;

  constructor(title: PagerTitle, index: number, geometryChanged: () => void, generation: number = 0) {
    this.title = title;
    this.index = index;
    this.viewKey = generation + '/' + title.key;
    this.changed = geometryChanged;
    this.color = arkColor(title.normalColor);
    this.badge = title.badge;
  }

  setBadge(badge?: PagerBadge): void { this.badge = badge; }

  select(selected: boolean, count: number): void {
    this.selected = selected;
    if (this.title.style === TitleStyle.Simple || this.title.style === TitleStyle.Custom) {
      this.color = arkColor(selected ? this.title.selectedColor : this.title.normalColor);
    }
    if (selected) {
      this.title.listener?.onSelected(this.index, count);
      if (this.badge?.autoCancel) {
        this.badge = undefined;
      }
    } else {
      this.title.listener?.onDeselected(this.index, count);
    }
  }

  transition(entering: boolean, count: number, progress: number, forward: boolean): void {
    this.fraction = entering ? progress : 1 - progress;
    this.clipFromLeft = entering ? forward : !forward;
    const title = this.title;
    if (title.style === TitleStyle.ColorTransition || title.style === TitleStyle.ScaleTransition) {
      const from = entering ? title.normalColor : title.selectedColor;
      const to = entering ? title.selectedColor : title.normalColor;
      this.color = arkColor(blendArgb(from, to, progress));
    } else if (title.style === TitleStyle.ColorFlip) {
      const active = entering ? progress >= title.changePercent : progress < title.changePercent;
      this.color = arkColor(active ? title.selectedColor : title.normalColor);
    }
    if (entering) {
      title.listener?.onEnter(this.index, count, progress, forward);
    } else {
      title.listener?.onLeave(this.index, count, progress, forward);
    }
  }

  setBounds(bounds: IndicatorRect): void {
    if (!this.hasLayout || !this.bounds.equals(bounds)) {
      this.bounds = bounds;
      this.hasLayout = true;
      this.updateContent();
    }
  }

  setTextSize(width: number, height: number): void {
    if (this.textWidth !== width || this.textHeight !== height) {
      this.textWidth = width;
      this.textHeight = height;
      this.updateContent();
    }
  }

  /** A custom title can report a child rectangle in its own coordinates. */
  setContentRect(rect: IndicatorRect): void {
    if (!this.explicitContent?.equals(rect)) {
      this.explicitContent = rect;
      this.updateContent();
    }
  }

  positionData(): PositionData {
    return new PositionData(this.bounds, this.localContent.translated(this.bounds.left, this.bounds.top));
  }

  private updateContent(): void {
    const w = this.bounds.width;
    const h = this.bounds.height;
    let box = new IndicatorRect(0, 0, w, h);
    if (this.title.contentBounds) {
      box = this.title.contentBounds(box);
    } else if (this.explicitContent) {
      box = this.explicitContent;
    } else if (this.textWidth !== undefined && this.textHeight !== undefined) {
      const x = (w - this.textWidth) / 2;
      const y = (h - this.textHeight) / 2;
      box = new IndicatorRect(x, y, x + this.textWidth, y + this.textHeight);
    }
    if (!this.localContent.equals(box)) {
      this.localContent = box;
    }
    this.changed();
  }
}
