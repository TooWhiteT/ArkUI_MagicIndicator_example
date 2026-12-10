import { describe, expect, it } from '@ohos/hypium';
import {
  BadgeKind, blendArgb, CircleNavigator, CommonNavigator, CommonNavigatorAdapter, HorizontalAnchor, IndicatorFrame, IndicatorRect, IndicatorWidthMode,
  LinePagerIndicator, MagicIndicatorController, NavigatorHelper, PagerBadge, PagerCurves, PagerScrollState,
  PagerTitle, PagerTitleState, PositionData, positionAt, SwiperBinding, TitleListener, TitleStyle,
  VerticalAnchor, WrapPagerIndicator
} from 'magicindicator';

class TitleTrace implements TitleListener {
  events: string[] = [];
  onEnter(i: number, _n: number, t: number, forward: boolean): void { this.events.push('E' + i + '/' + t + '/' + forward); }
  onLeave(i: number, _n: number, t: number, forward: boolean): void { this.events.push('L' + i + '/' + t + '/' + forward); }
  onSelected(i: number, _n: number): void { this.events.push('S' + i); }
  onDeselected(i: number, _n: number): void { this.events.push('D' + i); }
}

export default function indicatorTest(): void {
  describe('MagicIndicator', () => {
    it('reversalAndIntegerBoundary', 0, () => {
      const trace = new TitleTrace();
      const helper = new NavigatorHelper(trace);
      helper.setTotalCount(3);
      helper.onPageSelected(0);
      helper.onPageScrolled(0, 0);
      trace.events = [];
      helper.onPageScrollStateChanged(PagerScrollState.Dragging);
      helper.onPageScrolled(0, 0.75);
      helper.onPageScrolled(0, 0.25);
      helper.onPageScrolled(0, 0.25);
      helper.onPageScrolled(1, 0);
      expect(trace.events.join(',')).assertEqual(
        'L0/0.75/true,E1/0.75/true,L1/0.75/false,E0/0.75/false,L0/1/true,E1/1/true');
    });

    it('fastJumpAndInterruptedDrag', 0, () => {
      const pager = new MagicIndicatorController();
      const binding = new SwiperBinding(pager);
      binding.pixelsPerVp = 2;
      binding.beginJump(0, 4);
      binding.onSelected(4);
      binding.onContentDidScroll(4, 0, -0.375, 200);
      expect(pager.position).assertEqual(1);
      expect(pager.offsetPixels).assertEqual(200);
      binding.onContentDidScroll(4, 4, 0.625, 200);
      expect(pager.offset).assertEqual(0.5);
      binding.onScrollStateChanged(PagerScrollState.Dragging);
      binding.onContentDidScroll(4, 4, 0.25, 200);
      expect(pager.position).assertEqual(3);
      expect(pager.offset).assertEqual(0.75);
      binding.onSelected(3);
      binding.onScrollStateChanged(PagerScrollState.Idle);
      expect(pager.offset).assertEqual(0);
      expect(pager.position).assertEqual(3);
    });

    it('indicatorCoordinates', 0, () => {
      const f = new IndicatorFrame();
      f.items = [new PositionData(new IndicatorRect(0, 0, 40, 45), new IndicatorRect(10, 10, 30, 32)),
        new PositionData(new IndicatorRect(40, 0, 120, 45), new IndicatorRect(50, 14, 110, 35))];
      f.height = 45;
      f.offset = 0.5;
      const line = new LinePagerIndicator();
      line.startInterpolator = PagerCurves.accelerate;
      line.endInterpolator = PagerCurves.decelerate;
      expect(line.bounds(f).equals(new IndicatorRect(10, 42, 100, 45))).assertTrue();
      line.mode = IndicatorWidthMode.WrapContent;
      expect(line.bounds(f).equals(new IndicatorRect(20, 42, 90, 45))).assertTrue();
      line.mode = IndicatorWidthMode.Exactly;
      expect(line.bounds(f).equals(new IndicatorRect(30, 42, 70, 45))).assertTrue();
      const wrap = new WrapPagerIndicator();
      wrap.startInterpolator = PagerCurves.accelerate;
      wrap.endInterpolator = PagerCurves.decelerate;
      expect(wrap.bounds(f).equals(new IndicatorRect(30, 4, 60, 38))).assertTrue();
      expect(positionAt(f.items, -1).content.left).assertEqual(-30);
      expect(positionAt(f.items, 3).outer.right).assertEqual(280);
      expect(positionAt([], 0).outer.width).assertEqual(0);
    });

    it('badgeAttachmentAndDirectionalClip', 0, () => {
      const badge = new PagerBadge(BadgeKind.Count);
      badge.xAnchor = HorizontalAnchor.RightEdgeCenter;
      badge.yAnchor = VerticalAnchor.TopEdgeCenter;
      badge.xOffset = -2;
      badge.yOffset = 1;
      const title = new PagerTitle('key', 'KITKAT', TitleStyle.Clip);
      title.badge = badge;
      const state = new PagerTitleState(title, 0, () => {});
      state.setBounds(new IndicatorRect(50, 0, 150, 40));
      state.setTextSize(60, 20);
      expect(badge.x(100, state.localContent)).assertEqual(88);
      expect(badge.y(40, state.localContent)).assertEqual(6);
      expect(state.positionData().content.left).assertEqual(70);
      state.transition(false, 2, 0.25, true);
      expect(state.fraction).assertEqual(0.75);
      expect(state.clipFromLeft).assertFalse();
      state.select(true, 2);
      expect(state.badge === undefined).assertTrue();
      expect(blendArgb(0xffffffff, 0xff000000, 0.5)).assertEqual(0xff808080);
      expect(blendArgb(0xff000000, 0xffffffff, 0.5)).assertEqual(0xff7f7f7f);
    });

    it('circleHitTesting', 0, () => {
      const nav = new CircleNavigator(3);
      const w = nav.intrinsicWidth();
      expect(nav.indexAt(-10, w)).assertEqual(0);
      expect(nav.indexAt((nav.centerX(0, w) + nav.centerX(1, w)) / 2, w)).assertEqual(0);
      expect(nav.indexAt(nav.centerX(2, w), w)).assertEqual(2);
      nav.circleCount = 0;
      expect(nav.indexAt(0, w)).assertEqual(-1);
    });

    it('navigatorReplacementAndDataRefresh', 0, () => {
      const pager = new MagicIndicatorController();
      const title = new PagerTitle('key', 'Title');
      const adapter = new CommonNavigatorAdapter([title, new PagerTitle('other', 'Other')]);
      const bar = new CommonNavigator(adapter);
      const dots = new CircleNavigator(2);
      bar.onAttachToMagicIndicator(pager);
      pager.attach(bar);
      pager.attach(dots);
      pager.onPageSelected(1);
      pager.onPageScrolled(1, 0, 0);
      expect(bar.getPagerTitleView(1)?.selected).assertTrue();
      expect(dots.selectedIndex).assertEqual(1);
      const firstKey = bar.getPagerTitleView(0)?.viewKey;
      adapter.titles = [];
      adapter.notifyDataSetChanged();
      expect(bar.titles.length).assertEqual(0);
      pager.onPageSelected(0);
      adapter.titles = [title];
      adapter.notifyDataSetChanged();
      expect(firstKey !== bar.getPagerTitleView(0)?.viewKey).assertTrue();
      const next = new CommonNavigatorAdapter([new PagerTitle('new', 'New')]);
      bar.setAdapter(next);
      adapter.titles = [];
      adapter.notifyDataSetChanged();
      expect(bar.getPagerTitleView(0)?.title.text).assertEqual('New');
      pager.detach(dots);
      pager.onPageSelected(1);
      expect(dots.selectedIndex).assertEqual(0);
      pager.detach(bar);
      bar.onDetachFromMagicIndicator();
    });
  });
}
