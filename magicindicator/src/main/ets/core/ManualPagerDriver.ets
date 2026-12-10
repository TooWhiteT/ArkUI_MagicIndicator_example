import { AnimatorResult, UIContext } from '@kit.ArkUI';
import { Interpolator, MagicIndicatorController, PagerCurves, PagerScrollState } from './Pager';

/** Supplies pager events for show/hide containers or a selection-only pager. */
export class ManualPagerDriver {
  duration: number = 150;
  interpolator: Interpolator = PagerCurves.easeInOut;
  private controller: MagicIndicatorController;
  private ui: UIContext;
  private animation: AnimatorResult | undefined;

  constructor(controller: MagicIndicatorController, ui: UIContext) {
    this.controller = controller;
    this.ui = ui;
  }

  handlePageSelected(index: number, smooth: boolean = true): void {
    if (index === this.controller.selectedIndex && (smooth || this.animation === undefined)) {
      return;
    }
    const start = this.controller.position + this.controller.offset;
    const previousIndex = this.controller.selectedIndex;
    const wasAnimating = this.animation !== undefined;
    this.cancelAnimation();
    if (!smooth || this.duration <= 0 || start === index) {
      this.controller.onPageSelected(index);
      if (wasAnimating) this.controller.onPageScrolled(previousIndex, 0, 0);
      this.settle(index);
      return;
    }
    if (!wasAnimating) this.controller.onPageScrollStateChanged(PagerScrollState.Settling);
    this.controller.onPageSelected(index);
    const anim = this.ui.createAnimator({
      duration: this.duration, easing: 'linear', delay: 0, fill: 'forwards',
      direction: 'normal', iterations: 1, begin: 0, end: 1
    });
    this.animation = anim;
    anim.onFrame = (t: number): void => {
      if (this.animation === anim) {
        const value = start + (index - start) * this.interpolator(t);
        const page = Math.floor(value);
        this.controller.onPageScrolled(page, value - page, 0);
      }
    };
    anim.onFinish = (): void => {
      if (this.animation === anim) {
        this.animation = undefined;
        if (this.controller.position !== index || this.controller.offset !== 0) {
          this.controller.onPageScrolled(index, 0, 0);
        }
        this.controller.onPageScrollStateChanged(PagerScrollState.Idle);
      }
    };
    anim.play();
  }

  dispose(): void {
    if (this.animation !== undefined) {
      this.cancelAnimation();
      this.settle(this.controller.selectedIndex);
    }
  }

  private cancelAnimation(): void {
    const previous = this.animation;
    this.animation = undefined;
    previous?.cancel();
  }

  private settle(index: number): void {
    this.controller.onPageScrollStateChanged(PagerScrollState.Idle);
    this.controller.onPageScrolled(index, 0, 0);
  }
}
