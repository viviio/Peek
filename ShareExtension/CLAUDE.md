# ShareExtension/

> L2 | 父级: /CLAUDE.md

成员清单

ShareViewController.swift: 接收快捷指令交来的截图。文件、数据和 UIImage 都读，读不到才显示完成。截图直接进入框选。
OverlayView.swift: 截图铺满画面，控件悬浮，四角拖动选区。译文不留在盖层里。
Info.plist: 共享扩展，只接受一张图片，要求全屏呈现。快捷指令靠它把截图盖上来。
Share.entitlements: App Group group.app.peek.ah5zy98m4g。

[PROTOCOL]: 变更时更新此头部，然后检查 CLAUDE.md
