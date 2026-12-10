export enum PagerScrollState {
  Idle,
  Dragging,
  Settling
}

export interface PagerListener {
  onPageScrolled(position: number, offset: number, offsetPixels: number): void;
  onPageSelected(index: number): void;
  onPageScrollStateChanged(state: PagerScrollState): void;
}

export interface TitleListener {
  onEnter(index: number, count: number, percent: number, forward: boolean): void;
  onLeave(index: number, count: number, percent: number, forward: boolean): void;
  onSelected(index: number, count: number): void;
  onDeselected(index: number, count: number): void;
}

/** One pager can drive several independent navigators. */
export class MagicIndicatorController implements PagerListener {
  private listeners: Set<PagerListener> = new Set<PagerListener>();
  selectedIndex: number = 0;
  position: number = 0;
  offset: number = 0;
  offsetPixels: number = 0;
  scrollState: PagerScrollState = PagerScrollState.Idle;

  attach(listener: PagerListener): void {
    if (!this.listeners.has(listener)) {
      this.listeners.add(listener);
      this.replay(listener);
    }
  }

  detach(listener: PagerListener): void {
    this.listeners.delete(listener);
  }

  replay(listener: PagerListener): void {
    listener.onPageScrollStateChanged(this.scrollState);
    listener.onPageSelected(this.selectedIndex);
    listener.onPageScrolled(this.position, this.offset, this.offsetPixels);
  }

  onPageScrolled(position: number, offset: number, offsetPixels: number = 0): void {
    this.position = position;
    this.offset = offset;
    this.offsetPixels = offsetPixels;
    this.listeners.forEach(listener => listener.onPageScrolled(position, offset, offsetPixels));
  }

  onPageSelected(index: number): void {
    this.selectedIndex = index;
    this.listeners.forEach(listener => listener.onPageSelected(index));
  }

  onPageScrollStateChanged(state: PagerScrollState): void {
    this.scrollState = state;
    this.listeners.forEach(listener => listener.onPageScrollStateChanged(state));
  }
}

/** Translates pager callbacks using the dispatch order of upstream NavigatorHelper. */
export class NavigatorHelper implements PagerListener {
  private deselected: Set<number> = new Set<number>();
  private left: Map<number, number> = new Map<number, number>();
  private previousPosition: number = 0;
  private previousIndex: number = 0;
  private count: number = 0;
  currentIndex: number = 0;
  scrollState: PagerScrollState = PagerScrollState.Idle;
  skimOver: boolean = false;
  private listener: TitleListener;

  constructor(listener: TitleListener) {
    this.listener = listener;
  }

  setTotalCount(count: number): void {
    this.count = count;
    this.deselected.clear();
    this.left.clear();
  }

  onPageScrollStateChanged(state: PagerScrollState): void {
    this.scrollState = state;
  }

  onPageSelected(index: number): void {
    this.previousIndex = this.currentIndex;
    this.currentIndex = index;
    this.select(index);
    for (let i = 0; i < this.count; ++i) {
      if (i !== index) {
        this.deselect(i);
      }
    }
  }

  onPageScrolled(position: number, offset: number, _pixels: number = 0): void {
    const sum = position + offset;
    if (this.scrollState === PagerScrollState.Idle) {
      for (let i = 0; i < this.count; ++i) {
        if (i !== this.currentIndex) {
          this.deselect(i);
          this.finishLeave(i, false);
        }
      }
      this.enter(this.currentIndex, 1, false, true);
      this.select(this.currentIndex);
    } else {
      if (sum === this.previousPosition) {
        return;
      }
      const forward = sum > this.previousPosition;
      const reachedNext = forward && offset === 0;
      const neighbor = reachedNext ? position - 1 : position + 1;
      for (let i = 0; i < this.count; ++i) {
        if (i !== position && i !== neighbor) {
          this.finishLeave(i, forward);
        }
      }
      if (forward && !reachedNext) {
        this.leave(position, offset, true, false);
        this.enter(neighbor, offset, true, false);
      } else {
        this.leave(neighbor, 1 - offset, forward, false);
        this.enter(position, 1 - offset, forward, false);
      }
    }
    this.previousPosition = sum;
  }

  private select(index: number): void {
    this.listener.onSelected(index, this.count);
    this.deselected.delete(index);
  }

  private deselect(index: number): void {
    if (!this.deselected.has(index)) {
      this.listener.onDeselected(index, this.count);
      this.deselected.add(index);
    }
  }

  private finishLeave(index: number, forward: boolean): void {
    if (this.left.get(index) !== 1) {
      this.leave(index, 1, forward, true);
    }
  }

  private enter(index: number, percent: number, forward: boolean, force: boolean): void {
    if (force || this.skimOver || this.scrollState === PagerScrollState.Dragging || index === this.currentIndex) {
      this.listener.onEnter(index, this.count, percent, forward);
      this.left.set(index, 1 - percent);
    }
  }

  private leave(index: number, percent: number, forward: boolean, force: boolean): void {
    const unfinishedNeighbor = Math.abs(index - this.currentIndex) === 1 && this.left.get(index) !== 1;
    if (force || this.skimOver || this.scrollState === PagerScrollState.Dragging ||
      index === this.previousIndex || unfinishedNeighbor) {
      this.listener.onLeave(index, this.count, percent, forward);
      this.left.set(index, percent);
    }
  }
}

export type Interpolator = (fraction: number) => number;

export class PagerCurves {
  static linear(t: number): number { return t; }
  static accelerate(t: number): number { return t * t; }
  static decelerate(t: number): number { return 1 - (1 - t) * (1 - t); }
  static easeInOut(t: number): number { return (1 - Math.cos(Math.PI * t)) / 2; }

  static decelerateWith(factor: number): Interpolator {
    return (t: number): number => 1 - Math.pow(1 - t, 2 * factor);
  }

  static overshoot(tension: number = 2): Interpolator {
    return (t: number): number => {
      const x = t - 1;
      return x * x * ((tension + 1) * x + tension) + 1;
    };
  }
}
