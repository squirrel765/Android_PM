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
import 'common_widgets.dart';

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
      // [로직] 최초 실행(온보딩) -> 잠금 화면 -> 메인 화면 순서
      home: state.isFirstRun
          ? const OnboardingScreen()
          : (state.useLock && state.isLocked ? const LockScreen() : const SplashScreen()),
    );
  }
}

// --- [1] 온보딩 스크린 (최초 실행 가이드) ---
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final pages = [
      _buildPage(
        icon: Icons.auto_awesome,
        title: "환영합니다!",
        content: "Prompt Helper는 AI 그림 생성을 위한\n강력한 프롬프트 관리 도구입니다.",
      ),
      _buildThemePage(s),
      _buildStylePage(s),
      _buildPage(
        icon: Icons.check_circle_outline,
        title: "준비 완료",
        content: "이제 나만의 프롬프트를\n쉽고 빠르게 관리해보세요!",
        isLast: true,
        onDone: () => s.completeOnboarding(),
      ),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: pages,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(pages.length, (index) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _currentPage == index ? const Color(0xFF2E5BFF) : Colors.grey.withOpacity(0.3),
                      ),
                    )),
                  ),
                  if (_currentPage < pages.length - 1)
                    TextButton(
                      onPressed: () => _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease),
                      child: const Text("다음"),
                    ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPage({required IconData icon, required String title, required String content, bool isLast = false, VoidCallback? onDone}) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 100, color: const Color(0xFF2E5BFF)),
          const SizedBox(height: 40),
          Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Text(content, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.grey)),
          if (isLast) ...[
            const SizedBox(height: 60),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(onPressed: onDone, style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E5BFF)), child: const Text("시작하기")),
            )
          ]
        ],
      ),
    );
  }

  Widget _buildThemePage(AppState s) {
    return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.palette_outlined, size: 80, color: Color(0xFF2E5BFF)),
                const SizedBox(height: 30),
                const Text("테마 설정", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 30),
                _optionBtn("라이트 모드", s.themeMode == ThemeMode.light, () { s.changeTheme(ThemeMode.light); setState((){}); }),
                const SizedBox(height: 10),
                _optionBtn("다크 모드", s.themeMode == ThemeMode.dark, () { s.changeTheme(ThemeMode.dark); setState((){}); }),
                const SizedBox(height: 10),
                _optionBtn("시스템 설정", s.themeMode == ThemeMode.system, () { s.changeTheme(ThemeMode.system); setState((){}); }),
              ],
            ),
          );
        }
    );
  }

  Widget _buildStylePage(AppState s) {
    return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.tune, size: 80, color: Color(0xFF2E5BFF)),
                const SizedBox(height: 30),
                const Text("어떤 가중치 스타일을\n사용하시나요?", textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 30),
                _optionBtn("WebUI / ComfyUI\n(tag:1.x)", s.weightStyle == WeightStyle.standard, () { s.changeWeightStyle(WeightStyle.standard); setState((){}); }),
                const SizedBox(height: 10),
                _optionBtn("NAI (NovelAI)\n1.x::tag", s.weightStyle == WeightStyle.colon, () { s.changeWeightStyle(WeightStyle.colon); setState((){}); }),
                const SizedBox(height: 10),
                _optionBtn("NAI Original\n{{tag}}", s.weightStyle == WeightStyle.novelAi, () { s.changeWeightStyle(WeightStyle.novelAi); setState((){}); }),
              ],
            ),
          );
        }
    );
  }

  Widget _optionBtn(String label, bool isSel, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(color: isSel ? const Color(0xFF2E5BFF) : Colors.grey.withOpacity(0.5), width: 2),
          backgroundColor: isSel ? const Color(0xFF2E5BFF).withOpacity(0.05) : null,
        ),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: isSel ? const Color(0xFF2E5BFF) : Colors.grey, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// --- [2] 패턴 잠금 화면 ---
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

// --- [3] 스플래시 화면 ---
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

// --- [4] 메인 홈 (탭 네비게이션) ---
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

// --- [5] 에디터 탭 ---
class EditorTab extends StatefulWidget {
  const EditorTab({super.key});
  @override
  State<EditorTab> createState() => _EditorTabState();
}

class _EditorTabState extends State<EditorTab> {
  final _searchC = TextEditingController();
  String? _selCat;
  PromptSet? _selectedPromptSet;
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

  void _showAllCategoriesSheet(Map<String, List<Tag>> categories) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, sc) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text("카테고리 전체 보기", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            Expanded(
              child: GridView.count(
                controller: sc,
                crossAxisCount: 3,
                childAspectRatio: 2.5,
                padding: const EdgeInsets.all(10),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: categories.keys.map((c) => ActionChip(
                  label: Text(c, overflow: TextOverflow.ellipsis),
                  backgroundColor: _selCat == c ? const Color(0xFF2E5BFF) : null,
                  labelStyle: TextStyle(color: _selCat == c ? Colors.white : null),
                  onPressed: () {
                    setState(() => _selCat = c);
                    Navigator.pop(ctx);
                  },
                )).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 가중치 조절 다이얼로그
  void _showWeightDialog(AppState s, PromptTag pt) {
    double val = pt.weight;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text("'${pt.tag.english}' 가중치"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("현재: ${val.toStringAsFixed(2)}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF2E5BFF))),
              const SizedBox(height: 20),
              Row(
                children: [
                  IconButton.filledTonal(
                    icon: const Icon(Icons.remove),
                    onPressed: () {
                      setDialogState(() {
                        val = (val - 0.1).clamp(0.1, 3.0);
                      });
                    },
                  ),
                  Expanded(
                    child: Slider(
                      value: val,
                      min: 0.1,
                      max: 2.5,
                      divisions: 24,
                      onChanged: (v) => setDialogState(() => val = v),
                    ),
                  ),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      setDialogState(() {
                        val = (val + 0.1).clamp(0.1, 3.0);
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [0.5, 1.0, 1.1, 1.2, 1.5].map((w) => TextButton(
                  onPressed: () => setDialogState(() => val = w),
                  child: Text("x$w"),
                  style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      backgroundColor: Colors.grey.withOpacity(0.1)
                  ),
                )).toList(),
              )
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("취소")),
            ElevatedButton(
              onPressed: () {
                s.updateTagWeight(pt, val);
                Navigator.pop(ctx);
              },
              child: const Text("적용"),
            ),
          ],
        ),
      ),
    );
  }

  // 가중치 스타일 변경 팝업
  void _showStyleSelector(AppState s) {
    showModalBottomSheet(context: context, builder: (ctx) => Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("가중치 스타일 선택", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ListTile(
            title: const Text("WebUI / ComfyUI"),
            subtitle: const Text("(tag:1.x)"),
            trailing: s.weightStyle == WeightStyle.standard ? const Icon(Icons.check, color: Color(0xFF2E5BFF)) : null,
            onTap: () { s.changeWeightStyle(WeightStyle.standard); Navigator.pop(ctx); },
          ),
          ListTile(
            title: const Text("NAI (NovelAI)"),
            subtitle: const Text("1.x::tag"),
            trailing: s.weightStyle == WeightStyle.colon ? const Icon(Icons.check, color: Color(0xFF2E5BFF)) : null,
            onTap: () { s.changeWeightStyle(WeightStyle.colon); Navigator.pop(ctx); },
          ),
          ListTile(
            title: const Text("NAI Original"),
            subtitle: const Text("{tag}"),
            trailing: s.weightStyle == WeightStyle.novelAi ? const Icon(Icons.check, color: Color(0xFF2E5BFF)) : null,
            onTap: () { s.changeWeightStyle(WeightStyle.novelAi); Navigator.pop(ctx); },
          ),
        ],
      ),
    ));
  }

  // [New] 새 태그 등록 팝업 (PromptSet 및 Category 선택)
  void _showAddTagDialog(AppState s) {
    final engC = TextEditingController(text: _searchC.text);
    final korC = TextEditingController();
    final catC = TextEditingController();

    PromptSet? selectedSet = s.promptSets.isNotEmpty ? s.promptSets.first : null;
    String selectedCat = "New Category";
    bool isNewCat = true;

    if (selectedSet != null && selectedSet.categories.isNotEmpty) {
      selectedCat = selectedSet.categories.keys.first;
      isNewCat = false;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("새 태그 저장"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<PromptSet>(
                      value: selectedSet,
                      decoration: const InputDecoration(labelText: "저장할 태그 세트"),
                      isExpanded: true,
                      items: s.promptSets.map((ps) => DropdownMenuItem(value: ps, child: Text(ps.name))).toList(),
                      onChanged: (v) {
                        setStateDialog(() {
                          selectedSet = v;
                          if (v != null && v.categories.isNotEmpty) {
                            selectedCat = v.categories.keys.first;
                            isNewCat = false;
                          } else {
                            selectedCat = "New Category";
                            isNewCat = true;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: isNewCat ? "New Category" : selectedCat,
                      decoration: const InputDecoration(labelText: "카테고리"),
                      isExpanded: true,
                      items: [
                        if (selectedSet != null)
                          ...selectedSet!.categories.keys.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                        const DropdownMenuItem(value: "New Category", child: Text("+ 새 카테고리 만들기", style: TextStyle(color: Color(0xFF2E5BFF)))),
                      ],
                      onChanged: (v) {
                        setStateDialog(() {
                          if (v == "New Category") {
                            isNewCat = true;
                          } else {
                            selectedCat = v!;
                            isNewCat = false;
                          }
                        });
                      },
                    ),
                    if (isNewCat)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: TextField(
                          controller: catC,
                          decoration: const InputDecoration(labelText: "새 카테고리 이름", border: OutlineInputBorder()),
                        ),
                      ),
                    const SizedBox(height: 10),
                    TextField(controller: engC, decoration: const InputDecoration(labelText: "영어 (English)")),
                    TextField(controller: korC, decoration: const InputDecoration(labelText: "한글 (Korean)")),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("취소")),
                ElevatedButton(
                  onPressed: () {
                    if (selectedSet == null) return;
                    if (engC.text.isEmpty) return;

                    String finalCat = isNewCat ? catC.text : selectedCat;
                    if (finalCat.isEmpty) finalCat = "Uncategorized";

                    s.addTagToPromptSet(selectedSet!, finalCat, Tag(english: engC.text, korean: korC.text));
                    s.addTagToCurrent(Tag(english: engC.text, korean: korC.text));

                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("태그가 저장되었습니다.")));
                  },
                  child: const Text("저장"),
                )
              ],
            );
          }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final currentCategories = _selectedPromptSet != null
        ? _selectedPromptSet!.categories
        : s.allCategories;

    final tags = _searchC.text.isNotEmpty ? _sug : (currentCategories[_selCat] ?? []);

    return Scaffold(
      appBar: AppBar(
        title: const Text("에디터"),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: "스타일 변경",
            onPressed: () => _showStyleSelector(s),
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            tooltip: "프리셋",
            onPressed: () => _showPresetSheet(s),
          ),
          IconButton(
            icon: const Icon(Icons.save_alt),
            tooltip: "저장",
            onPressed: () => _showSaveDialog(s),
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
                  height: 80,
                  width: double.infinity,
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: s.currentTags
                          .map((pt) => InputChip(
                        label: Text(
                          pt.getFormattedText(s.weightStyle),
                          style: const TextStyle(
                              color: Color(0xFF1565C0), fontWeight: FontWeight.w600),
                        ),
                        backgroundColor: Colors.white,
                        deleteIconColor: const Color(0xFF1565C0),
                        onDeleted: () => s.removeTagFromCurrent(pt),
                        onPressed: () => _showWeightDialog(s, pt), // 클릭 시 가중치 조절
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<PromptSet?>(
                          value: _selectedPromptSet,
                          isExpanded: true,
                          hint: const Text("전체 태그셋 보기", style: TextStyle(fontSize: 12)),
                          items: [
                            const DropdownMenuItem<PromptSet?>(value: null, child: Text("전체 태그셋", overflow: TextOverflow.ellipsis)),
                            ...s.promptSets.map((ps) => DropdownMenuItem<PromptSet?>(
                              value: ps,
                              child: Text(ps.name, overflow: TextOverflow.ellipsis),
                            ))
                          ],
                          onChanged: (v) => setState(() {
                            _selectedPromptSet = v;
                            _selCat = null;
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: () => s.clearCurrentPrompt(),
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text("초기화"),
                          style: TextButton.styleFrom(foregroundColor: Colors.grey),
                        ),
                        const SizedBox(width: 4),
                        FilledButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(
                                text: s.currentTags
                                    .map((pt) => pt.getFormattedText(s.weightStyle))
                                    .join(', ')));
                            ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(content: Text("복사되었습니다.")));
                          },
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text("복사"),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            backgroundColor: const Color(0xFF2E5BFF),
                          ),
                        ),
                      ],
                    )
                  ],
                )
              ],
            ),
          ),

          // 검색창 + 태그 추가 버튼
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchC,
                    // [New] Enter 키 입력 시 즉시 추가
                    onSubmitted: (text) {
                      if (text.trim().isNotEmpty) {
                        s.addTagToCurrent(Tag(english: text.trim(), korean: ''));
                        _searchC.clear();
                      }
                    },
                    decoration: InputDecoration(
                      hintText: "태그 입력 (Enter로 추가)",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: isDark ? Colors.grey[800] : Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // [New] 새 태그 DB 저장 버튼
                IconButton.filled(
                  onPressed: () => _showAddTagDialog(s),
                  icon: const Icon(Icons.add),
                  tooltip: "태그 DB에 저장",
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF2E5BFF)),
                )
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 카테고리 칩
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: currentCategories.keys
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
                IconButton(
                  icon: const Icon(Icons.grid_view),
                  tooltip: "카테고리 전체 보기",
                  onPressed: () => _showAllCategoriesSheet(currentCategories),
                ),
                const SizedBox(width: 8),
              ],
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

  void _showSaveDialog(AppState s) {
    final titleC = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text("보관함에 저장", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: titleC,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: "제목 (목적/용도)",
                  hintText: "예: OOO 캐릭터 의상",
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const ListTile(title: Text("어느 폴더에 저장할까요?", style: TextStyle(fontSize: 14, color: Colors.grey))),
            SizedBox(
              height: 200,
              child: ListView(
                children: s.savedPromptFolders.map((f) => ListTile(
                  leading: const Icon(Icons.folder, color: Color(0xFF2E5BFF)),
                  title: Text(f.name),
                  onTap: () {
                    s.saveCurrentPromptToFolder(f, title: titleC.text.isNotEmpty ? titleC.text : 'Untitled');
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("저장되었습니다.")));
                  },
                )).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- [6] 보관함 탭 (2단 그리드 + 상세 모달 + 제목 표시) ---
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

  String _formatDate(int timestamp) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return "${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2,'0')}";
  }

  void _showDetailModal(BuildContext context, AppState s, SavedPromptFolder folder, SavedPromptItem item) {
    final titleC = TextEditingController(text: item.title);
    final reviewC = TextEditingController(text: item.review);
    bool isEditing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.9,
            maxChildSize: 1.0,
            expand: false,
            builder: (_, sc) => Column(
              children: [
                AppBar(
                  title: Text(isEditing ? "프롬프트 수정" : "상세 정보"),
                  leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                  actions: [
                    if (!isEditing)
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: "수정",
                        onPressed: () => setModalState(() => isEditing = true),
                      )
                    else
                      IconButton(
                        icon: const Icon(Icons.check, color: Color(0xFF2E5BFF)),
                        tooltip: "저장",
                        onPressed: () {
                          s.updateSavedItem(item, titleC.text, reviewC.text);
                          setModalState(() => isEditing = false);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("수정되었습니다.")));
                        },
                      )
                  ],
                ),
                Expanded(
                  child: ListView(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text("제목", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 4),
                      if (isEditing)
                        TextField(controller: titleC, decoration: const InputDecoration(border: OutlineInputBorder()))
                      else
                        Text(item.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),

                      const SizedBox(height: 20),

                      const Text("프롬프트 (English)", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(item.english, style: const TextStyle(fontSize: 14, height: 1.4)),
                      ),

                      const SizedBox(height: 20),

                      const Text("메모 / 리뷰", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 4),
                      if (isEditing)
                        TextField(controller: reviewC, maxLines: 3, decoration: const InputDecoration(border: OutlineInputBorder()))
                      else if (item.review.isNotEmpty)
                        Text(item.review, style: const TextStyle(fontSize: 14))
                      else
                        const Text("메모 없음", style: TextStyle(color: Colors.grey)),

                      const SizedBox(height: 30),

                      if (!isEditing)
                        GridView.count(
                          shrinkWrap: true,
                          crossAxisCount: 4,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            _actionBtn(Icons.edit_note, "에디터로", () {
                              Navigator.pop(ctx);
                              s.loadFromText(item.english);
                              s.setTabIndex(0);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("에디터에 불러왔습니다.")));
                            }),
                            _actionBtn(Icons.upload_file, "내보내기", () async {
                              String res = await s.exportSavedPrompts([item.id], folder);
                              if (res == "성공") Navigator.pop(ctx);
                            }),
                            _actionBtn(Icons.drive_file_move_outline, "이동", () {
                              Navigator.pop(ctx);
                              _moveSingleDialog(s, folder, item);
                            }),
                            _actionBtn(Icons.delete_outline, "삭제", () {
                              Navigator.pop(ctx);
                              s.deleteSavedItems([item.id], folder);
                            }, color: Colors.red),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap, {Color? color}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: onTap,
          icon: Icon(icon, color: color ?? const Color(0xFF2E5BFF)),
          style: IconButton.styleFrom(backgroundColor: (color ?? const Color(0xFF2E5BFF)).withOpacity(0.1)),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  void _moveSingleDialog(AppState s, SavedPromptFolder cur, SavedPromptItem item) {
    showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text("이동"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: s.savedPromptFolders.map((f) => ListTile(
              title: Text(f.name),
              onTap: () {
                s.moveSavedItems([item.id], cur, f);
                Navigator.pop(d);
              },
            )).toList(),
          ),
        ),
      ),
    );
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
      drawer: Drawer(
        child: Column(
          children: [
            const CustomDrawerHeader(
              title: "보관함 폴더",
              subtitle: "프롬프트 컬렉션 관리",
              icon: Icons.folder_special,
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
      body: cur.items.isEmpty
          ? const Center(child: Text("저장된 프롬프트가 없습니다."))
          : GridView.builder(
        padding: const EdgeInsets.all(10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.85,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: cur.items.length,
        itemBuilder: (ctx, i) {
          final item = cur.items[i];
          final sel = _selIds.contains(item.id);

          return InkWell(
            onLongPress: () => setState(() { _isMode = true; _selIds.add(item.id); }),
            onTap: () {
              if (_isMode) {
                _toggle(item.id);
              } else {
                _showDetailModal(context, s, cur, item);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: sel
                      ? Border.all(color: const Color(0xFF2E5BFF), width: 2)
                      : Border.all(color: Colors.transparent),
                  boxShadow: [
                    if (!isDark)
                      BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5, spreadRadius: 1)
                  ]
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                          _formatDate(item.timestamp),
                          style: TextStyle(fontSize: 10, color: Colors.grey[600])
                      ),
                      if (sel) const Icon(Icons.check_circle, size: 18, color: Color(0xFF2E5BFF))
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      item.english,
                      maxLines: 4,
                      overflow: TextOverflow.fade,
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey[800], height: 1.2),
                    ),
                  ),
                  if (item.review.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      "📝 ${item.review}",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2E5BFF)),
                    )
                  ]
                ],
              ),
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

// --- [7] 메모장 탭 ---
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
      drawer: Drawer(
        child: Column(
          children: [
            const CustomDrawerHeader(
              title: "메모 그룹",
              subtitle: "나만의 기록 공간",
              icon: Icons.note_alt,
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