import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'app_state.dart';

class CustomDrawerHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon; // [New] 아이콘 파라미터 추가

  const CustomDrawerHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon, // [New] 필수 인자로 설정
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();

    return UserAccountsDrawerHeader(
      decoration: BoxDecoration(
        color: s.drawerImagePath == null ? (s.drawerColor ?? const Color(0xFF2E5BFF)) : null,
        image: s.drawerImagePath != null
            ? DecorationImage(
          image: FileImage(File(s.drawerImagePath!)),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.3), BlendMode.darken),
        )
            : null,
      ),
      accountName: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      accountEmail: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(subtitle, style: const TextStyle(color: Colors.white70)),
          const SizedBox(width: 10),
          InkWell(
            onTap: () => _showEditOptions(context, s),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.edit, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text("꾸미기", style: TextStyle(fontSize: 10, color: Colors.white)),
                ],
              ),
            ),
          )
        ],
      ),
      currentAccountPicture: CircleAvatar(
        backgroundColor: Colors.white,
        // [Change] 전달받은 아이콘 사용
        child: Icon(icon, size: 30, color: s.drawerColor ?? const Color(0xFF2E5BFF)),
      ),
    );
  }

  void _showEditOptions(BuildContext context, AppState s) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.image),
            title: const Text("배경 이미지 선택"),
            onTap: () {
              Navigator.pop(ctx);
              _pickAndCropImage(context, s);
            },
          ),
          ListTile(
            leading: const Icon(Icons.color_lens),
            title: const Text("기본 색상으로 변경 (파랑)"),
            onTap: () {
              s.setDrawerImage(null);
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndCropImage(BuildContext context, AppState s) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      final cropped = await ImageCropper().cropImage(
        sourcePath: result.files.single.path!,
        aspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 9),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: '배경 자르기',
            toolbarColor: const Color(0xFF2E5BFF),
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.ratio16x9,
            lockAspectRatio: true,
          ),
        ],
      );

      if (cropped != null) {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = "drawer_bg_${DateTime.now().millisecondsSinceEpoch}.jpg";
        final savedImage = await File(cropped.path).copy(p.join(appDir.path, fileName));
        s.setDrawerImage(savedImage.path);
      }
    }
  }
}