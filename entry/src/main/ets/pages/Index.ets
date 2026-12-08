import { router } from '@kit.ArkUI';
import { AppColors } from '../common/constants/Theme';
import { RuleEngine } from '../logic/RuleEngine';
import { HomePage } from './HomePage';
import { LogPage } from './LogPage';
import { RulePage } from './RulePage';
import { SettingsPage } from './SettingsPage';

export class DeviceRouteParams {
  deviceId: string = '';

  constructor(deviceId: string) {
    this.deviceId = deviceId;
  }
}

/**
 * 应用主界面：底部四标签导航 + 规则引擎定时巡检
 */
@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @StorageLink('ready') ready: boolean = false;
  @StorageLink('autoMode') autoMode: boolean = true;
  @StorageLink('tickMs') @Watch('onTickChanged') tickMs: number = 2000;

  private timerId: number = -1;
  private running: boolean = false;

  aboutToAppear(): void {
    this.startTimer();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  onTickChanged(): void {
    this.startTimer();
  }

  private startTimer(): void {
    this.stopTimer();
    this.timerId = setInterval(() => {
      this.loop();
    }, this.tickMs);
  }

  private stopTimer(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private async loop(): Promise<void> {
    if (this.running) {
      return;
    }
    const enabled = AppStorage.get<boolean>('autoMode');
    if (enabled === undefined || !enabled) {
      return;
    }
    this.running = true;
    try {
      await RuleEngine.getInstance().tick();
    } catch (err) {
      // 单次巡检异常不应中断定时任务
    } finally {
      this.running = false;
    }
  }

  @Builder
  tabItem(index: number, title: string, icon: string) {
    Column({ space: 3 }) {
      Text(icon)
        .fontSize(18)
        .fontColor(this.currentIndex === index ? AppColors.PRIMARY : AppColors.TEXT_SUB)
      Text(title)
        .fontSize(10)
        .fontColor(this.currentIndex === index ? AppColors.PRIMARY : AppColors.TEXT_SUB)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('25%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      if (!this.ready) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color(AppColors.PRIMARY)
          Text('正在加载本地数据…')
            .fontSize(12)
            .fontColor(AppColors.TEXT_SUB)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
          TabContent() {
            HomePage({
              onOpenDetail: (deviceId: string) => {
                router.pushUrl({
                  url: 'pages/DeviceDetail',
                  params: new DeviceRouteParams(deviceId)
                });
              }
            })
          }
          .tabBar(this.tabItem(0, '首页', '⌂'))

          TabContent() {
            RulePage()
          }
          .tabBar(this.tabItem(1, '规则', '⚙'))

          TabContent() {
            LogPage()
          }
          .tabBar(this.tabItem(2, '日志', '☰'))

          TabContent() {
            SettingsPage()
          }
          .tabBar(this.tabItem(3, '设置', '⋯'))
        }
        .width('100%')
        .height('100%')
        .barHeight(60)
        .scrollable(false)
        .barBackgroundColor(Color.White)
        .onChange((index: number) => {
          this.currentIndex = index;
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.BG)
  }
}
