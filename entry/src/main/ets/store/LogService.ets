import { Rule, SceneLog } from '../model/Models';
import { RuleRepository } from './RuleRepository';

/**
 * 日志服务：统一记录规则执行结果，最多保留 200 条并持久化。
 */
export class LogService {
  private static instance: LogService = new LogService();
  private logs: SceneLog[] = [];
  private seq: number = 0;

  static getInstance(): LogService {
    return LogService.instance;
  }

  getLogs(): SceneLog[] {
    return this.logs;
  }

  load(list: SceneLog[]): void {
    this.logs = list;
    this.publish();
  }

  append(rule: Rule, result: string, message: string, source: string, now: number): void {
    this.seq = this.seq + 1;
    const id: string = `log_${now}_${this.seq}`;
    const log = new SceneLog(id, rule.id, rule.name, result, message, now, source);
    this.logs.unshift(log);
    if (this.logs.length > 200) {
      this.logs = this.logs.slice(0, 200);
    }
    this.publish();
    RuleRepository.getInstance().saveLogs(this.logs);
  }

  clear(): void {
    this.logs = [];
    this.publish();
    RuleRepository.getInstance().saveLogs(this.logs);
  }

  countByResult(result: string): number {
    let count = 0;
    for (let i = 0; i < this.logs.length; i++) {
      if (this.logs[i].result === result) {
        count = count + 1;
      }
    }
    return count;
  }

  private publish(): void {
    AppStorage.setOrCreate('logs', this.logs.slice());
  }
}
