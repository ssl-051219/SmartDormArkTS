import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

/**
 * 持久化服务：对 Preferences 的轻量封装，统一处理异常与降级。
 * 存储内容均为 JSON 字符串，键名见 RuleRepository。
 */
export class StorageService {
  private static instance: StorageService = new StorageService();
  private pref: preferences.Preferences | null = null;

  static getInstance(): StorageService {
    return StorageService.instance;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    if (this.pref !== null) {
      return;
    }
    try {
      this.pref = await preferences.getPreferences(context, 'smart_dorm_pref');
    } catch (err) {
      this.pref = null;
    }
  }

  isReady(): boolean {
    return this.pref !== null;
  }

  async put(key: string, value: string): Promise<boolean> {
    if (this.pref === null) {
      return false;
    }
    try {
      await this.pref.put(key, value);
      await this.pref.flush();
      return true;
    } catch (err) {
      return false;
    }
  }

  async get(key: string): Promise<string> {
    if (this.pref === null) {
      return '';
    }
    try {
      const value: preferences.ValueType = await this.pref.get(key, '');
      if (typeof value === 'string') {
        return value;
      }
      return '';
    } catch (err) {
      return '';
    }
  }

  async remove(key: string): Promise<void> {
    if (this.pref === null) {
      return;
    }
    try {
      await this.pref.delete(key);
      await this.pref.flush();
    } catch (err) {
      // 删除失败时保持静默，由上层保证内存状态一致
    }
  }
}
