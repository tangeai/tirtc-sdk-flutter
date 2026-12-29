# TiRTC Flutter Example

This app consumes `tirtc_flutter` as one package. The package supplies the same-version TiRTC native files for Android, iOS, macOS, and OHOS; the app does not add a separate TiRTC Maven, Pod, or OHPM dependency.

这个 Example 展示 RTC 下行播放和 Ti Cloud Storage 云录像回放的完整公开调用路径。页面按可用宽度响应：小于 600 px 使用 compact 操作台，600 px 起使用 wide 操作台，配置页从 840 px 起采用双栏。Android 使用 Material 3 呈现；iOS 和 macOS 保留相同任务与状态语义，并采用 Apple 平台的触控尺寸和临时面板习惯。

播放页把媒体画面作为主内容。RTC 与云录像在 compact 和 wide 布局都直接显示当前视频目标、截图和开始／结束录屏，录屏中状态会持续显示。RTC 截图成功或停止录屏后会直接保存到系统相册；保存失败时保留临时文件，并显示“更多媒体操作”用于重试。云录像操作台把时间、seek、播放、音量、倍速和媒体操作收在同一底部 surface。一路视频铺满，两路在 compact 纵排、wide 横排，三路使用一大两小布局；点击一路可选为主画面，再次点击可最大化或恢复。指标默认显示单行摘要，展开后显示明细。

配置页按连接、媒体和鉴权分组。扫码页优先保留取景框，格式帮助默认折叠。命令面板在 compact 使用可滚动 bottom sheet，在 wide 使用 dialog；返回、下滑或 Escape 会关闭临时面板。录像日历用日期和状态点表达可用性，完整状态保留在无障碍语义中。

## 界面动作与公开能力

| 界面动作 | 现有 public API / 能力 | 前置条件 | 成功或失败反馈 |
| --- | --- | --- | --- |
| 开始播放 / 停止播放 | `TiRtcConn.connect` / `disconnect`，`TiRtcAudioOutput.attach` / `detach`，`TiRtcVideoOutput.attach` / `detach` | 有效 app ID、remote ID、Token，至少配置一路媒体 | 画面或音频状态、连接/播放错误、停止后的空闲状态 |
| 静音 / 恢复声音 | `TiRtcAudioOutput.setVolume` | RTC 已连接且音频输出可用 | 按钮选中语义；失败显示错误提示 |
| 启动 / 停止麦克风 | `TiRtcAudioInput.setOptions`、`attach`、`start` / `stop`、`detach` | RTC 已连接且系统允许麦克风 | 按钮 busy/on 状态；权限或 SDK 错误显示提示 |
| 发送命令 | `TiRtcConn.sendCommand({commandId, data})` | RTC 已连接，命令 ID 与内容合法 | 面板显示发送/接收记录和结果码；输入错误贴近字段 |
| 开始 / 停止本地保存 | `TiRtcConn.startRecording`、`TiRtcRecordingTask.stop`、`TiRtcRecordingFile.moveToGallery` | 正在播放且已选择视频流 | 菜单文字显示录制状态；停止后自动保存到系统相册，失败时保留临时文件供重试 |
| 截图 | `TiRtcVideoOutput.takeSnapshot`、snapshot file `moveToGallery` | 正在播放且已选择视频流 | 成功后自动保存到系统相册，失败时保留临时文件供重试 |
| 重试保存到系统相册 | `TiRtcRecordingFile.moveToGallery` / snapshot file `moveToGallery` | 最近一次录像或截图自动保存失败 | 显示保存成功或失败原因 |
| 上传日志 | `TiRtcLogging.upload` | Runtime 已初始化且网络可用 | dialog 显示 log ID 或错误 |
| 查询录像日期 / 录像段 | `TiCloudStorage.listRecordingDays`、`listRecordings` | Cloud 初始化成功且 Token 有效 | 日历、loading、空态、错误与重试 |
| 播放云录像 | `TiCloudStorage.createReplay`、`TiCloudStorageAudioOutput.attach`、`TiCloudStorageVideoOutput.attach`、`TiCloudStorageReplay.play` | 已选择录像段和至少一路媒体 | 时间、缓冲/播放/完成状态或错误 |
| 暂停 / 继续 | `TiCloudStorageReplay.pause` / `resume` | 云录像正在播放 | 主按钮文字和状态同步；失败显示错误 |
| seek | `TiCloudStorageReplay.seek` | 云录像正在播放 | 时间位置更新；失败显示错误 |
| 选择倍速 | `TiCloudStorageReplay.setSpeed` | 云录像正在播放 | 选择器显示当前倍速；失败显示错误 |
| 云录像静音 / 恢复 | `TiCloudStorageAudioOutput.setVolume` | 1× 播放且音频输出可用 | 按钮选中语义；失败显示错误 |
| 云录像录屏 / 截图 | `TiCloudStorageReplay.startRecording`、`TiCloudStorageRecordingTask.stop`、`TiCloudStorageVideoOutput.takeSnapshot` | 正在播放且已选择视频通道 | 进行中状态、相册保存结果或错误 |
| 下载录像段 | `TiCloudStorage.exportRecording`、`TiCloudStorageExportTask.stop` | 已选择录像段和视频通道 | 进度、完成后相册保存结果、gap 或错误 |


## 本地源码态构建说明（Android）

公开发布的 `tirtc_flutter` 包已内置同版本离线 `android/maven/` 产物，外部用户无需额外配置私有 Maven 源。若直接在本仓库源码态构建 Android Example：

- **原生 AAR 依赖解析**：通过 `TIRTC_FLUTTER_ANDROID_LOCAL_MAVEN`（Gradle 属性、环境变量或 `android/local.properties` 中的 `tirtc.flutter.android.localMaven`）指向本地构建的 Android Maven 目录，或通过可选只读镜像环境变量/Gradle 属性 `TIRTC_MAVEN_REPO_URL`（按需附带 `TIRTC_MAVEN_USERNAME` / `TIRTC_MAVEN_PASSWORD`）注入自定义 Maven 仓库。
- **签名配置**：默认回退标准 Android `debug` 签名，可直接执行 `flutter build apk --debug` / `--release`。如需自定义发布签名，请通过 `TIRTC_FLUTTER_ANDROID_RELEASE_{STORE_FILE,STORE_PASSWORD,KEY_ALIAS,KEY_PASSWORD}` 或未入库的 `android/local.signing.properties` 提供。

验证入口与覆盖范围以 `flutter/tirtc_flutter/example/tool/` 自动化测试与 `flutter-test` Skill 为准。
