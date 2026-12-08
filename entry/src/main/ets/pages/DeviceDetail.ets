import { promptAction, router } from '@kit.ArkUI';
import { AppColors } from '../common/constants/Theme';
import { Device, DeviceState, DeviceType, deviceTypeIcon, deviceTypeName, formatTime } from '../model/Models';
import { DeviceStore } from '../store/DeviceStore';

interface DetailParams {
  deviceId: string;
}

/**
 * 设备详情页：展示单台设备状态并支持开关、数值与模式调节
 */
@Entry
@Component
struct DeviceDetail {
  @State deviceId: string = '';
  @State deviceName: string = '';
  @State deviceType: DeviceType = DeviceType.LIGHT;
  @State room: string = '';
  @State power: boolean = false;
  @State level: number = 0;
  @State mode: string = 'auto';
  @State updatedAt: number = 0;

  aboutToAppear(): void {
    const params = router.getParams() as DetailParams;
    if (params !== undefined && params !== null) {
      this.deviceId = params.deviceId;
    }
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  private refresh(): void {
    const device = DeviceStore.getInstance().getDevice(this.deviceId);
    if (device !== undefined) {
      this.deviceName = device.name;
      this.deviceType = device.type;
      this.room = device.room;
    }
    const state = DeviceStore.getInstance().getState(this.deviceId);
    if (state !== undefined) {
      this.power = state.power;
      this.level = state.level;
      this.mode = state.mode;
      this.updatedAt = state.updatedAt;
    }
  }

  private levelMax(): number {
    if (this.deviceType === DeviceType.AIR_CONDITIONER) {
      return 30;
    }
    if (this.deviceType === DeviceType.FAN) {
      return 3;
    }
    return 100;
  }

  private levelMin(): number {
    if (this.deviceType === DeviceType.AIR_CONDITIONER) {
      return 16;
    }
    if (this.deviceType === DeviceType.FAN) {
      return 1;
    }
    return 0;
  }

  private levelUnit(): string {
    if (this.deviceType === DeviceType.AIR_CONDITIONER) {
      return '℃';
    }
    return '%';
  }

  private modeLabel(value: string): string {
    if (value === 'cool') {
      return '制冷';
    }
    if (value === 'heat') {
      return '制热';
    }
    if (value === 'dry') {
      return '除湿';
    }
    if (value === 'fan') {
      return '送风';
    }
    return '自动';
  }

  @Builder
  modeChip(label: string, value: string) {
    Text(label)
      .fontSize(12)
      .fontColor(this.mode === value ? Color.White : AppColors.TEXT_SUB)
      .padding({ left: 14, right: 14, top: 7, bottom: 7 })
      .backgroundColor(this.mode === value ? AppColors.PRIMARY : AppColors.CHIP_BG)
      .borderRadius(10)
      .margin({ right: 8 })
      .onClick(() => {
        DeviceStore.getInstance().setMode(this.deviceId, value);
        this.refresh();
      })
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(12)
        .fontColor(AppColors.TEXT_SUB)
      Blank()
      Text(value)
        .fontSize(12)
        .fontColor(AppColors.TEXT_MAIN)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  build() {
    Column({ space: 14 }) {
      Row({ space: 10 }) {
        Text('‹')
          .fontSize(26)
          .fontColor(AppColors.TEXT_MAIN)
          .width(32)
          .onClick(() => {
            router.back();
          })
        Text('设备详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.TEXT_MAIN)
        Blank()
      }
      .width('100%')

      Column({ space: 14 }) {
        Row() {
          Text(deviceTypeIcon(this.deviceType))
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .width(56)
            .height(56)
            .borderRadius(16)
            .backgroundColor('#33FFFFFF')
            .textAlign(TextAlign.Center)

          Column({ space: 4 }) {
            Text(this.deviceName)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
            Text(`${deviceTypeName(this.deviceType)} · ${this.room}`)
              .fontSize(11)
              .fontColor('#D6E2FF')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 12 })

          Toggle({ type: ToggleType.Switch, isOn: this.power })
            .selectedColor(Color.White)
            .onChange((isOn: boolean) => {
              DeviceStore.getInstance().updateState(this.deviceId, isOn);
              this.refresh();
              promptAction.showToast({ message: isOn ? '设备已开启' : '设备已关闭' });
            })
        }
        .width('100%')

        Row() {
          Text(this.power ? '运行中' : '已关闭')
            .fontSize(12)
            .fontColor(Color.White)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(this.power ? '#3323D18C' : '#33FFFFFF')
            .borderRadius(6)
          Blank()
          Text(`更新于 ${this.updatedAt > 0 ? formatTime(this.updatedAt) : '--'}`)
            .fontSize(11)
            .fontColor('#D6E2FF')
        }
        .width('100%')
      }
      .width('100%')
      .padding(18)
      .borderRadius(20)
      .linearGradient({ angle: 135, colors: [['#3468F5', 0.0], ['#5B8CFF', 1.0]] })

      if (this.deviceType !== DeviceType.SOCKET) {
        Column({ space: 10 }) {
          Row() {
            Text(this.deviceType === DeviceType.AIR_CONDITIONER ? '目标温度' : '数值调节')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.TEXT_MAIN)
            Blank()
            Text(`${this.level}${this.levelUnit()}`)
              .fontSize(14)
              .fontColor(AppColors.PRIMARY)
          }
          .width('100%')

          Slider({
            value: this.level,
            min: this.levelMin(),
            max: this.levelMax(),
            step: 1
          })
            .width('100%')
            .selectedColor(AppColors.PRIMARY)
            .onChange((value: number) => {
              DeviceStore.getInstance().setLevel(this.deviceId, value);
              this.refresh();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.CARD)
        .borderRadius(16)
      }

      if (this.deviceType === DeviceType.AIR_CONDITIONER) {
        Column({ space: 10 }) {
          Text('运行模式')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_MAIN)
            .width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            this.modeChip('自动', 'auto')
            this.modeChip('制冷', 'cool')
            this.modeChip('制热', 'heat')
            this.modeChip('除湿', 'dry')
            this.modeChip('送风', 'fan')
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(AppColors.CARD)
        .borderRadius(16)
      }

      Column({ space: 4 }) {
        Text('设备信息')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.TEXT_MAIN)
          .width('100%')
        this.infoRow('设备 ID', this.deviceId)
        this.infoRow('设备类型', deviceTypeName(this.deviceType))
        this.infoRow('所在位置', this.room)
        this.infoRow('当前状态', this.power ? '开启' : '关闭')
        this.infoRow('数据来源', 'Mock 设备适配器')
      }
      .width('100%')
      .padding(16)
      .backgroundColor(AppColors.CARD)
      .borderRadius(16)

      Blank()
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(AppColors.BG)
  }
}
