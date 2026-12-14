# 截图成事 · 第十三周工程

版本 0.12.8，构建号 1208。使用 DevEco Studio 打开本目录，应用入口位于 `entry` 模块。

本周合并正式校园连接和本机演示，更新头像显示、系统权限设置入口和本机数据管理。项目进展与验收范围见 [第十三周进展](docs/W13_PROGRESS.txt)，隐私政策网页见 [隐私政策](docs/privacy-policy.html)。

## 构建与回归

在 Windows PowerShell 中运行，将示例路径替换成 DevEco Studio 安装目录。

```powershell
./scripts	est.ps1 -DevEcoHome 'C:/Path/To/DevEco Studio'
./scriptsuild.ps1 -DevEcoHome 'C:/Path/To/DevEco Studio'
./scriptsuild-app-release.ps1 -DevEcoHome 'C:/Path/To/DevEco Studio'
```

工程内含 OCR 模型、本地依赖源码、构建脚本和测试。构建与设备验证范围见 `VERIFICATION.json`。
