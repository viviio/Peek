# PEEK - 视觉信息入口

SwiftUI + Vision + Translation + SwiftData + App Intents

<directory>
Peek/ - 主 App（Features: Home Capture Result Library；Engines: Capture Selection OCR AI Library）
Shared/ - App Group 路径与导入链接
ShareExtension/ - 盖在当前 App 上的框选层
PeekIsland/ - 灵动岛与锁屏上的一句结果
PeekTests/ - 选区几何与语言路由测试
</directory>

<config>
project.yml - XcodeGen 工程描述，部署目标 iOS 27.0
Peek/Info.plist - peek URL Scheme
Peek/Peek.entitlements - App Group group.app.peek.ah5zy98m4g
ShareExtension/Info.plist - 图片共享扩展，全屏盖在当前 App 上
ShareExtension/Share.entitlements - 与主 App 相同的 App Group
</config>

法则: 部署目标 iOS 27.0。识别用 Vision RecognizeTextRequest。翻译用 TranslationSession highFidelity。图片留在本机。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
