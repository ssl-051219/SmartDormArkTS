import {
  Action,
  AppSettings,
  Condition,
  CompareOp,
  DeviceState,
  hydrateRule,
  hydrateState,
  Rule,
  SceneLog,
  Trigger,
  TriggerType
} from '../model/Models';
import { StorageService } from './StorageService';

const KEY_RULES: string = 'smart_dorm_rules';
const KEY_STATES: string = 'smart_dorm_states';
const KEY_LOGS: string = 'smart_dorm_logs';
const KEY_SETTINGS: string = 'smart_dorm_settings';

/**
 * 规则仓库：负责规则的内存管理与 Preferences 序列化，
 * 同时提供设备状态、日志、设置的读写能力。
 */
export class RuleRepository {
  private static instance: RuleRepository = new RuleRepository();

  private rules: Rule[] = [];
  private loaded: boolean = false;

  static getInstance(): RuleRepository {
    return RuleRepository.instance;
  }

  getRules(): Rule[] {
    return this.rules;
  }

  async load(): Promise<Rule[]> {
    if (this.loaded) {
      return this.rules;
    }
    const storage = StorageService.getInstance();
    const raw: string = await storage.get(KEY_RULES);
    if (raw.length === 0) {
      this.setRules(RuleRepository.defaultRules());
    } else {
      try {
        const parsed = JSON.parse(raw) as Rule[];
        const list: Rule[] = [];
        for (let i = 0; i < parsed.length; i++) {
          list.push(hydrateRule(parsed[i]));
        }
        if (list.length === 0) {
          this.setRules(RuleRepository.defaultRules());
        } else {
          this.setRules(list);
        }
      } catch (err) {
        AppStorage.setOrCreate('storageError', '规则数据解析失败，已恢复默认规则');
        this.setRules(RuleRepository.defaultRules());
      }
    }
    this.loaded = true;
    return this.rules;
  }

  async save(): Promise<void> {
    await StorageService.getInstance().put(KEY_RULES, JSON.stringify(this.rules));
  }

  addRule(rule: Rule): void {
    this.rules.push(rule);
    this.publish();
    this.save();
  }

  updateRule(rule: Rule): void {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === rule.id) {
        this.rules[i] = rule;
        break;
      }
    }
    this.publish();
    this.save();
  }

  deleteRule(ruleId: string): void {
    const list: Rule[] = [];
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id !== ruleId) {
        list.push(this.rules[i]);
      }
    }
    this.rules = list;
    this.publish();
    this.save();
  }

  toggleRule(ruleId: string): void {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === ruleId) {
        this.rules[i].enabled = !this.rules[i].enabled;
        break;
      }
    }
    this.publish();
    this.save();
  }

  resetDefaults(): void {
    this.rules = RuleRepository.defaultRules();
    this.publish();
    this.save();
  }

  markExecuted(rule: Rule, now: number): void {
    rule.lastExecutedAt = now;
    rule.execCount = rule.execCount + 1;
    this.publish();
    this.save();
  }

  private setRules(list: Rule[]): void {
    this.rules = list;
    this.publish();
  }

  private publish(): void {
    AppStorage.setOrCreate('rules', this.rules.slice());
  }

  async loadStates(): Promise<DeviceState[]> {
    const raw: string = await StorageService.getInstance().get(KEY_STATES);
    if (raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as DeviceState[];
      const list: DeviceState[] = [];
      for (let i = 0; i < parsed.length; i++) {
        list.push(hydrateState(parsed[i]));
      }
      return list;
    } catch (err) {
      AppStorage.setOrCreate('storageError', '设备状态数据损坏，已重置为默认状态');
      return [];
    }
  }

  async saveStates(list: DeviceState[]): Promise<void> {
    await StorageService.getInstance().put(KEY_STATES, JSON.stringify(list));
  }

  async loadLogs(): Promise<SceneLog[]> {
    const raw: string = await StorageService.getInstance().get(KEY_LOGS);
    if (raw.length === 0) {
      return [];
    }
    try {
      return JSON.parse(raw) as SceneLog[];
    } catch (err) {
      return [];
    }
  }

  async saveLogs(list: SceneLog[]): Promise<void> {
    await StorageService.getInstance().put(KEY_LOGS, JSON.stringify(list));
  }

  async loadSettings(): Promise<AppSettings | null> {
    const raw: string = await StorageService.getInstance().get(KEY_SETTINGS);
    if (raw.length === 0) {
      return null;
    }
    try {
      return JSON.parse(raw) as AppSettings;
    } catch (err) {
      return null;
    }
  }

  async saveSettings(settings: AppSettings): Promise<void> {
    await StorageService.getInstance().put(KEY_SETTINGS, JSON.stringify(settings));
  }

  static defaultRules(): Rule[] {
    const rules: Rule[] = [];

    const pOn: Record<string, number> = { 'power': 1 };
    const pOff: Record<string, number> = { 'power': 0 };
    const acTemp: Record<string, number> = { 'level': 26 };
    const lightLevel: Record<string, number> = { 'level': 60 };
    const humidLevel: Record<string, number> = { 'level': 55 };

    const acActions: Action[] = [];
    acActions.push(new Action('ac_bedroom', 'setPower', pOn));
    acActions.push(new Action('ac_bedroom', 'setLevel', acTemp));
    const tempConditions: Condition[] = [];
    tempConditions.push(new Condition('temperature', CompareOp.GT, 28));
    const tempRule = new Rule('rule_cool', '高温自动制冷', 10,
      new Trigger(TriggerType.TIMER, 'temperature', 2000), tempConditions, acActions, 60000);
    rules.push(tempRule);

    const lightActions: Action[] = [];
    lightActions.push(new Action('light_main', 'setPower', pOn));
    lightActions.push(new Action('light_main', 'setLevel', lightLevel));
    const lightConditions: Condition[] = [];
    lightConditions.push(new Condition('illuminance', CompareOp.LT, 150));
    const lightRule = new Rule('rule_light', '光线不足自动开灯', 8,
      new Trigger(TriggerType.STATE_CHANGE, 'illuminance', 0), lightConditions, lightActions, 60000);
    rules.push(lightRule);

    const offActions: Action[] = [];
    offActions.push(new Action('light_main', 'setPower', pOff));
    offActions.push(new Action('ac_bedroom', 'setPower', pOff));
    offActions.push(new Action('fan_desk', 'setPower', pOff));
    offActions.push(new Action('humidifier_desk', 'setPower', pOff));
    offActions.push(new Action('socket_desk', 'setPower', pOff));
    const leaveRule = new Rule('rule_leave', '离寝一键断电', 30,
      new Trigger(TriggerType.MANUAL, '', 0), [], offActions, 3000);
    rules.push(leaveRule);

    const humidActions: Action[] = [];
    humidActions.push(new Action('humidifier_desk', 'setPower', pOn));
    humidActions.push(new Action('humidifier_desk', 'setLevel', humidLevel));
    const humidConditions: Condition[] = [];
    humidConditions.push(new Condition('humidity', CompareOp.LT, 40));
    const humidRule = new Rule('rule_humid', '干燥自动加湿', 6,
      new Trigger(TriggerType.TIMER, 'humidity', 2000), humidConditions, humidActions, 60000);
    rules.push(humidRule);

    return rules;
  }
}
