import { AppColors } from '../common/constants/Theme';
import { Device, DeviceState, deviceTypeIcon, deviceTypeName, levelText } from '../model/Models';

/**
 * 设备卡片：展示设备状态并支持快捷开关
 */
@Component
export struct DeviceCard {
  @ObjectLink state: DeviceState;
  @Prop device: Device;
  onToggle: (deviceId: string) => void = () => {
  };
  onOpen: (deviceId: string) => void = () => {
  };

  build() {
    Column({ space: 12 }) {
      Row() {
        Text(deviceTypeIcon(this.device.type))
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.PRIMARY)
          .width(38)
          .height(38)
          .borderRadius(12)
          .backgroundColor(AppColors.CHIP_BG)
          .textAlign(TextAlign.Center)

        Column({ space: 3 }) {
          Text(this.device.name)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_MAIN)
          Text(`${deviceTypeName(this.device.type)} · ${this.device.room}`)
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: 10 })

        Text(this.state.power ? '●' : '○')
          .fontSize(12)
          .fontColor(this.state.power ? AppColors.SUCCESS : AppColors.TEXT_SUB)
      }
      .width('100%')

      Row() {
        Text(levelText(this.device.type, this.state.level, this.state.power))
          .fontSize(13)
          .fontColor(this.state.power ? AppColors.PRIMARY : AppColors.TEXT_SUB)
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.state.power })
          .selectedColor(AppColors.PRIMARY)
          .onChange((isOn: boolean) => {
            this.onToggle(this.device.id);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor(AppColors.CARD)
    .borderRadius(16)
    .shadow({ radius: 12, color: '#14000000', offsetX: 0, offsetY: 4 })
    .onClick(() => {
      this.onOpen(this.device.id);
    })
  }
}
