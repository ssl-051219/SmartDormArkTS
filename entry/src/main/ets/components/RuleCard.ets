import { AppColors } from '../common/constants/Theme';
import { conditionText, Rule, triggerTypeName } from '../model/Models';

/**
 * 规则卡片：展示规则概要，支持启停、手动执行与删除
 */
@Component
export struct RuleCard {
  @Prop rule: Rule;
  onToggle: (ruleId: string) => void = () => {
  };
  onRun: (ruleId: string) => void = () => {
  };
  onDelete: (ruleId: string) => void = () => {
  };

  private conditionSummary(): string {
    if (this.rule.conditions.length === 0) {
      return '无条件限制，触发后立即执行';
    }
    let text = '';
    for (let i = 0; i < this.rule.conditions.length; i++) {
      if (i > 0) {
        text = `${text} 且 `;
      }
      text = `${text}${conditionText(this.rule.conditions[i])}`;
    }
    return text;
  }

  build() {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 5 }) {
          Row({ space: 8 }) {
            Text(this.rule.name)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.TEXT_MAIN)
            Text(triggerTypeName(this.rule.trigger.type))
              .fontSize(10)
              .fontColor(AppColors.PRIMARY)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(AppColors.CHIP_BG)
              .borderRadius(6)
          }

          Text(`优先级 ${this.rule.priority} · 冷却 ${Math.round(this.rule.cooldownMs / 1000)} 秒`)
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Toggle({ type: ToggleType.Switch, isOn: this.rule.enabled })
          .selectedColor(AppColors.PRIMARY)
          .onChange((isOn: boolean) => {
            this.onToggle(this.rule.id);
          })
      }
      .width('100%')

      Text(this.conditionSummary())
        .fontSize(12)
        .fontColor(AppColors.TEXT_SUB)
        .width('100%')

      Row({ space: 8 }) {
        Text(`已执行 ${this.rule.execCount} 次`)
          .fontSize(11)
          .fontColor(AppColors.TEXT_SUB)
        Blank()
        Button('执行一次')
          .fontSize(12)
          .height(28)
          .backgroundColor(AppColors.CHIP_BG)
          .fontColor(AppColors.PRIMARY)
          .onClick(() => {
            this.onRun(this.rule.id);
          })
        Button('删除')
          .fontSize(12)
          .height(28)
          .backgroundColor('#FDECEC')
          .fontColor(AppColors.DANGER)
          .onClick(() => {
            this.onDelete(this.rule.id);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor(AppColors.CARD)
    .borderRadius(16)
    .shadow({ radius: 12, color: '#14000000', offsetX: 0, offsetY: 4 })
    .opacity(this.rule.enabled ? 1 : 0.62)
  }
}
