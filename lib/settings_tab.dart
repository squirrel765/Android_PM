import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pattern_lock/pattern_lock.dart'; // [필수]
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
          const Divider(),
          _title("데이터 관리"),
          _tile(Icons.backup_outlined, "백업 내보내기", "전체 데이터 저장", () => s.exportAllBackup()),
          _tile(Icons.upload_file, "JSON 태그 가져오기", "커스텀 태그 추가", () => s.importPromptSet()),
          ListTile(
            leading: const Icon(Icons.edit_note, color: Colors.black87),
            title: const Text("태그 세트 관리"),
            subtitle: const Text("태그 세트 수정 및 삭제"),
            onTap: () => _showTagSetManager(context, s),
          ),
          _tile(Icons.restore, "기본 태그 복구", "초기 상태로 되돌리기", () => s.resetDefaultPromptSet()),
          _tile(Icons.cleaning_services, "캐시 비우기", "메모리 최적화", () => s.clearCache()),
          const Divider(),
          _title("일반 설정"),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text("테마 설정"),
            trailing: DropdownButton<ThemeMode>(
              value: s.themeMode,
              items: const [
                DropdownMenuItem(value: ThemeMode.system, child: Text("시스템")),
                DropdownMenuItem(value: ThemeMode.light, child: Text("라이트")),
                DropdownMenuItem(value: ThemeMode.dark, child: Text("다크")),
              ],
              onChanged: (v) => s.changeTheme(v!),
            ),
          ),
          const Divider(),
          _title("위험 구역"),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text("앱 초기화", style: TextStyle(color: Colors.red)),
            onTap: () => _reset(context, s),
          ),
        ],
      ),
    );
  }

  Widget _title(String t) => Padding(padding: const EdgeInsets.all(16), child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2E5BFF))));
  Widget _tile(IconData i, String t, String d, VoidCallback onTap) => ListTile(leading: Icon(i, color: Colors.black87), title: Text(t), subtitle: Text(d), onTap: onTap);

  void _toggleLock(BuildContext context, AppState s, bool value) {
    if (value) {
      if (s.lockPattern == null) {
        _setPattern(context, s, enableLock: true);
      } else {
        s.setLockSettings(useLock: true, useBio: s.useBio);
      }
    } else {
      s.setLockSettings(useLock: false, useBio: false);
    }
  }

  void _toggleBio(BuildContext context, AppState s, bool value) async {
    if (value) {
      final auth = LocalAuthentication();
      bool can = await auth.canCheckBiometrics;
      if (can) {
        bool didAuth = await auth.authenticate(localizedReason: "생체 인식을 활성화합니다.");
        if (didAuth) s.setLockSettings(useLock: true, useBio: true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("생체 인식을 사용할 수 없는 기기입니다.")));
      }
    } else {
      s.setLockSettings(useLock: true, useBio: false);
    }
  }

  // [변경] 패턴 설정 (2단계 확인: 입력 -> 재입력)
  void _setPattern(BuildContext context, AppState s, {bool enableLock = false}) {
    List<int>? firstPattern;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (d) => StatefulBuilder(
        builder: (ctx, setState) {
          String title = firstPattern == null ? "새 패턴 입력" : "패턴 확인";
          String subtitle = firstPattern == null ? "최소 4개 이상의 점을 연결하세요" : "동일한 패턴을 다시 그려주세요";
          Color subColor = Colors.grey;

          void onComplete(List<int> pattern) {
            if (pattern.length < 4) {
              setState(() {
                subtitle = "너무 짧습니다. 4개 이상 연결해주세요.";
                subColor = Colors.red;
              });
              return;
            }

            if (firstPattern == null) {
              // 첫 번째 입력 완료
              setState(() => firstPattern = pattern);
            } else {
              // 두 번째 입력 (확인)
              if (firstPattern!.join() == pattern.join()) {
                Navigator.pop(d);
                s.setLockSettings(useLock: enableLock || s.useLock, useBio: s.useBio, pattern: pattern);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("패턴이 설정되었습니다.")));
              } else {
                setState(() {
                  subtitle = "패턴이 일치하지 않습니다. 다시 시도해주세요.";
                  subColor = Colors.red;
                  firstPattern = null; // 초기화
                });
              }
            }
          }

          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              height: 320,
              width: 300,
              child: Column(
                children: [
                  Text(subtitle, style: TextStyle(color: subColor, fontSize: 13)),
                  const SizedBox(height: 10),
                  Expanded(
                    child: PatternLock(
                      selectedColor: const Color(0xFF2E5BFF),
                      pointRadius: 8,
                      showInput: true,
                      dimension: 3,
                      relativePadding: 0.7,
                      selectThreshold: 25,
                      fillPoints: true,
                      onInputComplete: onComplete,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
            ],
          );
        },
      ),
    );
  }

  void _showTagSetManager(BuildContext context, AppState s) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("태그 세트 선택"),
        content: SizedBox(
          width: double.maxFinite,
          child: s.promptSets.isEmpty ? const Text("데이터 없음") : ListView.builder(
            shrinkWrap: true,
            itemCount: s.promptSets.length,
            itemBuilder: (c, i) {
              final set = s.promptSets[i];
              return ListTile(
                title: Text(set.name),
                trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () { s.deletePromptSet(set); Navigator.pop(ctx); }),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (c) => EditPromptSetScreen(promptSet: set)));
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("닫기"))],
      ),
    );
  }

  void _reset(BuildContext context, AppState s) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("전체 초기화"),
        content: const Text("모든 데이터가 영구 삭제됩니다."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
          TextButton(onPressed: () { s.clearAllData(); Navigator.pop(d); }, child: const Text("초기화", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}

class EditPromptSetScreen extends StatefulWidget {
  final PromptSet promptSet;
  const EditPromptSetScreen({super.key, required this.promptSet});
  @override State<EditPromptSetScreen> createState() => _EditPromptSetScreenState();
}

class _EditPromptSetScreenState extends State<EditPromptSetScreen> {
  late PromptSet _editingSet;

  @override
  void initState() {
    super.initState();
    _editingSet = PromptSet(
      name: widget.promptSet.name,
      categories: Map<String, List<Tag>>.from(widget.promptSet.categories.map((k, v) => MapEntry(k, List<Tag>.from(v)))),
      isDefault: widget.promptSet.isDefault,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${_editingSet.name} 편집"),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () {
              context.read<AppState>().updatePromptSet(widget.promptSet, _editingSet);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("저장되었습니다.")));
            },
          )
        ],
      ),
      body: ListView(
        children: [
          ..._editingSet.categories.keys.map((cat) => ExpansionTile(
            title: Text(cat, style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => setState(() => _editingSet.categories.remove(cat))),
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ..._editingSet.categories[cat]!.map((tag) => InputChip(
                      label: Text("${tag.english} (${tag.korean})"),
                      onDeleted: () => setState(() => _editingSet.categories[cat]!.remove(tag)),
                    )),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: const Text("태그 추가"),
                      onPressed: () => _addTag(cat),
                    )
                  ],
                ),
              )
            ],
          )),
          ListTile(
            leading: const Icon(Icons.add, color: Color(0xFF2E5BFF)),
            title: const Text("새 카테고리 추가"),
            onTap: _addCat,
          )
        ],
      ),
    );
  }

  void _addCat() {
    final c = TextEditingController();
    showDialog(context: context, builder: (d) => AlertDialog(title: const Text("카테고리 추가"), content: TextField(controller: c, decoration: const InputDecoration(hintText: "카테고리 이름")), actions: [ElevatedButton(onPressed: () { if(c.text.isNotEmpty) setState(() => _editingSet.categories[c.text] = []); Navigator.pop(d); }, child: const Text("추가"))]));
  }

  void _addTag(String cat) {
    final eC = TextEditingController();
    final kC = TextEditingController();
    showDialog(context: context, builder: (d) => AlertDialog(title: const Text("태그 추가"), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: eC, decoration: const InputDecoration(labelText: "영어 (English)")), TextField(controller: kC, decoration: const InputDecoration(labelText: "한글 (Korean)"))]), actions: [ElevatedButton(onPressed: () { if(eC.text.isNotEmpty) { setState(() => _editingSet.categories[cat]!.add(Tag(english: eC.text, korean: kC.text))); Navigator.pop(d); } }, child: const Text("추가"))]));
  }
}