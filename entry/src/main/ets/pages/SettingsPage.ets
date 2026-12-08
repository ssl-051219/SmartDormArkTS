import { promptAction } from '@kit.ArkUI';
import { AppColors } from '../common/constants/Theme';
import { AppSettings } from '../model/Models';
import { DeviceStore } from '../store/DeviceStore';
import { LogService } from '../store/LogService';
import { RuleRepository } from '../store/RuleRepository';

/**
 * 设置页：自动化开关、环境仿真、数据管理与关于信息
 */
@Component
export struct SettingsPage {
  @StorageLink('autoMode') autoMode: boolean = true;
  @StorageLink('tickMs') tickMs: number = 2000;
  @StorageLink('env_temperature') temperature: number = 27;
  @StorageLink('env_humidity') humidity: number = 50;
  @StorageLink('env_illuminance') illuminance: number = 200;

  @State tempValue: number = 27;
  @State humidityValue: number = 50;
  @State illuminanceValue: number = 200;

  aboutToAppear(): void {
    this.tempValue = this.temperature;
    this.humidityValue = this.humidity;
    this.illuminanceValue = this.illuminance;
  }

  private persistSettings(): void {
    RuleRepository.getInstance().saveSettings(new AppSettings(this.autoMode, this.tickMs));
  }

  @Builder
  intervalChip(label: string, value: number) {
    Text(label)
      .fontSize(12)
      .fontColor(this.tickMs === value ? Color.White : AppColors.TEXT_SUB)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor(this.tickMs === value ? AppColors.PRIMARY : AppColors.CHIP_BG)
      .borderRadius(10)
      .margin({ right: 8 })
      .onClick(() => {
        this.tickMs = value;
        this.persistSettings();
      })
  }

  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(AppColors.TEXT_MAIN)
      .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 3 }) {
          Text('设置')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.TEXT_MAIN)
          Text('自动化策略、环境仿真与本地数据管理')
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 14 }) {
          this.sectionTitle('自动化策略')

          Row() {
            Column({ space: 3 }) {
              Text('自动执行规则')
                .fontSize(14)
                .fontColor(AppColors.TEXT_MAIN)
              Text('关闭后规则引擎暂停定时巡检，仍可手动执行')
                .fontSize(11)
                .fontColor(AppColors.TEXT_SUB)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Toggle({ type: ToggleType.Switch, isOn: this.autoMode })
              .selectedColor(AppColors.PRIMARY)
              .onChange((isOn: boolean) => {
                this.autoMode = isOn;
                this.persistSettings();
              })
          }
          .width('100%')

          Row() {
            Text('巡检间隔')
              .fontSize(13)
              .fontColor(AppColors.TEXT_MAIN)
            Blank()
          }
          .width('100%')

          Row() {
            this.intervalChip('2 秒', 2000)
            this.intervalChip('3 秒', 3000)
            this.intervalChip('5 秒', 5000)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.CARD)
        .borderRadius(16)

        Column({ space: 12 }) {
          this.sectionTitle('环境仿真')
          Text('拖动滑块可手动改变传感器读数，用于验证规则触发效果')
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
            .width('100%')

          Row() {
            Text('室温')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
              .width(64)
            Slider({ value: this.tempValue, min: 16, max: 40, step: 0.1 })
              .layoutWeight(1)
              .selectedColor(AppColors.PRIMARY)
              .onChange((value: number) => {
                this.tempValue = Math.round(value * 10) / 10;
                DeviceStore.getInstance().setEnv('temperature', this.tempValue);
              })
            Text(`${this.tempValue.toFixed(1)}℃`)
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
              .width(52)
              .textAlign(TextAlign.End)
          }
          .width('100%')

          Row() {
            Text('湿度')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
              .width(64)
            Slider({ value: this.humidityValue, min: 20, max: 90, step: 1 })
              .layoutWeight(1)
              .selectedColor(AppColors.PRIMARY)
              .onChange((value: number) => {
                this.humidityValue = Math.round(value);
                DeviceStore.getInstance().setEnv('humidity', this.humidityValue);
              })
            Text(`${this.humidityValue.toFixed(0)}%`)
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
              .width(52)
              .textAlign(TextAlign.End)
          }
          .width('100%')

          Row() {
            Text('光照')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
              .width(64)
            Slider({ value: this.illuminanceValue, min: 20, max: 1000, step: 10 })
              .layoutWeight(1)
              .selectedColor(AppColors.PRIMARY)
              .onChange((value: number) => {
                this.illuminanceValue = Math.round(value);
                DeviceStore.getInstance().setEnv('illuminance', this.illuminanceValue);
              })
            Text(`${this.illuminanceValue.toFixed(0)}lx`)
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
              .width(56)
              .textAlign(TextAlign.End)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.CARD)
        .borderRadius(16)

        Column({ space: 12 }) {
          this.sectionTitle('数据管理')

          Row({ space: 10 }) {
            Button('重置设备状态')
              .layoutWeight(1)
              .height(40)
              .fontSize(12)
              .backgroundColor(AppColors.CHIP_BG)
              .fontColor(AppColors.PRIMARY)
              .onClick(() => {
                DeviceStore.getInstance().resetStates();
                promptAction.showToast({ message: '设备状态已重置' });
              })
            Button('恢复默认规则')
              .layoutWeight(1)
              .height(40)
              .fontSize(12)
              .backgroundColor(AppColors.CHIP_BG)
              .fontColor(AppColors.PRIMARY)
              .onClick(() => {
                RuleRepository.getInstance().resetDefaults();
                promptAction.showToast({ message: '已恢复默认规则' });
              })
          }
          .width('100%')

          Button('清空运行日志')
            .width('100%')
            .height(40)
            .fontSize(12)
            .backgroundColor('#FDECEC')
            .fontColor(AppColors.DANGER)
            .onClick(() => {
              LogService.getInstance().clear();
              promptAction.showToast({ message: '日志已清空' });
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.CARD)
        .borderRadius(16)

        Column({ space: 10 }) {
          this.sectionTitle('关于')

          Row() {
            Text('作品名称')
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
            Blank()
            Text('智居云控')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
          }
          .width('100%')

          Row() {
            Text('作者')
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
            Blank()
            Text('孙仕磊 · 20240313235')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
          }
          .width('100%')

          Row() {
            Text('GitHub')
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
            Blank()
            Text('ssl-051219')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
          }
          .width('100%')

          Row() {
            Text('技术栈')
              .fontSize(12)
              .fontColor(AppColors.TEXT_SUB)
            Blank()
            Text('HarmonyOS · ArkTS · ArkUI')
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.CARD)
        .borderRadius(16)
      }
      .width('100%')
      .padding(16)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }
}
