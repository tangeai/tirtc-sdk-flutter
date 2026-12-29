## 2.6.8

- TiRTC SDK 2.6.8 for Android, Apple (iOS/macOS), and Flutter. Offloads connection teardown and media resource reclamation to an asynchronous reaper with callback generation gating to eliminate main-thread stalls on disconnect/dispose and prevent late-callback races; decouples Flutter multi-platform video texture binding lifecycle to fix 6026 video-output-in-use errors during rapid switching; synchronizes core fixes across Apple and Flutter native runtimes (TLS keep-alive socket probing, cloud storage replay segment pre-roll, <=1x/EOS video frame preservation, progress clock alignment, export leading keyframe retention, video decoder EOS drain, Android low-latency decoder selection, wake-to-first-frame convergence, and specific public error codes); adds TiRtcConn.getUplinkMetricsSnapshot in Flutter; and aligns Apache-2.0 license metadata.

## 2.6.2
2026-11-01

### 安装与原生依赖

- [变更] Android、iOS、macOS 和 OHOS 同批原生 SDK 统一为 `2.6.2`，通过固定 Git Tag 安装自包含插件，无需另行下载 TiRTC 原生 SDK。

### 云录像播放

- [修复] 播放中的暂停、恢复和切速不再因正常媒体投递而被错误拒绝。
- [修复] 快放时慢视频消费不再阻断音频和播放进度，恢复视频消费后仍保留片段尾部。

### 视频输出与 OHOS 音频

- [修复] 视频显示目标暂不可用且缓冲队列已满时，正确释放无法重新入队的帧，避免资源泄漏。
- [修复] OHOS 显示缓冲暂时不足时等待恢复，避免将临时缓冲压力误判为视频输出终止。
- [修复] OHOS 音频输入停止但保留绑定时，可以在相同采集模式下重新设置参数。
- [优化] OHOS PCM 回调轮询间隔与 10ms 音频块周期对齐，缓解桥接层供给不足。

### 日志与问题定位

- [优化] 上传日志保留脱敏后的 Nano 诊断正文和冷启动信息，长正文按顺序分段记录。
- [优化] 初始化与回放日志区分失败阶段、复用、控制结果及停止结果，并关联具体回放实例、输出通道和原始错误。

### 本地音频采集

- [修复] 修复 Android 更换 PCM 回调或停止机器人变声采集时可能卡住的问题；iOS 和 macOS 同步完善停止与再次启动的回调衔接。

## 2.6.0-alpha.18
2026-10-25

### 原生依赖交付

- [变更] Android、iOS、macOS 和 OHOS 同批原生 SDK 版本更新为 `2.6.0-alpha.18`。

## 2.6.0-alpha.17
2026-10-24

### 安装与原生依赖

- [变更] 新版本从 `tangeai/tirtc-sdk-flutter` 的固定 Git Tag 安装，插件直接携带 Android、iOS、macOS 和 OHOS 同批 `2.6.0-alpha.17` 原生制品，无需另行下载 TiRTC 原生 SDK。
- [变更] 上层插件若依赖本 Git 插件，不能直接按原样发布到 pub.dev；普通应用可以使用。

## 2.6.0-alpha.13
2026-10-24

### 原生依赖交付

- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.13`。

## 2.6.0-alpha.12
2026-10-24

### 原生依赖交付

- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.12`。

## 2.6.0-alpha.11
2026-10-23

### 原生依赖交付

- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.11`。

## 2.6.0-alpha.10
2026-10-23

### 原生依赖交付

- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.10`。

## 2.6.0-alpha.9
2026-10-23

### 原生依赖交付

- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.9`。

## 2.6.0-alpha.8
2026-10-23

### 实时音频输入

- [新增] 音频输入支持替换 SDK 麦克风采集或完全由应用提交 S16LE mono PCM，并以有界缓冲和明确的暂满错误提供背压。
- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.8`。

## 2.6.0-alpha.7
2026-10-23

### 原生依赖交付

- [修复] Android 异版负例现在读取 Gradle 的严格依赖报告，以准确的包内版本和冲突坐标 `FAILED` 判定解析拒绝，不再把报告任务成功误判为依赖可用。
- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.7`。

## 2.6.0-alpha.6
2026-10-23

### 原生依赖交付

- [修复] Android consumer 通过项目级独占仓库解析包内 Maven，并在解析前核对包内 AAR 摘要，兼容当前 Gradle settings 生命周期。
- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.6`。

## 2.6.0-alpha.5
2026-10-23

### 原生依赖交付

- [修复] 发布归档前会在包边界内物化 Apple framework 链接，使 `native-manifest.json` 与 pub 最终归档保持一致。
- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.5`。

## 2.6.0-alpha.4
2026-10-23

### 原生依赖交付

- [修复] 最终 pub 归档现在明确包含同批 OHOS HAR，不再受源码树生成物忽略规则影响。
- [变更] 包内 Android、iOS、macOS 和 OHOS 原生制品统一为 `2.6.0-alpha.4`。

## 2.6.0-alpha.3
2026-10-23

### 原生依赖交付

- [变更] Flutter package 现在直接携带 Android AAR／POM、iOS 与 macOS TiRTC／WebRTC frameworks 以及 OHOS HAR；应用不再单独配置 TiRTC Maven、CocoaPods 或 OHPM 依赖。
- [变更] 包内原生制品统一为 `2.6.0-alpha.3`，并通过随包 manifest 固定平台范围、文件摘要和来源身份。
- [修复] 同批 Android 公共候选现在始终携带 AAR 与工具链 identity，自包含组包会在复制原生文件前绑定并核对该身份。
- [变更] Apple 宿主可把同版包内 TiRTC Pod 选为唯一直接 owner；异版在链接前以明确冲突失败。

## 2.6.0-alpha.2
2026-10-22

### 原生依赖交付

- [变更] Flutter package 直接携带 Android AAR／POM、iOS 与 macOS TiRTC／WebRTC frameworks 以及 OHOS HAR；应用不再单独配置 TiRTC Maven、CocoaPods 或 OHPM 依赖。
- [变更] 包内原生制品统一为 `2.6.0-alpha.2`，并通过随包 manifest 固定平台范围、文件摘要和来源身份。
- [变更] Apple 宿主可把同版包内 TiRTC Pod 选为唯一直接 owner；异版在链接前以明确冲突失败。

## 2.6.0-alpha.1
2026-10-20

### 实时音视频

- [新增] `TiRtcConn.getUplinkMetricsSnapshot` 可按流和媒体类型读取上行路由状态，以及交给传输层和各类丢弃的累计帧数。`ready` 表示当前路由条件满足，是否被传输层接纳需结合计数变化判断。
- [变更] 本地音频和视频输入可在连接建立前绑定有效的连接对象，无需等到连接进入 connected 状态。

### 平台依赖

- [变更] Android、Darwin 和 OHOS 原生依赖统一更新到 `2.6.0-alpha.1`。
- [变更] 当前公开包支持 Android、iOS、macOS 和 OHOS，不再声明或分发 Windows 宿主。

## 2.5.3
2026-09-25

### 音频播放

- [修复] Android、iOS、macOS 和 OHOS 云录像暂停后恢复时，原生音频输出会保留并重新投递全部缓冲，避免视频继续播放但声音消失。
- [优化] 三端原生 SDK 使用更充足且有界的音频播放缓冲，并补充可通过上传日志分析的输出健康状态。

### 平台依赖

- [变更] Android、Darwin 和 OHOS 原生依赖统一更新到 `2.5.3`；Flutter 公开 API 保持不变。
- [变更] 跟随 Flutter 3.47.5 稳定版将 macOS 最低部署版本更新为 12.0。

## 2.5.2
2026-09-23

### 云录像音频

- [修复] iOS 和 macOS 统一依赖 Darwin TiRTC 2.5.2；iOS 云录像音频输出在绑定回放时正确持有播放会话，修复真机录像可播放但无声的问题。Android 和 OHOS 原生依赖版本保持不变。

## 2.5.1
2026-09-23

### iOS 音频播放

- [修复] iOS 原生 TiRTC 依赖更新至 2.5.1，解决连续播放时短促的音频毛刺。Android、macOS 和 OHOS 原生依赖版本保持不变。

## 2.5.0
2026-09-20

### 实时音视频

- [破坏性变更] 视频采集改用 Nano `media` 编号选择格式，默认 H.264（`66`），MJPEG 使用 `65`；移除 `TiRtcVideoEncoderCodec` 和 `TiRtcVideoInputOptions.codec`。
- [新增] 音频采集支持 Nano `media` 编号；原有 `TiRtcAudioCodec` 和 `codec` 参数标记为弃用，并在未指定 `media` 时继续兼容。
- [新增] 支持采集 RTC 下行音视频、上行音频和云录像回放的原始数据，并返回带完整性与停止原因信息的本地归档。
- [新增] 音频输出新增连接级连续性指标快照，可读取已观察帧数、已接收帧数和源时间轴缺失时长。
- [新增] 支持同一视频流在播放期间切换分辨率。
- [优化] RTC 实时音频切换到基于编码包的 NetEQ 播放，改善丢包、乱序和突发到包下的连续性与延迟恢复。

### 云录像

- [新增] 回放可报告录像缺口；时间范围导出新增详细进度、缺口回调、取消操作和包含覆盖区间、未处理区间及结束原因的结果报告。
- [新增] 网络不可用与服务地址 DNS 解析失败可返回独立错误码。
- [修复] 回放完成、错误和时间进度回调按实际媒体时间轴收口，导出结果保留部分成功与缺口信息。

### Example 与平台依赖

- [新增] Example 支持同时配置、展示和切换三路视频，并提供 Raw Dump 采集入口。
- [优化] Android、Darwin、OHOS 与 Windows 启动日志统一携带 SDK 构建身份，并修正日志等级映射。
- [修复] 隔离 Windows SDK 选择状态，避免嵌套构建相互影响；macOS 下行验证不再受无关麦克风权限阻塞。
- [变更] Android、Darwin 和 OHOS 原生依赖统一更新到 `2.5.0`。

## 2.4.2

### 修复

- 修复云存录像播放进度在来源数据读取完成时提前跳到终点的问题；剩余缓冲播放期间，`onTimeChanged` 继续跟随实际播放位置。
- 移除 Flutter 在 Replay 完成时自行将时间缓存设为终点的逻辑。Replay 完成表示来源耗尽，Output 完成表示对应媒体播完。
- Android、Darwin 和 OHOS 原生 SDK 依赖统一升级至 2.4.2。

## 2.4.1
2026-09-04

### 新增

- 云录像新增控制面不可用、录像对象不存在和录像对象下载失败的可区分错误码。

### 优化

- 云录像 HTTP 下载补充有界且脱敏的请求、响应和可复现 cURL 诊断日志。

### 修复

- 云录像兼容带 ADTS 头的有效 AAC-LC 帧，同时保留 Raw AU 兼容能力。

### 变更

- Android、Darwin 和 OHOS 原生依赖统一更新到 `2.4.1`。

## 2.4.0
2026-08-31

### 破坏性变更

- 云录像公开 API 从 `TiStore*` 重命名为 `TiCloudStorage*`，错误常量同步改为 `kTiCloudStorageError*`；旧名称不再保留。
- 音频输出使用默认开启的自适应播放，`adaptivePlayoutEnabled` 替换实验性的丢包补偿选项。

### 新增

- 支持按日期和时间范围查询云录像，并提供播放、暂停、定位、`0.125x` 至 `8x` 七档速度、截图、播放录制和时间范围导出。
- RTC 和云录像的截图、录制结果可以保存到系统相册，并可指定最终文件名。
- 支持 Windows Flutter 客户端接入。

### 优化

- RTC 音频下行使用自适应播放，减少网络间歇中断和突发到包后的积压与延迟。
- 日志上传在服务发现、凭据获取或对象上传最终失败时返回可区分的错误码。

### 修复

- 修复输出路由快速变化时读取过期状态、云录像暂停死锁，以及视频追赶解码被误判为缓冲不足的问题。

### 变更

- Android、Darwin 和 OHOS 原生依赖统一更新到 `2.4.0`。

## 2.3.1
2026-08-11

### 修复

- 修复下行数据间歇性中断后突发到达时，音视频缓冲持续积压、音频延迟逐渐增大的问题。

## 2.3.0
2026-07-31

### 新增

- 支持音频播放音量调节。
- 音频采集支持 Opus 与 AMR-NB 编码。
- macOS 新增 x86_64（x64）架构支持。

### 优化

- 优化 Android 视频首帧和解码器启动速度，缩短首次出图等待时间。
- 提升日志初始化和写入稳定性。

### 修复

- 修复纯视频场景下可能出现的播放时序异常。
- 修复软件解码启动阶段可能被误判为失败，以及部分视频尺寸识别不准确的问题。
- 修复部分音频格式可能无法正常播放的问题。
- 修复特定连接时序下远端订阅可能不生效的问题。
- 修复 OHOS 视频硬件解码及 macOS Universal 原生依赖的兼容问题。

## 2.2.2
2026-07-24

### 变更

- Audio Input 支持 OPUS 与 AMR-NB 上行编码，采样率范围保持为 8 kHz 和 16 kHz。
- Android 原生依赖 pin 到正式版 `com.tange.ai:tirtc:2.2.9`。
- iOS 与 macOS 原生依赖 pin 到正式版 `TiRTC 2.2.9`。
- OHOS 原生依赖 pin 到正式版 `tirtc@2.2.6`。

## 2.2.1
2026-07-03

### 变更

- 将 Audio Input/Output 与 Video Output 的离散控制项统一为 enum API。
- Android、iOS、macOS 与 OHOS 原生依赖统一 pin 到 `2.2.1`。

## 2.2.0
2026-07-01

### 变更

- 发布 Flutter SDK 正式版 `2.2.0`。
- Android 原生依赖升级至 `com.tange.ai:tirtc:2.2.0`。
- iOS 和 macOS 原生依赖升级至 `TiRTC 2.2.0`。

## 0.2.0-alpha.1
2026-05-09

### 新增

- 支持 Android、iOS 和 macOS 全平台视频硬解码，可通过 `TiRtcVideoOutputOptions.decoderPreference` 请求解码偏好。
- 支持 H.265 和 MJPEG 视频下行解码。
- 新增音频和视频下行调试快照，可读取编解码、分辨率和实际解码器等运行时信息。
- 新增下行指标字段，覆盖码率、包率、帧率、渲染速率、排队时长和卡顿统计。
- 支持 Android 16KB 页大小设备

### 变更

- 初始化失败时返回更明确的原生运行库加载错误。

### 修复

- 修复平台预览缓冲区尺寸计算问题。
- 修复部分重连和失败路径下的音视频状态保持问题。

## 0.1.0
2026-04-24

### 新增

- 支持连接以及音视频能力
- 支持 Android、iOS 和 macOS 平台。
