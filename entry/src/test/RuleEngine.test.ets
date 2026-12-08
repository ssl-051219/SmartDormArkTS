import { describe, it, expect } from '@ohos/hypium';
import { CompareOp, Condition, RuleContext, TriggerType } from '../main/ets/model/Models';
import { ConditionEvaluator } from '../main/ets/logic/ConditionEvaluator';

/**
 * 条件求值器单元测试：覆盖正常、边界与异常场景
 */
export default function ruleEngineTest() {
  describe('conditionEvaluator', () => {
    function makeContext(temperature: number, humidity: number, illuminance: number): RuleContext {
      const env: Record<string, number> = {};
      env['temperature'] = temperature;
      env['humidity'] = humidity;
      env['illuminance'] = illuminance;
      return new RuleContext(1700000000000, TriggerType.TIMER, [], env);
    }

    it('normal_greater_than', 0, () => {
      const ctx = makeContext(29.4, 50, 300);
      const conditions: Condition[] = [new Condition('temperature', CompareOp.GT, 28)];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertTrue();
    });

    it('boundary_equal_threshold_should_not_match_gt', 0, () => {
      const ctx = makeContext(28.0, 50, 300);
      const conditions: Condition[] = [new Condition('temperature', CompareOp.GT, 28)];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertFalse();
    });

    it('boundary_gte_matches_equal', 0, () => {
      const ctx = makeContext(28.0, 50, 300);
      const conditions: Condition[] = [new Condition('temperature', CompareOp.GTE, 28)];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertTrue();
    });

    it('low_light_should_match_lt', 0, () => {
      const ctx = makeContext(26.0, 50, 120);
      const conditions: Condition[] = [new Condition('illuminance', CompareOp.LT, 150)];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertTrue();
    });

    it('multiple_conditions_use_and', 0, () => {
      const ctx = makeContext(29.0, 35, 300);
      const conditions: Condition[] = [
        new Condition('temperature', CompareOp.GT, 28),
        new Condition('humidity', CompareOp.LT, 40)
      ];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertTrue();
    });

    it('empty_conditions_should_pass', 0, () => {
      const ctx = makeContext(26.0, 50, 300);
      const conditions: Condition[] = [];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertTrue();
    });

    it('unknown_field_should_not_match', 0, () => {
      const ctx = makeContext(26.0, 50, 300);
      const conditions: Condition[] = [new Condition('unknown', CompareOp.GT, 0)];
      expect(ConditionEvaluator.evaluate(conditions, ctx)).assertFalse();
    });
  });
}
