/**
 * 智居云控 - 核心数据模型
 * 设备档案、设备状态、规则、条件、动作、触发器、运行日志与规则上下文。
 */

export enum DeviceType {
  LIGHT = 0,
  AIR_CONDITIONER = 1,
  CURTAIN = 2,
  HUMIDIFIER = 3,
  FAN = 4,
  SOCKET = 5
}

export enum CompareOp {
  GT = 0,
  LT = 1,
  GTE = 2,
  LTE = 3,
  EQ = 4,
  NEQ = 5
}

export enum TriggerType {
  MANUAL = 0,
  STATE_CHANGE = 1,
  TIMER = 2
}

/**
 * 设备档案信息（静态数据）
 */
export class Device {
  id: string = '';
  name: string = '';
  type: DeviceType = DeviceType.LIGHT;
  room: string = '';

  constructor(id: string, name: string, type: DeviceType, room: string) {
    this.id = id;
    this.name = name;
    this.type = type;
    this.room = room;
  }
}

/**
 * 设备实时状态（动态数据），使用 @Observed 支持界面精准刷新
 */
@Observed
export class DeviceState {
  deviceId: string = '';
  power: boolean = false;
  level: number = 0;
  mode: string = 'auto';
  updatedAt: number = 0;

  constructor(deviceId: string, power: boolean, level: number, mode: string) {
    this.deviceId = deviceId;
    this.power = power;
    this.level = level;
    this.mode = mode;
    this.updatedAt = Date.now();
  }
}

/**
 * 规则条件表达式
 */
export class Condition {
  field: string = '';
  op: CompareOp = CompareOp.GT;
  value: number = 0;

  constructor(field: string, op: CompareOp, value: number) {
    this.field = field;
    this.op = op;
    this.value = value;
  }
}

/**
 * 规则动作指令
 */
export class Action {
  deviceId: string = '';
  command: string = '';
  params: Record<string, number> = {};

  constructor(deviceId: string, command: string, params: Record<string, number>) {
    this.deviceId = deviceId;
    this.command = command;
    this.params = params;
  }
}

/**
 * 规则触发器
 */
export class Trigger {
  type: TriggerType = TriggerType.TIMER;
  field: string = '';
  intervalMs: number = 0;

  constructor(type: TriggerType, field: string, intervalMs: number) {
    this.type = type;
    this.field = field;
    this.intervalMs = intervalMs;
  }
}

/**
 * 自动化规则定义
 */
export class Rule {
  id: string = '';
  name: string = '';
  enabled: boolean = true;
  priority: number = 1;
  trigger: Trigger = new Trigger(TriggerType.TIMER, '', 0);
  conditions: Condition[] = [];
  actions: Action[] = [];
  cooldownMs: number = 30000;
  lastExecutedAt: number = 0;
  execCount: number = 0;

  constructor(id: string, name: string, priority: number, trigger: Trigger,
    conditions: Condition[], actions: Action[], cooldownMs: number) {
    this.id = id;
    this.name = name;
    this.enabled = true;
    this.priority = priority;
    this.trigger = trigger;
    this.conditions = conditions;
    this.actions = actions;
    this.cooldownMs = cooldownMs;
    this.lastExecutedAt = 0;
    this.execCount = 0;
  }
}

/**
 * 运行日志
 */
export class SceneLog {
  id: string = '';
  ruleId: string = '';
  ruleName: string = '';
  result: string = 'executed';
  message: string = '';
  timestamp: number = 0;
  triggerSource: string = '';

  constructor(id: string, ruleId: string, ruleName: string, result: string,
    message: string, timestamp: number, triggerSource: string) {
    this.id = id;
    this.ruleId = ruleId;
    this.ruleName = ruleName;
    this.result = result;
    this.message = message;
    this.timestamp = timestamp;
    this.triggerSource = triggerSource;
  }
}

/**
 * 规则执行结果
 */
export class RuleResult {
  ruleId: string = '';
  ruleName: string = '';
  result: string = 'executed';
  reason: string = '';

  constructor(ruleId: string, ruleName: string, result: string, reason: string) {
    this.ruleId = ruleId;
    this.ruleName = ruleName;
    this.result = result;
    this.reason = reason;
  }
}

/**
 * 规则执行上下文：设备状态快照 + 环境数据 + 触发源 + 当前时间
 */
export class RuleContext {
  now: number = 0;
  source: TriggerType = TriggerType.TIMER;
  states: DeviceState[] = [];
  env: Record<string, number> = {};

  constructor(now: number, source: TriggerType, states: DeviceState[], env: Record<string, number>) {
    this.now = now;
    this.source = source;
    this.states = states;
    this.env = env;
  }

  readField(field: string): number {
    const value: number | undefined = this.env[field];
    if (value === undefined) {
      return NaN;
    }
    return value;
  }

  getDeviceState(deviceId: string): DeviceState | undefined {
    for (let i = 0; i < this.states.length; i++) {
      if (this.states[i].deviceId === deviceId) {
        return this.states[i];
      }
    }
    return undefined;
  }
}

/**
 * 应用设置
 */
export class AppSettings {
  autoMode: boolean = true;
  tickMs: number = 2000;

  constructor(autoMode: boolean, tickMs: number) {
    this.autoMode = autoMode;
    this.tickMs = tickMs;
  }
}

export function sensorLabel(field: string): string {
  if (field === 'temperature') {
    return '室温';
  }
  if (field === 'humidity') {
    return '湿度';
  }
  if (field === 'illuminance') {
    return '光照';
  }
  return field;
}

export function sensorUnit(field: string): string {
  if (field === 'temperature') {
    return '℃';
  }
  if (field === 'humidity') {
    return '%';
  }
  if (field === 'illuminance') {
    return 'lx';
  }
  return '';
}

export function opLabel(op: CompareOp): string {
  if (op === CompareOp.GT) {
    return '>';
  }
  if (op === CompareOp.LT) {
    return '<';
  }
  if (op === CompareOp.GTE) {
    return '≥';
  }
  if (op === CompareOp.LTE) {
    return '≤';
  }
  if (op === CompareOp.EQ) {
    return '=';
  }
  return '≠';
}

export function conditionText(c: Condition): string {
  return `${sensorLabel(c.field)} ${opLabel(c.op)} ${c.value}${sensorUnit(c.field)}`;
}

export function deviceTypeName(type: DeviceType): string {
  if (type === DeviceType.LIGHT) {
    return '照明';
  }
  if (type === DeviceType.AIR_CONDITIONER) {
    return '空调';
  }
  if (type === DeviceType.CURTAIN) {
    return '窗帘';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '加湿器';
  }
  if (type === DeviceType.FAN) {
    return '风扇';
  }
  return '插座';
}

export function deviceTypeIcon(type: DeviceType): string {
  if (type === DeviceType.LIGHT) {
    return '灯';
  }
  if (type === DeviceType.AIR_CONDITIONER) {
    return '冷';
  }
  if (type === DeviceType.CURTAIN) {
    return '帘';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '湿';
  }
  if (type === DeviceType.FAN) {
    return '风';
  }
  return '电';
}

export function levelText(type: DeviceType, level: number, power: boolean): string {
  if (type === DeviceType.AIR_CONDITIONER) {
    return `${level.toFixed(0)}℃`;
  }
  if (type === DeviceType.SOCKET) {
    return power ? '通电' : '断电';
  }
  if (type === DeviceType.FAN) {
    return `档位 ${level.toFixed(0)}`;
  }
  return `${level.toFixed(0)}%`;
}

export function triggerTypeName(type: TriggerType): string {
  if (type === TriggerType.MANUAL) {
    return '手动触发';
  }
  if (type === TriggerType.STATE_CHANGE) {
    return '状态变化';
  }
  return '定时巡检';
}

export function hydrateState(raw: DeviceState): DeviceState {
  const s = new DeviceState(raw.deviceId, raw.power, raw.level, raw.mode);
  s.updatedAt = raw.updatedAt;
  return s;
}

export function hydrateRule(raw: Rule): Rule {
  const conditions: Condition[] = [];
  for (let i = 0; i < raw.conditions.length; i++) {
    const c = raw.conditions[i];
    conditions.push(new Condition(c.field, c.op, c.value));
  }
  const actions: Action[] = [];
  for (let i = 0; i < raw.actions.length; i++) {
    const a = raw.actions[i];
    actions.push(new Action(a.deviceId, a.command, a.params));
  }
  const trigger = new Trigger(raw.trigger.type, raw.trigger.field, raw.trigger.intervalMs);
  const rule = new Rule(raw.id, raw.name, raw.priority, trigger, conditions, actions, raw.cooldownMs);
  rule.enabled = raw.enabled;
  rule.lastExecutedAt = raw.lastExecutedAt;
  rule.execCount = raw.execCount;
  return rule;
}

export function formatTime(timestamp: number): string {
  const d = new Date(timestamp);
  const h = d.getHours() < 10 ? `0${d.getHours()}` : `${d.getHours()}`;
  const m = d.getMinutes() < 10 ? `0${d.getMinutes()}` : `${d.getMinutes()}`;
  const s = d.getSeconds() < 10 ? `0${d.getSeconds()}` : `${d.getSeconds()}`;
  return `${h}:${m}:${s}`;
}
