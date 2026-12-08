import { AppColors } from '../common/constants/Theme';
import { formatTime, SceneLog } from '../model/Models';

/**
 * 日志条目：展示规则名称、执行结果、触发来源与时间
 */
@Component
export struct LogItem {
  @Prop log: SceneLog;

  private resultColor(): string {
    if (this.log.result === 'executed') {
      return AppColors.SUCCESS;
    }
    if (this.log.result === 'failed') {
      return AppColors.DANGER;
    }
    return AppColors.WARN;
  }

  private resultLabel(): string {
    if (this.log.result === 'executed') {
      return '已执行';
    }
    if (this.log.result === 'failed') {
      return '执行失败';
    }
    return '已跳过';
  }

  build() {
    Row({ space: 10 }) {
      Text('●')
        .fontSize(10)
        .fontColor(this.resultColor())
        .margin({ top: 4 })

      Column({ space: 6 }) {
        Row() {
          Text(this.log.ruleName)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_MAIN)
          Blank()
          Text(formatTime(this.log.timestamp))
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .width('100%')

        Row({ space: 8 }) {
          Text(this.resultLabel())
            .fontSize(10)
            .fontColor(this.resultColor())
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor(AppColors.CHIP_BG)
            .borderRadius(6)
          Text(`${this.log.triggerSource}触发 · ${this.log.message}`)
            .fontSize(12)
            .fontColor(AppColors.TEXT_SUB)
            .layoutWeight(1)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(AppColors.CARD)
    .borderRadius(12)
  }
}
