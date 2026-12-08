import { common } from '@kit.AbilityKit';
import { AppSettings } from '../model/Models';
import { DeviceStore } from '../store/DeviceStore';
import { LogService } from '../store/LogService';
import { RuleRepository } from '../store/RuleRepository';
import { StorageService } from '../store/StorageService';

/**
 * 应用启动引导：按“规则 → 设备状态 → 日志 → 设置”的顺序串行加载，
 * 避免规则引用到尚未恢复的设备状态。
 */
export class AppBootstrap {
  static async init(context: common.UIAbilityContext): Promise<void> {
    DeviceStore.getInstance().initDefaults();
    AppStorage.setOrCreate('ready', false);
    AppStorage.setOrCreate('autoMode', true);
    AppStorage.setOrCreate('tickMs', 2000);
    AppStorage.setOrCreate('storageError', '');

    try {
      await StorageService.getInstance().init(context);
      const repo = RuleRepository.getInstance();
      await repo.load();

      const states = await repo.loadStates();
      if (states.length > 0) {
        DeviceStore.getInstance().restoreStates(states);
      }

      const logs = await repo.loadLogs();
      LogService.getInstance().load(logs);

      const settings = await repo.loadSettings();
      if (settings !== null) {
        const loaded = settings as AppSettings;
        AppStorage.setOrCreate('autoMode', loaded.autoMode);
        AppStorage.setOrCreate('tickMs', loaded.tickMs);
      }
    } catch (err) {
      AppStorage.setOrCreate('storageError', '本地数据初始化失败，已使用默认配置');
    } finally {
      AppStorage.setOrCreate('ready', true);
    }
  }
}
