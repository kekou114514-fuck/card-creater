import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:soulforge/repositories/project_repository.dart';
import 'package:soulforge/widgets/app_shell.dart';
import '../models/project_source.dart'; // Using the enum from the model

// Provider to hold the currently selected media type
final mediaTypeProvider = StateProvider<SourceType?>((ref) => null);

// Provider to hold the list of selected files
final selectedFilesProvider = StateProvider<List<PlatformFile>>((ref) => []);

class CreateProjectScreen extends ConsumerStatefulWidget {
  const CreateProjectScreen({super.key});

  @override
  ConsumerState<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends ConsumerState<CreateProjectScreen> {
  final _characterNameController = TextEditingController();

  @override
  void dispose() {
    _characterNameController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles(SourceType type) async {
    FilePickerResult? result;
    if (type == SourceType.manga) {
      result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.image,
      );
    } else {
      // For Novel and Anime, only one file is expected.
      FileType fileType = type == SourceType.novel ? FileType.custom : FileType.video;
      List<String>? extensions = type == SourceType.novel ? ['txt'] : null;
      result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: fileType,
        allowedExtensions: extensions,
      );
    }
    
    if (result != null) {
      ref.read(selectedFilesProvider.notifier).state = result.files;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedType = ref.watch(mediaTypeProvider);
    final selectedFiles = ref.watch(selectedFilesProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1100;
    final currentStep = selectedType == null
        ? 0
        : (_characterNameController.text.isEmpty
            ? 1
            : (selectedFiles.isEmpty ? 2 : 3));

    final stepper = Stepper(
      currentStep: currentStep,
      controlsBuilder: (context, details) => Container(),
      steps: [
        Step(
          title: const Text('第一步：选择素材类型'),
          isActive: true,
          state: selectedType != null ? StepState.complete : StepState.indexed,
          content: SegmentedButton<SourceType>(
            segments: const [
              ButtonSegment(value: SourceType.novel, icon: Icon(Icons.book), label: Text('小说')),
              ButtonSegment(value: SourceType.manga, icon: Icon(Icons.image), label: Text('漫画')),
              ButtonSegment(value: SourceType.anime, icon: Icon(Icons.movie), label: Text('视频')),
            ],
            selected: selectedType != null ? {selectedType} : {},
            onSelectionChanged: (newSelection) {
              ref.read(mediaTypeProvider.notifier).state = newSelection.first;
              ref.read(selectedFilesProvider.notifier).state = [];
            },
          ),
        ),
        Step(
          title: const Text('第二步：输入目标角色名'),
          isActive: selectedType != null,
          state: _characterNameController.text.isNotEmpty ? StepState.complete : StepState.indexed,
          content: TextFormField(
            controller: _characterNameController,
            decoration: const InputDecoration(labelText: '角色名'),
            onChanged: (value) => setState(() {}),
          ),
        ),
        Step(
          title: const Text('第三步：选择文件'),
          isActive: _characterNameController.text.isNotEmpty,
          state: selectedFiles.isNotEmpty ? StepState.complete : StepState.indexed,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.file_upload),
                label: const Text('选择文件'),
                onPressed: selectedType == null ? null : () => _pickFiles(selectedType),
              ),
              if (selectedFiles.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selectedFiles
                        .take(6)
                        .map((file) => Chip(label: Text(file.name)))
                        .toList(),
                  ),
                ),
              if (selectedFiles.length > 6)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('还有 ${selectedFiles.length - 6} 个文件...'),
                ),
            ],
          ),
        ),
        Step(
          title: const Text('第四步：开始处理'),
          isActive: selectedFiles.isNotEmpty,
          content: ElevatedButton.icon(
            icon: const Icon(Icons.auto_awesome),
            label: const Text('开始生成角色卡'),
            onPressed: selectedFiles.isEmpty
                ? null
                : () async {
                    try {
                      final filePaths = selectedFiles
                          .map((file) => file.path)
                          .whereType<String>()
                          .toList();

                      if (filePaths.isEmpty) {
                        throw Exception('所选文件路径无效，请重新选择文件。');
                      }

                      final primaryPath = filePaths.first;
                      final metadata = <String, dynamic>{
                        'allFilePaths': filePaths,
                      };

                      final newProjectId = await ref.read(projectRepositoryProvider).createNewProject(
                            characterName: _characterNameController.text,
                            filePath: primaryPath,
                            fileType: selectedType!.index,
                            sourceMetadata: metadata,
                          );

                      if (mounted) {
                        context.push('/processing/$newProjectId', extra: filePaths);
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('创建项目失败: $e')),
                        );
                      }
                    }
                  },
          ),
        ),
      ],
    );

    return AppShell(
      title: '创建新项目',
      current: AppNavItem.create,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Card(
                          child: stepper,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: _buildSummaryCard(
                          context: context,
                          selectedType: selectedType,
                          selectedFiles: selectedFiles,
                          currentStep: currentStep,
                        ),
                      ),
                    ],
                  )
                : Card(child: stepper),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required BuildContext context,
    required SourceType? selectedType,
    required List<PlatformFile> selectedFiles,
    required int currentStep,
  }) {
    final progressText = '${currentStep + 1}/4';
    final typeText = switch (selectedType) {
      SourceType.novel => '小说',
      SourceType.manga => '漫画',
      SourceType.anime => '视频',
      null => '未选择',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('项目预览', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            _InfoTile(label: '进度', value: progressText),
            _InfoTile(label: '素材类型', value: typeText),
            _InfoTile(label: '角色名', value: _characterNameController.text.isEmpty ? '未填写' : _characterNameController.text),
            _InfoTile(label: '文件数量', value: '${selectedFiles.length}'),
            const SizedBox(height: 12),
            const Text(
              '提示：网页端建议先处理小说/漫画素材。视频处理依赖本地 FFmpeg，部署环境需要额外配置。',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 76, child: Text(label)),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}