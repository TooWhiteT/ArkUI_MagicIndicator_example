import { MagicIndicatorController, NavigatorHelper, PagerListener, PagerScrollState, TitleListener } from '../core/Pager';
import { lerp, PositionData } from '../core/Geometry';
import { IndicatorFrame, PagerIndicator } from '../indicators/PagerIndicators';
import { PagerTitle, PagerTitleState } from '../titles/PagerTitle';

@ObservedV2
export class PagerNavigator implements PagerListener {
  @Trace revision: number = 0;
  protected controller?: MagicIndicatorController;
  @Trace position: number = 0;
  @Trace offset: number = 0;
  @Trace selectedIndex: number = 0;
  @Trace scrollState: PagerScrollState = PagerScrollState.Idle;

  onAttachToMagicIndicator(controller: MagicIndicatorController): void { this.controller = controller; }
  onDetachFromMagicIndicator(): void { this.controller = undefined; }
  notifyDataSetChanged(): void { this.revision++; }

  onPageSelected(index: number): void {
    this.selectedIndex = index;
    this.revision++;
  }

  onPageScrolled(position: number, offset: number, _pixels: number): void {
    this.position = position;
    this.offset = offset;
    this.revision++;
  }

  onPageScrollStateChanged(state: PagerScrollState): void {
    this.scrollState = state;
    this.revision++;
  }
}

export class CommonNavigatorAdapter {
  titles: PagerTitle[];
  indicator?: PagerIndicator;
  private observers: Set<() => void> = new Set<() => void>();

  constructor(titles: PagerTitle[] = [], indicator?: PagerIndicator) {
    this.titles = titles;
    this.indicator = indicator;
  }

  getCount(): number { return this.titles.length; }
  getTitleView(index: number): PagerTitle { return this.titles[index]; }
  getTitleWeight(index: number): number { return this.getTitleView(index).weight; }
  getIndicator(): PagerIndicator | undefined { return this.indicator; }
  subscribe(observer: () => void): void { this.observers.add(observer); }
  unsubscribe(observer: () => void): void { this.observers.delete(observer); }
  notifyDataSetChanged(): void { this.observers.forEach(observer => observer()); }
}

@ObservedV2
export class CommonNavigator extends PagerNavigator implements TitleListener {
  @Trace adjustMode: boolean = false;
  followTouch: boolean = true;
  enablePivotScroll: boolean = false;
  scrollPivotX: number = 0.5;
  smoothScroll: boolean = true;
  @Trace indicatorOnTop: boolean = false;
  reselectWhenLayout: boolean = true;
  skimOver: boolean = false;
  @Trace leftPadding: number = 0;
  @Trace rightPadding: number = 0;
  @Trace dividerWidth: number = 0;
  @Trace dividerPadding: number = 0;
  @Trace dividerColor: number = 0;
  @Trace titles: PagerTitleState[] = [];
  @Trace measuredWidth: number = 0;
  frame: IndicatorFrame = new IndicatorFrame();
  indicator?: PagerIndicator;
  scrollTo?: (offset: number, animated: boolean) => void;
  viewportWidth: number = 0;
  adapter: CommonNavigatorAdapter;
  private helper: NavigatorHelper = new NavigatorHelper(this);
  private layoutTimer: number = -1;
  private generation: number = 0;
  private observer: () => void = (): void => this.rebuild();

  constructor(adapter: CommonNavigatorAdapter = new CommonNavigatorAdapter()) {
    super();
    this.adapter = adapter;
  }

  setAdapter(adapter: CommonNavigatorAdapter): void {
    this.adapter.unsubscribe(this.observer);
    this.adapter = adapter;
    if (this.controller) {
      adapter.subscribe(this.observer);
      this.rebuild();
    }
  }

  onAttachToMagicIndicator(controller: MagicIndicatorController): void {
    super.onAttachToMagicIndicator(controller);
    this.adapter.subscribe(this.observer);
    this.rebuild();
  }

  onDetachFromMagicIndicator(): void {
    this.adapter.unsubscribe(this.observer);
    clearTimeout(this.layoutTimer);
    this.layoutTimer = -1;
    super.onDetachFromMagicIndicator();
  }

  setViewportWidth(width: number): void {
    if (width === this.viewportWidth) return;
    this.viewportWidth = width;
    this.frame.contentWidth = this.adjustMode ? width : this.measuredWidth;
    this.scheduleLayout();
  }

  notifyDataSetChanged(): void { this.adapter.notifyDataSetChanged(); }

  getPagerTitleView(index: number): PagerTitleState | undefined { return this.titles[index]; }

  private rebuild(): void {
    clearTimeout(this.layoutTimer);
    this.layoutTimer = -1;
    const titles: PagerTitleState[] = [];
    this.generation++;
    for (let i = 0; i < this.adapter.getCount(); ++i) {
      titles.push(new PagerTitleState(this.adapter.getTitleView(i), i, (): void => this.scheduleLayout(), this.generation));
    }
    this.helper.setTotalCount(titles.length);
    this.helper.skimOver = this.skimOver;
    this.frame.items = [];
    this.indicator = this.adapter.getIndicator();
    this.titles = titles;
    this.measuredWidth = 0;
    this.revision++;
  }

  private scheduleLayout(): void {
    if (this.layoutTimer < 0 && this.controller) {
      this.layoutTimer = setTimeout(() => {
        this.layoutTimer = -1;
        this.finishLayout();
      }, 0);
    }
  }

  private finishLayout(): void {
    if (!this.titles.length || this.titles.some((title: PagerTitleState) => !title.hasLayout)) {
      return;
    }
    const items = this.titles.map((title: PagerTitleState) => title.positionData());
    this.frame.items = items;
    this.measuredWidth = items[items.length - 1].outer.right + this.rightPadding;
    this.frame.contentWidth = this.adjustMode ? this.viewportWidth : this.measuredWidth;
    this.indicator?.onPositionDataProvide(items);
    if (this.reselectWhenLayout && this.controller?.scrollState === PagerScrollState.Idle) {
      const index = Math.min(Math.max(this.controller.selectedIndex, 0), items.length - 1);
      this.onPageSelected(index);
      this.onPageScrolled(index, 0, 0);
    } else {
      this.revision++;
    }
  }

  onPageScrollStateChanged(state: PagerScrollState): void {
    super.onPageScrollStateChanged(state);
    this.helper.onPageScrollStateChanged(state);
    this.indicator?.onPageScrollStateChanged(state);
  }

  onPageSelected(index: number): void {
    super.onPageSelected(index);
    this.frame.selectedIndex = index;
    this.helper.onPageSelected(index);
    this.indicator?.onPageSelected(index);
  }

  onPageScrolled(position: number, offset: number, pixels: number): void {
    super.onPageScrolled(position, offset, pixels);
    this.frame.position = position;
    this.frame.offset = offset;
    this.helper.skimOver = this.skimOver;
    this.helper.onPageScrolled(position, offset, pixels);
    this.indicator?.onPageScrolled(position, offset, pixels);
    const items = this.frame.items;
    if (!this.adjustMode && this.followTouch && position >= 0 && position < items.length) {
      const a = items[position].outer;
      const b = items[Math.min(position + 1, items.length - 1)].outer;
      this.scrollTo?.(lerp(a.centerX, b.centerX, offset) - this.viewportWidth * this.scrollPivotX, false);
    }
  }

  scrollOffset: number = 0;

  onSelected(index: number, count: number): void {
    this.titles[index]?.select(true, count);
    const item = this.frame.items[index];
    if (!this.adjustMode && !this.followTouch && item) {
      if (this.enablePivotScroll) {
        this.scrollTo?.(item.outer.centerX - this.viewportWidth * this.scrollPivotX, this.smoothScroll);
      } else if (item.outer.left < this.scrollOffset) {
        this.scrollTo?.(item.outer.left, this.smoothScroll);
      } else if (item.outer.right > this.scrollOffset + this.viewportWidth) {
        this.scrollTo?.(item.outer.right - this.viewportWidth, this.smoothScroll);
      }
    }
  }

  onDeselected(index: number, count: number): void { this.titles[index]?.select(false, count); }
  onEnter(index: number, count: number, percent: number, forward: boolean): void {
    this.titles[index]?.transition(true, count, percent, forward);
  }
  onLeave(index: number, count: number, percent: number, forward: boolean): void {
    this.titles[index]?.transition(false, count, percent, forward);
  }
}
