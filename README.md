# SwiftgramNoUpdate

去掉 Swiftgram 聊天列表顶部的「更新 Swiftgram / App Store 中的新版本！」提示卡片。

- 包名：com.tsangbaby.swifgramnoupdate
- 作者 / 维护者：Tsangbaby
- 目标：Swiftgram（app.swiftgram.ios），基于 12.2.3 分析
- 环境：Dopamine-RootHide（roothide 包）

## 原理

这张卡片是 Swiftgram 自己的公告（不是 Telegram 服务器的提示）：Swiftgram 把公告以 JSON 字符串存在
AppConfiguration（sgWebSettings / sgGHSettings 的 announcementsData），聊天列表用 JSONSerialization 解析，
把第一条 `"type": "SG_URL"` 的公告显示成 `ChatListNotice.sgUrl`。
插件 hook `+[NSJSONSerialization JSONObjectWithData:options:error:]`，从解析结果里去掉所有 `SG_URL` 公告，
其他 JSON 原样返回，设置密码、生日等系统提示不受影响。

## 构建

推送后由 GitHub Actions（macos-latest + roothide Theos）自动构建，deb 在 Actions 产物里。
