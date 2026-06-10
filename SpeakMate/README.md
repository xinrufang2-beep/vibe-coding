# SpeakMate iOS Prototype

这是“开口英语”的 iOS SwiftUI 原型工程，适合用 Xcode 安装到自己的 iPhone 上测试。

## 打开工程

双击打开：

```text
SpeakMate.xcodeproj
```

## 安装到 iPhone

1. 用 USB 连接 iPhone，并在手机上选择信任这台 Mac。
2. 在 Xcode 顶部设备选择器里选择你的 iPhone。
3. 点击左侧项目 `SpeakMate`，进入 target `SpeakMate`。
4. 打开 `Signing & Capabilities`。
5. 勾选 `Automatically manage signing`。
6. 在 `Team` 里选择你的 Apple ID。
7. 如果 Bundle Identifier 冲突，把它改成类似：

```text
com.yourname.SpeakMate
```

8. 点击 Xcode 左上角运行按钮。

## 当前功能

- 首页：点击麦克风进入聊天。
- 角色选择：Friend、Travel Buddy、English Coach。
- API 设置：在首页右上角钥匙按钮中填写 OpenAI API Key。
- 语音识别：聊天页点击麦克风开始听写，再点一次停止。
- AI 对话：识别出文字后再次点击按钮发送给 OpenAI。
- 聊天页：自然一问一答和轻提示纠错。
- 中文救援：不会表达时给一句自然英文。
- 今日复习：记录卡住的表达和更自然说法。

## 使用真实 AI

1. 打开 App 首页。
2. 点击右上角钥匙按钮。
3. 填入你的 OpenAI API Key。
4. 默认模型是 `gpt-4.1-mini`，可以在设置页修改。
5. 返回首页，进入聊天页。
6. 点击 `Tap to speak` 开始说话。
7. 再点一次停止识别。
8. 确认识别文字出现后，点击 `Send` 发送。

> 这是个人测试版，API Key 会保存在你的 iPhone 本机。正式发布版本应该改成由你自己的后端调用 OpenAI，不要把 secret key 放在客户端 App 里。

## 下一步

- 接入文字转语音。
- 本地保存复习记录。
- 把 API Key 从客户端迁移到后端。
