# 智居云控 —— 智能宿舍场景规则编排与交互仿真系统

> 移动应用开发基础 · 期末大作业（主题三：智能场景规则编排与交互仿真系统）
>
> 作者：孙仕磊　学号：20240313235　班级：24物联1班
> GitHub：https://github.com/ssl-051219

## 一、项目简介

智居云控是一款运行于 HarmonyOS 的智能宿舍场景规则编排应用。它以“设备状态 + 规则引擎”为核心，允许用户像搭积木一样组合“触发条件—判断条件—执行动作”，把“高温自动制冷”“光线不足自动开灯”“离寝一键断电”等日常需求固化为可复用的自动化规则。

应用不依赖真实硬件，通过 Mock 设备适配器模拟 6 台宿舍设备（主灯、空调、窗帘、加湿器、风扇、智能插座）与环境传感器数据，完整演示智能家居的联动过程。

## 二、功能清单

| 模块 | 功能 |
| --- | --- |
| 首页 | 环境概览（室温 / 湿度 / 光照）、设备在线统计、6 台设备卡片总览与快捷开关 |
| 设备详情 | 开关、亮度 / 温度 / 开合度调节、空调模式切换、设备信息展示 |
| 规则编排 | 规则新建、编辑（名称 / 优先级 / 冷却时间）、启用停用、删除、手动执行 |
| 规则引擎 | 按优先级调度、6 类比较运算、条件“与”组合、静默期（cooldown）、动作去重、失败降级 |
| 运行日志 | 执行结果实时记录、按已执行 / 已跳过 / 失败筛选、一键清空 |
| 设置 | 自动执行开关、巡检间隔（2/3/5 秒）、环境数据手动仿真、数据重置 |
| 持久化 | 基于 Preferences 保存规则、设备状态、日志与设置，重启自动恢复，数据损坏回退默认配置 |

## 三、技术栈

- 开发工具：DevEco Studio 5.0.13 Release
- 目标平台：HarmonyOS 5.0.5（API 17），Stage 模型
- 开发语言：ArkTS / ArkUI
- 状态管理：@State、@StorageLink、@Observed、@ObjectLink
- 数据持久化：@kit.ArkData（Preferences）
- 页面路由：Tabs 底部导航 + router 页面跳转 + CustomDialog 规则编辑

## 四、目录结构

```
SmartDormArkTS/
├── AppScope/                         # 应用级配置与图标
├── entry/src/main/ets/
│   ├── entryability/EntryAbility.ets # 应用入口，触发启动引导
│   ├── common/
│   │   ├── AppBootstrap.ets          # 启动引导：规则→设备→日志→设置 串行加载
│   │   └── constants/Theme.ets       # 全局配色与尺寸
│   ├── model/Models.ets              # Device / DeviceState / Rule / Condition / Action / SceneLog 等
│   ├── logic/
│   │   ├── ConditionEvaluator.ets    # 条件求值（含浮点 epsilon 容差）
│   │   └── RuleEngine.ets            # 规则调度、静默期、动作去重与执行
│   ├── store/
│   │   ├── DeviceStore.ets           # 设备状态中心 + 环境仿真
│   │   ├── RuleRepository.ets        # 规则仓库与 Preferences 读写
│   │   ├── StorageService.ets        # Preferences 封装
│   │   └── LogService.ets            # 运行日志（最多 200 条）
│   ├── mock/MockDeviceAdapter.ets    # Mock 设备适配器
│   ├── components/                   # DeviceCard / RuleCard / LogItem
│   └── pages/                        # Index / HomePage / RulePage / LogPage / SettingsPage / DeviceDetail
├── entry/src/test/                   # 条件求值器单元测试
└── docs/                             # 需求说明书与图片
```

## 五、核心设计

### 5.1 分层架构

`pages / components`（表现层）→ `logic / store`（业务层）→ `StorageService`（数据层）。页面只订阅 AppStorage 中的状态快照，业务逻辑不依赖具体界面；替换 Mock 数据源或新增页面无需修改规则逻辑。

![系统架构](docs/images/architecture.png)

### 5.2 规则执行流程

定时巡检（默认 2 秒）或手动触发后，引擎采集上下文 → 按优先级降序遍历已启用规则 → 条件求值 → 静默期检查 → 动作去重与执行 → 回写设备状态 → 写入日志并持久化。

![规则流程](docs/images/rule-flow.png)

### 5.3 稳定性机制

1. **优先级**：手动场景（优先级 30）优先于自动规则，避免用户操作被覆盖。
2. **静默期**：同一规则在冷却时间内不重复执行，防止“降温—回温—再触发”的循环。
3. **动作去重**：同一批次内相同设备、相同命令只保留最后一条。
4. **异常降级**：JSON 解析失败回退默认配置并提示；设备不存在时记录失败日志而不中断其他动作。

## 六、开发环境与运行方法

### 6.1 环境要求

- DevEco Studio 5.0.13 及以上
- HarmonyOS SDK 5.0.5（API 17）
- Windows 10/11 或 macOS
- 真机（HarmonyOS 5.0）或模拟器

### 6.2 运行步骤

1. 使用 DevEco Studio 打开本工程根目录 `SmartDormArkTS`。
2. 等待 `ohpm install` 与 Sync 完成（首次打开会自动下载依赖）。
3. 在 `File → Project Structure → Signing Configs` 中勾选自动签名（需登录华为账号）。
4. 连接真机或启动模拟器，点击 Run 运行 `entry` 模块。
5. 应用启动后自动加载规则与设备状态，首页每 2 秒刷新一次环境数据。

### 6.3 命令行构建（已验证）

```bash
# 在工程根目录执行（DEVECO_SDK_HOME 指向本机 SDK）
node "<DevEco>/tools/hvigor/bin/hvigorw.js" --mode module \
  -p product=default -p module=entry@default assembleHap --no-daemon
```

构建产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`（未配置签名时为 unsigned）。

## 七、运行截图

![运行效果](docs/images/ui-preview.png)

> 说明：`docs/images/ui-preview.png` 为界面效果图，可用真机截图覆盖同名文件以获得真实运行截图。

数据恢复验证：

![数据恢复](docs/images/data-recovery.png)

## 八、测试

- 单元测试位于 `entry/src/test/RuleEngine.test.ets`，覆盖正常、边界（等于阈值）、异常（未知字段）等场景。
- 手动测试：在“设置 → 环境仿真”中把室温拖到 29℃，观察“高温自动制冷”规则在 1 个巡检周期内执行；把光照拖到 100lx 以下，观察“光线不足自动开灯”规则执行。
- 边界测试：温度恰好为 28.0℃ 时严格大于判定不成立，日志不产生执行记录。
- 持久化测试：执行若干规则后杀掉应用并重新启动，规则、设备状态与日志均自动恢复。

## 九、许可

本项目仅用于课程学习与交流。
