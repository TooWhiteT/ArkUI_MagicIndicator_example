import {
  BadgeKind, BezierPagerIndicator, CircleNavigator, CommonNavigator, CommonNavigatorAdapter,
  CommonPagerIndicator, DotPagerIndicator, DummyCircleNavigator, HorizontalAnchor, IndicatorRect,
  IndicatorWidthMode, LinePagerIndicator, PagerBadge, PagerCurves, PagerIndicator, PagerNavigator,
  PagerTitle, ScaleCircleNavigator, TestPagerIndicator, TitleStyle, TriangularPagerIndicator,
  VerticalAnchor, WrapPagerIndicator
} from 'magicindicator';

export enum Example { Scrollable, Fixed, Dynamic, IndicatorOnly, Container, Badge, CustomTitle, Circles, Diagnostics }

export const exampleNames: string[] = [
  '可滚动标签', '固定标签', '动态增减标签', '仅指示器', '独立内容容器',
  '角标', '自定义标题布局', '圆点导航', '绘制与扩展检查'
];

export const channels: string[] = ['CUPCAKE', 'DONUT', 'ECLAIR', 'GINGERBREAD', 'HONEYCOMB',
  'ICE_CREAM_SANDWICH', 'JELLY_BEAN', 'KITKAT', 'LOLLIPOP', 'M', 'NOUGAT'];

export const demoFont: string = 'IndicatorDemoRoboto';

export function labelsFor(example: Example): string[] {
  switch (example) {
    case Example.Fixed:
    case Example.Container:
    case Example.Badge:
    case Example.Diagnostics: return ['KITKAT', 'NOUGAT', 'DONUT'];
    case Example.IndicatorOnly: return ['CUPCAKE', 'DONUT', 'ECLAIR', 'GINGERBREAD', 'NOUGAT', 'DONUT'];
    case Example.CustomTitle: return ['NOUGAT', 'DONUT', 'ECLAIR', 'KITKAT'];
    default: return channels.slice();
  }
}

export class ExampleBar {
  navigator: PagerNavigator;
  background: string;
  compact: boolean = false;
  capsule: boolean = false;
  height: number = 45;
  marginTop: number = 5;
  selectionOnly: boolean = false;
  clearBadgeOnClick: boolean = false;

  constructor(nav: PagerNavigator, background: string = '#ffffff') {
    this.navigator = nav;
    this.background = background;
  }
}

const white = 0xffffffff;
const black = 0xff000000;
const gray = 0xff888888;
const orange = 0xfff57c00;
const red = 0xffe94220;
const green = 0xff00c853;
const blue = 0xff40c4ff;

function titles(labels: string[], style: TitleStyle, normal: number, selected: number, size: number): PagerTitle[] {
  return labels.map((label: string, index: number) => {
    const title = new PagerTitle(index.toString(), label, style);
    title.fontSize = size;
    title.fontFamily = demoFont;
    title.normalColor = normal;
    title.selectedColor = selected;
    return title;
  });
}

function nav(labels: string[], style: TitleStyle, normal: number, selected: number, indicator?: PagerIndicator,
  fontSize: number = 14): CommonNavigator {
  return new CommonNavigator(new CommonNavigatorAdapter(titles(labels, style, normal, selected, fontSize), indicator));
}

function line(color: number, mode: IndicatorWidthMode = IndicatorWidthMode.MatchEdge): LinePagerIndicator {
  const indicator = new LinePagerIndicator();
  indicator.colors = [color];
  indicator.mode = mode;
  return indicator;
}

export function clipTitles(labels: string[]): PagerTitle[] {
  return titles(labels, TitleStyle.Clip, 0xfff2c4c4, white, 16);
}

function redClip(labels: string[]): ExampleBar {
  const strip = new CommonNavigator(new CommonNavigatorAdapter(clipTitles(labels)));
  strip.skimOver = true;
  return new ExampleBar(strip, '#d43d3d');
}

function blueStrip(labels: string[]): CommonNavigator {
  return nav(labels, TitleStyle.ColorTransition, 0x88ffffff, white, line(blue));
}

function orangeStrip(labels: string[]): CommonNavigator {
  const indicator = line(orange);
  indicator.lineHeight = 1;
  indicator.yOffset = 39;
  indicator.startInterpolator = PagerCurves.accelerate;
  indicator.endInterpolator = PagerCurves.decelerateWith(1.6);
  return nav(labels, TitleStyle.ScaleTransition, 0xff616161, orange, indicator, 18);
}

function scrollableBars(labels: string[]): ExampleBar[] {
  const smallLine = line(white, IndicatorWidthMode.Exactly);
  smallLine.yOffset = 3;
  const small = nav(labels, TitleStyle.Simple, 0xffc8e6c9, white, smallLine, 12);
  small.scrollPivotX = 0.25;
  const content = nav(labels, TitleStyle.ColorTransition, gray, white, line(white, IndicatorWidthMode.WrapContent));
  const scaled = orangeStrip(labels);
  scaled.scrollPivotX = 0.8;
  const bezier = new BezierPagerIndicator();
  bezier.colors = [0xffff4a42, 0xfffcde64, 0xff73e8f4, 0xff76b0ff, 0xffc683fe];
  const pill = line(green, IndicatorWidthMode.Exactly);
  pill.lineHeight = 6;
  pill.roundRadius = 3;
  pill.startInterpolator = PagerCurves.accelerate;
  pill.endInterpolator = PagerCurves.decelerateWith(2);
  const flip = nav(labels, TitleStyle.ColorFlip, 0xff9e9e9e, green, pill);
  flip.scrollPivotX = 0.65;
  const wrap = new WrapPagerIndicator();
  wrap.fillColor = 0xffebe4e3;
  const wrapped = nav(labels, TitleStyle.Simple, 0xff333333, red, wrap);
  wrapped.scrollPivotX = 0.35;
  const triangle = new TriangularPagerIndicator();
  triangle.lineColor = red;
  const triangular = nav(labels, TitleStyle.Simple, 0xff333333, red, triangle);
  triangular.scrollPivotX = 0.15;
  return [redClip(labels), new ExampleBar(small, '#00c853'), new ExampleBar(content, '#000000'),
    new ExampleBar(blueStrip(labels), '#455a64'), new ExampleBar(scaled),
    new ExampleBar(nav(labels, TitleStyle.ScaleTransition, gray, black, bezier, 18)),
    new ExampleBar(flip, '#fafafa'), new ExampleBar(wrapped), new ExampleBar(triangular)];
}

function capsule(labels: string[]): ExampleBar {
  const indicator = line(0xffbc2a2a);
  indicator.lineHeight = 43;
  indicator.roundRadius = 21.5;
  indicator.yOffset = 1;
  const bar = new ExampleBar(nav(labels, TitleStyle.Clip, red, white, indicator, 16), '#00000000');
  bar.capsule = true;
  bar.compact = true;
  return bar;
}

function dotBadge(): PagerBadge {
  const badge = new PagerBadge(BadgeKind.Dot);
  badge.xAnchor = HorizontalAnchor.Center;
  badge.yAnchor = VerticalAnchor.ContentBottom;
  badge.xOffset = -3;
  badge.yOffset = 2;
  return badge;
}

function fixedBars(labels: string[], badges: boolean, pixel: number): ExampleBar[] {
  const divided = blueStrip(labels);
  divided.dividerWidth = pixel;
  divided.dividerColor = white;
  divided.dividerPadding = 15;
  const first = new ExampleBar(divided, '#455a64');
  first.compact = true;
  const weighted = orangeStrip(labels);
  weighted.adjustMode = true;
  weighted.adapter.titles[0].weight = 2;
  weighted.adapter.titles[1].weight = 1.2;
  if (badges) {
    first.clearBadgeOnClick = true;
    divided.adapter.titles.forEach((title: PagerTitle, index: number) => {
      const badge = index === 2 ? dotBadge() : new PagerBadge(BadgeKind.Count);
      if (index < 2) {
        badge.text = (index + 1).toString();
        badge.xAnchor = index === 0 ? HorizontalAnchor.ContentLeft : HorizontalAnchor.ContentRight;
        badge.yAnchor = VerticalAnchor.ContentTop;
        badge.xOffset = -6;
      }
      badge.autoCancel = false;
      title.badge = badge;
    });
    weighted.adapter.titles[1].badge = dotBadge();
  }
  const lastLine = line(white, badges ? IndicatorWidthMode.MatchEdge : IndicatorWidthMode.Exactly);
  const last = nav(labels, TitleStyle.ColorTransition, gray, white, lastLine);
  last.dividerWidth = 15;
  const fourth = new ExampleBar(last, '#000000');
  fourth.compact = true;
  fourth.selectionOnly = !badges;
  return [first, new ExampleBar(weighted), capsule(labels), fourth];
}

function indicatorOnlyBars(labels: string[]): ExampleBar[] {
  const progress = line(blue);
  progress.lineHeight = 5;
  const triangle = new TriangularPagerIndicator();
  triangle.lineColor = red;
  triangle.lineHeight = 2;
  triangle.triangleHeight = 5;
  triangle.reverse = true;
  const a = nav(labels, TitleStyle.Dummy, 0, 0, progress);
  const b = nav(labels, TitleStyle.Dummy, 0, 0, triangle);
  a.adjustMode = b.adjustMode = true;
  const first = new ExampleBar(a, '#cccccc');
  const second = new ExampleBar(b, '#00000000');
  first.height = second.height = 5;
  second.marginTop = 45;
  return [first, second];
}

function circles(labels: string[]): ExampleBar[] {
  const follow = new CircleNavigator(labels.length);
  const snap = new CircleNavigator(labels.length);
  follow.circleColor = snap.circleColor = 0xffff0000;
  snap.followTouch = false;
  const scale = new ScaleCircleNavigator(labels.length);
  scale.normalColor = 0xffcccccc;
  scale.selectedColor = 0xff444444;
  return [scale, snap, follow].map((item: CircleNavigator) => {
    item.touchable = true;
    const bar = new ExampleBar(item, '#00000000');
    bar.marginTop = 0;
    return bar;
  });
}

function diagnostics(labels: string[]): ExampleBar[] {
  const dummy = new DummyCircleNavigator(labels.length);
  dummy.circleColor = blue;
  dummy.touchable = true;
  const dot = new DotPagerIndicator();
  dot.color = blue;
  const drawable = new CommonPagerIndicator((ctx: CanvasRenderingContext2D, bounds: IndicatorRect): void => {
    ctx.fillStyle = '#455a64';
    ctx.fillRect(bounds.left, bounds.top, bounds.width, bounds.height);
  });
  drawable.mode = IndicatorWidthMode.Exactly;
  drawable.width = 16;
  drawable.height = 4;
  return [new ExampleBar(nav(labels, TitleStyle.Simple, gray, black, new TestPagerIndicator())),
    new ExampleBar(nav(labels, TitleStyle.Simple, gray, black, dot)),
    new ExampleBar(nav(labels, TitleStyle.Simple, gray, black, drawable)), new ExampleBar(dummy)];
}

export function barsFor(example: Example, labels: string[], pixel: number): ExampleBar[] {
  switch (example) {
    case Example.Scrollable: return scrollableBars(labels);
    case Example.Fixed: return fixedBars(labels, false, pixel);
    case Example.Badge: return fixedBars(labels, true, pixel);
    case Example.Dynamic: {
      const bar = redClip(labels);
      bar.marginTop = 0;
      return [bar];
    }
    case Example.IndicatorOnly: return indicatorOnlyBars(labels);
    case Example.Container: return [capsule(labels)];
    case Example.CustomTitle: {
      const strip = nav(labels, TitleStyle.Custom, 0xffcccccc, white);
      strip.adjustMode = true;
      const bar = new ExampleBar(strip, '#000000');
      bar.height = 65;
      bar.marginTop = 0;
      return [bar];
    }
    case Example.Circles: return circles(labels);
    default: return diagnostics(labels);
  }
}
