import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:soulforge/repositories/project_repository.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('创建新项目'),
      ),
      body: Stepper(
        currentStep: selectedType == null
            ? 0
            : (_characterNameController.text.isEmpty
                ? 1
                : (selectedFiles.isEmpty ? 2 : 3)),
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
                ref.read(selectedFilesProvider.notifier).state = []; // Reset files
              },
            ),
          ),
          Step(
            title: const Text('第二步：输入目标角色名'),
            isActive: selectedType != null,
            state: _characterNameController.text.isNotEmpty ? StepState.complete : StepState.indexed,
            content: TextFormField(
              controller: _characterNameController,
              decoration: const InputDecoration(labelText: '角色名', border: OutlineInputBorder()),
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
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text('已选择: ${selectedFiles.length} 个文件'),
                  )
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
                          // Pass the list of all selected file paths to the processing screen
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
      ),
    );
  }
}