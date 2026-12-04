# 计划表

一个极简的个人计划管理 App，三页：

- **短期事项** —— 这几天要做、怕忘的事。手动排序，序号就是顺序。
- **DDL** —— 有截止时间的事。日期精确到天，时刻可选；按时间自动排序。
- **长期计划** —— 有灵感但暂时没空做的事，先记下来。

纯本机存储，不需要账号。Android / iOS / Web 共用一套 Flutter 代码。

![界面（DDL 页）](docs/screenshot-ddl.jpg)

## 状态

开发中：三页的增删改、完成、颜色、拖拽排序、多选删除、转 DDL 已可用；接下来是打磨与真机验证。

## 环境

- Flutter 3.47.1（Dart 3.13）
- 依赖：`flutter_riverpod`、`sembast`、`intl`、`uuid`

## 开发

```bash
flutter pub get
flutter run -d chrome                    # 浏览器调试
flutter run -d web-server --web-port 5173
flutter test
flutter build apk --debug
```

iOS 需要 macOS 与 Xcode；在 Windows 上通过 GitHub Actions 的 macOS runner 出包。

## 结构

```
lib/
├─ main.dart
├─ app.dart
├─ theme/     配色与主题
├─ models/    数据模型与排序 / 状态规则
├─ data/      本地存储
├─ state/     状态管理
├─ pages/     三个页面
├─ widgets/   卡片、编辑弹层、空态
└─ utils/
```

规格与设计文档在项目仓库外的 `笔记/design/`。

## 许可

MIT，见 [LICENSE](LICENSE)。
