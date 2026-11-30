# Highfits · Flutter 健身训练 App

根据 Pixso 的「Highfits - Fitness Mobile App UI Kit」开发的 Android Flutter 应用。项目覆盖设计区的 **31 个界面与状态**，浅色、深色各一套，共 **62 个画板**。从引导进入账号流程，在发现页浏览训练并启动计时，也可查看活动统计、编辑个人资料和设定训练目标。

## 主要界面

下列图片由 Flutter 应用在 Android 11 模拟器上运行时截取。点击图片查看原尺寸。

| 首页 · 浅色 | 发现 · 浅色 | 训练 · 深色 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/light/home-1.png"><img src="docs/screenshots/light/home-1.png" width="225" alt="浅色首页"></a> | <a href="docs/screenshots/light/discover.png"><img src="docs/screenshots/light/discover.png" width="225" alt="浅色发现页"></a> | <a href="docs/screenshots/dark/training.png"><img src="docs/screenshots/dark/training.png" width="225" alt="深色训练页"></a> |
| **统计 · 深色** | **设置目标 · 浅色** | **个人资料 · 深色** |
| <a href="docs/screenshots/dark/statistics-2.png"><img src="docs/screenshots/dark/statistics-2.png" width="225" alt="深色统计页"></a> | <a href="docs/screenshots/light/goal-1.png"><img src="docs/screenshots/light/goal-1.png" width="225" alt="浅色目标设定页"></a> | <a href="docs/screenshots/dark/profile.png"><img src="docs/screenshots/dark/profile.png" width="225" alt="深色个人资料页"></a> |

[全部截图与 Pixso 节点索引](docs/SCREENS.md) · [项目结构与架构](docs/ARCHITECTURE.md)

## 可以体验的流程

| 模块 | 本地交互 |
| --- | --- |
| 引导与账号 | 跳过引导、注册、示例登录、密码显示、四位验证码及重置流程 |
| 首页与发现 | 四种首页布局、横滑训练卡片、训练详情和动作列表 |
| 训练与统计 | 动作切换、计时暂停与继续、三种统计布局和周期选择 |
| 个人与目标 | 编辑个人资料、切换主题、退出确认、五步目标设定 |

登录可用 `demo@example.com` 与任意至少 6 个字符的示例密码。恢复密码时使用演示验证码 `4182`。个人资料、主题和目标保存在设备上，训练计时在当前会话运行。账号系统、邮件、短信、第三方登录、训练视频、统计与系统提醒均为本地演示。

在个人资料页点 **Dark Mode** 切换主题。点当前已选中的首页图标可选择首页布局。在统计页点 **⋯** 可打开统计布局菜单。

## 运行与验证

使用本机 Flutter 3.47.7、Dart 3.13.5 和现有 Android 11 x64 模拟器。

```powershell
flutter pub get
flutter devices
flutter run -d 127.0.0.1:5555
flutter analyze
flutter test --concurrency=1
```

如设备序列号不同，用 `flutter devices` 显示的模拟器序列号替换运行命令。批量截图使用独立调试入口，临时设定 375 × 812 逻辑尺寸，输出 750 × 1624 PNG，并恢复模拟器原有的分辨率和密度。

```powershell
flutter build apk --debug --target-platform android-x64 -t tool/capture_app.dart
python tool/capture.py --device 127.0.0.1:5555
```

截图展示方式参考 [StreameroStreaming README](https://github.com/282207134/StreameroStreaming/blob/main/README.md)。
