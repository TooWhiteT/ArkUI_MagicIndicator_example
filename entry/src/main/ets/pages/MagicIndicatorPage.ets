import {
  CircleNavigator, CommonNavigator, MagicIndicator, MagicIndicatorController, ManualPagerDriver,
  PagerCurves, PagerScrollState, PagerTitleState, SwiperBinding
} from 'magicindicator';
import { barsFor, channels, clipTitles, demoFont, Example, ExampleBar, exampleNames, labelsFor } from '../magicindicator/IndicatorPresets';

@ComponentV2
struct ExampleScene {
  @Param @Require example: Example;
  @Local labels: string[] = [];
  @Local bars: ExampleBar[] = [];
  @Local selected: number = 0;
  @Local visited: number[] = [];
  private pager: SwiperController = new SwiperController();
  private events: MagicIndicatorController = new MagicIndicatorController();
  private animatedEvents: MagicIndicatorController = new MagicIndicatorController();
  private binding: SwiperBinding = new SwiperBinding(this.events);
  private manual?: ManualPagerDriver;

  aboutToAppear(): void {
    this.labels = labelsFor(this.example);
    const ui = this.getUIContext();
    this.bars = barsFor(this.example, this.labels, ui.px2vp(1));
    this.binding.pixelsPerVp = ui.vp2px(1);
    if (this.example === Example.Container) {
      this.manual = new ManualPagerDriver(this.events, ui);
      this.manual.handlePageSelected(1, false);
      this.selected = 1;
      this.visited = [1];
    } else if (this.example === Example.Fixed) {
      this.manual = new ManualPagerDriver(this.animatedEvents, ui);
      this.manual.duration = 300;
      this.manual.interpolator = PagerCurves.overshoot(2);
    }
  }

  aboutToDisappear(): void { this.manual?.dispose(); }

  private selectTab(bar: ExampleBar, index: number): void {
    if (bar.clearBadgeOnClick) {
      (bar.navigator as CommonNavigator).getPagerTitleView(index)?.setBadge();
    }
    if (this.selected === index) return;
    if (this.example === Example.Container) {
      this.manual?.handlePageSelected(index);
      if (!this.visited.includes(index)) this.visited = this.visited.concat(index);
      this.selected = index;
    } else {
      const fast = Math.abs(this.selected - index) > 1;
      this.binding.beginJump(this.selected, index);
      this.pager.changeIndex(index, fast ? SwiperAnimationMode.FAST_ANIMATION : SwiperAnimationMode.DEFAULT_ANIMATION);
    }
  }

  private widthFor(bar: ExampleBar): Length {
    if (bar.navigator instanceof CircleNavigator) return (bar.navigator as CircleNavigator).intrinsicWidth();
    if (bar.compact && bar.navigator instanceof CommonNavigator && (bar.navigator as CommonNavigator).measuredWidth > 0) {
      return (bar.navigator as CommonNavigator).measuredWidth;
    }
    return '100%';
  }

  private randomize(): void {
    const labels = channels.slice(0, Math.floor(Math.random() * channels.length) + 1);
    const nav = this.bars[0].navigator as CommonNavigator;
    nav.adapter.titles = clipTitles(labels);
    nav.notifyDataSetChanged();
    this.labels = labels;
    const next = Math.min(this.selected, labels.length - 1);
    this.selected = next;
    this.pager.changeIndex(next, SwiperAnimationMode.NO_ANIMATION);
    this.binding.onSelected(next);
    this.binding.onScrollStateChanged(PagerScrollState.Idle);
  }

  @LocalBuilder
  customTitle(state: PagerTitleState) {
    Column({ space: 5 }) {
      Image($r('app.media.magic_title_icon')).width(20).height(20)
        .scale({ x: 0.8 + 0.5 * state.fraction, y: 0.8 + 0.5 * state.fraction })
      Text(state.title.text).fontFamily(demoFont).fontSize(14).fontColor(state.color).maxLines(1)
    }
    .justifyContent(FlexAlign.Center).height('100%').padding({ left: 10, right: 10 })
  }

  @Builder
  barView(bar: ExampleBar, index: number) {
    Row() {
      Stack() {
        MagicIndicator({ controller: bar.selectionOnly ? this.animatedEvents : this.events,
          navigator: bar.navigator, titleBuilder: this.customTitle,
          onTabClick: (page: number): void => this.selectTab(bar, page) })
        if (bar.capsule) {
          Row().width('100%').height('100%').border({ width: 1, radius: 22.5, color: '#bc2a2a' })
            .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        }
      }
      .width(this.widthFor(bar)).constraintSize({ maxWidth: '100%' }).height(bar.height)
    }
    .id('indicator-' + index).width('100%').height(bar.height).justifyContent(FlexAlign.Center)
    .backgroundColor(bar.background).margin({ top: bar.marginTop })
  }

  @Builder
  strips() {
    Column() {
      ForEach(this.bars, (bar: ExampleBar, index: number) => {
        this.barView(bar, index)
      }, (_bar: ExampleBar, index: number) => index.toString())
    }
    .width('100%')
  }

  @Builder
  pageText(label: string) {
    Text(label).fontFamily(demoFont).fontSize(24).fontColor(Color.Black).textAlign(TextAlign.Center).width('100%').height('100%')
  }

  @Builder
  swipeContent() {
    Swiper(this.pager) {
      ForEach(this.labels, (label: string) => {
        this.pageText(label)
      }, (label: string, index: number) => index + '/' + label)
    }
    .id('indicator-pager').loop(false).displayCount(1).indicator(false).effectMode(EdgeEffect.None)
    .width('100%').height('100%')
    .onSelected((index: number) => {
      if (index < 0 || index >= this.labels.length) return;
      this.selected = index;
      this.binding.onSelected(index);
      this.manual?.handlePageSelected(index);
    })
    .onScrollStateChanged((state: ScrollState) => {
      const phase = state === ScrollState.Scroll ? PagerScrollState.Dragging :
        (state === ScrollState.Fling ? PagerScrollState.Settling : PagerScrollState.Idle);
      this.binding.onScrollStateChanged(phase);
    })
    .onContentDidScroll((selectedIndex: number, index: number, position: number, length: number) => {
      this.binding.onContentDidScroll(selectedIndex, index, position, length);
    })
  }

  build() {
    Column() {
      if (this.example === Example.Circles) {
        Stack({ alignContent: Alignment.Bottom }) {
          this.swipeContent()
          this.strips()
        }.width('100%').layoutWeight(1)
      } else if (this.example === Example.CustomTitle) {
        Stack() { this.swipeContent() }.width('100%').layoutWeight(1)
        this.strips()
      } else if (this.example === Example.Scrollable) {
        Scroll() { this.strips() }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
        Stack() { this.swipeContent() }.width('100%').height(100)
      } else {
        this.strips()
        if (this.example === Example.Container) {
          Stack() {
            ForEach(this.visited, (index: number) => {
              Text(this.labels[index]).fontFamily(demoFont).fontSize(14).fontColor('#444444').width('100%').height('100%')
                .textAlign(TextAlign.Center).visibility(this.selected === index ? Visibility.Visible : Visibility.Hidden)
            }, (index: number) => index.toString())
          }.width('100%').layoutWeight(1)
        } else {
          Stack() { this.swipeContent() }.width('100%').layoutWeight(1)
        }
        if (this.example === Example.Dynamic) {
          Button('随机页数（当前 ' + this.labels.length + ' 页）').width('100%').onClick(() => this.randomize())
        }
      }
    }
    .width('100%').height('100%').backgroundColor('#dedede')
    .onAreaChange((_old: Area, area: Area) => {
      if (this.example === Example.Scrollable && this.bars.length > 0) {
        const nav = this.bars[0].navigator as CommonNavigator;
        nav.leftPadding = nav.rightPadding = Number(area.width) / 2;
      }
    })
  }
}

@Entry
@ComponentV2
struct MagicIndicatorPage {
  @Local scene: number = -1;

  aboutToAppear(): void {
    this.getUIContext().getFont().registerFont({ familyName: demoFont, familySrc: $rawfile('indicator_demo_roboto.ttf') });
  }

  onBackPress(): boolean {
    if (this.scene < 0) return false;
    this.scene = -1;
    return true;
  }

  build() {
    Column() {
      Row({ space: 12 }) {
        Button('返回', { type: ButtonType.Normal }).fontSize(15).fontColor('#314a65')
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            if (!this.onBackPress()) this.getUIContext().getRouter().back();
          })
        Text(this.scene < 0 ? 'MagicIndicator' : exampleNames[this.scene])
          .fontSize(22).fontWeight(FontWeight.Medium).fontColor('#172433')
      }.width('100%').height(56).padding({ left: 4 }).justifyContent(FlexAlign.Start)
      Divider()
      if (this.scene < 0) {
        List() {
          ForEach(exampleNames, (label: string, index: number) => {
            ListItem() {
              Row() {
                Text(label).fontSize(17).fontColor('#172433').layoutWeight(1)
                Image($r('app.media.ic_public_back')).width(16).height(16).rotate({ angle: 180 })
                  .accessibilityLevel('no')
              }.width('100%').height(53).padding({ left: 18, right: 18 })
            }.id('example-' + index).onClick(() => { this.scene = index; })
          }, (name: string) => name)
        }
        .width('100%').layoutWeight(1).divider({ strokeWidth: 1, color: '#e5e9ed', startMargin: 18 })
      } else {
        Stack() { ExampleScene({ example: this.scene }) }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%').backgroundColor(Color.White)
  }
}
