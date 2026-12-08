import { AppColors } from '../common/constants/Theme';
import { DeviceCard } from '../components/DeviceCard';
import { Device, DeviceState, DeviceType, Rule, SceneLog } from '../model/Models';
import { DeviceStore } from '../store/DeviceStore';

/**
 * 首页：环境概览、运行统计与 6 台设备的卡片总览
 */
@Component
export struct HomePage {
  @StorageLink('deviceStates') deviceStates: DeviceState[] = [];
  @StorageLink('rules') rules: Rule[] = [];
  @StorageLink('logs') logs: SceneLog[] = [];
  @StorageLink('env_temperature') temperature: number = 27;
  @StorageLink('env_humidity') humidity: number = 50;
  @StorageLink('env_illuminance') illuminance: number = 200;
  @StorageLink('autoMode') autoMode: boolean = true;
  @StorageLink('storageError') storageError: string = '';

  onOpenDetail: (deviceId: string) => void = () => {
  };

  private greeting(): string {
    const hour = new Date().getHours();
    if (hour < 6) {
      return '凌晨好';
    }
    if (hour < 12) {
      return '上午好';
    }
    if (hour < 18) {
      return '下午好';
    }
    return '晚上好';
  }

  private onlineCount(): number {
    let count = 0;
    for (let i = 0; i < this.deviceStates.length; i++) {
      if (this.deviceStates[i].power) {
        count = count + 1;
      }
    }
    return count;
  }

  private enabledRuleCount(): number {
    let count = 0;
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].enabled) {
        count = count + 1;
      }
    }
    return count;
  }

  private executedCount(): number {
    let count = 0;
    for (let i = 0; i < this.logs.length; i++) {
      if (this.logs[i].result === 'executed') {
        count = count + 1;
      }
    }
    return count;
  }

  private deviceOf(deviceId: string): Device {
    const device = DeviceStore.getInstance().getDevice(deviceId);
    if (device === undefined) {
      return new Device(deviceId, deviceId, DeviceType.SOCKET, '');
    }
    return device;
  }

  @Builder
  envChip(label: string, value: string) {
    Column({ space: 2 }) {
      Text(label)
        .fontSize(10)
        .fontColor('#D6E2FF')
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
    }
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  statCard(label: string, value: string, color: string) {
    Column({ space: 6 }) {
      Text(value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(11)
        .fontColor(AppColors.TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 14, bottom: 14 })
    .backgroundColor(AppColors.CARD)
    .borderRadius(14)
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 14 }) {
          Row() {
            Column({ space: 4 }) {
              Text(`${this.greeting()}，智居云控`)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
              Text('智能宿舍 · 场景规则编排与交互仿真')
                .fontSize(11)
                .fontColor('#D6E2FF')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Text(this.autoMode ? '自动运行中' : '已暂停自动')
              .fontSize(10)
              .fontColor(Color.White)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .backgroundColor(this.autoMode ? '#33FFFFFF' : '#33FF9F9F')
              .borderRadius(8)
          }
          .width('100%')

          Row() {
            this.envChip('室温', `${this.temperature.toFixed(1)}℃`)
            Blank()
            this.envChip('湿度', `${this.humidity.toFixed(0)}%`)
            Blank()
            this.envChip('光照', `${this.illuminance.toFixed(0)}lx`)
            Blank()
            this.envChip('设备', `${this.onlineCount()}/6`)
          }
          .width('100%')
        }
        .width('100%')
        .padding(18)
        .borderRadius(20)
        .linearGradient({ angle: 135, colors: [['#3468F5', 0.0], ['#5B8CFF', 1.0]] })

        Row({ space: 10 }) {
          this.statCard('运行中设备', `${this.onlineCount()}`, AppColors.PRIMARY)
          this.statCard('启用规则', `${this.enabledRuleCount()}`, AppColors.SUCCESS)
          this.statCard('累计执行', `${this.executedCount()}`, AppColors.WARN)
        }
        .width('100%')

        if (this.storageError.length > 0) {
          Text(this.storageError)
            .fontSize(11)
            .fontColor(AppColors.DANGER)
            .width('100%')
            .padding(10)
            .backgroundColor('#FDECEC')
            .borderRadius(10)
        }

        Row() {
          Text('设备总览')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_MAIN)
          Blank()
          Text('点击卡片可调节参数')
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .width('100%')

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.deviceStates, (state: DeviceState) => {
            DeviceCard({
              state: state,
              device: this.deviceOf(state.deviceId),
              onToggle: (deviceId: string) => {
                DeviceStore.getInstance().togglePower(deviceId);
              },
              onOpen: (deviceId: string) => {
                this.onOpenDetail(deviceId);
              }
            })
              .width('48%')
              .margin({ bottom: 12 })
          }, (state: DeviceState) => `${state.deviceId}_${state.power}_${state.level}_${state.mode}`)
        }
        .width('100%')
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
