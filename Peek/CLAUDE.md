# Peek/

> L2 | 父级: /CLAUDE.md

成员清单

App/PeekApp.swift: 应用入口与导航栈，接收分享链接并写入历史。
App/AppRouter.swift: 记录库与画布的路径。
App/OpenPeekIntent.swift: 打开 PEEK，以及在后台把译文展开到灵动岛的「展示译文」。
Engines/Action/InboundImage.swift: 侧键截图的暂存。主 App 回到前台后打开框选。
Engines/Action/IslandCenter.swift: 把译文写进灵动岛，并用提示把岛展开。
Engines/Action/SideButtonShortcut.swift: 把已签名的「PEEK 侧键」指令交给快捷指令添加。
Resources/PEEKSideButton.shortcut: 截屏后把图交给盖层，再展示译文。
Design/PeekStyle.swift: 选区色与语言显示名。岛上的目标语言用短名。
Engines/Capture/ImageFileStore.swift: 本机图片与缩略图，长边 2048。
Engines/Capture/ImportInbox.swift: 从 App Group 取走分享图片。
Engines/Selection/SelectionGeometry.swift: 选区在视图、图片和 0 到 1 矩形之间的换算。四角拖动同时改相邻两边。
Engines/OCR/OCREngine.swift: RecognizeTextRequest 准确模式，按阅读顺序拼接文字。
Engines/AI/LanguageRouter.swift: 中文译英文，其他语言译简体中文。
Engines/AI/Understanding.swift: 理解请求与错误。Phase 1 任务只有翻译。
Engines/AI/OnDeviceTranslationProvider.swift: highFidelity 本机翻译。语言包未安装时走系统下载。
Engines/Library/PeekRecord.swift: 一条视觉理解记录。图片文件名与文字分开存放。
Engines/Library/PendingImporter.swift: 打开主 App 时收进盖层里完成的识别，不跳转。
Features/Home/HomeView.swift: 相册、相机、剪贴板与最近记录。
Features/Capture/CaptureModel.swift: 框选之后的识别和翻译顺序。
Features/Capture/ImageCanvas.swift: 单指框选，四角拖动。截图路径铺满屏幕。
Features/Capture/CaptureView.swift: 画布与结果同一页。
Features/Result/ResultPanel.swift: 翻译结果模板。
Features/Library/LibraryView.swift: 字面搜索、收藏、删除。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
