import { Action, Rule, RuleContext, RuleResult, TriggerType } from '../model/Models';
import { ConditionEvaluator } from './ConditionEvaluator';
import { DeviceNotFoundError, DeviceStore } from '../store/DeviceStore';
import { RuleRepository } from '../store/RuleRepository';
import { LogService } from '../store/LogService';

export interface ClockPort {
  now(): number;
}

export class SystemClock implements ClockPort {
  now(): number {
    return Date.now();
  }
}

/**
 * 规则引擎：按优先级遍历已启用规则，完成条件求值、静默期检查、
 * 动作去重与执行、状态回写与日志记录。
 */
export class RuleEngine {
  private static instance: RuleEngine = new RuleEngine();

  private store: DeviceStore = DeviceStore.getInstance();
  private repo: RuleRepository = RuleRepository.getInstance();
  private logs: LogService = LogService.getInstance();
  private clock: ClockPort = new SystemClock();
  private busy: boolean = false;

  static getInstance(): RuleEngine {
    return RuleEngine.instance;
  }

  setClock(clock: ClockPort): void {
    this.clock = clock;
  }

  buildContext(source: TriggerType): RuleContext {
    const env: Record<string, number> = {};
    env['temperature'] = this.store.getEnv('temperature');
    env['humidity'] = this.store.getEnv('humidity');
    env['illuminance'] = this.store.getEnv('illuminance');
    return new RuleContext(this.clock.now(), source, this.store.snapshot(), env);
  }

  /**
   * 按优先级执行所有匹配当前触发源的规则。
   */
  async evaluateAndExecute(ctx: RuleContext): Promise<RuleResult[]> {
    const results: RuleResult[] = [];
    const sorted: Rule[] = this.repo.getRules().slice().sort((a: Rule, b: Rule) => b.priority - a.priority);
    for (let i = 0; i < sorted.length; i++) {
      const rule = sorted[i];
      if (!rule.enabled) {
        continue;
      }
      if (!this.matchSource(rule, ctx.source)) {
        continue;
      }
      const result = await this.executeRule(rule, ctx);
      results.push(result);
    }
    return results;
  }

  /**
   * 定时巡检：推进环境仿真后执行自动规则，返回实际执行条数。
   */
  async tick(): Promise<number> {
    if (this.busy) {
      return 0;
    }
    this.busy = true;
    try {
      this.store.tickEnvironment();
      const ctx = this.buildContext(TriggerType.TIMER);
      const results = await this.evaluateAndExecute(ctx);
      let executed = 0;
      for (let i = 0; i < results.length; i++) {
        if (results[i].result === 'executed' || results[i].result === 'failed') {
          executed = executed + 1;
        }
      }
      return executed;
    } catch (err) {
      return 0;
    } finally {
      this.busy = false;
    }
  }

  /**
   * 手动执行单条规则（如“离寝一键断电”）。
   */
  async runManual(rule: Rule): Promise<RuleResult> {
    const ctx = this.buildContext(TriggerType.MANUAL);
    return await this.executeRule(rule, ctx);
  }

  private async executeRule(rule: Rule, ctx: RuleContext): Promise<RuleResult> {
    if (this.inCooldown(rule, ctx.now)) {
      if (ctx.source === TriggerType.MANUAL) {
        this.logs.append(rule, 'skipped', '处于静默期，本次未执行', this.sourceName(ctx.source), ctx.now);
      }
      return new RuleResult(rule.id, rule.name, 'skipped', 'cooldown');
    }
    if (!ConditionEvaluator.evaluate(rule.conditions, ctx)) {
      if (ctx.source === TriggerType.MANUAL) {
        this.logs.append(rule, 'skipped', '条件不满足，本次未执行', this.sourceName(ctx.source), ctx.now);
      }
      return new RuleResult(rule.id, rule.name, 'skipped', 'condition');
    }

    const failedIds: string[] = [];
    const actions = this.dedupe(rule.actions);
    for (let i = 0; i < actions.length; i++) {
      try {
        this.store.apply(actions[i]);
      } catch (err) {
        if (err instanceof DeviceNotFoundError) {
          failedIds.push(actions[i].deviceId);
        } else {
          failedIds.push(actions[i].deviceId);
        }
      }
    }

    this.repo.markExecuted(rule, ctx.now);
    if (failedIds.length > 0) {
      this.logs.append(rule, 'failed', `部分动作执行失败：${failedIds.join('、')} 不在设备列表`, this.sourceName(ctx.source), ctx.now);
      return new RuleResult(rule.id, rule.name, 'failed', 'device');
    }
    this.logs.append(rule, 'executed', `已执行 ${actions.length} 个动作`, this.sourceName(ctx.source), ctx.now);
    return new RuleResult(rule.id, rule.name, 'executed', '');
  }

  private matchSource(rule: Rule, source: TriggerType): boolean {
    if (source === TriggerType.MANUAL) {
      return rule.trigger.type === TriggerType.MANUAL;
    }
    return rule.trigger.type !== TriggerType.MANUAL;
  }

  private inCooldown(rule: Rule, now: number): boolean {
    if (rule.lastExecutedAt <= 0) {
      return false;
    }
    return now - rule.lastExecutedAt < rule.cooldownMs;
  }

  /**
   * 动作去重：同一设备同一命令只保留最后一条，减少无效写入。
   */
  private dedupe(actions: Action[]): Action[] {
    const map: Map<string, Action> = new Map<string, Action>();
    for (let i = 0; i < actions.length; i++) {
      const action = actions[i];
      map.set(`${action.deviceId}|${action.command}`, action);
    }
    const list: Action[] = [];
    map.forEach((value: Action) => {
      list.push(value);
    });
    return list;
  }

  private sourceName(source: TriggerType): string {
    if (source === TriggerType.MANUAL) {
      return '手动';
    }
    return '自动';
  }
}
