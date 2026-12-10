import router from '@ohos.router'

interface CounterPageParams {
  name: string;
}

@Entry
@Component
struct ArkUIFirstPage {
  @State count: number = 0
  @State name: string = (router.getParams() as CounterPageParams | undefined)?.name ?? '';

  build() {
    Row() {
      Column({space : 20}) {
        Text(this.name + '您点击了' + this.count + '次')
          .fontSize(30)
          .fontColor($r("app.color.color_FFE26B6B"))
          .fontWeight(FontWeight.Bold)

        Button("+1")
          .padding({left:20, right:20})
          .onClick(() => {
            this.count++
          })

        Button("-1")
          .padding({left:20, right:20})
          .onClick(() => {
            this.count--
          })
      }
      .justifyContent(FlexAlign.Center)
      .width('100%')
    }
    .height('100%')
  }
}
