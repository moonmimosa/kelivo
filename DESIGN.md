# Kelivo 界面设计规范

本文用于统一 Kelivo 的页面布局、视觉层级与可复用组件。界面应当实用、平静、可靠，优先服务聊天内容与用户当前任务。遵循 Material 3 的交互习惯，同时尊重 iOS、桌面端的输入方式和平台差异。

## 设计原则

- **内容优先**：对话、编辑内容和主要任务占据视觉中心。装饰、渐变和强调色只在能帮助理解时使用。
- **清晰分层**：用字号、间隔、表面色阶和少量语义色组织信息。避免每个区块都加边框、底色或阴影。
- **熟悉且可恢复**：控件行为符合平台常识。重要操作给出明确反馈，错误状态提供可执行的下一步。
- **一致而灵活**：优先复用主题 token 和共享控件。页面可以因任务调整密度，不能自行发明另一套通用视觉语言。
- **适配真实使用**：支持浅色与深色主题、动态颜色、长文本、本地化、文字缩放、键盘、触控和减少动态效果。

## 布局与间隔

采用 4 dp 基础网格。新界面优先使用 `lib/theme/design_tokens.dart` 中的 `AppSpacing`，避免散落的任意数值。

| Token | 值 | 常见用途 |
| --- | ---: | --- |
| `xxs` | 4 dp | 图标与文字微间隔、紧邻辅助内容 |
| `xs` | 8 dp | 行内控件、紧凑列表项 |
| `sm` | 12 dp | 控件内部间隔、列表行水平留白 |
| `md` | 16 dp | 常规内容间距、卡片内边距 |
| `lg` | 20 dp | 区块间距、页面边缘留白 |

- 相关联的标题和内容保持 4–8 dp 间隔；卡片或设置分组之间通常使用 12–20 dp。
- 连续列表使用稳定行高和统一左右起点。分隔线只用于确实需要分组或区分项目的地方。
- 移动端优先单列和自然滚动。桌面端使用更宽布局时控制阅读行宽，避免正文横跨整个窗口。
- 点击区域至少 44×44 dp。图标的绘制尺寸可以更小，触控区域不能随之缩小。
- 安全区、键盘、窗口缩放和系统文字缩放必须纳入布局。避免用固定高度承载可能换行的文字。

## 圆角、表面与边界

- 圆角统一使用 `AppRadii`。紧凑控件 8 dp（`compact`），常规控件 12 dp（`control`），卡片 14 dp（`card`），强调卡片 18 dp（`large`），胶囊 28 dp（`capsule`）。特殊内容形状可按需例外。
- 聊天气泡当前默认圆角为 16 dp，样式由 `ChatBubbleStyleOverrides` 管理。除消息气泡外不要直接套用气泡圆角。
- 卡片优先使用主题表面色及 `AppSemanticColors` 的表面层级。避免为单页硬编码浅色或深色背景。
- 细边界使用 `outlineVariant` 或 `context.appColors.hairline`。边框保持低对比，仅在需要分组、描边或聚焦时增强。
- 阴影只用于表达浮层或悬浮层级。普通卡片不需要同时叠加高对比边框和明显阴影。
- 弹窗、菜单和面板使用主题提供的 overlay surface。移动端可使用 `CustomBottomSheet`；桌面端不要使用底部抽屉，改用对话框或合适的窗口内交互。

## Typography

优先使用 `AppTypography` 语义样式，并从当前主题继承颜色。只有语义角色不匹配时才局部覆盖颜色或字重。

| 用途 | 建议样式 | 说明 |
| --- | --- | --- |
| 页面主标题 | `AppTypography.pageTitle` → `titleLarge` | 每个页面保持一个主要标题层级 |
| 区块标题 | `AppTypography.sectionTitle` → `titleMedium` | 用于分组标题或卡片标题 |
| 设置项主标签 | `AppTypography.rowTitle` → `titleSmall` | 与同一列表内标签一致 |
| 正文、消息内容 | `AppTypography.body` → `bodyMedium` | 可读性优先，允许自然换行 |
| 次要说明 | `AppTypography.supporting` → `bodySmall` | 颜色使用 `onSurfaceVariant`，避免过淡 |
| 标签、元信息 | `AppTypography.label` / `caption` | 短、可扫读，不承担长篇说明 |

- 字重使用 `AppFontWeights`，由其处理 Android 平台字重映射。常规正文以 regular 为主，重要标签用 medium，标题按需 semibold。
- 不靠连续加粗建立层级。字号、位置、留白和颜色应共同表达优先级。
- 保留主题的字体回退和动态文字缩放。避免固定行数截断重要信息，避免通过缩小字号塞入内容。
- 辅助信息需要可读且有足够对比。禁用状态、时间戳等次要内容可以降低强调，但不能降低到难以辨认。

## 色彩与状态

- 主要操作和当前选中状态使用 `ColorScheme.primary` 及其容器色。背景和正文跟随 `ColorScheme`，不要假设主题永远是蓝色或固定明暗。
- 成功、警告、搜索高亮和图表序列使用 `AppSemanticColors`。错误使用 `ColorScheme.error` 语义。
- 强调色用于关键操作、选择、状态和少量数据重点。避免给普通装饰、每个图标和整段正文同时上色。
- 色块内文字使用匹配的 `on*` 颜色，例如 `onPrimaryContainer`。不要只靠颜色区分状态，也用图标、文字或形状补充语义。
- 交互状态包括默认、悬停、按下、聚焦、禁用和加载。优先采用共享控件的反馈，避免页面私自叠加多种反馈效果。

## 图标与标签

- 使用 `lucide_icons_flutter`，通过 `lib/icons/lucide_adapter.dart` 的 `Lucide` 适配器引用。不要在新代码中使用 `Icons.*` Material 图标。
- 图标表达稳定、易懂的动作或对象。动作按钮应有 tooltip 或语义标签；纯装饰图标应从辅助技术语义树中排除。
- 常见图标尺寸为 16–20 dp，主要工具栏图标可按共享组件的设计稍大。保持同一组图标的尺寸和视觉重量一致。
- 标签只用于帮助快速识别类别、状态或范围。标签文案简短，使用语义色或低强调表面，不要把每行都做成彩色徽章。
- 若图标含义不明确，配文字标签，不要让用户猜测。破坏性动作使用清楚的文字和错误色，不依靠垃圾桶图标单独传达。

## 共享组件要求

新增页面或控件前，先检查 `lib/shared/widgets/`、`lib/shared/dialogs/` 和 `lib/theme/` 是否已有适合的实现。已有控件不能满足时，再扩展其通用能力或新增可复用组件。

| 场景 | 优先组件 |
| --- | --- |
| 设置页分组卡片 | `SectionCard` |
| 设置导航项、说明和开关行 | `IosNavRow`、`IosSwitchRow`、`lib/shared/widgets/ios_settings_rows.dart` |
| 设置文本输入 | `IosFormTextField` |
| iOS 风格图标操作及按压反馈 | `IosIconButton` / `IosCardPress`，位于 `ios_tactile.dart` |
| 移动端底部面板 | `showCustomBottomSheet` / `CustomBottomSheet` |
| 选项与分段切换 | `OptionSheet`、`SegmentedTabs` 或 `SlidingSegmentedTabs` |
| 提示和操作反馈 | `snackbar.dart` 中的应用级 snackbar API |
| 用户或助手头像 | `AvatarImage`、`ConfigurableAvatar` |

可复用组件应满足以下要求：

1. **职责单一**：只解决一种明确的界面任务，不把业务流程、数据请求和通用展示混成一个组件。
2. **主题完整**：颜色从主题和语义 token 取得，正确支持浅色、深色和动态主题。
3. **状态明确**：参数能表达禁用、加载、选中和错误等确实需要的状态。状态反馈一致且可访问。
4. **尺寸稳定**：内部间隔、最小触控区和文字样式采用 token 或共享约定。允许长文案和系统文字缩放。
5. **平台适配**：桌面与移动交互不同的页面，分拆对应布局并通过 `ResponsiveHelper` 选择。简单且行为一致的控件可以共享。
6. **可测试**：外部通过清晰参数控制行为，重要操作具备语义标签，避免测试依赖内部实现细节。
7. **不过度抽象**：只有在多个位置确实共享结构或行为时才抽象。一次性 UI 保持局部简单。

## 页面结构和交互

- 页面应具备明确标题、主要内容区和主要动作。次要动作放入自然可发现的位置，不与主要动作抢占视觉焦点。
- 新页面通常提供移动端与桌面端布局，使用 `ResponsiveHelper` 判定。桌面端优先考虑窗口宽度、鼠标悬停、焦点导航和键盘快捷键。
- 列表采用稳定的信息顺序，主标签优先，次要说明、状态和操作逐级弱化。避免将时间、图标或标签挤压主要内容。
- 输入框提供可见标签或可靠的语义标签。提示文字不能代替字段标签。提交、清除和错误反馈应清楚。
- 异步操作提供加载、成功、空状态和失败状态。空状态应解释可执行的下一步，失败状态保留重试或恢复路径。
- 动画服务于状态变化和空间关系。遵循 `MediaQuery.disableAnimationsOf(context)`，避免持续或无意义的动效。

## 验收清单

- 是否优先复用了主题 token 与共享控件？
- 同类圆角、间隔、图标尺寸和文字层级是否一致？
- 主要内容与主要操作是否一眼可辨？强调色是否确有语义？
- 浅色、深色、动态颜色、长文案和系统文字缩放是否可用？
- 键盘、触控、焦点、tooltip、语义标签和最小点击区域是否完整？
- 移动端与桌面端的布局和交互是否都经过考虑？
- 空、加载、错误、禁用和成功等相关状态是否完整且可恢复？

## 实现参考

- 主题 token：`lib/theme/design_tokens.dart`
- 语义文字角色：`AppTypography`（定义于 `lib/theme/design_tokens.dart`，基于当前 Material 3 主题）
- 语义色与表面层：`lib/theme/app_semantic_colors.dart`、`lib/theme/surface_ladder.dart`
- 字重和平台字体回退：`lib/theme/app_font_weights.dart`、`lib/theme/theme_factory.dart`
- 聊天气泡样式：`lib/theme/chat_bubble_style.dart`
- 共享控件：`lib/shared/widgets/`
- 图标适配器：`lib/icons/lucide_adapter.dart`
- 产品原则：`PRODUCT.md`
