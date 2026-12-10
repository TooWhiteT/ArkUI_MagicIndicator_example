# MagicIndicator-ArkUI版

基于 hackware1993 的 MagicIndicator，通过 AI 辅助移植到 ArkUI，以 100% 还原原版分页指示器的交互为目标。滑动页面时，标题颜色、缩放比例和指示器位置会随手势变化。它既能与 ArkUI `Swiper` 联动，也能为自行切换的内容容器提供导航。[Android 上游项目](https://github.com/hackware1993/MagicIndicator)

## 效果与示例

下面是本仓库示例在 HarmonyOS 模拟器上的截图，依次为可滚动标签、角标和自定义图文标题。[上游 Android 动画对照](https://github.com/hackware1993/MagicIndicator/blob/main/magicindicator.gif)

<p>
  <img src="docs/images/scrollable-tabs.png" width="235" alt="九种滚动标签样式，包括下划线、贝塞尔圆点、包裹背景和三角指示器">
  <img src="docs/images/badges.png" width="235" alt="标签上的数字角标、红点和按权重排列的标题">
  <img src="docs/images/custom-titles.png" width="235" alt="底部图文导航，选中标题的图标放大">
</p>

克隆仓库后，用 DevEco Studio 打开仓库根目录，选择 `entry` 运行，在首页点 **MagicIndicator**。工程使用 HarmonyOS SDK `26.0.1`（API 26），示例直接依赖仓库中的组件源码。

```sh
git clone https://github.com/TooWhiteT/ArkUI_MagicIndicator_example.git
```

| 示例入口 | 样式数 | 可以体验什么 |
| --- | ---: | --- |
| 可滚动标签 | 9 | 拖动长标题栏，比较文字裁切、下划线宽度、贝塞尔拖尾、包裹背景和三角指示器 |
| 固定标签 | 4 | 带分隔线的标签、按 2∶1.2∶1 分配宽度的标签和胶囊选中态 |
| 动态增减标签 | 1 | 随机改变页数，同时更新可滑动页面和选中索引 |
| 仅指示器 | 2 | 用占位标题绘制分页进度条或倒三角 |
| 独立内容容器 | 1 | 点击标题切换内容，保留已访问的页面 |
| 角标 | 4 | 数字角标和红点的定位、选中自动清除与点击清除 |
| 自定义标题布局 | 1 | 图标与文字组合成标签，图标随翻页缩放 |
| 圆点导航 | 3 | 跟手移动、选中后跳转或缩放的圆点，支持点击换页 |

以上 8 组共 25 个样式，对应上游 1.7.0 的演示。另有「绘制与扩展检查」可查看标题边界、选中圆点、自绘指示器和居中圆点导航。[样式配置](entry/src/main/ets/magicindicator/IndicatorPresets.ets) · [演示页面](entry/src/main/ets/pages/MagicIndicatorPage.ets)

## 安装

- **源码模块**　将 `magicindicator/` 放在应用的 `entry/` 同级，在工程 `build-profile.json5` 的 `modules` 数组中加入 `{ "name": "magicindicator", "srcPath": "./magicindicator" }`，在 `entry/oh-package.json5` 的 `dependencies` 中加入 `"magicindicator": "file:../magicindicator"`，然后同步工程。本仓库已配好这两处。[工程配置](build-profile.json5) · [示例依赖](entry/oh-package.json5)
- **本地 HAR**　在本仓库根目录运行 `devecocli build --modules magicindicator --build-mode release`。将生成的 `magicindicator/build/default/outputs/default/magicindicator.har` 复制到使用方的 `entry/libs/`，在该应用的 `entry/` 目录运行 `ohpm install ./libs/magicindicator.har`。
- **OHPM 公仓**　`1.0.0` 上架后，可在使用组件的模块目录运行 `ohpm install magicindicator@1.0.0`。

## 与 Swiper 联动

下面是一个完整的 ArkTS 页面。把它放在应用模块的 `src/main/ets/pages/Index.ets` 即可试用。点击标题会切页，左右拖动内容时，下划线会在两个标题的文字之间移动。

```typescript
import {
  CommonNavigator, CommonNavigatorAdapter, IndicatorWidthMode, LinePagerIndicator,
  MagicIndicator, MagicIndicatorController, PagerScrollState, PagerTitle, SwiperBinding, TitleStyle
} from 'magicindicator'

const pages: string[] = ['关注', '推荐']

function createNavigator(): CommonNavigator {
  const titles = pages.map((label: string): PagerTitle => {
    const title = new PagerTitle(label, label, TitleStyle.ColorTransition)
    title.normalColor = 0xff666666
    title.selectedColor = 0xff1769aa
    return title
  })
  const line = new LinePagerIndicator()
  line.mode = IndicatorWidthMode.WrapContent
  line.colors = [0xff1769aa]
  const navigator = new CommonNavigator(new CommonNavigatorAdapter(titles, line))
  navigator.adjustMode = true
  return navigator
}

@Entry
@ComponentV2
struct Index {
  private pager: SwiperController = new SwiperController()
  private events: MagicIndicatorController = new MagicIndicatorController()
  private binding: SwiperBinding = new SwiperBinding(this.events)
  private navigator: CommonNavigator = createNavigator()

  aboutToAppear(): void {
    this.binding.pixelsPerVp = this.getUIContext().vp2px(1)
  }

  build() {
    Column() {
      Stack() {
        MagicIndicator({
          controller: this.events,
          navigator: this.navigator,
          onTabClick: (index: number) => {
            this.pager.changeIndex(index, SwiperAnimationMode.DEFAULT_ANIMATION)
          }
        })
      }.width('100%').height(44)

      Swiper(this.pager) {
        ForEach(pages, (label: string) => {
          Text(label).width('100%').height('100%').textAlign(TextAlign.Center)
        }, (label: string) => label)
      }
      .width('100%').layoutWeight(1).loop(false).displayCount(1).indicator(false)
      .onSelected((index: number) => this.binding.onSelected(index))
      .onScrollStateChanged((state: ScrollState) => {
        const phase = state === ScrollState.Scroll ? PagerScrollState.Dragging :
          (state === ScrollState.Fling ? PagerScrollState.Settling : PagerScrollState.Idle)
        this.binding.onScrollStateChanged(phase)
      })
      .onContentDidScroll((selected: number, index: number, position: number, length: number) => {
        this.binding.onContentDidScroll(selected, index, position, length)
      })
    }.width('100%').height('100%')
  }
}
```

`SwiperBinding` 适用于水平、单页、非循环的 `Swiper`。如果有三个或更多页面，使用 `SwiperAnimationMode.FAST_ANIMATION` 跨页之前，先调用 `binding.beginJump(当前索引, 目标索引)`。同一组分页可以共用一个 `MagicIndicatorController`，例如让顶部标签和底部圆点同步，各自使用独立的导航器。[完整事件接线](entry/src/main/ets/pages/MagicIndicatorPage.ets)

## 与独立内容容器联动

如果内容由 `Stack` 显隐切换，可从 `magicindicator` 导入 `ManualPagerDriver`，复用上例的 `events` 和 `navigator`。在页面组件内使用下面的成员，将标题的 `onTabClick` 接到 `selectPage(index)`，并根据 `selected` 设置各内容页的 `visibility`。

```typescript
@Local selected: number = 0
private driver?: ManualPagerDriver

aboutToAppear(): void {
  this.driver = new ManualPagerDriver(this.events, this.getUIContext())
  this.driver.handlePageSelected(this.selected, false)
}

private selectPage(index: number): void {
  this.selected = index
  this.driver?.handlePageSelected(index)
}

aboutToDisappear(): void {
  this.driver?.dispose()
}
```

首次定位传 `false` 会立即选中。之后切换默认带动画，可用 `duration` 和 `interpolator` 调整时长与曲线。[独立容器驱动](magicindicator/src/main/ets/core/ManualPagerDriver.ets)

## 定制标题和指示器

**自定义标题布局。** 创建 `PagerTitle` 时选用 `TitleStyle.Custom`，从包中导入 `PagerTitleState`，在页面内定义下方构建器，再将 `titleBuilder: this.tabTitle` 传给 `MagicIndicator`。`fraction` 表示当前标题从未选中到完全选中的进度，适合驱动缩放或透明度。需要区分进入、离开和拖动方向时，可在 `PagerTitle.listener` 上实现 `TitleListener` 的 `onEnter`、`onLeave`、`onSelected` 和 `onDeselected`。[标题实现](magicindicator/src/main/ets/titles/PagerTitle.ets)

```typescript
@LocalBuilder
tabTitle(state: PagerTitleState) {
  Text(state.title.text)
    .fontColor(state.color)
    .scale({ x: 0.85 + 0.15 * state.fraction, y: 0.85 + 0.15 * state.fraction })
    .padding({ left: 12, right: 12 })
}
```

**自绘指示器。** 下例让圆点在相邻标题的内容中心之间移动。把它作为 `new CommonNavigatorAdapter(titles, new SlidingDot())` 的第二个参数传入。`frame.current` 和 `frame.next` 都提供标题外框 `outer` 和内容框 `content`，绘制坐标使用 vp。[内置指示器实现](magicindicator/src/main/ets/indicators/PagerIndicators.ets)

```typescript
import { IndicatorFrame, PagerIndicator } from 'magicindicator'

class SlidingDot extends PagerIndicator {
  draw(ctx: CanvasRenderingContext2D, frame: IndicatorFrame): void {
    const start = frame.current.content.centerX
    const end = frame.next.content.centerX
    const x = start + (end - start) * frame.offset
    ctx.fillStyle = '#1769aa'
    ctx.beginPath()
    ctx.arc(x, frame.height - 4, 3, 0, 2 * Math.PI)
    ctx.fill()
  }
}
```

绘制逻辑需要完整的标题边界时，可覆盖 `onPositionDataProvide`。也可覆盖 `onPageSelected`、`onPageScrolled` 和 `onPageScrollStateChanged` 跟踪分页事件。

| 其他定制需求 | 使用方式 |
| --- | --- |
| 调整下划线宽度 | `LinePagerIndicator.mode` 支持 `MatchEdge`（整个标签）、`WrapContent`（标题内容）和 `Exactly`（固定宽度，取 `lineWidth`） |
| 调整标签布局 | `CommonNavigator` 默认水平滚动。`adjustMode = true` 按各 `PagerTitle.weight` 分配可用宽度 |
| 给标题添加角标 | 给 `PagerTitle.badge` 设置 `PagerBadge`，可选红点、数字或自定义布局。自定义布局使用 `BadgeKind.Custom` 和 `badgeBuilder` |
| 更新页数 | 替换 `adapter.titles` 后调用 `adapter.notifyDataSetChanged()`，同步宿主的内容列表。页数缩减后，将选中索引限制在新范围内 |
| 更换整个导航栏 | 使用 `CircleNavigator` 或 `ScaleCircleNavigator` 显示圆点。也可以继承 `PagerNavigator`，通过 `navigatorBuilder` 提供自己的布局 |

在自定义图文标题中，可以用 `PagerTitleState.setContentRect(rect)` 指定图标或文字在标题内部的边界，让下划线精确对齐该区域。[组件手册](magicindicator/README.md) · [公开 API](magicindicator/Index.ets)

## 作者与许可

ArkUI 版由 TooWhiteT 维护，基于 hackware1993 的 Android 原版 MagicIndicator 1.7.0。使用问题和复现示例可提交到本仓库的 Issues。[维护者](https://github.com/TooWhiteT) · [反馈问题](https://github.com/TooWhiteT/ArkUI_MagicIndicator_example/issues) · [版本记录](magicindicator/CHANGELOG.md)

组件沿用上游 MIT 许可证及其版权声明。演示应用的图标和 Roboto 字体另附许可说明。[组件许可证](magicindicator/LICENSE) · [演示资源许可](entry/src/main/resources/rawfile/magicindicator_notices.txt)
