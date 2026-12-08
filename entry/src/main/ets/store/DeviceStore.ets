import { Action, Device, DeviceState, DeviceType, hydrateState } from '../model/Models';
import { RuleRepository } from './RuleRepository';

export class DeviceNotFoundError extends Error {
  constructor(deviceId: string) {
    super(`设备不存在: ${deviceId}`);
    this.name = 'DeviceNotFoundError';
  }
}

/**
 * 设备状态中心：统一维护设备档案、实时状态与环境数据。
 * 所有写入都经过 updateState / apply，保证界面与持久化数据一致。
 */
export class DeviceStore {
  private static instance: DeviceStore = new DeviceStore();

  private devices: Device[] = [];
  private states: Map<string, DeviceState> = new Map<string, DeviceState>();
  private env: Record<string, number> = {};
  private persistTimer: number = -1;

  static getInstance(): DeviceStore {
    return DeviceStore.instance;
  }

  initDefaults(): void {
    if (this.devices.length > 0) {
      return;
    }
    this.devices.push(new Device('light_main', '主灯', DeviceType.LIGHT, '宿舍·顶部'));
    this.devices.push(new Device('ac_bedroom', '空调', DeviceType.AIR_CONDITIONER, '宿舍·卧室'));
    this.devices.push(new Device('curtain_window', '窗帘', DeviceType.CURTAIN, '宿舍·南窗'));
    this.devices.push(new Device('humidifier_desk', '加湿器', DeviceType.HUMIDIFIER, '宿舍·书桌'));
    this.devices.push(new Device('fan_desk', '风扇', DeviceType.FAN, '宿舍·书桌'));
    this.devices.push(new Device('socket_desk', '智能插座', DeviceType.SOCKET, '宿舍·书桌'));

    this.states.set('light_main', new DeviceState('light_main', false, 60, 'auto'));
    this.states.set('ac_bedroom', new DeviceState('ac_bedroom', false, 26, 'cool'));
    this.states.set('curtain_window', new DeviceState('curtain_window', false, 0, 'auto'));
    this.states.set('humidifier_desk', new DeviceState('humidifier_desk', false, 45, 'auto'));
    this.states.set('fan_desk', new DeviceState('fan_desk', false, 1, 'auto'));
    this.states.set('socket_desk', new DeviceState('socket_desk', false, 0, 'auto'));

    this.env = {
      'temperature': 27.4,
      'humidity': 52,
      'illuminance': 210
    };
    this.publish();
  }

  getDevices(): Device[] {
    return this.devices;
  }

  getDevice(deviceId: string): Device | undefined {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === deviceId) {
        return this.devices[i];
      }
    }
    return undefined;
  }

  getDeviceType(deviceId: string): DeviceType {
    const device = this.getDevice(deviceId);
    if (device === undefined) {
      return DeviceType.SOCKET;
    }
    return device.type;
  }

  getState(deviceId: string): DeviceState | undefined {
    return this.states.get(deviceId);
  }

  snapshot(): DeviceState[] {
    const list: DeviceState[] = [];
    this.states.forEach((value: DeviceState) => {
      list.push(value);
    });
    return list;
  }

  getEnv(key: string): number {
    const value: number | undefined = this.env[key];
    if (value === undefined) {
      return 0;
    }
    return value;
  }

  setEnv(key: string, value: number): void {
    this.env[key] = value;
    this.publishEnv();
  }

  /**
   * 更新设备状态：设备不存在时抛出异常，参数越界自动钳制。
   */
  updateState(deviceId: string, power?: boolean, level?: number, mode?: string): DeviceState {
    const state = this.states.get(deviceId);
    if (state === undefined) {
      throw new DeviceNotFoundError(deviceId);
    }
    if (power !== undefined) {
      state.power = power;
    }
    if (level !== undefined) {
      state.level = this.clampLevel(deviceId, level);
    }
    if (mode !== undefined) {
      state.mode = mode;
    }
    state.updatedAt = Date.now();
    this.afterStateChanged();
    return state;
  }

  /**
   * 执行规则动作，返回执行后的设备状态。
   */
  apply(action: Action): DeviceState {
    const state = this.states.get(action.deviceId);
    if (state === undefined) {
      throw new DeviceNotFoundError(action.deviceId);
    }
    if (action.command === 'setPower') {
      const value: number | undefined = action.params['power'];
      state.power = value !== undefined && value > 0;
    } else if (action.command === 'setLevel') {
      const value: number | undefined = action.params['level'];
      if (value !== undefined) {
        state.level = this.clampLevel(action.deviceId, value);
      }
    } else if (action.command === 'setMode') {
      const value: number | undefined = action.params['modeIndex'];
      if (value !== undefined) {
        state.mode = this.modeName(value);
      }
    }
    state.updatedAt = Date.now();
    this.afterStateChanged();
    return state;
  }

  togglePower(deviceId: string): DeviceState {
    const state = this.states.get(deviceId);
    if (state === undefined) {
      throw new DeviceNotFoundError(deviceId);
    }
    return this.updateState(deviceId, !state.power);
  }

  setLevel(deviceId: string, level: number): DeviceState {
    return this.updateState(deviceId, undefined, level);
  }

  setMode(deviceId: string, mode: string): DeviceState {
    return this.updateState(deviceId, undefined, undefined, mode);
  }

  /**
   * 恢复持久化保存的设备状态。
   */
  restoreStates(list: DeviceState[]): void {
    for (let i = 0; i < list.length; i++) {
      const raw = list[i];
      if (this.states.has(raw.deviceId)) {
        this.states.set(raw.deviceId, hydrateState(raw));
      }
    }
    this.publish();
  }

  resetStates(): void {
    this.states.clear();
    this.states.set('light_main', new DeviceState('light_main', false, 60, 'auto'));
    this.states.set('ac_bedroom', new DeviceState('ac_bedroom', false, 26, 'cool'));
    this.states.set('curtain_window', new DeviceState('curtain_window', false, 0, 'auto'));
    this.states.set('humidifier_desk', new DeviceState('humidifier_desk', false, 45, 'auto'));
    this.states.set('fan_desk', new DeviceState('fan_desk', false, 1, 'auto'));
    this.states.set('socket_desk', new DeviceState('socket_desk', false, 0, 'auto'));
    this.publish();
    this.schedulePersist();
  }

  /**
   * 环境数据随机游走，模拟真实传感器变化。
   */
  tickEnvironment(): void {
    const temperature: number = this.getEnv('temperature');
    const humidity: number = this.getEnv('humidity');
    const illuminance: number = this.getEnv('illuminance');

    const ac = this.states.get('ac_bedroom');
    let tempTarget: number = 29.2;
    if (ac !== undefined && ac.power) {
      tempTarget = ac.level;
    }
    let nextTemp: number = temperature + (tempTarget - temperature) * 0.18 + (Math.random() - 0.5) * 0.3;
    nextTemp = Math.min(40, Math.max(12, nextTemp));

    const humidifier = this.states.get('humidifier_desk');
    let humidityTarget: number = 42;
    if (humidifier !== undefined && humidifier.power) {
      humidityTarget = 66;
    }
    let nextHumidity: number = humidity + (humidityTarget - humidity) * 0.12 + (Math.random() - 0.5) * 1.2;
    nextHumidity = Math.min(90, Math.max(25, nextHumidity));

    const curtain = this.states.get('curtain_window');
    let lightTarget: number = 90;
    if (curtain !== undefined && curtain.power) {
      lightTarget = 320 + curtain.level * 4;
    }
    let nextIlluminance: number = illuminance + (lightTarget - illuminance) * 0.2 + (Math.random() - 0.5) * 30;
    nextIlluminance = Math.min(1000, Math.max(20, nextIlluminance));

    this.env['temperature'] = Math.round(nextTemp * 10) / 10;
    this.env['humidity'] = Math.round(nextHumidity);
    this.env['illuminance'] = Math.round(nextIlluminance);
    this.publishEnv();
  }

  private clampLevel(deviceId: string, level: number): number {
    const type = this.getDeviceType(deviceId);
    if (type === DeviceType.AIR_CONDITIONER) {
      return Math.min(30, Math.max(16, Math.round(level)));
    }
    if (type === DeviceType.FAN) {
      return Math.min(3, Math.max(1, Math.round(level)));
    }
    if (type === DeviceType.SOCKET) {
      return 0;
    }
    return Math.min(100, Math.max(0, Math.round(level)));
  }

  private modeName(index: number): string {
    if (index === 1) {
      return 'cool';
    }
    if (index === 2) {
      return 'heat';
    }
    if (index === 3) {
      return 'dry';
    }
    if (index === 4) {
      return 'fan';
    }
    return 'auto';
  }

  private publish(): void {
    AppStorage.setOrCreate('deviceStates', this.snapshot());
    this.publishEnv();
  }

  private publishEnv(): void {
    AppStorage.setOrCreate('env_temperature', this.getEnv('temperature'));
    AppStorage.setOrCreate('env_humidity', this.getEnv('humidity'));
    AppStorage.setOrCreate('env_illuminance', this.getEnv('illuminance'));
  }

  private afterStateChanged(): void {
    AppStorage.setOrCreate('deviceStates', this.snapshot());
    this.schedulePersist();
  }

  private schedulePersist(): void {
    if (this.persistTimer >= 0) {
      clearTimeout(this.persistTimer);
    }
    this.persistTimer = setTimeout(() => {
      this.persistTimer = -1;
      RuleRepository.getInstance().saveStates(this.snapshot());
    }, 300);
  }
}
