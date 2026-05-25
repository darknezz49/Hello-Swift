# Hello Swift - 我的归物本

一个使用 SwiftUI 和 SwiftData 开发的 iOS 物品记录应用，用来记录已购入物品、购买日期和价格，并自动计算资产总额、陪伴天数、日均成本与统计图表。

## 功能特性

- 物品记录：添加物品名称、购入价格和购买日期。
- 本地存储：使用 SwiftData 持久化保存数据。
- 首页概览：展示当前总资产、整体日均成本和物品列表。
- 排序方式：支持按最新添加、价格升序、价格降序、陪伴时长排序。
- 编辑与删除：长按物品卡片可以修改或删除记录。
- 统计页面：通过底部 Tab 切换到统计页。
- 月消费趋势：按 `yyyy-MM` 汇总每月消费金额和物品数量。
- 价格占比：展示物品价格占比，超过 8 件时自动合并为“其他”。
- 日均成本排行：按 `价格 / 已陪伴天数` 计算并展示高成本物品。
- CSV 导入导出：支持使用系统文件选择器导入和导出数据。

## 技术栈

- Swift
- SwiftUI
- SwiftData
- Swift Charts
- FileDocument / fileImporter / fileExporter

## 数据模型

核心模型是 `GuiWuItem`：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | `String` | 物品唯一标识 |
| `name` | `String` | 物品名称 |
| `price` | `Double` | 购入价格 |
| `date` | `Date` | 购买日期 |
| `createdAt` | `Date` | 添加时间，用于默认排序 |

默认排序逻辑为 `createdAt` 倒序，也就是最新添加的物品排在最前面。编辑物品不会改变原有添加时间。

## CSV 格式

导出的 CSV 使用 UTF-8 编码，无 BOM，表头如下：

```csv
名称,价格(元),购买日期,添加时间
"物品名称",100.0,2025-05-15,2025-05-15 21:30:00
```

字段说明：

- 名称：使用双引号包裹，并对内部双引号做转义。
- 价格：数字格式。
- 购买日期：`yyyy-MM-dd`。
- 添加时间：`yyyy-MM-dd HH:mm:ss`，使用系统默认时区。
- 导入时会校验表头，跳过不符合格式的数据行，并为导入记录生成新的 UUID。

## 项目结构

```text
HelloSwift/
├── HelloSwiftApp.swift      # App 入口，配置 SwiftData 容器
├── ContentView.swift        # 底部 Tab 和导航入口
├── GuiWuItem.swift          # SwiftData 数据模型
├── HomeScreen.swift         # 首页列表、资产概览、排序、删除
├── AddEditScreen.swift      # 添加和编辑物品页面
├── SortType.swift           # 排序方式枚举
├── StatScreen.swift         # 统计页入口、导入导出
├── StatCalculations.swift   # 统计计算逻辑
├── StatTrendTab.swift       # 月消费趋势图表
├── StatPieTab.swift         # 价格占比饼图
└── GuiWuCSV.swift           # CSV 导入导出解析
```

## 运行方式

1. 使用 Xcode 打开 `HelloSwift.xcodeproj`。
2. 选择 iPhone 模拟器或真机。
3. 点击 Run 运行应用。

如果使用真机运行，请在 Xcode 的 Signing & Capabilities 中配置自己的开发者团队。

## 适用场景

这个应用适合记录长期使用的个人物品，例如数码产品、家具、工具、衣物等。通过“已陪伴天数”和“日均成本”，可以更直观地观察每件物品的实际使用价值。
