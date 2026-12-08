import { promptAction } from '@kit.ArkUI';
import { AppColors } from '../common/constants/Theme';
import { LogItem } from '../components/LogItem';
import { SceneLog } from '../model/Models';
import { LogService } from '../store/LogService';

/**
 * 运行日志页：按结果筛选执行记录，支持清空
 */
@Component
export struct LogPage {
  @StorageLink('logs') logs: SceneLog[] = [];
  @State filterIndex: number = 0;

  private filtered(): SceneLog[] {
    if (this.filterIndex === 0) {
      return this.logs;
    }
    let result = 'executed';
    if (this.filterIndex === 2) {
      result = 'skipped';
    } else if (this.filterIndex === 3) {
      result = 'failed';
    }
    const list: SceneLog[] = [];
    for (let i = 0; i < this.logs.length; i++) {
      if (this.logs[i].result === result) {
        list.push(this.logs[i]);
      }
    }
    return list;
  }

  @Builder
  filterChip(label: string, index: number) {
    Text(label)
      .fontSize(12)
      .fontColor(this.filterIndex === index ? Color.White : AppColors.TEXT_SUB)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor(this.filterIndex === index ? AppColors.PRIMARY : AppColors.CHIP_BG)
      .borderRadius(10)
      .margin({ right: 8 })
      .onClick(() => {
        this.filterIndex = index;
      })
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 3 }) {
          Text('运行日志')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.TEXT_MAIN)
          Text(`共 ${this.logs.length} 条执行记录，最多保留 200 条`)
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('清空')
          .fontSize(12)
          .height(34)
          .backgroundColor('#FDECEC')
          .fontColor(AppColors.DANGER)
          .onClick(() => {
            LogService.getInstance().clear();
            promptAction.showToast({ message: '日志已清空' });
          })
      }
      .width('100%')

      Row() {
        this.filterChip('全部', 0)
        this.filterChip('已执行', 1)
        this.filterChip('已跳过', 2)
        this.filterChip('失败', 3)
      }
      .width('100%')

      if (this.filtered().length === 0) {
        Column({ space: 8 }) {
          Text('暂无日志')
            .fontSize(14)
            .fontColor(AppColors.TEXT_SUB)
          Text('规则被触发后，执行结果会实时记录在这里')
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .width('100%')
        .padding({ top: 60 })
      } else {
        List({ space: 10 }) {
          ForEach(this.filtered(), (log: SceneLog) => {
            ListItem() {
              LogItem({ log: log })
            }
          }, (log: SceneLog) => log.id)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }
}
