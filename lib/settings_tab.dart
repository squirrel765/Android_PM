import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pattern_lock/pattern_lock.dart';
import 'package:url_launcher/url_launcher.dart'; // [필수] pubspec.yaml에 url_launcher 추가
import 'app_state.dart';
import 'models.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text("설정")),
      body: ListView(
        children: [
          // 1. 보안 설정
          _title("보안"),
          SwitchListTile(
            title: const Text("앱 잠금 사용"),
            subtitle: const Text("앱 실행 시 패턴 입력"),
            value: s.useLock,
            activeColor: const Color(0xFF2E5BFF),
            onChanged: (v) => _toggleLock(context, s, v),
          ),
          if (s.useLock) ...[
            ListTile(
              title: const Text("잠금 패턴 변경"),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _setPattern(context, s),
            ),
            SwitchListTile(
              title: const Text("생체 인증 사용"),
              subtitle: const Text("지문/페이스ID로 잠금 해제"),
              value: s.useBio,
              activeColor: const Color(0xFF2E5BFF),
              onChanged: (v) => _toggleBio(context, s, v),
            ),
          ],

          // 2. 화면 및 기능 설정
          _title("화면 및 기능"),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text("테마 설정"),
            subtitle: Text(s.themeMode == ThemeMode.system
                ? "시스템 설정"
                : (s.themeMode == ThemeMode.dark ? "다크 모드" : "라이트 모드")),
            onTap: () => _showThemeDialog(context, s),
          ),
          // [New] 가중치 스타일 설정
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text("기본 가중치 스타일"),
            subtitle: Text(_getWeightStyleName(s.weightStyle)),
            onTap: () => _showWeightStyleDialog(context, s),
          ),

          // 3. 태그 세트 관리
          _title("태그 세트 관리"),
          ...s.promptSets.map((ps) => ListTile(
            title: Text(ps.name),
            subtitle: Text("${ps.categories.length} 카테고리 / ${ps.isDefault ? '기본' : '커스텀'}"),
            trailing: const Icon(Icons.edit, size: 20),
            onTap: () {
              // 태그 세트 편집 화면으로 이동
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PromptSetEditor(promptSet: ps)),
              );
            },
            onLongPress: ps.isDefault
                ? null
                : () => _deletePromptSet(context, s, ps),
          )),
          ListTile(
            leading: const Icon(Icons.add_circle_outline, color: Color(0xFF2E5BFF)),
            title: const Text("새 태그 세트 만들기"),
            onTap: () => _addNewPromptSet(context, s),
          ),

          // 4. 데이터 관리
          _title("데이터"),
          ListTile(
            title: const Text("전체 데이터 백업"),
            subtitle: const Text("JSON 파일로 내보내기"),
            onTap: s.exportAllBackup,
          ),
          ListTile(
            title: const Text("태그셋 가져오기"),
            subtitle: const Text("JSON 파일 불러오기"),
            onTap: () async {
              String res = await s.importPromptSet();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res)));
              }
            },
          ),
          ListTile(
            title: const Text("캐시 삭제"),
            onTap: () {
              s.clearCache();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("캐시가 삭제되었습니다.")));
            },
          ),
          ListTile(
            title: const Text("초기화 (모든 데이터 삭제)"),
            onTap: () => _resetAll(context, s),
            textColor: Colors.red,
          ),

          // 5. 정보 및 링크
          _title("정보"),
          // [New] 개발자 페이지 링크
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text("개발자 페이지 바로가기"),
            subtitle: const Text("GitHub: Android_PM"),
            onTap: () async {
              final url = Uri.parse("https://github.com/squirrel765/Android_PM");
              try {
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                } else {
                  throw 'Could not launch $url';
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("링크를 열 수 없습니다.")));
                }
              }
            },
          ),
          const ListTile(title: Text("버전"), subtitle: Text("1.2.0")),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _title(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2E5BFF))));

  String _getWeightStyleName(WeightStyle s) {
    switch (s) {
      case WeightStyle.standard: return "WebUI / ComfyUI ((tag:1.x))";
      case WeightStyle.colon: return "NAI Custom (1.x::tag)";
      case WeightStyle.novelAi: return "NAI Original ({tag})";
    }
  }

  void _showThemeDialog(BuildContext context, AppState s) {
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text("테마 선택"),
        children: [
          SimpleDialogOption(onPressed: () { s.changeTheme(ThemeMode.light); Navigator.pop(context); }, child: const Text("라이트 모드")),
          SimpleDialogOption(onPressed: () { s.changeTheme(ThemeMode.dark); Navigator.pop(context); }, child: const Text("다크 모드")),
          SimpleDialogOption(onPressed: () { s.changeTheme(ThemeMode.system); Navigator.pop(context); }, child: const Text("시스템 설정")),
        ],
      ),
    );
  }

  // [New] 가중치 스타일 선택 다이얼로그
  void _showWeightStyleDialog(BuildContext context, AppState s) {
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text("가중치 스타일"),
        children: [
          SimpleDialogOption(
              onPressed: () { s.changeWeightStyle(WeightStyle.standard); Navigator.pop(context); },
              child: const Text("WebUI / ComfyUI\n예: (tag:1.2)")
          ),
          SimpleDialogOption(
              onPressed: () { s.changeWeightStyle(WeightStyle.colon); Navigator.pop(context); },
              child: const Text("NAI Custom\n예: 1.2::tag")
          ),
          SimpleDialogOption(
              onPressed: () { s.changeWeightStyle(WeightStyle.novelAi); Navigator.pop(context); },
              child: const Text("NAI Original\n예: {{tag}}")
          ),
        ],
      ),
    );
  }

  void _toggleLock(BuildContext context, AppState s, bool v) {
    if (v) {
      _setPattern(context, s, enable: true);
    } else {
      _auth(context, s, () => s.setLockSettings(useLock: false, useBio: false));
    }
  }

  void _toggleBio(BuildContext context, AppState s, bool v) {
    _auth(context, s, () => s.setLockSettings(useLock: true, useBio: v));
  }

  void _auth(BuildContext context, AppState s, VoidCallback onSuccess) async {
    final LocalAuthentication auth = LocalAuthentication();
    try {
      if (await auth.authenticate(localizedReason: '인증', options: const AuthenticationOptions(biometricOnly: true))) {
        onSuccess();
      }
    } catch (_) {
      _verifyPattern(context, s, onSuccess);
    }
  }

  void _verifyPattern(BuildContext context, AppState s, VoidCallback onSuccess) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("패턴 확인"),
        content: SizedBox(
          height: 300,
          width: 300,
          child: PatternLock(
            dimension: 3,
            onInputComplete: (input) {
              if (input.join() == s.lockPattern) {
                Navigator.pop(context);
                onSuccess();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("불일치")));
              }
            },
          ),
        ),
      ),
    );
  }

  void _setPattern(BuildContext context, AppState s, {bool enable = false}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("새 패턴 입력"),
        content: SizedBox(
          height: 300,
          width: 300,
          child: PatternLock(
            dimension: 3,
            onInputComplete: (input) {
              s.setLockSettings(useLock: true, useBio: s.useBio, pattern: input);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("설정됨")));
            },
          ),
        ),
      ),
    );
  }

  void _resetAll(BuildContext context, AppState s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("초기화"),
        content: const Text("정말 모든 데이터를 삭제하시겠습니까?\n이 작업은 되돌릴 수 없습니다."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("취소")),
          TextButton(
            onPressed: () {
              s.clearAllData();
              Navigator.pop(context);
            },
            child: const Text("삭제", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  void _addNewPromptSet(BuildContext context, AppState s) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("새 태그 세트"),
        content: TextField(controller: c, decoration: const InputDecoration(hintText: "세트 이름 (예: 캐릭터)")),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (c.text.isNotEmpty) {
                // 빈 세트 생성
                final newSet = PromptSet(name: c.text, categories: {});
                // AppState에 추가하는 로직은 updatePromptSet을 응용하거나 새로 추가해야 함.
                // 여기서는 기존 목록에 추가하고 update 호출
                s.promptSets.add(newSet);
                s.updatePromptSet(newSet, newSet); // 저장 트리거
                Navigator.pop(d);
              }
            },
            child: const Text("생성"),
          )
        ],
      ),
    );
  }

  void _deletePromptSet(BuildContext context, AppState s, PromptSet ps) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("삭제"),
        content: Text("'${ps.name}' 세트를 삭제하시겠습니까?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
          TextButton(
            onPressed: () {
              s.deletePromptSet(ps);
              Navigator.pop(d);
            },
            child: const Text("삭제", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// --- 태그 세트 편집기 (서브 페이지) ---
class PromptSetEditor extends StatefulWidget {
  final PromptSet promptSet;
  const PromptSetEditor({super.key, required this.promptSet});

  @override
  State<PromptSetEditor> createState() => _PromptSetEditorState();
}

class _PromptSetEditorState extends State<PromptSetEditor> {
  late PromptSet _editingSet;

  @override
  void initState() {
    super.initState();
    _editingSet = widget.promptSet;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: Text(_editingSet.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () {
              s.updatePromptSet(widget.promptSet, _editingSet);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("저장되었습니다.")));
            },
          )
        ],
      ),
      body: ListView(
        children: [
          ..._editingSet.categories.keys.map((cat) => ExpansionTile(
            title: Text(cat, style: const TextStyle(fontWeight: FontWeight.bold)),
            children: [
              // 태그 리스트
              ..._editingSet.categories[cat]!.map((tag) => ListTile(
                title: Text(tag.english),
                subtitle: Text(tag.korean),
                trailing: IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                  onPressed: () => setState(() {
                    _editingSet.categories[cat]!.remove(tag);
                  }),
                ),
              )),
              // 태그 추가 버튼
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: FilledButton.icon(
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text("태그 추가"),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E5BFF).withOpacity(0.1), foregroundColor: const Color(0xFF2E5BFF)),
                  onPressed: () => _addTag(cat),
                ),
              )
            ],
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteCategory(cat),
            ),
          )),
          ListTile(
            leading: const Icon(Icons.add, color: Color(0xFF2E5BFF)),
            title: const Text("새 카테고리 추가"),
            onTap: _addCategory,
          )
        ],
      ),
    );
  }

  void _addCategory() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("카테고리 추가"),
        content: TextField(controller: c, decoration: const InputDecoration(hintText: "카테고리 이름")),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (c.text.isNotEmpty) {
                setState(() => _editingSet.categories[c.text] = []);
                Navigator.pop(d);
              }
            },
            child: const Text("추가"),
          )
        ],
      ),
    );
  }

  void _deleteCategory(String cat) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("삭제"),
        content: Text("'$cat' 카테고리를 삭제하시겠습니까? 포함된 태그도 모두 삭제됩니다."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
          TextButton(
            onPressed: () {
              setState(() => _editingSet.categories.remove(cat));
              Navigator.pop(d);
            },
            child: const Text("삭제", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _addTag(String cat) {
    final eC = TextEditingController();
    final kC = TextEditingController();
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("태그 추가"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: eC, decoration: const InputDecoration(labelText: "영어 (English)")),
            TextField(controller: kC, decoration: const InputDecoration(labelText: "한글 (Korean)")),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (eC.text.isNotEmpty) {
                setState(() => _editingSet.categories[cat]!.add(Tag(english: eC.text, korean: kC.text)));
                Navigator.pop(d);
              }
            },
            child: const Text("추가"),
          )
        ],
      ),
    );
  }
}