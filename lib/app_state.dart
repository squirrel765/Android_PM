import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:image/image.dart' as img;
import 'models.dart';

class AppState extends ChangeNotifier {
  // --- [1] 설정 및 UI 상태 ---
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  WeightStyle _weightStyle = WeightStyle.standard;
  WeightStyle get weightStyle => _weightStyle;

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  // [New] 최초 실행 여부 (온보딩용)
  bool _isFirstRun = true;
  bool get isFirstRun => _isFirstRun;

  // --- [1-1] 잠금(보안) 관련 상태 ---
  bool _useLock = false; // 잠금 사용 여부
  bool get useLock => _useLock;

  bool _useBio = false;  // 생체 인식 사용 여부
  bool get useBio => _useBio;

  String? _lockPattern;  // 패턴 (숫자 문자열)
  String? get lockPattern => _lockPattern;

  bool _isLocked = true; // 현재 잠김 상태
  bool get isLocked => _isLocked;

  // --- [1-2] 드로어(메뉴바) 커스텀 상태 ---
  String? _drawerImagePath; // 배경 이미지 경로
  String? get drawerImagePath => _drawerImagePath;

  Color? _drawerColor; // 기본 색상
  Color? get drawerColor => _drawerColor;

  // --- [2] 탭별 선택된 폴더 ID ---
  String _selectedGalleryFolderId = 'default';
  String get selectedGalleryFolderId => _selectedGalleryFolderId;

  String _selectedSavedFolderId = 'history';
  String get selectedSavedFolderId => _selectedSavedFolderId;

  String _selectedMemoFolderId = 'memo';
  String get selectedMemoFolderId => _selectedMemoFolderId;

  // --- [3] 데이터 리스트 ---
  List<PromptSet> _promptSets = [];
  List<PromptSet> get promptSets => _promptSets;

  List<SavedPromptFolder> _savedPromptFolders = [];
  List<SavedPromptFolder> get savedPromptFolders => _savedPromptFolders;

  List<MemoFolder> _memoFolders = [];
  List<MemoFolder> get memoFolders => _memoFolders;

  List<Preset> _presets = [];
  List<Preset> get presets => _presets;

  List<PromptTag> _currentTags = [];
  List<PromptTag> get currentTags => _currentTags;

  List<GalleryFolder> _galleryFolders = [];
  List<GalleryFolder> get galleryFolders => _galleryFolders;

  List<GalleryItem> _galleryItems = [];
  List<GalleryItem> get galleryItems => _galleryItems;

  // 전체 태그 검색용
  List<Tag> get allTags => _promptSets.expand((s) => s.categories.values.expand((t) => t)).toSet().toList();

  Map<String, List<Tag>> get allCategories {
    final Map<String, List<Tag>> combined = {};
    for (var set in _promptSets) {
      set.categories.forEach((k, v) => combined.putIfAbsent(k, () => []).addAll(v));
    }
    return combined;
  }

  AppState() {
    _loadAppState();
  }

  // --- [4] 초기화 및 데이터 로드 ---
  Future<void> _loadAppState() async {
    final prefs = await SharedPreferences.getInstance();

    _themeMode = ThemeMode.values[prefs.getInt('theme_mode_v2') ?? 0];
    _weightStyle = WeightStyle.values[prefs.getInt('weight_style_v2') ?? 0];

    // [New] 최초 실행 체크
    _isFirstRun = prefs.getBool('is_first_run_v1') ?? true;

    // 잠금 설정 로드
    _useLock = prefs.getBool('use_lock') ?? false;
    _useBio = prefs.getBool('use_bio') ?? false;
    _lockPattern = prefs.getString('lock_pattern');

    // 드로어 설정 로드
    _drawerImagePath = prefs.getString('drawer_image_path');

    if (!_useLock) {
      _isLocked = false;
    } else {
      _isLocked = true;
    }

    await _loadAllPromptSets();
    await loadGallery();

    final pj = prefs.getStringList('user_presets_v2') ?? [];
    _presets = pj.map((str) => Preset.fromJson(json.decode(str))).toList();

    final sfj = prefs.getStringList('saved_folders_v4');
    _savedPromptFolders = sfj?.map((str) => SavedPromptFolder.fromJson(json.decode(str))).toList()
        ?? [SavedPromptFolder(id: 'history', name: 'History', items: [])];

    final mfj = prefs.getStringList('memo_folders_v4');
    _memoFolders = mfj?.map((str) => MemoFolder.fromJson(json.decode(str))).toList()
        ?? [MemoFolder(id: 'memo', name: 'General', items: [])];

    notifyListeners();
  }

  // [New] 온보딩 완료 처리
  void completeOnboarding() async {
    _isFirstRun = false;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_first_run_v1', false);
  }

  // --- [New] 잠금 관련 메서드 ---
  void unlockApp() {
    _isLocked = false;
    notifyListeners();
  }

  Future<void> setLockSettings({required bool useLock, required bool useBio, List<int>? pattern}) async {
    final prefs = await SharedPreferences.getInstance();
    _useLock = useLock;
    _useBio = useBio;

    if (pattern != null) {
      _lockPattern = pattern.join();
      await prefs.setString('lock_pattern', _lockPattern!);
    }

    await prefs.setBool('use_lock', _useLock);
    await prefs.setBool('use_bio', _useBio);

    notifyListeners();
  }

  // --- [New] 드로어 설정 메서드 ---
  Future<void> setDrawerImage(String? path) async {
    _drawerImagePath = path;
    final prefs = await SharedPreferences.getInstance();
    if (path == null) {
      await prefs.remove('drawer_image_path');
    } else {
      await prefs.setString('drawer_image_path', path);
    }
    notifyListeners();
  }

  // --- [5] 태그 세트 로드 및 관리 ---
  Future<void> _loadAllPromptSets() async {
    final prefs = await SharedPreferences.getInstance();
    _promptSets = [];

    String? modifiedBasicTags = prefs.getString('prompt_set_Basic Tags');
    if (modifiedBasicTags != null) {
      _promptSets.add(_parseJsonToPromptSet('Basic Tags', modifiedBasicTags)..isDefault = true);
    } else if (!(prefs.getBool('is_basic_tags_deleted') ?? false)) {
      try {
        final content = await rootBundle.loadString('assets/danbooru_tags.json');
        _promptSets.add(_parseJsonToPromptSet('Basic Tags', content)..isDefault = true);
      } catch (_) {}
    }

    final keys = prefs.getStringList('custom_prompt_set_keys') ?? [];
    for (var k in keys) {
      final jsonStr = prefs.getString(k);
      if (jsonStr != null) {
        String name = k.replaceFirst('prompt_set_', '');
        if (name != 'Basic Tags') {
          _promptSets.add(_parseJsonToPromptSet(name, jsonStr));
        }
      }
    }
  }

  PromptSet _parseJsonToPromptSet(String n, String j) {
    final Map<String, dynamic> m = json.decode(j);
    Map<String, List<Tag>> cats = {};
    m.forEach((k, v) {
      if (v is Map) {
        cats[k] = v.entries.map((e) => Tag(english: e.key, korean: e.value.toString())).toList();
      } else if (v is List) {
        cats[k] = (v as List).map((e) => Tag(english: e['english'] ?? '', korean: e['korean'] ?? '')).toList();
      }
    });
    return PromptSet(name: n, categories: cats);
  }

  // [New] 특정 프롬프트 셋에 태그 추가 (카테고리 생성 포함)
  Future<void> addTagToPromptSet(PromptSet set, String category, Tag tag) async {
    if (!set.categories.containsKey(category)) {
      set.categories[category] = [];
    }
    // 중복 체크
    if (!set.categories[category]!.any((t) => t.english == tag.english)) {
      set.categories[category]!.add(tag);
      await updatePromptSet(set, set); // 저장 트리거
    }
  }

  Future<void> updatePromptSet(PromptSet oldSet, PromptSet newSet) async {
    final index = _promptSets.indexOf(oldSet);
    if (index != -1) {
      _promptSets[index] = newSet;
      final prefs = await SharedPreferences.getInstance();
      String key = 'prompt_set_${newSet.name}';
      await prefs.setString(key, json.encode(newSet.toJson()));
      notifyListeners();
    }
  }

  Future<void> deletePromptSet(PromptSet set) async {
    _promptSets.remove(set);
    final prefs = await SharedPreferences.getInstance();
    if (set.isDefault) {
      await prefs.setBool('is_basic_tags_deleted', true);
      await prefs.remove('prompt_set_Basic Tags');
    } else {
      List<String> keys = prefs.getStringList('custom_prompt_set_keys') ?? [];
      String key = 'prompt_set_${set.name}';
      keys.remove(key);
      await prefs.setStringList('custom_prompt_set_keys', keys);
      await prefs.remove(key);
    }
    notifyListeners();
  }

  Future<void> resetDefaultPromptSet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_basic_tags_deleted', false);
    await prefs.remove('prompt_set_Basic Tags');
    await _loadAllPromptSets();
    notifyListeners();
  }

  // --- [6] 에디터 유틸리티 ---
  void loadFromText(String t) {
    _currentTags.clear();
    for (var pStr in t.split(',')) {
      String clean = pStr.trim();
      if (clean.isNotEmpty) {
        _currentTags.add(PromptTag(tag: Tag(english: clean, korean: '')));
      }
    }
    notifyListeners();
  }

  void addTagToCurrent(Tag t) {
    if (!_currentTags.any((pt) => pt.tag == t)) {
      _currentTags.add(PromptTag(tag: t));
      notifyListeners();
    }
  }

  void removeTagFromCurrent(PromptTag pt) {
    _currentTags.remove(pt);
    notifyListeners();
  }

  // [New] 태그 가중치 업데이트 함수
  void updateTagWeight(PromptTag pt, double newWeight) {
    pt.weight = newWeight;
    notifyListeners();
  }

  void clearCurrentPrompt() {
    _currentTags.clear();
    notifyListeners();
  }

  // --- [7] 탭 및 폴더 제어 ---
  void setTabIndex(int i) { _currentTabIndex = i; notifyListeners(); }
  void selectGalleryFolder(String id) { _selectedGalleryFolderId = id; notifyListeners(); }
  void selectSavedFolder(String id) { _selectedSavedFolderId = id; notifyListeners(); }
  void selectMemoFolder(String id) { _selectedMemoFolderId = id; notifyListeners(); }

  // --- [8] 갤러리 로직 ---
  Future<void> loadGallery() async {
    final db = await DBHelper.database;
    final fMaps = await db.query('gallery_folders');
    _galleryFolders = fMaps.map((m) => GalleryFolder.fromMap(m)).toList();
    _galleryItems = await DBHelper.getGallery();
    notifyListeners();
  }

  Future<void> addGalleryFolder(String name) async {
    await (await DBHelper.database).insert('gallery_folders', {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'name': name
    });
    await loadGallery();
  }

  Future<void> addGalleryItem(String path, String desc, {required String folderId}) async {
    final bytes = await File(path).readAsBytes();
    img.Image? ori = img.decodeImage(bytes);
    if (ori != null) {
      img.Image fix = img.bakeOrientation(ori);
      final appDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(appDir.path, "IMG_${DateTime.now().millisecondsSinceEpoch}.jpg"));
      await file.writeAsBytes(img.encodeJpg(fix));
      await DBHelper.insertGallery(GalleryItem(
          imagePath: file.path,
          description: desc,
          folderId: folderId,
          timestamp: DateTime.now().millisecondsSinceEpoch
      ));
      await loadGallery();
    }
  }

  Future<void> updateGalleryItem(GalleryItem item, String newPath, String newDesc) async {
    final db = await DBHelper.database;
    String finalPath = item.imagePath;

    if (newPath != item.imagePath) {
      final appDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(appDir.path, "CROP_${DateTime.now().millisecondsSinceEpoch}.jpg"));
      await File(newPath).copy(file.path);

      await PaintingBinding.instance.imageCache.evict(FileImage(File(item.imagePath)));
      await PaintingBinding.instance.imageCache.evict(FileImage(file));
      finalPath = file.path;

      try {
        if (item.imagePath.contains('CROP_') || item.imagePath.contains('IMG_')) {
          await File(item.imagePath).delete();
        }
      } catch(_) {}
    }

    await db.update('gallery',
        {'image_path': finalPath, 'description': newDesc},
        where: 'id = ?',
        whereArgs: [item.id]
    );
    await loadGallery();
  }

  Future<void> deleteGalleryItem(int id) async {
    final item = _galleryItems.firstWhere((i) => i.id == id);
    try { await File(item.imagePath).delete(); } catch (_) {}
    await DBHelper.deleteGallery(id);
    await loadGallery();
  }

  Future<void> moveGalleryItems(List<int> ids, String targetId) async {
    final db = await DBHelper.database;
    for (var id in ids) {
      await db.update('gallery', {'folder_id': targetId}, where: 'id = ?', whereArgs: [id]);
    }
    await loadGallery();
  }

  Future<void> deleteGalleryItems(List<int> ids) async {
    for (var id in ids) { await deleteGalleryItem(id); }
  }

  Future<void> renameGalleryFolder(String id, String newName) async {
    final db = await DBHelper.database;
    await db.update('gallery_folders', {'name': newName}, where: 'id = ?', whereArgs: [id]);
    await loadGallery();
  }

  Future<void> deleteGalleryFolder(String folderId) async {
    if (folderId == 'default') return;
    final db = await DBHelper.database;
    await db.update('gallery', {'folder_id': 'default'}, where: 'folder_id = ?', whereArgs: [folderId]);
    await db.delete('gallery_folders', where: 'id = ?', whereArgs: [folderId]);
    if (_selectedGalleryFolderId == folderId) _selectedGalleryFolderId = 'default';
    await loadGallery();
  }

  // --- [9] 보관함/메모장 CRUD 및 내보내기 ---
  void addSavedPromptFolder(String name) {
    _savedPromptFolders.add(SavedPromptFolder(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, items: []));
    _savePromptFolders();
  }

  // [Modified] 제목(title) 인자 추가 및 저장 로직 업데이트
  void saveCurrentPromptToFolder(SavedPromptFolder folder, {String title = 'Untitled'}) {
    if (_currentTags.isEmpty) return;
    folder.items.insert(0, SavedPromptItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        english: _currentTags.map((t) => t.getFormattedText(_weightStyle)).join(', '),
        korean: _currentTags.map((t) => t.tag.korean).join(', '),
        timestamp: DateTime.now().millisecondsSinceEpoch
    ));
    _savePromptFolders();
  }

  // [New] 저장된 아이템 수정 (제목, 메모)
  void updateSavedItem(SavedPromptItem item, String newTitle, String newReview) {
    item.title = newTitle;
    item.review = newReview;
    _savePromptFolders();
  }

  void renameSavedFolder(String id, String newName) {
    _savedPromptFolders.firstWhere((f) => f.id == id).name = newName;
    _savePromptFolders();
  }

  void deleteSavedFolder(SavedPromptFolder folder) {
    if (folder.id == 'history') return;
    _savedPromptFolders.remove(folder);
    if (_selectedSavedFolderId == folder.id) _selectedSavedFolderId = 'history';
    _savePromptFolders();
  }

  void moveSavedItems(List<String> ids, SavedPromptFolder from, SavedPromptFolder to) {
    final items = from.items.where((i) => ids.contains(i.id)).toList();
    from.items.removeWhere((i) => ids.contains(i.id));
    to.items.addAll(items);
    _savePromptFolders();
  }

  void deleteSavedItems(List<String> ids, SavedPromptFolder folder) {
    folder.items.removeWhere((item) => ids.contains(item.id));
    _savePromptFolders();
  }

  void addMemoFolder(String name) {
    _memoFolders.add(MemoFolder(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, items: []));
    _saveMemoFolders();
  }

  void addMemo(MemoFolder folder, String title) {
    folder.items.insert(0, MemoItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        content: '',
        updatedAt: DateTime.now().millisecondsSinceEpoch
    ));
    _saveMemoFolders();
  }

  void updateMemo(MemoFolder folder, MemoItem item, String title, String content) {
    item.title = title;
    item.content = content;
    item.updatedAt = DateTime.now().millisecondsSinceEpoch;
    _saveMemoFolders();
  }

  void renameMemoFolder(String id, String newName) {
    _memoFolders.firstWhere((f) => f.id == id).name = newName;
    _saveMemoFolders();
  }

  void deleteMemoFolder(MemoFolder folder) {
    if (folder.id == 'memo') return;
    _memoFolders.remove(folder);
    if (_selectedMemoFolderId == folder.id) _selectedMemoFolderId = 'memo';
    _saveMemoFolders();
  }

  void moveMemoItems(List<String> ids, MemoFolder from, MemoFolder to) {
    final items = from.items.where((i) => ids.contains(i.id)).toList();
    from.items.removeWhere((i) => ids.contains(i.id));
    to.items.addAll(items);
    _saveMemoFolders();
  }

  void deleteMemoItems(List<String> ids, MemoFolder folder) {
    folder.items.removeWhere((item) => ids.contains(item.id));
    _saveMemoFolders();
  }

  Future<String> exportSavedPrompts(List<String> ids, SavedPromptFolder folder) async {
    final items = folder.items.where((i) => ids.contains(i.id)).toList();
    if (items.isEmpty) return "선택없음";
    StringBuffer sb = StringBuffer();
    sb.writeln("--- Exported Prompts (${items.length}) ---");
    for (var item in items) {
      sb.writeln("Title: ${item.title}");
      sb.writeln("Created: ${DateTime.fromMillisecondsSinceEpoch(item.timestamp).toString()}");
      sb.writeln("Prompt: ${item.english}");
      if(item.review.isNotEmpty) sb.writeln("Memo: ${item.review}");
      sb.writeln("-" * 20);
    }
    final b = Uint8List.fromList(utf8.encode(sb.toString()));
    String? path = await FilePicker.platform.saveFile(fileName: 'exported_prompts_${DateTime.now().millisecondsSinceEpoch}.txt', bytes: b);
    return path != null ? "성공" : "취소";
  }

  Future<void> _savePromptFolders() async {
    (await SharedPreferences.getInstance()).setStringList('saved_folders_v4', _savedPromptFolders.map((f) => json.encode(f.toJson())).toList());
    notifyListeners();
  }

  Future<void> _saveMemoFolders() async {
    (await SharedPreferences.getInstance()).setStringList('memo_folders_v4', _memoFolders.map((f) => json.encode(f.toJson())).toList());
    notifyListeners();
  }

  // --- [10] 프리셋/기타 ---
  void addPreset(String name) async {
    if (_currentTags.isEmpty) return;
    _presets.add(Preset(name: name, tags: _currentTags.map((p) => PromptTag(tag: p.tag, weight: p.weight)).toList()));
    _savePresets();
  }

  void deletePreset(Preset p) async {
    _presets.remove(p);
    _savePresets();
  }

  void applyPreset(Preset p) {
    for (var pt in p.tags) {
      if (!_currentTags.any((e) => e.tag.english == pt.tag.english)) {
        _currentTags.add(PromptTag(tag: pt.tag, weight: pt.weight));
      }
    }
    notifyListeners();
  }

  Future<void> _savePresets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('user_presets_v2', _presets.map((p) => json.encode(p.toJson())).toList());
    notifyListeners();
  }

  Future<String> importPromptSet() async {
    FilePickerResult? r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (r != null && r.files.single.path != null) {
      final c = await File(r.files.single.path!).readAsString();
      final name = r.files.single.name.replaceAll('.json', '');
      _promptSets.add(_parseJsonToPromptSet(name, c));
      final prefs = await SharedPreferences.getInstance();
      List<String> keys = prefs.getStringList('custom_prompt_set_keys') ?? [];
      String key = 'prompt_set_$name';
      await prefs.setString(key, c);
      if (!keys.contains(key)) keys.add(key);
      await prefs.setStringList('custom_prompt_set_keys', keys);
      notifyListeners();
      return "성공";
    }
    return "취소";
  }

  Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final db = await DBHelper.database;
    await db.delete('gallery');
    await db.delete('gallery_folders');
    await db.insert('gallery_folders', {'id': 'default', 'name': 'General'});
    await _loadAppState();
    notifyListeners();
  }

  Future<void> clearCache() async {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    notifyListeners();
  }

  Future<void> exportAllBackup() async {
    Map<String, dynamic> backup = {
      'presets': _presets.map((p) => p.toJson()).toList(),
      'saved': _savedPromptFolders.map((f) => f.toJson()).toList(),
      'memo': _memoFolders.map((f) => f.toJson()).toList(),
    };
    await exportData('PromptHelper_Backup', backup);
  }

  void changeTheme(ThemeMode m) async {
    _themeMode = m;
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('theme_mode_v2', m.index);
  }

  void changeWeightStyle(WeightStyle s) async {
    _weightStyle = s;
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('weight_style_v2', s.index);
  }

  Future<String?> exportData(String n, Map<String, dynamic> d) async {
    final b = Uint8List.fromList(utf8.encode(json.encode(d)));
    return await FilePicker.platform.saveFile(fileName: '$n.json', bytes: b);
  }
}