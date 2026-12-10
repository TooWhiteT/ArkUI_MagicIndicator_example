import { RectShape } from '@kit.ArkUI';
import { MagicIndicatorController } from './core/Pager';
import { arkColor, IndicatorRect } from './core/Geometry';
import { CommonNavigator, PagerNavigator } from './navigators/CommonNavigator';
import { CircleNavigator } from './navigators/CircleNavigator';
import { PagerTitleState, TitleStyle, BadgeKind, PagerBadge } from './titles/PagerTitle';

@Builder
function emptyTitle(_state: PagerTitleState) {}

@Builder
function emptyNavigator(_navigator: PagerNavigator) {}

@ComponentV2
struct IndicatorLayer {
  @Param @Require model: PagerNavigator;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;

  @Monitor('model.revision')
  updateDrawing(): void { this.paint(); }

  private paint(): void {
    if (!this.ready) return;
    const ctx = this.ctx;
    const width = ctx.width;
    const height = ctx.height;
    ctx.clearRect(0, 0, width, height);
    ctx.save();
    if (this.model instanceof CommonNavigator) {
      const nav = this.model as CommonNavigator;
      if (nav.frame.items.length > 0 && nav.indicator) {
        ctx.translate(-nav.scrollOffset, 0);
        ctx.lineWidth = this.getUIContext().px2vp(1);
        nav.frame.height = height;
        nav.indicator.draw(ctx, nav.frame);
      }
    } else if (this.model instanceof CircleNavigator) {
      (this.model as CircleNavigator).draw(ctx, width, height);
    }
    ctx.restore();
  }

  build() {
    Canvas(this.ctx)
      .width('100%').height('100%')
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no')
      .onReady(() => { this.ready = true; this.paint(); })
  }
}

@ComponentV2
struct TitleCell {
  @Param @Require item: PagerTitleState;
  @Param fillWidth: boolean = false;
  @BuilderParam titleBuilder: (state: PagerTitleState) => void = emptyTitle;
  @BuilderParam badgeBuilder: (state: PagerTitleState) => void = emptyTitle;

  private titleScale(): number {
    return this.item.title.style === TitleStyle.ScaleTransition ?
      this.item.title.minScale + (1 - this.item.title.minScale) * this.item.fraction : 1;
  }

  private fontSize(): string {
    return this.item.title.fontSize + (this.item.title.style === TitleStyle.Clip ? 'vp' : 'fp');
  }

  @Builder
  badgeView(badge: PagerBadge) {
    Stack() {
      if (badge.kind === BadgeKind.Custom) {
        this.badgeBuilder(this.item)
      } else if (badge.kind === BadgeKind.Dot) {
        Blank().width(6).height(6).borderRadius(3).backgroundColor(arkColor(badge.color))
      } else {
        Text(badge.text).fontFamily(this.item.title.fontFamily).fontSize('8vp').fontColor(Color.White).textAlign(TextAlign.Center)
          .width(12).height(12).backgroundColor(arkColor(badge.color)).borderRadius(6)
      }
    }
    .position({
      x: badge.x(this.item.bounds.width, this.item.localContent),
      y: badge.y(this.item.bounds.height, this.item.localContent)
    })
    .hitTestBehavior(HitTestMode.None)
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.item.title.style === TitleStyle.Custom) {
        this.titleBuilder(this.item)
      } else if (this.item.title.style === TitleStyle.Dummy) {
        Blank().width(0).height(0)
      } else {
        Text(this.item.title.text)
          .fontSize(this.fontSize())
          .fontFamily(this.item.title.fontFamily)
          .fontColor(this.item.title.style === TitleStyle.Clip ? arkColor(this.item.title.normalColor) : this.item.color)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ left: this.item.title.horizontalPadding, right: this.item.title.horizontalPadding })
          .scale({ x: this.titleScale(), y: this.titleScale() })
          .onAreaChange((_old: Area, area: Area) => {
            this.item.setTextSize(Number(area.width), Number(area.height));
          })
        if (this.item.title.style === TitleStyle.Clip && this.item.bounds.width > 0) {
          Text(this.item.title.text)
            .fontSize(this.fontSize()).fontFamily(this.item.title.fontFamily).fontColor(arkColor(this.item.title.selectedColor))
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
            .width(this.item.bounds.width).height(this.item.bounds.height)
            .padding({ left: this.item.title.horizontalPadding, right: this.item.title.horizontalPadding })
            .position({ x: 0, y: 0 })
            .clipShape(new RectShape({ width: this.item.bounds.width * this.item.fraction, height: this.item.bounds.height })
              .offset({ x: this.item.clipFromLeft ? 0 : this.item.bounds.width * (1 - this.item.fraction), y: 0 }))
            .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        }
      }
      if (this.item.badge) {
        this.badgeView(this.item.badge!)
      }
    }
    .width(this.fillWidth ? '100%' : undefined).height('100%').clip(true)
  }
}

@ComponentV2
struct CommonBar {
  @Param @Require model: CommonNavigator;
  @Event onTabClick: (index: number) => void = () => {};
  @BuilderParam titleBuilder: (state: PagerTitleState) => void = emptyTitle;
  @BuilderParam badgeBuilder: (state: PagerTitleState) => void = emptyTitle;
  private scroller: Scroller = new Scroller();
  private boundModel?: CommonNavigator;
  private moveScroll = (target: number, smooth: boolean): void => {
    const model = this.model;
    if (model.adjustMode || model.viewportWidth <= 0) return;
    const end = Math.max(0, model.measuredWidth - model.viewportWidth);
    this.scroller.scrollTo({ xOffset: Math.min(end, Math.max(0, target)), yOffset: 0, animation: smooth });
  };

  aboutToAppear(): void { this.bindScroll(); }
  aboutToDisappear(): void { this.unbindScroll(); }

  @Monitor('model')
  bindScroll(): void {
    this.unbindScroll();
    this.boundModel = this.model;
    this.model.scrollTo = this.moveScroll;
  }

  private unbindScroll(): void {
    if (this.boundModel && this.boundModel.scrollTo === this.moveScroll) this.boundModel.scrollTo = undefined;
    this.boundModel = undefined;
  }

  @LocalBuilder
  renderTitle(state: PagerTitleState) { this.titleBuilder(state) }

  @LocalBuilder
  renderBadge(state: PagerTitleState) { this.badgeBuilder(state) }

  @Builder
  strip() {
    Row() {
      ForEach(this.model.titles, (item: PagerTitleState) => {
        if (item.index > 0 && this.model.dividerWidth > 0) {
          Divider().vertical(true).strokeWidth(this.model.dividerWidth).color(arkColor(this.model.dividerColor))
            .height('100%').padding({ top: this.model.dividerPadding, bottom: this.model.dividerPadding })
            .hitTestBehavior(HitTestMode.None)
        }
        TitleCell({ item: item, fillWidth: this.model.adjustMode,
          titleBuilder: this.renderTitle, badgeBuilder: this.renderBadge })
          .layoutWeight(this.model.adjustMode ? this.model.adapter.getTitleWeight(item.index) : 0)
          .height('100%')
          .accessibilityText(item.title.text)
          .onClick(() => {
            if (item.title.style !== TitleStyle.Dummy) this.onTabClick(item.index);
          })
          .onAreaChange((_old: Area, area: Area) => {
            const left = Number(area.position.x);
            const top = Number(area.position.y);
            item.setBounds(new IndicatorRect(left, top, left + Number(area.width), top + Number(area.height)));
          })
      }, (item: PagerTitleState) => item.viewKey)
    }
    .width(this.model.adjustMode ? '100%' : undefined)
    .height('100%')
    .padding({ left: this.model.leftPadding, right: this.model.rightPadding })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (!this.model.indicatorOnTop) {
        IndicatorLayer({ model: this.model })
      }
      if (this.model.adjustMode) {
        this.strip()
      } else {
        Scroll(this.scroller) {
          this.strip()
        }
        .width('100%').height('100%').scrollable(ScrollDirection.Horizontal)
        .align(Alignment.Start).scrollBar(BarState.Off).edgeEffect(EdgeEffect.None)
        .onDidScroll(() => {
          const x = this.scroller.currentOffset().xOffset;
          if (this.model.scrollOffset !== x) {
            this.model.scrollOffset = x;
            this.model.revision++;
          }
        })
      }
      if (this.model.indicatorOnTop) {
        IndicatorLayer({ model: this.model })
      }
    }
    .width('100%').height('100%').clip(true)
    .onAreaChange((_old: Area, area: Area) => {
      this.model.setViewportWidth(Number(area.width));
    })
  }
}

@ComponentV2
export struct MagicIndicator {
  @Param @Require controller: MagicIndicatorController;
  @Param @Require navigator: PagerNavigator;
  @Event onTabClick: (index: number) => void = () => {};
  @BuilderParam titleBuilder: (state: PagerTitleState) => void = emptyTitle;
  @BuilderParam badgeBuilder: (state: PagerTitleState) => void = emptyTitle;
  @BuilderParam navigatorBuilder: (navigator: PagerNavigator) => void = emptyNavigator;
  private attachedNavigator?: PagerNavigator;
  private attachedController?: MagicIndicatorController;

  aboutToAppear(): void { this.attach(); }
  aboutToDisappear(): void { this.detach(); }

  @Monitor('navigator', 'controller')
  attach(): void {
    if (this.attachedController === this.controller && this.attachedNavigator === this.navigator) return;
    this.detach();
    this.attachedNavigator = this.navigator;
    this.attachedController = this.controller;
    this.navigator.onAttachToMagicIndicator(this.controller);
    this.controller.attach(this.navigator);
  }

  private detach(): void {
    if (this.attachedNavigator && this.attachedController) {
      this.attachedController.detach(this.attachedNavigator);
      this.attachedNavigator.onDetachFromMagicIndicator();
    }
    this.attachedNavigator = undefined;
    this.attachedController = undefined;
  }

  private clickCircle(x: number, width: number): void {
    const nav = this.navigator as CircleNavigator;
    if (!nav.touchable && !nav.onCircleClick) return;
    const index = nav.indexAt(x, width);
    if (index >= 0) {
      if (nav.onCircleClick) nav.onCircleClick(index);
      else this.onTabClick(index);
    }
  }

  @LocalBuilder
  renderTitle(state: PagerTitleState) { this.titleBuilder(state) }

  @LocalBuilder
  renderBadge(state: PagerTitleState) { this.badgeBuilder(state) }

  build() {
    if (this.navigator instanceof CommonNavigator) {
      CommonBar({ model: this.navigator as CommonNavigator, titleBuilder: this.renderTitle,
        badgeBuilder: this.renderBadge, onTabClick: this.onTabClick })
    } else if (this.navigator instanceof CircleNavigator) {
      Stack() {
        IndicatorLayer({ model: this.navigator })
      }
      .width('100%').height('100%')
      .onClick((event: ClickEvent) => this.clickCircle(event.x, Number(event.target.area.width)))
    } else {
      this.navigatorBuilder(this.navigator)
    }
  }
}
