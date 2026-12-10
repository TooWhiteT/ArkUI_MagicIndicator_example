# ArkUI MagicIndicator

面向 HarmonyOS 的 ArkUI 分页指示器 HAR。工程使用 DevEco 26.0.1 的 Stage 模型。组件移植以 MagicIndicator 1.7.0 的库和演示源码为基线。[上游源码](https://github.com/hackware1993/MagicIndicator/tree/fe22c7dc45444312bf1e8c71d1ced8e7c1aa3c9c)

## 安装

`1.0.0` 支持 HarmonyOS API 26 及以上。公仓版本上架后，在使用组件的模块目录（例如 `entry`）执行以下命令。

```sh
ohpm install magicindicator@1.0.0
```

在 ArkTS 页面中从包入口导入所需组件。

```typescript
import { MagicIndicator, MagicIndicatorController } from 'magicindicator'
```

## 分阶段实现

| 阶段 | 交付内容 | 验收方法 |
| --- | --- | --- |
| 1. 分页事件 | 控制器支持多个导航器。事件分发器处理选中、取消选中、进入、离开、方向和跨页跳过。分别适配 Swiper 和独立内容容器 | 用同一批输入核对上游 Java 与 ArkUI 端回调的顺序、索引、比例和方向 |
| 2. 布局与滚动 | 测量标题外框和内容框。支持滚动、加权平分、两端留白、滚动支点、跟手、选中后平滑滚动、分隔线和前后绘制顺序 | 对照窄屏长标题、2∶1.2∶1 权重、布局后重选和数据源替换 |
| 3. 标题与指示器 | 普通、渐变、双向裁切、占位、自定义标题和角标。线形、包裹、贝塞尔、三角、调试框及圆点导航 | 校验内容宽、固定宽、整项宽三种几何，检查颜色插值和正反向拖动 |
| 4. 扩展与演示 | 缩放标题、阈值换色、缩放圆点、静态圆点导航、选中圆点指示器和自定义绘制。演示页复现上游 8 组 25 个实例 | 在应用首页进入 MagicIndicator，逐组切换、拖动、消除角标和增减页数 |
| 5. 集成验收 | 独立 HAR、演示 HAP、Hypium 回归用例与 Android 对照 | 构建两个模块，在模拟器上检查交互、标题锚点与绘制位置 |

## 接入分页

本仓库的演示模块用 `"magicindicator": "file:../magicindicator"` 依赖同工程的组件源码。创建一个 `MagicIndicatorController`，同一分页容器的导航器共用它。每个组件持有自己的 `CommonNavigator` 或 `CircleNavigator`。

| ArkUI 宿主事件 | 调用 |
| --- | --- |
| `Swiper.onScrollStateChanged` | 将 `Idle / Scroll / Fling` 映射为 `PagerScrollState.Idle / Dragging / Settling`，交给 `SwiperBinding.onScrollStateChanged` |
| `Swiper.onSelected` | 将新索引传给 `SwiperBinding.onSelected` |
| `Swiper.onContentDidScroll` | 将四个参数原样传给 `SwiperBinding.onContentDidScroll` |
| 标题或圆点点击 | 宿主调用 `SwiperController.changeIndex`。跨多页使用 `FAST_ANIMATION` 时，预先调用 `binding.beginJump(当前页, 目标页)` |
| 普通内容容器切换 | 调用 `ManualPagerDriver.handlePageSelected`。首次定位可传 `false` 立即选中，页面销毁时调用 `dispose` |

内置 Swiper 适配器对应水平、单页、非循环布局。初始化时用 `uiContext.vp2px(1)` 设置其 `pixelsPerVp`，使扩展回调中的像素偏移与设备密度一致。其他分页容器可以直接向控制器提交页索引、页内比例、像素偏移和滚动状态。演示页提供两种宿主的完整接线。[Swiper 官方文档](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-container-swiper)

## 定制与更新

- 使用 `PagerTitle` 配置唯一键、文字、字号、字体族和两种状态颜色。通过 `titleBuilder` 绘制图文等自定义标题，使用 `PagerTitleState.setContentRect` 指定内容在标题内部的边界。
- 使用 `PagerBadge` 设置横纵锚点、偏移和选中后自动取消。通过 `badgeBuilder` 提供自定义角标，通过 `getPagerTitleView(index)?.setBadge()` 移除角标。
- 内置指示器使用 vp 绘制。继承 `PagerIndicator` 即可读取相邻标题的几何与页内比例，自行绘制。整套导航器可以通过 `PagerNavigator` 和 `navigatorBuilder` 接入。
- 更换标题集合后调用 `adapter.notifyDataSetChanged()`。当页数缩减时，宿主同步更新内容页和选中索引。绘制层使用缓存的布局几何，只在标题布局或数据变化后重新测量。[ArkUI 状态管理最佳实践](https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-state-refresh/)

## 构建与验证

在工程根目录执行以下命令。

```sh
devecocli build --modules magicindicator entry
devecocli build --modules entry@ohosTest
```

演示配置在 `entry/src/main/ets/magicindicator/IndicatorPresets.ets`，运行入口在 `entry/src/main/ets/pages/MagicIndicatorPage.ets`。额外的“绘制与扩展检查”集中显示调试边框、选中圆点、自定义绘制和静态圆点导航。原库 MIT 许可随 HAR 分发。演示应用自带 Roboto 英文子集与相应许可。
