import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'app_state.dart';
import 'models.dart';
import 'common_widgets.dart'; // [필수] 커스텀 드로어 위젯 import

class GalleryTab extends StatefulWidget {
  const GalleryTab({super.key});

  @override
  State<GalleryTab> createState() => _GalleryTabState();
}

class _GalleryTabState extends State<GalleryTab> {
  final Set<int> _selectedIds = {}; // 다중 선택된 이미지 ID
  bool _isSelectionMode = false;   // 선택 모드 활성화 여부

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
      if (_selectedIds.isEmpty) _isSelectionMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 현재 선택된 폴더 (없으면 기본 폴더)
    final currentFolder = state.galleryFolders.firstWhere(
          (f) => f.id == state.selectedGalleryFolderId,
      orElse: () => state.galleryFolders.first,
    );

    // 해당 폴더의 이미지 필터링
    final folderItems = state.galleryItems
        .where((i) => i.folderId == currentFolder.id)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isSelectionMode ? "${_selectedIds.length}개 선택됨" : currentFolder.name),
        actions: _isSelectionMode
            ? [
          IconButton(
              icon: const Icon(Icons.move_to_inbox),
              tooltip: "이동",
              onPressed: () => _showMoveDialog(state)
          ),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: "삭제",
              onPressed: () => _showDeleteConfirm(state)
          ),
          IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() { _isSelectionMode = false; _selectedIds.clear(); })
          ),
        ]
            : null,
      ),
      // --- 사이드바 (폴더 관리) ---
      drawer: Drawer(
        child: Column( // ListView 대신 Column 사용 (헤더 고정)
          children: [
            // [New] 커스텀 드로어 헤더 적용 (갤러리 아이콘)
            const CustomDrawerHeader(
              title: "갤러리 폴더",
              subtitle: "AI 그림 보관 및 관리",
              icon: Icons.photo_library,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...state.galleryFolders.map((f) => ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(f.name),
                    selected: state.selectedGalleryFolderId == f.id,
                    // 다크 모드 시 선택된 타일 색상 조정
                    selectedTileColor: isDark ? Colors.white12 : const Color(0xFFE3F2FD),
                    onTap: () {
                      state.selectGalleryFolder(f.id);
                      setState(() { _isSelectionMode = false; _selectedIds.clear(); });
                      Navigator.pop(context);
                    },
                    // 폴더 관리 (이름 변경/삭제)
                    onLongPress: () => _showFolderManageDialog(context, state, f.id, f.name),
                  )),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.add, color: Color(0xFF2E5BFF)),
                    title: const Text("새 폴더 추가", style: TextStyle(color: Color(0xFF2E5BFF), fontWeight: FontWeight.bold)),
                    onTap: () => _showAddFolderDialog(state),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.0,
        ),
        itemCount: _isSelectionMode ? folderItems.length : folderItems.length + 1,
        itemBuilder: (context, index) {
          // 일반 모드: 첫 번째 칸은 '사진 추가' 버튼
          if (!_isSelectionMode && index == 0) {
            return _buildAddPhotoBtn(currentFolder, state, isDark);
          }

          final item = _isSelectionMode ? folderItems[index] : folderItems[index - 1];
          final isSelected = _selectedIds.contains(item.id);

          return InkWell(
            onLongPress: () {
              setState(() {
                _isSelectionMode = true;
                _selectedIds.add(item.id!);
              });
            },
            onTap: () {
              if (_isSelectionMode) {
                _toggleSelection(item.id!);
              } else {
                _showImageDetail(item, state, isDark);
              }
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(item.imagePath),
                      fit: BoxFit.cover,
                      cacheWidth: 300, // 메모리 최적화
                    ),
                  ),
                ),
                // 이미지 하단 그라데이션 및 설명
                Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                        gradient: LinearGradient(
                          colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                      child: Text(
                        item.description.isEmpty ? "No Desc" : item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    )
                ),
                if (_isSelectionMode)
                  Container(
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF2E5BFF).withOpacity(0.4) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: isSelected ? Border.all(color: const Color(0xFF2E5BFF), width: 2) : null,
                    ),
                    child: Center(
                      child: Icon(
                        isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 위젯 빌더 및 로직 ---

  Widget _buildAddPhotoBtn(GalleryFolder folder, AppState state, bool isDark) {
    return InkWell(
      onTap: () => _pickImage(folder, state),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : const Color(0xFFE3F2FD),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.white24 : const Color(0xFFBBDEFB)),
        ),
        child: const Icon(Icons.add_photo_alternate_outlined, color: Color(0xFF2E5BFF), size: 30),
      ),
    );
  }

  Future<void> _pickImage(GalleryFolder folder, AppState state) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      final descC = TextEditingController();
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text("사진 설명"),
          content: TextField(controller: descC, decoration: const InputDecoration(hintText: "프롬프트나 메모 입력")),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
            ElevatedButton(
                onPressed: () {
                  state.addGalleryItem(result.files.single.path!, descC.text, folderId: folder.id);
                  Navigator.pop(d);
                },
                child: const Text("저장")
            )
          ],
        ),
      );
    }
  }

  // 상세 보기 (전체화면 연결 & 다크모드 대응)
  void _showImageDetail(GalleryItem item, AppState state, bool isDark) {
    final descController = TextEditingController(text: item.description);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white, // 배경색 대응
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        maxChildSize: 1.0,
        expand: false,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(16),
          children: [
            // 이미지 탭 -> 전체화면 뷰어 (핀치 줌)
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FullScreenImageViewer(imagePath: item.imagePath),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Hero(
                  tag: 'gallery_image_${item.id}',
                  child: Image.file(File(item.imagePath)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text("👆 이미지를 누르면 확대할 수 있습니다.", style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
            const SizedBox(height: 16),

            // 설명 입력창 (다크모드 대응)
            Container(
              decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(12)
              ),
              child: TextField(
                controller: descController,
                maxLines: null,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                    contentPadding: const EdgeInsets.all(16),
                    border: InputBorder.none,
                    labelText: "설명 / 프롬프트",
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    suffixIcon: IconButton(
                        icon: const Icon(Icons.save, color: Color(0xFF2E5BFF)),
                        onPressed: () {
                          state.updateGalleryItem(item, item.imagePath, descController.text);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("설명이 저장되었습니다.")));
                        }
                    )
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _actionBtn(Icons.crop, "자르기", () async {
                  final cropped = await ImageCropper().cropImage(
                    sourcePath: item.imagePath,
                    uiSettings: [
                      AndroidUiSettings(
                        toolbarTitle: '이미지 편집',
                        toolbarColor: const Color(0xFF2E5BFF),
                        toolbarWidgetColor: Colors.white,
                        initAspectRatio: CropAspectRatioPreset.original,
                        lockAspectRatio: false,
                      ),
                    ],
                  );
                  if (cropped != null) {
                    await state.updateGalleryItem(item, cropped.path, descController.text);
                    if (mounted) Navigator.pop(context);
                  }
                }, isDark: isDark),
                _actionBtn(Icons.input, "에디터로", () {
                  state.loadFromText(descController.text);
                  state.setTabIndex(0);
                  Navigator.pop(context);
                }, isDark: isDark),
                _actionBtn(Icons.delete, "삭제", () {
                  state.deleteGalleryItem(item.id!);
                  Navigator.pop(context);
                }, color: Colors.red, isDark: isDark),
              ],
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap, {Color? color, required bool isDark}) {
    final baseColor = color ?? const Color(0xFF2E5BFF);
    return Column(
      children: [
        IconButton.filledTonal(
          onPressed: onTap,
          icon: Icon(icon, color: baseColor),
          style: IconButton.styleFrom(
            backgroundColor: baseColor.withOpacity(0.1),
            highlightColor: baseColor.withOpacity(0.2),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87)),
      ],
    );
  }

  void _showMoveDialog(AppState s) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("폴더 이동"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: s.galleryFolders.map((f) => ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(f.name),
              onTap: () {
                s.moveGalleryItems(_selectedIds.toList(), f.id);
                Navigator.pop(d);
                setState(() { _isSelectionMode = false; _selectedIds.clear(); });
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${f.name} 폴더로 이동되었습니다.")));
              },
            )).toList(),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirm(AppState s) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("일괄 삭제"),
        content: Text("선택한 ${_selectedIds.length}개의 사진을 정말 삭제하시겠습니까?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
          TextButton(
              onPressed: () {
                s.deleteGalleryItems(_selectedIds.toList());
                Navigator.pop(d);
                setState(() { _isSelectionMode = false; _selectedIds.clear(); });
              },
              child: const Text("삭제", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );
  }

  void _showAddFolderDialog(AppState s) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("새 폴더 생성"),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: "폴더 이름")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
          ElevatedButton(onPressed: () {
            if(c.text.isNotEmpty) s.addGalleryFolder(c.text);
            Navigator.pop(d);
          }, child: const Text("생성"))
        ],
      ),
    );
  }

  void _showFolderManageDialog(BuildContext context, AppState s, String id, String currentName) {
    if (id == 'default') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("기본 폴더는 수정할 수 없습니다.")));
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("이름 변경"),
              onTap: () {
                Navigator.pop(ctx);
                final nameC = TextEditingController(text: currentName);
                showDialog(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: const Text("이름 변경"),
                    content: TextField(controller: nameC, autofocus: true),
                    actions: [
                      ElevatedButton(onPressed: () {
                        if(nameC.text.isNotEmpty) s.renameGalleryFolder(id, nameC.text);
                        Navigator.pop(d);
                      }, child: const Text("변경"))
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text("폴더 삭제", style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: const Text("폴더 삭제"),
                    content: const Text("폴더를 삭제하시겠습니까? 내부 사진은 'General' 폴더로 이동됩니다."),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
                      TextButton(onPressed: () {
                        s.deleteGalleryFolder(id);
                        Navigator.pop(d);
                      }, child: const Text("삭제", style: TextStyle(color: Colors.red))),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// --- 전체 화면 이미지 뷰어 (핀치 줌 지원) ---
class FullScreenImageViewer extends StatelessWidget {
  final String imagePath;
  const FullScreenImageViewer({super.key, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          boundaryMargin: const EdgeInsets.all(20),
          minScale: 0.5,
          maxScale: 4.0,
          child: Hero(
            tag: imagePath, // 태그를 경로로 사용하여 간단하게 연결 (상세창에서도 이 태그 사용 필요)
            child: Image.file(File(imagePath)),
          ),
        ),
      ),
    );
  }
}