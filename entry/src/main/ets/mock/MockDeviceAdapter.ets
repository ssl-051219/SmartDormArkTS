import { DeviceState } from '../model/Models';

/**
 * 设备访问端口：便于在真实设备与 Mock 数据源之间切换。
 */
export interface DevicePort {
  read(deviceId: string): Promise<DeviceState>;
  write(deviceId: string, state: DeviceState): Promise<void>;
}

/**
 * Mock 设备适配器：按预设脚本返回设备状态，支撑无硬件环境下的仿真与测试。
 */
export class MockDeviceAdapter implements DevicePort {
  private script: Map<string, DeviceState> = new Map<string, DeviceState>();

  constructor(initial: DeviceState[]) {
    for (let i = 0; i < initial.length; i++) {
      this.script.set(initial[i].deviceId, initial[i]);
    }
  }

  async read(deviceId: string): Promise<DeviceState> {
    const state = this.script.get(deviceId);
    if (state === undefined) {
      return new DeviceState(deviceId, false, 0, 'auto');
    }
    return state;
  }

  async write(deviceId: string, state: DeviceState): Promise<void> {
    this.script.set(deviceId, state);
  }
}
