# PEEK

iPhone 上的视觉信息入口。把一张图交给它，框选区域，在本机完成文字识别和翻译。

需要 Xcode 27 与 iOS 27。部署目标是 iOS 27.0。

## 运行

```bash
xcodegen generate
xcodebuild -scheme Peek -destination 'platform=iOS Simulator,name=iPhone 17' test
```

用 Xcode 打开 `Peek.xcodeproj`。签名选择你的 Team。模拟器没有相机时，用相册或剪贴板导入。

## 这条路径是通的

相册、相机、剪贴板进入 PEEK。在其他 App 里分享图片并选择 PEEK 时，框选界面盖在原来的 App 上，不切换进 PEEK。单指拖出矩形，双指缩放。松手后识别选区。点「整张图片」识别全图。结果给出原文和译文，可以复制。下次打开 PEEK，这次结果出现在历史里。

识别使用 Vision 的 `RecognizeTextRequest`。翻译使用系统 Translation，策略是 `highFidelity`。语言包未下载时，系统弹出下载界面。图片存在本机 Application Support，不上传。

## 还没有做

意图判断、解释、总结、识别物体、追问、标签、语义搜索、控制中心、操作按钮、灵动岛和屏幕广播。见 `ROADMAP.md`。
