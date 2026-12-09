# SwiftgramNoUpdate

去掉 Swiftgram 聊天列表顶部的「更新 Swiftgram / App Store 中的新版本！」提示卡片。

- 包名：com.tsangbaby.swifgramnoupdate
- 作者 / 维护者：Tsangbaby
- 目标：Swiftgram（app.swiftgram.ios），基于 12.2.3 分析
- 环境：Dopamine-RootHide（roothide 包）

## 原理

这张卡片是服务器下发的自定义待办建议（help.promoData 的 custom_pending_suggestion），
TelegramCore 存进 `ServerSuggestionInfo.items`，聊天列表据此显示 `ChatListNotice.link`。
插件在 `ServerSuggestionInfo.init(from:)` 解码后把 `items` 换成空数组，卡片就不会再出现。
设置密码、生日等其他系统提示不受影响。

符号和字段偏移都在运行时通过 dlsym 读取，不写死地址。

## 构建

推送后由 GitHub Actions（macos-latest + roothide Theos）自动构建，deb 在 Actions 产物里。
