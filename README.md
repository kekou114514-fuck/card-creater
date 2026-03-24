# SoulForge (灵魂熔炉) - 核心引擎模块

SoulForge 是一个专注于将多媒体素材（小说、漫画、番剧）自动转化为高质量 Tavern Character Card V2 的离线优先 Flutter 应用核心库。

此存储库包含了 SoulForge 架构的**核心后端逻辑与数据模型**。它目前尚未包含 UI（用户界面），而是为开发者提供了一套强大且预配置好的“发动机”，你可以直接将其集成到你的 Flutter 项目中。

## 🛠️ 当前已实现的核心功能 (Features)

该核心库已经为你封装好了以下难点业务逻辑：

1. **数据模型 (Models)**
   - 遵循 **Tavern V2 规范** 的角色卡数据结构 (`CharacterCardV2`)，支持世界书 (`CharacterBook`) 导出。
   - 素材与处理切片管理模型 (`ProjectSource`, `AnalysisChunk`)，为你的 SQLite 本地数据库设计打好了基础。

2. **LLM API 通信层 (Services)**
   - `LlmService`: 封装了与 OpenAI 格式 API 的交互。
   - 支持**纯文本分析**（针对小说）。
   - 支持**多模态视觉分析**（针对漫画与视频截图）。
   - 强制 **JSON 模式** 输出，确保生成的角色卡数据结构永远合法。

3. **视频与字幕处理管道 (Video Processing)**
   - `VideoProcessor`: 借助 FFmpeg 实现了**无需云端 OCR** 的硬核处理逻辑。
   - 一键提取视频中的内嵌字幕流。
   - 根据时间戳一键提取高清关键帧截图。
   - 内置轻量级 SRT 字幕解析器，方便你将“字幕文本”与“画面截图”对齐发送给 AI。

4. **预设的专家级 Prompt (Prompts)**
   - 经过调优的小说内容分析系统指令。
   - 严格的 V2 角色卡最终组装系统指令。

---

## 🚀 如何在你的项目中使用它？(使用指南)

由于目前是纯逻辑层，你需要在一个现有的或新的 Flutter 项目中调用这些代码。

### 第一步：环境准备 (小白一键运行)
我已经为你准备好了可以直接运行的测试 UI 界面。
由于依赖较多，请按照以下步骤运行：

1. 打开终端，进入项目目录，运行以下命令获取依赖：
   ```bash
   flutter pub get
   ```

2. 运行项目：
   ```bash
   flutter run
   ```
   你可以选择 Windows/macOS 桌面端，或 Android 模拟器运行。

*注意：`ffmpeg_kit_flutter` 库较大，首次编译可能需要几分钟时间，请耐心等待。*

### Linux 支持说明

项目主体是 Flutter/Dart 代码，支持迁移到 Linux 桌面。首次启用 Linux 平台建议执行：

```bash
flutter config --enable-linux-desktop
flutter create --platforms=linux .
flutter pub get
flutter run -d linux
```

Linux 下额外建议安装系统 `ffmpeg`，因为本项目视频处理会在插件不可用时自动回退到命令行 `ffmpeg`：

```bash
sudo apt-get update
sudo apt-get install -y ffmpeg
```

如果你在 Linux 运行时遇到插件报错（例如某些插件不支持当前发行版），优先检查：
- 是否已执行 `flutter create --platforms=linux .`
- 是否安装了 Linux 桌面构建依赖（gtk/clang/cmake/ninja 等）
- 是否可在终端直接运行 `ffmpeg -version`

### Web 支持说明（网页版本）

项目已按 Web 场景优化 UI（响应式布局），可直接运行在浏览器中：

```bash
flutter config --enable-web
flutter create --platforms=web .
flutter pub get
flutter run -d chrome
```

构建静态网页：

```bash
flutter build web
```

> 说明：网页端的本地文件系统和本地 FFmpeg 能力受限，小说/漫画流程更适合直接在 Web 使用；视频处理建议在桌面端运行。

当前 UI 已包含网页友好的响应式改造：
- 宽屏使用左侧导航栏（控制台 / 新建 / 设置）
- 窄屏自动切换底部导航
- 在 Web 模式下自动显示能力提示条（视频处理限制说明）
- 控制台首页包含品牌头部、统计卡片和最近活动时间线
- 编辑器支持“编辑 / Markdown 预览”切换

### Docker 支持说明

仓库已提供 `Dockerfile` 和 `docker-compose.yml`，默认用于容器内执行依赖安装与静态检查：

```bash
docker compose up --build
```

默认命令会执行：

```bash
flutter pub get && flutter analyze
```

如果你想进入容器手动执行命令：

```bash
docker compose run --rm soulforge bash
```

> 说明：当前 Docker 方案主要用于“开发/CI 检查”。Flutter Linux 桌面 GUI 在容器内运行通常还需要额外的 X11/Wayland 显示转发配置。

### GitHub Actions CI

仓库已新增工作流文件：`.github/workflows/ci.yml`，会在以下场景自动执行 Linux 下的自动检查：

- `push` 到 `main`
- 任意 `pull_request`

CI 目前会并行执行两个任务（`analyze` 和 `test`）：

```bash
flutter pub get
flutter analyze
flutter test
```

此外，工作流还启用了并发控制（同一分支重复触发时会取消旧任务），并使用 Flutter 缓存来加速后续执行。

### 网页部署（GitHub Pages）

仓库已新增自动部署工作流：`.github/workflows/deploy-pages.yml`  
触发方式：
- `push` 到 `main`
- 手动触发（`workflow_dispatch`）

工作流会自动执行：

```bash
flutter config --enable-web
flutter create --platforms=web .
flutter pub get
flutter build web --release
```

然后将 `build/web` 发布到 GitHub Pages。

首次启用时，你需要在仓库设置中确认：
- `Settings -> Pages`
- Source 选择 `GitHub Actions`

### 本地网页构建脚本

已提供一键脚本：
- PowerShell: `scripts/build_web.ps1`
- Bash: `scripts/build_web.sh`

使用示例：

```bash
# Windows PowerShell
powershell -ExecutionPolicy Bypass -File scripts/build_web.ps1

# macOS / Linux
bash scripts/build_web.sh
```

本地预览（可选）：

```bash
# Windows PowerShell
powershell -ExecutionPolicy Bypass -File scripts/build_web.ps1 -Serve

# macOS / Linux
bash scripts/build_web.sh --serve
```

### 第二步：初始化 LLM 服务 (调用 API)

在你的业务逻辑中，初始化大语言模型服务：

```dart
import 'package:your_app/services/llm_service.dart';

void testLLM() async {
  final llm = LlmService(
    baseUrl: 'https://api.openai.com/v1', // 或者你自建的代理/本地模型地址
    apiKey: 'sk-your-api-key',
    modelName: 'gpt-4o', // 如果处理图片，请确保模型支持 Vision
  );

  // 1. 分析一段小说文本
  String analysis = await llm.analyzeText(
    systemPrompt: '读取 lib/prompts/novel_analysis_prompt.txt 中的内容',
    userContent: '小说文本内容：御坂美琴傲娇地哼了一声，转过头去...',
  );
  print(analysis);
}
```

### 第三步：处理番剧视频（方案 C 的核心体现）

这是最强大的功能之一，如何将视频变成角色的分析素材：

```dart
import 'package:your_app/services/video_processor.dart';

void testVideoPipeline() async {
  final processor = VideoProcessor();
  final videoPath = '/path/to/your/anime_episode_01.mkv';
  final outputDir = '/path/to/cache/images';

  // 1. 提取出字幕文件 (SRT)
  String? srtPath = await processor.extractSubtitles(videoPath);
  
  if (srtPath != null) {
    // 2. 解析字幕，拿到时间和文本
    var subtitles = await processor.parseSrt(srtPath);
    
    // 假设我们想抽取前5句台词发生时的画面
    List<double> timestamps = subtitles.take(5).map((s) => s.startTime).toList();
    
    // 3. 提取关键帧图片
    List<String> frames = await processor.extractKeyframes(videoPath, timestamps, outputDir);
    
    // 现在，你可以将 frames[0] (图片) 和 subtitles[0].text (台词) 
    // 一起传给 LlmService.analyzeImage() 让 AI 深度理解角色了！
  }
}
```

### 第四步：生成最终角色卡并导出

当你的素材都处理完毕后：

```dart
import 'package:your_app/models/character_card_v2.dart';
import 'package:your_app/services/llm_service.dart';

void generateCard() async {
  // 假设 llm 返回了符合要求的 JSON Map
  Map<String, dynamic> aiGeneratedJson = await llm.generateJson(
    systemPrompt: '读取 lib/prompts/character_card_generation_prompt.txt 中的内容',
    contextData: '用户提供的信息总汇...',
  );

  // 映射到强类型模型
  CharacterCardV2 myCard = CharacterCardV2.fromJson(aiGeneratedJson);
  
  // 导出为字符串，你可以将其保存为 xxx.json 文件
  String finalCardText = myCard.toRawJson();
  print(finalCardText);
}
```

## 📝 下一步开发建议 (Next Steps)

如果你想继续完善这个项目，接下来的重点应该是：

1. **集成 SQLite**: 使用 `sqflite` 或 `drift`，将 `ProjectSource` 和 `AnalysisChunk` 模型映射到数据库表中，实现本地存储。
2. **状态管理**: 引入 `Riverpod` 或 `Provider`，将 `LlmService` 和 `VideoProcessor` 作为全局 Provider 注入。
3. **编写 UI**: 制作主页（项目列表）、素材导入页（选择小说/视频文件）、以及一个可视化的处理进度页面。
4. **Markdown 预览与编辑器**: 在生成最终 JSON 前，实现需求文档中提到的“中间态生成”，让用户可以在界面上修改 Markdown 格式的分析总结。
