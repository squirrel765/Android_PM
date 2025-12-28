import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pattern_lock/pattern_lock.dart';
import 'models.dart';
import 'app_state.dart';
import 'gallery_tab.dart';
import 'settings_tab.dart';
import 'common_widgets.dart'; // [필수] 커스텀 드로어 위젯 포함

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    const seedColor = Color(0xFF2E5BFF);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Prompt Helper',
      // [1] 라이트 테마
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleTextStyle: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
          iconTheme: IconThemeData(color: Colors.black),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      // [2] 다크 테마 (가독성 및 통일감 개선)
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: seedColor,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E1E1E),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.white.withOpacity(0.1)),
          ),
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: Color(0xFF1E1E1E),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF1E1E1E),
          indicatorColor: seedColor.withOpacity(0.4),
        ),
      ),
      themeMode: state.themeMode,
      // [3] 잠금 화면 분기 처리
      home: state.useLock && state.isLocked
          ? const LockScreen()
          : const SplashScreen(),
    );
  }
}

// --- [4] 패턴 잠금 화면 (중앙 정렬) ---
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final LocalAuthentication auth = LocalAuthentication();
  String _message = "패턴을 그려주세요";
  Color _messageColor = Colors.white;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = context.read<AppState>();
      if (s.useBio) _authBio();
    });
  }

  Future<void> _authBio() async {
    try {
      final bool didAuthenticate = await auth.authenticate(
        localizedReason: '잠금 해제',
        options: const AuthenticationOptions(biometricOnly: true),
      );
      if (didAuthenticate && mounted) {
        context.read<AppState>().unlockApp();
      }
    } catch (_) {}
  }

  void _checkPattern(List<int> input) {
    final s = context.read<AppState>();
    final inputStr = input.join();

    if (inputStr == s.lockPattern) {
      s.unlockApp();
    } else {
      setState(() {
        _message = "패턴이 일치하지 않습니다.";
        _messageColor = Colors.redAccent;
      });
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) setState(() {
          _message = "패턴을 그려주세요";
          _messageColor = Colors.white;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      backgroundColor: const Color(0xFF2E5BFF),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 60, color: Colors.white),
              const SizedBox(height: 20),
              Text(
                _message,
                style: TextStyle(color: _messageColor, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),

              // 패턴 락 위젯 중앙 배치
              Container(
                width: 300,
                height: 300,
                alignment: Alignment.center,
                child: PatternLock(
                  selectedColor: Colors.white,
                  notSelectedColor: Colors.white30,
                  pointRadius: 8,
                  showInput: true,
                  dimension: 3,
                  relativePadding: 0.7,
                  selectThreshold: 25,
                  fillPoints: true,
                  onInputComplete: _checkPattern,
                ),
              ),

              const SizedBox(height: 30),
              if (s.useBio)
                IconButton(
                  onPressed: _authBio,
                  icon: const Icon(Icons.fingerprint, color: Colors.white, size: 40),
                  tooltip: "생체 인식",
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- [5] 스플래시 화면 ---
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MyHomePage()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E5BFF),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.auto_awesome, size: 80, color: Colors.white),
            const SizedBox(height: 20),
            const Text(
              "Prompt Helper",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

// --- [6] 메인 홈 (탭 네비게이션) ---
class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: IndexedStack(
        index: state.currentTabIndex,
        children: [
          const EditorTab(),
          const GalleryTab(), // gallery_tab.dart
          const SavedTab(),
          const MemoTab(),
          const SettingsTab(), // settings_tab.dart
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: state.currentTabIndex,
        onDestinationSelected: (i) => state.setTabIndex(i),
        backgroundColor: Theme.of(context).cardTheme.color,
        indicatorColor: const Color(0xFFE3F2FD),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.edit_note), label: "에디터"),
          NavigationDestination(icon: Icon(Icons.photo_library_outlined), label: "갤러리"),
          NavigationDestination(icon: Icon(Icons.folder_open), label: "보관함"),
          NavigationDestination(icon: Icon(Icons.description_outlined), label: "메모"),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: "설정"),
        ],
      ),
    );
  }
}

// --- [7] 에디터 탭 ---
class EditorTab extends StatefulWidget {
  const EditorTab({super.key});
  @override
  State<EditorTab> createState() => _EditorTabState();
}

class _EditorTabState extends State<EditorTab> {
  final _searchC = TextEditingController();
  String? _selCat;
  List<Tag> _sug = [];

  @override
  void initState() {
    super.initState();
    _searchC.addListener(() {
      final s = context.read<AppState>();
      setState(() {
        _sug = _searchC.text.isEmpty
            ? []
            : s.allTags.where((t) => t.contains(_searchC.text)).toList();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final tags = _searchC.text.isNotEmpty ? _sug : (s.allCategories[_selCat] ?? []);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("에디터"),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            tooltip: "프리셋",
            onPressed: () => _showPresetSheet(s),
          ),
          IconButton(
            icon: const Icon(Icons.save_alt),
            tooltip: "저장",
            onPressed: () => _showSaveSheet(s),
          )
        ],
      ),
      body: Column(
        children: [
          // 프롬프트 보드
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 100,
                  width: double.infinity,
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: s.currentTags
                          .map((pt) => Chip(
                        label: Text(
                          pt.getFormattedText(s.weightStyle),
                          style: const TextStyle(
                              color: Color(0xFF1565C0), fontWeight: FontWeight.w600),
                        ),
                        backgroundColor: Colors.white,
                        deleteIconColor: const Color(0xFF1565C0),
                        onDeleted: () => s.removeTagFromCurrent(pt),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide.none),
                      ))
                          .toList(),
                    ),
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => s.clearCurrentPrompt(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text("초기화"),
                      style: TextButton.styleFrom(foregroundColor: Colors.grey),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(
                            text: s.currentTags
                                .map((pt) => pt.getFormattedText(s.weightStyle))
                                .join(', ')));
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text("복사되었습니다.")));
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text("복사"),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E5BFF)),
                    ),
                  ],
                )
              ],
            ),
          ),
          // 검색창
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchC,
              decoration: InputDecoration(
                hintText: "태그 또는 한국어 검색...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: isDark ? Colors.grey[800] : Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // 카테고리 칩
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: s.allCategories.keys
                  .map((c) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(c),
                  selected: _selCat == c,
                  onSelected: (v) => setState(() => _selCat = v ? c : null),
                  selectedColor: const Color(0xFF2E5BFF),
                  labelStyle: TextStyle(
                      color: _selCat == c ? Colors.white : (isDark ? Colors.white70 : Colors.black87)),
                  backgroundColor: isDark ? Colors.white12 : Colors.white,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),
          // 태그 그리드
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 2.0,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: tags.length,
              itemBuilder: (ctx, i) => InkWell(
                onTap: () => s.addTagToCurrent(tags[i]),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 5,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(tags[i].english,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(tags[i].korean,
                          style: TextStyle(
                              fontSize: 10, color: Colors.grey[600]),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPresetSheet(AppState s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("프리셋 관리", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Color(0xFF2E5BFF), size: 32),
                  onPressed: () {
                    final c = TextEditingController();
                    showDialog(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: const Text("프리셋 저장"),
                        content: TextField(controller: c, decoration: const InputDecoration(hintText: "이름 입력")),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
                          ElevatedButton(
                              onPressed: () {
                                if (c.text.isNotEmpty) s.addPreset(c.text);
                                Navigator.pop(d);
                              },
                              child: const Text("저장")),
                        ],
                      ),
                    );
                  },
                )
              ],
            ),
            const Divider(),
            Expanded(
              child: s.presets.isEmpty
                  ? const Center(child: Text("저장된 프리셋이 없습니다."))
                  : ListView.builder(
                itemCount: s.presets.length,
                itemBuilder: (cc, i) => ListTile(
                  title: Text(s.presets[i].name),
                  subtitle: Text("${s.presets[i].tags.length} 태그"),
                  trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => s.deletePreset(s.presets[i])),
                  onTap: () {
                    s.applyPreset(s.presets[i]);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSaveSheet(AppState s) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView(
        children: [
          const ListTile(
              title: Text("어디에 저장할까요?", style: TextStyle(fontWeight: FontWeight.bold))),
          ...s.savedPromptFolders.map((f) => ListTile(
            leading: const Icon(Icons.folder, color: Color(0xFF2E5BFF)),
            title: Text(f.name),
            onTap: () {
              s.saveCurrentPromptToFolder(f);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("저장되었습니다.")));
            },
          )),
        ],
      ),
    );
  }
}

// --- [8] 보관함 탭 (커스텀 드로어 + 아이콘 적용) ---
class SavedTab extends StatefulWidget {
  const SavedTab({super.key});
  @override
  State<SavedTab> createState() => _SavedTabState();
}

class _SavedTabState extends State<SavedTab> {
  final Set<String> _selIds = {};
  bool _isMode = false;

  void _toggle(String id) {
    setState(() {
      if (_selIds.contains(id)) _selIds.remove(id);
      else _selIds.add(id);
      if (_selIds.isEmpty) _isMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cur = s.savedPromptFolders.firstWhere(
            (f) => f.id == s.selectedSavedFolderId,
        orElse: () => s.savedPromptFolders.first);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isMode ? "${_selIds.length}개 선택됨" : cur.name),
        leading: _isMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => setState(() { _isMode = false; _selIds.clear(); }),
        ) : null,
        actions: _isMode
            ? [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: "내보내기",
            onPressed: () => _exportSelected(s, cur),
          ),
          IconButton(
              icon: const Icon(Icons.move_to_inbox),
              tooltip: "이동",
              onPressed: () => _moveDialog(s, cur)),
          IconButton(
              icon: const Icon(Icons.delete),
              tooltip: "삭제",
              onPressed: () {
                s.deleteSavedItems(_selIds.toList(), cur);
                setState(() { _isMode = false; _selIds.clear(); });
              }),
        ]
            : null,
      ),
      // [커스텀 드로어 + 아이콘 적용]
      drawer: Drawer(
        child: Column(
          children: [
            const CustomDrawerHeader(
              title: "보관함 폴더",
              subtitle: "프롬프트 컬렉션 관리",
              icon: Icons.folder_special, // 보관함 아이콘
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...s.savedPromptFolders.map((f) => ListTile(
                    leading: const Icon(Icons.folder_open),
                    title: Text(f.name),
                    selected: s.selectedSavedFolderId == f.id,
                    selectedTileColor: isDark ? Colors.white12 : const Color(0xFFE3F2FD),
                    onTap: () {
                      s.selectSavedFolder(f.id);
                      Navigator.pop(context);
                    },
                    onLongPress: () => _showFolderDialog(context, s, f.id, f.name, "saved"),
                  )),
                  ListTile(
                      leading: const Icon(Icons.add, color: Color(0xFF2E5BFF)),
                      title: const Text("새 폴더 추가",
                          style: TextStyle(color: Color(0xFF2E5BFF), fontWeight: FontWeight.bold)),
                      onTap: () => _addNewFolder(s)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: ListView.builder(
        itemCount: cur.items.length,
        itemBuilder: (ctx, i) {
          final item = cur.items[i];
          final sel = _selIds.contains(item.id);
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: sel ? const BorderSide(color: Color(0xFF2E5BFF), width: 1.5) : BorderSide.none,
            ),
            child: ListTile(
              title: Text(item.english, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(item.review.isNotEmpty ? item.review : item.korean, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: sel ? const Icon(Icons.check_circle, color: Color(0xFF2E5BFF)) : null,
              onLongPress: () => setState(() { _isMode = true; _selIds.add(item.id); }),
              onTap: () {
                if (_isMode) {
                  _toggle(item.id);
                } else {
                  s.loadFromText(item.english);
                  s.setTabIndex(0);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("에디터에 적용되었습니다.")));
                }
              },
            ),
          );
        },
      ),
    );
  }

  void _exportSelected(AppState s, SavedPromptFolder cur) async {
    final ids = _selIds.toList();
    if (ids.isEmpty) return;
    String result = await s.exportSavedPrompts(ids, cur);
    if (!mounted) return;
    if (result == "성공") {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("내보내기 완료")));
      setState(() { _isMode = false; _selIds.clear(); });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("내보내기 취소됨")));
    }
  }

  void _moveDialog(AppState s, SavedPromptFolder cur) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("이동"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: s.savedPromptFolders
                .map((f) => ListTile(
              title: Text(f.name),
              onTap: () {
                s.moveSavedItems(_selIds.toList(), cur, f);
                Navigator.pop(d);
                setState(() { _isMode = false; _selIds.clear(); });
              },
            ))
                .toList(),
          ),
        ),
      ),
    );
  }

  void _addNewFolder(AppState s) {
    final c = TextEditingController();
    showDialog(context: context, builder: (d) => AlertDialog(title: const Text("새 폴더"), content: TextField(controller: c, autofocus: true), actions: [ElevatedButton(onPressed: () { if (c.text.isNotEmpty) s.addSavedPromptFolder(c.text); Navigator.pop(d); }, child: const Text("추가"))]));
  }
}

// --- [9] 메모장 탭 (커스텀 드로어 + 아이콘 적용) ---
class MemoTab extends StatefulWidget {
  const MemoTab({super.key});
  @override
  State<MemoTab> createState() => _MemoTabState();
}

class _MemoTabState extends State<MemoTab> {
  final Set<String> _selIds = {};
  bool _isMode = false;

  void _toggle(String id) {
    setState(() {
      if (_selIds.contains(id)) _selIds.remove(id);
      else _selIds.add(id);
      if (_selIds.isEmpty) _isMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cur = s.memoFolders.firstWhere(
            (f) => f.id == s.selectedMemoFolderId,
        orElse: () => s.memoFolders.first);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isMode ? "${_selIds.length}개 선택됨" : cur.name),
        leading: _isMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => setState(() { _isMode = false; _selIds.clear(); }),
        ) : null,
        actions: _isMode
            ? [
          IconButton(
              icon: const Icon(Icons.move_to_inbox),
              onPressed: () => _moveDialog(s, cur)),
          IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                s.deleteMemoItems(_selIds.toList(), cur);
                setState(() { _isMode = false; _selIds.clear(); });
              }),
        ]
            : [
          IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => s.addMemo(cur, "새 메모"))
        ],
      ),
      // [커스텀 드로어 + 아이콘 적용]
      drawer: Drawer(
        child: Column(
          children: [
            const CustomDrawerHeader(
              title: "메모 그룹",
              subtitle: "나만의 기록 공간",
              icon: Icons.note_alt, // 메모 아이콘
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...s.memoFolders.map((f) => ListTile(
                    leading: const Icon(Icons.folder_copy_outlined),
                    title: Text(f.name),
                    selected: s.selectedMemoFolderId == f.id,
                    selectedTileColor: isDark ? Colors.white12 : const Color(0xFFE3F2FD),
                    onTap: () {
                      s.selectMemoFolder(f.id);
                      Navigator.pop(context);
                    },
                    onLongPress: () => _showFolderDialog(context, s, f.id, f.name, "memo"),
                  )),
                  ListTile(
                      leading: const Icon(Icons.add, color: Color(0xFF2E5BFF)),
                      title: const Text("새 그룹 추가",
                          style: TextStyle(color: Color(0xFF2E5BFF), fontWeight: FontWeight.bold)),
                      onTap: () => _addNewFolder(s)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: ListView.builder(
        itemCount: cur.items.length,
        itemBuilder: (ctx, i) {
          final item = cur.items[i];
          final sel = _selIds.contains(item.id);
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: sel ? const BorderSide(color: Color(0xFF2E5BFF), width: 1.5) : BorderSide.none,
            ),
            child: ListTile(
              title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                  item.content.replaceAll('\n', ' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis
              ),
              trailing: sel ? const Icon(Icons.check_circle, color: Color(0xFF2E5BFF)) : null,
              onLongPress: () => setState(() { _isMode = true; _selIds.add(item.id); }),
              onTap: () {
                if (_isMode) {
                  _toggle(item.id);
                } else {
                  Navigator.push(context, MaterialPageRoute(builder: (c) => MemoViewer(folder: cur, item: item)));
                }
              },
            ),
          );
        },
      ),
    );
  }

  void _moveDialog(AppState s, MemoFolder cur) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("이동"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: s.memoFolders.map((f) => ListTile(
              title: Text(f.name),
              onTap: () {
                s.moveMemoItems(_selIds.toList(), cur, f);
                Navigator.pop(d);
                setState(() { _isMode = false; _selIds.clear(); });
              },
            )).toList(),
          ),
        ),
      ),
    );
  }

  void _addNewFolder(AppState s) {
    final c = TextEditingController();
    showDialog(context: context, builder: (d) => AlertDialog(title: const Text("새 그룹"), content: TextField(controller: c, autofocus: true), actions: [ElevatedButton(onPressed: () { if (c.text.isNotEmpty) s.addMemoFolder(c.text); Navigator.pop(d); }, child: const Text("추가"))]));
  }
}

// 메모 뷰어
class MemoViewer extends StatelessWidget {
  final MemoFolder folder;
  final MemoItem item;
  const MemoViewer({super.key, required this.folder, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: Markdown(
        data: item.content,
        selectable: true,
        padding: const EdgeInsets.all(16),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => MemoEditor(folder: folder, item: item))),
        backgroundColor: const Color(0xFF2E5BFF),
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}

// 메모 에디터
class MemoEditor extends StatefulWidget {
  final MemoFolder folder;
  final MemoItem item;
  const MemoEditor({super.key, required this.folder, required this.item});

  @override
  State<MemoEditor> createState() => _MemoEditorState();
}

class _MemoEditorState extends State<MemoEditor> {
  late TextEditingController _titleC;
  late TextEditingController _contentC;

  @override
  void initState() {
    super.initState();
    _titleC = TextEditingController(text: widget.item.title);
    _contentC = TextEditingController(text: widget.item.content);
  }

  @override
  void dispose() {
    _titleC.dispose();
    _contentC.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.read<AppState>();
    s.updateMemo(widget.folder, widget.item, _titleC.text, _contentC.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            _save();
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => MemoViewer(folder: widget.folder, item: widget.item)));
          },
        ),
        title: TextField(
          controller: _titleC,
          decoration: const InputDecoration(border: InputBorder.none, hintText: "제목 입력"),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () {
              _save();
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => MemoViewer(folder: widget.folder, item: widget.item)));
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _contentC,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: "내용을 입력하세요 (Markdown 지원)..."
          ),
        ),
      ),
    );
  }
}

// 공통 폴더 다이얼로그
void _showFolderDialog(BuildContext context, AppState s, String id, String currentName, String type) {
  if (id == 'default' || id == 'history' || id == 'memo') {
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
              final c = TextEditingController(text: currentName);
              showDialog(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text("이름 변경"),
                  content: TextField(controller: c, autofocus: true),
                  actions: [
                    ElevatedButton(onPressed: () {
                      if (c.text.isNotEmpty) {
                        if (type == "saved") s.renameSavedFolder(id, c.text);
                        else if (type == "memo") s.renameMemoFolder(id, c.text);
                      }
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
                  content: const Text("폴더를 삭제하시겠습니까? 내부 아이템은 기본 폴더로 이동됩니다."),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d), child: const Text("취소")),
                    TextButton(
                      onPressed: () {
                        if (type == "saved") s.deleteSavedFolder(s.savedPromptFolders.firstWhere((f) => f.id == id));
                        else if (type == "memo") s.deleteMemoFolder(s.memoFolders.firstWhere((f) => f.id == id));
                        Navigator.pop(d);
                      },
                      child: const Text("삭제", style: TextStyle(color: Colors.red)),
                    ),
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