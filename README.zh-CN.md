# AirPods Motion Lab｜头部追踪实验室

一个轻量级 macOS 本地开源实验，用于实时观察兼容 AirPods 的头部姿态，评估旋转灵敏度、静止稳定性、回正误差及追踪范围。

[English](README.md) · [实时演示视频（MP4）](docs/demo.mp4) · [实测数据回放（MP4）](docs/sensor-replay.mp4)

[![AirPods Pro 2 实测姿态回放](docs/demo-poster.png)](docs/demo.mp4)

**实时演示：** 2026 年 12 月 10 日在 Mac mini 和 AirPods Pro 第二代上录制的约 18 秒屏幕视频，展示 Apple Memoji 原生渲染器如何随头部运动实时变化。视频已转为兼容性更好的 H.264/MP4，不包含摄像头或麦克风录制。Memoji 使用用户 Mac 系统中已有的苹果资源；仓库不分发苹果模型文件或系统框架。

另有一段[实测数据回放](docs/sensor-replay.mp4)：使用 704 个真实传感器样本（约 15 秒，平均约 47 Hz），以项目原创三维模型回放。它是记录数据的回放，不是实时屏幕录制。

## 安装使用

需要配有支持耳机运动数据的 macOS、兼容 AirPods，以及 Xcode 或命令行工具。目前在 Apple Silicon Mac mini、macOS 27.0、AirPods Pro 第二代实测；其他设备和系统版本尚未验证。

```bash
git clone https://github.com/entropyflo/AirPodsMotionLab.git
cd AirPodsMotionLab
./scripts/start.sh
```

连接并戴好耳机，按系统提示授权运动权限，打开 <http://127.0.0.1:8765/>。面对屏幕点击 Calibrate forward 校准。鼠标拖动可以环绕观察，滚轮缩放，双击复位；观察视角与传感器姿态分离。

界面提供相对三轴角度、采样频率、角速度、最新样本时间、八秒波形、极值范围、静止波动统计、原始四元数与 CSV 导出。若数据中断，点击 Reconnect，检查耳机佩戴及运动权限。

退出本次启动的服务：

```bash
./scripts/stop.sh
```

## 可选 Memoji 原生渲染

```bash
./scripts/stop.sh
./scripts/start.sh --memoji
```

在网页三维面板切换 Apple Memoji (experimental)。它将调用本机系统的 AvatarKit 并启用苹果内置的左右 AirPods 配饰。原装配饰不保证与 Pro 第二代实物完全相同。渲染模块会打开独立原生窗口。

该模式依赖苹果私有 API，仅作为实验功能，不保证跨版本稳定性，不适合 App Store 上架。默认原创头像不依赖私有 API。仓库不分发苹果框架、贴图或模型，仅在用户自己的 Mac 上读取现有资源；苹果相关知识产权不属于本项目 MIT 授权范围。

## 数据解读与边界

建议先静止十秒，再逐步缓慢转头、抬头低头、侧倾，最后回到正前方。统计的角度跨度仅代表实际观测范围，不是传感器最大规格；静止标准差仅代表短期波动。采样间隔不等于端到端延迟。本项目没有测量头部空间平移，不能直接确定绝对角度精度。欧拉角在极端姿态下存在奇异性，角度变化显示为原始欧拉角的差值；原始四元数可单独导出。显示坐标及联合多轴旋转需实机校验。

Swift 桥接和可选 Objective-C 渲染器仅监听本地回环地址，网页无需外部依赖或云端账号，不调用摄像头、麦克风。服务是本地实验工具，不要将端口暴露到局域网或互联网。

## 开源协议

原创代码及说明使用 [MIT License](LICENSE)。本项目独立开发，与 Apple 无官方关联。欢迎提交设备兼容性、姿态坐标校准、延迟测量等问题和改进。
