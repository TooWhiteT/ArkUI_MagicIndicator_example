import { MagicIndicatorController, PagerScrollState } from './Pager';

/** Adapter for a horizontal, single-page, non-looping ArkUI Swiper. */
export class SwiperBinding {
  private controller: MagicIndicatorController;
  private jumpFrom: number = 0;
  private jumpTo: number = 0;
  private fastJump: boolean = false;
  private lastProgress: number = Number.NaN;
  pixelsPerVp: number = 1;

  constructor(controller: MagicIndicatorController) {
    this.controller = controller;
  }

  /** Call before changeIndex when using FAST_ANIMATION to skip intermediate pages. */
  beginJump(from: number, to: number): void {
    this.jumpFrom = from;
    this.jumpTo = to;
    this.fastJump = Math.abs(to - from) > 1;
    this.lastProgress = Number.NaN;
    this.onScrollStateChanged(PagerScrollState.Settling);
  }

  onScrollStateChanged(state: PagerScrollState): void {
    if (state === PagerScrollState.Dragging) {
      this.fastJump = false;
    }
    if (state !== this.controller.scrollState) {
      this.controller.onPageScrollStateChanged(state);
    }
    if (state === PagerScrollState.Idle) {
      this.fastJump = false;
      this.lastProgress = this.controller.selectedIndex;
      this.controller.onPageScrolled(this.controller.selectedIndex, 0, 0);
    }
  }

  onSelected(index: number): void {
    this.controller.onPageSelected(index);
    if (this.controller.scrollState === PagerScrollState.Idle) {
      this.lastProgress = index;
      this.controller.onPageScrolled(index, 0, 0);
    }
  }

  onContentDidScroll(_selectedIndex: number, index: number, position: number, mainAxisLength: number): void {
    if (this.controller.scrollState === PagerScrollState.Idle) {
      return;
    }
    let value = index - position;
    if (this.fastJump) {
      // In a fast jump the source and destination occupy adjacent on-screen slots.
      if (index !== this.jumpTo && index !== this.jumpFrom) {
        return;
      }
      const t = index === this.jumpFrom ? Math.abs(position) : 1 - Math.abs(position);
      value = this.jumpFrom + (this.jumpTo - this.jumpFrom) * Math.min(1, Math.max(0, t));
    }
    if (Math.abs(value - this.lastProgress) < 0.000001) {
      return;
    }
    this.lastProgress = value;
    const page = Math.floor(value);
    const offset = value - page;
    this.controller.onPageScrolled(page, offset, Math.trunc(offset * mainAxisLength * this.pixelsPerVp));
  }
}
