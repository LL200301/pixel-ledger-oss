# 像素账本 · Pixel Ledger

一款用 Flutter 编写的 Android 本地账本。记录售卖时填写成本和售价，囤货时只记进货成本。两类记录分开统计，方便看清已实现的收益和库存投入。

[下载官方 APK](https://github.com/LL200301/pixel-ledger-updates/releases/latest) · [版本记录](CHANGELOG.md) · [GPL-3.0-only](LICENSE)

支持六套像素主题、自定义分类、收益趋势图、CSV 导出和 JSON 备份恢复。首次启动会生成几条示例记录。

## 本地运行

使用 Flutter 3.27.4、JDK 17、Android SDK 和 Python 3。将 Flutter 加入 PATH，启动一个 Android 模拟器，在仓库根目录执行以下命令。

```sh
python scripts/setup_android.py
flutter pub get
flutter test
flutter run
```

如果系统使用 `python3`，请替换第一行的 `python`。脚本会生成 Android 工程并配置权限、原生安装逻辑和默认图标。自定义图标时先安装 Pillow，再将自己的 PNG 放到 `assets/app_icon.png` 并重新运行脚本。

建议使用模拟器测试。自编译版与官方版默认包名相同、签名不同。请先备份账本，避免为安装测试版而卸载有数据的正式版。

## 从哪里开始修改

| 目标 | 文件 |
| --- | --- |
| 修改利润算法、统计和导出 | [ledger_models.dart](lib/models/ledger_models.dart) |
| 修改数据库和示例账目 | [database_service.dart](lib/services/database_service.dart) |
| 添加记账字段或调整首页 | [pixel_sheets.dart](lib/widgets/pixel_sheets.dart) · [home_screen.dart](lib/screens/home_screen.dart) |
| 调整主题和趋势图 | [pixel_theme.dart](lib/theme/pixel_theme.dart) · [pixel_trend_chart.dart](lib/widgets/pixel_trend_chart.dart) |

欢迎 Fork 后自行修改，也欢迎提交 Pull Request。涉及账目结构变更时，请在 `test/` 补充旧数据迁移和备份恢复测试。

## 数据与更新

账目存放在设备的 SQLite 数据库中。应用不含使用统计。自动和手动检查更新会连接 GitHub 获取版本清单，下载更新时会请求 APK。更新请求不包含账目。CSV 和 JSON 导出文件为明文，提交问题时请使用虚构数据。

本仓库提供 v1.1.0 的应用源码和独立构建脚本。官方签名密钥与图标未随仓库分发。自行发布时请使用自己的图标和签名，并调整 [更新地址](lib/services/app_update.dart)、应用标识及 [清单生成脚本](scripts/generate_update_json.py)，避免用户将修改版误认为官方版本。

## 许可

Copyright © 2026 LL200301

本项目原创代码按 [GNU GPL 第 3 版](LICENSE)（仅此版本，`GPL-3.0-only`）授权，不提供担保。你可以使用、修改和再分发。分发修改版时请保留版权和许可声明，注明修改及日期，并按 GPL 第 3 版向接收者提供相应源码。第三方依赖遵循各自的许可证。
