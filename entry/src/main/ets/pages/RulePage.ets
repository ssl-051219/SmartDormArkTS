import { promptAction } from '@kit.ArkUI';
import { AppColors } from '../common/constants/Theme';
import { RuleCard } from '../components/RuleCard';
import { RuleEngine } from '../logic/RuleEngine';
import {
  Action,
  CompareOp,
  Condition,
  Device,
  Rule,
  RuleResult,
  sensorLabel,
  sensorUnit,
  Trigger,
  TriggerType
} from '../model/Models';
import { DeviceStore } from '../store/DeviceStore';
import { RuleRepository } from '../store/RuleRepository';

/**
 * 规则编辑对话框：新建规则支持配置条件与动作，已有规则支持修改基础属性
 */
@CustomDialog
export struct RuleEditor {
  controller: CustomDialogController;
  rule: Rule = new Rule('', '新规则', 5, new Trigger(TriggerType.TIMER, 'temperature', 2000), [], [], 30000);
  isNew: boolean = true;
  onSaved: (rule: Rule) => void = () => {
  };

  @State name: string = '';
  @State priority: number = 5;
  @State cooldownSec: number = 30;
  @State fieldIndex: number = 0;
  @State opIndex: number = 0;
  @State conditionValue: number = 28;
  @State deviceIndex: number = 1;
  @State commandIndex: number = 0;
  @State actionValue: number = 26;
  @State useCondition: boolean = true;

  aboutToAppear(): void {
    this.name = this.rule.name;
    this.priority = this.rule.priority;
    this.cooldownSec = Math.round(this.rule.cooldownMs / 1000);
    if (this.rule.conditions.length > 0) {
      const c = this.rule.conditions[0];
      this.conditionValue = c.value;
      if (c.field === 'temperature') {
        this.fieldIndex = 0;
      } else if (c.field === 'humidity') {
        this.fieldIndex = 1;
      } else {
        this.fieldIndex = 2;
      }
      this.opIndex = 0;
    }
    if (this.rule.actions.length > 0) {
      const a = this.rule.actions[0];
      this.commandIndex = a.command === 'setLevel' ? 1 : 0;
      const val: number | undefined = a.params['level'];
      if (val !== undefined) {
        this.actionValue = val;
      }
    }
  }

  private fieldName(): string {
    if (this.fieldIndex === 0) {
      return 'temperature';
    }
    if (this.fieldIndex === 1) {
      return 'humidity';
    }
    return 'illuminance';
  }

  private opValue(): CompareOp {
    if (this.opIndex === 0) {
      return CompareOp.GT;
    }
    if (this.opIndex === 1) {
      return CompareOp.LT;
    }
    if (this.opIndex === 2) {
      return CompareOp.GTE;
    }
    return CompareOp.LTE;
  }

  private devices(): Device[] {
    return DeviceStore.getInstance().getDevices();
  }

  private save(): void {
    if (this.name.length === 0) {
      promptAction.showToast({ message: '请填写规则名称' });
      return;
    }
    let saved: Rule;
    if (this.isNew) {
      const conditions: Condition[] = [];
      if (this.useCondition) {
        conditions.push(new Condition(this.fieldName(), this.opValue(), this.conditionValue));
      }
      const actions: Action[] = [];
      const params: Record<string, number> = {};
      const device = this.devices()[this.deviceIndex];
      if (this.commandIndex === 0) {
        params['power'] = this.actionValue > 0 ? 1 : 0;
        actions.push(new Action(device.id, 'setPower', params));
      } else {
        params['level'] = this.actionValue;
        actions.push(new Action(device.id, 'setLevel', params));
      }
      saved = new Rule(`rule_${Date.now()}`, this.name, this.priority,
        new Trigger(TriggerType.TIMER, this.fieldName(), 2000), conditions, actions, this.cooldownSec * 1000);
      saved.enabled = true;
    } else {
      this.rule.name = this.name;
      this.rule.priority = this.priority;
      this.rule.cooldownMs = this.cooldownSec * 1000;
      saved = this.rule;
    }
    this.onSaved(saved);
    this.controller.close();
  }

  @Builder
  chip(label: string, active: boolean, onTap: () => void) {
    Text(label)
      .fontSize(12)
      .fontColor(active ? Color.White : AppColors.TEXT_SUB)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .backgroundColor(active ? AppColors.PRIMARY : AppColors.CHIP_BG)
      .borderRadius(8)
      .margin({ right: 6, bottom: 6 })
      .onClick(onTap)
  }

  build() {
    Column({ space: 12 }) {
      Text(this.isNew ? '新建规则' : '编辑规则')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.TEXT_MAIN)
        .width('100%')

      Scroll() {
        Column({ space: 12 }) {
          TextInput({ placeholder: '规则名称，如：高温自动制冷', text: this.name })
            .height(44)
            .borderRadius(10)
            .backgroundColor(AppColors.BG)
            .onChange((value: string) => {
              this.name = value;
            })

          Row() {
            Text(`优先级 ${this.priority}`)
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
              .width(90)
            Slider({ value: this.priority, min: 1, max: 30, step: 1 })
              .layoutWeight(1)
              .selectedColor(AppColors.PRIMARY)
              .onChange((value: number) => {
                this.priority = Math.round(value);
              })
          }
          .width('100%')

          Row() {
            Text(`冷却 ${this.cooldownSec} 秒`)
              .fontSize(12)
              .fontColor(AppColors.TEXT_MAIN)
              .width(90)
            Slider({ value: this.cooldownSec, min: 5, max: 120, step: 5 })
              .layoutWeight(1)
              .selectedColor(AppColors.PRIMARY)
              .onChange((value: number) => {
                this.cooldownSec = Math.round(value);
              })
          }
          .width('100%')

          if (this.isNew) {
            Row() {
              Text('触发条件')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColors.TEXT_MAIN)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.useCondition })
                .selectedColor(AppColors.PRIMARY)
                .onChange((isOn: boolean) => {
                  this.useCondition = isOn;
                })
            }
            .width('100%')

            if (this.useCondition) {
              Flex({ wrap: FlexWrap.Wrap }) {
                this.chip('室温', this.fieldIndex === 0, () => {
                  this.fieldIndex = 0;
                  this.conditionValue = 28;
                })
                this.chip('湿度', this.fieldIndex === 1, () => {
                  this.fieldIndex = 1;
                  this.conditionValue = 40;
                })
                this.chip('光照', this.fieldIndex === 2, () => {
                  this.fieldIndex = 2;
                  this.conditionValue = 150;
                })
              }

              Flex({ wrap: FlexWrap.Wrap }) {
                this.chip('大于 >', this.opIndex === 0, () => {
                  this.opIndex = 0;
                })
                this.chip('小于 <', this.opIndex === 1, () => {
                  this.opIndex = 1;
                })
                this.chip('大于等于 ≥', this.opIndex === 2, () => {
                  this.opIndex = 2;
                })
                this.chip('小于等于 ≤', this.opIndex === 3, () => {
                  this.opIndex = 3;
                })
              }

              Row() {
                Text(`${sensorLabel(this.fieldName())} 阈值`)
                  .fontSize(12)
                  .fontColor(AppColors.TEXT_MAIN)
                  .width(100)
                TextInput({ text: `${this.conditionValue}` })
                  .type(InputType.Number)
                  .height(40)
                  .layoutWeight(1)
                  .borderRadius(10)
                  .backgroundColor(AppColors.BG)
                  .onChange((value: string) => {
                    const parsed = Number.parseFloat(value);
                    if (!isNaN(parsed)) {
                      this.conditionValue = parsed;
                    }
                  })
                Text(sensorUnit(this.fieldName()))
                  .fontSize(12)
                  .fontColor(AppColors.TEXT_SUB)
                  .margin({ left: 6 })
              }
              .width('100%')

              Text('执行动作')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColors.TEXT_MAIN)
                .width('100%')

              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.devices(), (device: Device, index: number) => {
                  this.chip(device.name, this.deviceIndex === index, () => {
                    this.deviceIndex = index;
                  })
                }, (device: Device) => device.id)
              }

              Flex({ wrap: FlexWrap.Wrap }) {
                this.chip('开启/关闭', this.commandIndex === 0, () => {
                  this.commandIndex = 0;
                  this.actionValue = 1;
                })
                this.chip('设定数值', this.commandIndex === 1, () => {
                  this.commandIndex = 1;
                  this.actionValue = 60;
                })
              }

              Row() {
                Text('动作参数')
                  .fontSize(12)
                  .fontColor(AppColors.TEXT_MAIN)
                  .width(100)
                TextInput({ text: `${this.actionValue}` })
                  .type(InputType.Number)
                  .height(40)
                  .layoutWeight(1)
                  .borderRadius(10)
                  .backgroundColor(AppColors.BG)
                  .onChange((value: string) => {
                    const parsed = Number.parseFloat(value);
                    if (!isNaN(parsed)) {
                      this.actionValue = parsed;
                    }
                  })
              }
              .width('100%')
            }
          } else {
            Text('已有规则仅支持修改名称、优先级与冷却时间，条件与动作保持不变。')
              .fontSize(11)
              .fontColor(AppColors.TEXT_SUB)
              .width('100%')
          }
        }
        .width('100%')
      }
      .constraintSize({ maxHeight: 380 })
      .scrollBar(BarState.Off)

      Row({ space: 10 }) {
        Button('取消')
          .layoutWeight(1)
          .height(42)
          .backgroundColor(AppColors.CHIP_BG)
          .fontColor(AppColors.TEXT_MAIN)
          .onClick(() => {
            this.controller.close();
          })
        Button('保存')
          .layoutWeight(1)
          .height(42)
          .backgroundColor(AppColors.PRIMARY)
          .fontColor(Color.White)
          .onClick(() => {
            this.save();
          })
      }
      .width('100%')
    }
    .width('92%')
    .padding(18)
    .backgroundColor(AppColors.CARD)
    .borderRadius(18)
  }
}

/**
 * 规则编排页：规则列表、手动场景与新建/编辑入口
 */
@Component
export struct RulePage {
  @StorageLink('rules') rules: Rule[] = [];
  private dialogController: CustomDialogController | null = null;

  private findRule(ruleId: string): Rule | undefined {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === ruleId) {
        return this.rules[i];
      }
    }
    return undefined;
  }

  private openEditor(rule: Rule, isNew: boolean): void {
    this.dialogController = new CustomDialogController({
      builder: RuleEditor({
        rule: rule,
        isNew: isNew,
        onSaved: (saved: Rule) => {
          const repo = RuleRepository.getInstance();
          if (isNew) {
            repo.addRule(saved);
          } else {
            repo.updateRule(saved);
          }
          promptAction.showToast({ message: '规则已保存' });
        }
      }),
      autoCancel: true,
      alignment: DialogAlignment.Center,
      customStyle: true
    });
    this.dialogController.open();
  }

  private runRule(rule: Rule): void {
    RuleEngine.getInstance().runManual(rule).then((result: RuleResult) => {
      if (result.result === 'executed') {
        promptAction.showToast({ message: `${rule.name} 执行成功` });
      } else if (result.result === 'skipped') {
        promptAction.showToast({ message: `${rule.name} 已跳过` });
      } else {
        promptAction.showToast({ message: `${rule.name} 执行失败` });
      }
    });
  }

  private deleteRule(rule: Rule): void {
    RuleRepository.getInstance().deleteRule(rule.id);
    promptAction.showToast({ message: `已删除 ${rule.name}` });
  }

  private manualRule(): Rule | undefined {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].trigger.type === TriggerType.MANUAL) {
        return this.rules[i];
      }
    }
    return undefined;
  }

  build() {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 3 }) {
          Text('规则编排')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.TEXT_MAIN)
          Text('按优先级进行条件求值，静默期内不重复执行')
            .fontSize(11)
            .fontColor(AppColors.TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button('新建规则')
          .fontSize(13)
          .height(36)
          .backgroundColor(AppColors.PRIMARY)
          .fontColor(Color.White)
          .onClick(() => {
            this.openEditor(new Rule('', '新规则', 5,
              new Trigger(TriggerType.TIMER, 'temperature', 2000), [], [], 30000), true);
          })
      }
      .width('100%')

      if (this.manualRule() !== undefined) {
        Row() {
          Column({ space: 4 }) {
            Text('一键场景')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Color.White)
            Text('离寝后关闭灯光、空调与插座')
              .fontSize(11)
              .fontColor('#FFE7C7')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button('立即执行')
            .fontSize(13)
            .height(36)
            .backgroundColor('#FFFFFFFF')
            .fontColor('#B76100')
            .onClick(() => {
              const rule = this.manualRule();
              if (rule !== undefined) {
                this.runRule(rule);
              }
            })
        }
        .width('100%')
        .padding(16)
        .borderRadius(16)
        .linearGradient({ angle: 135, colors: [['#F5A623', 0.0], ['#F07B2A', 1.0]] })
      }

      List({ space: 12 }) {
        ForEach(this.rules, (rule: Rule) => {
          ListItem() {
            RuleCard({
              rule: rule,
              onToggle: (ruleId: string) => {
                RuleRepository.getInstance().toggleRule(ruleId);
              },
              onRun: (ruleId: string) => {
                const target = this.findRule(ruleId);
                if (target !== undefined) {
                  this.runRule(target);
                }
              },
              onDelete: (ruleId: string) => {
                const target = this.findRule(ruleId);
                if (target !== undefined) {
                  this.deleteRule(target);
                }
              }
            })
              .onClick(() => {
                const target = this.findRule(rule.id);
                if (target !== undefined) {
                  this.openEditor(target, false);
                }
              })
          }
        }, (rule: Rule) => `${rule.id}_${rule.enabled}_${rule.execCount}_${rule.name}_${rule.priority}`)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }
}
