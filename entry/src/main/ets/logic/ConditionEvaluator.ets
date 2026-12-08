import { CompareOp, Condition, RuleContext } from '../model/Models';

/**
 * 条件求值器：负责单个条件的比较与条件集合的“与”组合。
 * 浮点数比较统一引入 epsilon 容差，避免临界值误判。
 */
export class ConditionEvaluator {
  private static readonly EPSILON: number = 1e-6;

  static evaluate(conditions: Condition[], ctx: RuleContext): boolean {
    if (conditions.length === 0) {
      return true;
    }
    for (let i = 0; i < conditions.length; i++) {
      if (!ConditionEvaluator.match(conditions[i], ctx)) {
        return false;
      }
    }
    return true;
  }

  static match(condition: Condition, ctx: RuleContext): boolean {
    const actual: number = ctx.readField(condition.field);
    if (actual !== actual) {
      return false;
    }
    const expected: number = condition.value;
    if (condition.op === CompareOp.GT) {
      return actual > expected && Math.abs(actual - expected) > ConditionEvaluator.EPSILON;
    }
    if (condition.op === CompareOp.LT) {
      return actual < expected && Math.abs(actual - expected) > ConditionEvaluator.EPSILON;
    }
    if (condition.op === CompareOp.GTE) {
      return actual > expected || Math.abs(actual - expected) <= ConditionEvaluator.EPSILON;
    }
    if (condition.op === CompareOp.LTE) {
      return actual < expected || Math.abs(actual - expected) <= ConditionEvaluator.EPSILON;
    }
    if (condition.op === CompareOp.EQ) {
      return Math.abs(actual - expected) <= ConditionEvaluator.EPSILON;
    }
    return Math.abs(actual - expected) > ConditionEvaluator.EPSILON;
  }
}
