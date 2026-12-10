import router from '@ohos.router'
@Entry
@Component
struct Index {
  build() {
    Column({space: 10}) {
      Button("MagicIndicator")
        .onClick(() => {
          this.getUIContext().getRouter().pushUrl({ url: "pages/MagicIndicatorPage" })
        })
      Button("ArkUI 计数器")
        .onClick(() => {
          router.pushUrl({url: "pages/ArkUIFirstPage", params: {
            name:"测试"
          }})
        })
      Button("ArkUI 水果排行榜")
        .onClick(() => {
          router.pushUrl({url: "pages/RankPage"})
        })
      Button("ArkUI 待办清单")
        .onClick(() => {
          router.pushUrl({url: "pages/ToDoPage"})
        })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }
}
