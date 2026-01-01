import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

// [Modified] 가중치 스타일 Enum (colon 스타일 추가)
enum WeightStyle {
  standard, // WebUI, ComfyUI: (tag:1.2)
  novelAi,  // Original NAI: {tag}
  colon     // User Custom: 1.5::tag
}

// 기본 태그 모델
class Tag {
  String english;
  String korean;

  Tag({required this.english, required this.korean});

  bool contains(String query) {
    final lq = query.toLowerCase();
    return english.toLowerCase().contains(lq) || korean.toLowerCase().contains(lq);
  }

  Map<String, dynamic> toJson() => {'english': english, 'korean': korean};

  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
    english: json['english'] ?? '',
    korean: json['korean'] ?? '',
  );
}

// 프롬프트 태그 (태그 + 가중치)
class PromptTag {
  Tag tag;
  double weight;

  PromptTag({required this.tag, this.weight = 1.0});

  Map<String, dynamic> toJson() => {'tag': tag.toJson(), 'weight': weight};

  factory PromptTag.fromJson(Map<String, dynamic> json) {
    var w = json['weight'];
    return PromptTag(
      tag: Tag.fromJson(json['tag']),
      weight: (w is num) ? w.toDouble() : 1.0,
    );
  }

  // [Modified] 스타일별 텍스트 변환 로직 (colon 스타일 적용)
  String getFormattedText(WeightStyle style) {
    // 가중치가 1.0이면 스타일 상관없이 태그만 반환
    if (weight == 1.0) return tag.english;

    switch (style) {
      case WeightStyle.standard:
      // WebUI/ComfyUI 방식: (tag:1.5)
        return '(${tag.english}:${weight.toStringAsFixed(1)})';

      case WeightStyle.colon:
      // 사용자 요청 방식 (NAI 변형): 1.5::tag
      // 소수점 끝이 .0이면 제거 (예: 2.0 -> 2, 1.5 -> 1.5)
        String wStr = weight.toStringAsFixed(1);
        if (wStr.endsWith('.0')) wStr = wStr.substring(0, wStr.length - 2);
        return '$wStr::${tag.english}';

      case WeightStyle.novelAi:
      default:
      // Original NAI 방식: {{{tag}}}
      // 1.05배마다 괄호 하나 추가
        int count = ((weight - 1.0).abs() / 0.05).round();
        if (weight > 1.0) {
          // 강화 {}
          return '{' * (count < 1 ? 1 : count) + tag.english + '}' * (count < 1 ? 1 : count);
        }
        // 약화 []
        return '[' * (count < 1 ? 1 : count) + tag.english + ']' * (count < 1 ? 1 : count);
    }
  }
}

// 프롬프트 세트 (카테고리별 태그 모음)
class PromptSet {
  String name;
  Map<String, List<Tag>> categories;
  bool isDefault;

  PromptSet({required this.name, required this.categories, this.isDefault = false});

  Map<String, dynamic> toJson() {
    Map<String, dynamic> res = {};
    categories.forEach((k, v) => res[k] = {for (var t in v) t.english: t.korean});
    return res;
  }
}

// 프리셋 (사용자 정의 태그 조합)
class Preset {
  String name;
  List<PromptTag> tags;

  Preset({required this.name, required this.tags});

  Map<String, dynamic> toJson() => {
    'name': name,
    'tags': tags.map((t) => t.toJson()).toList()
  };

  factory Preset.fromJson(Map<String, dynamic> json) => Preset(
    name: json['name'],
    tags: (json['tags'] as List).map((t) => PromptTag.fromJson(t)).toList(),
  );
}

// 갤러리 폴더
class GalleryFolder {
  final String id;
  String name;

  GalleryFolder({required this.id, required this.name});

  Map<String, dynamic> toMap() => {'id': id, 'name': name};

  factory GalleryFolder.fromMap(Map<String, dynamic> map) => GalleryFolder(
    id: map['id'],
    name: map['name'],
  );
}

// 갤러리 아이템 (이미지)
class GalleryItem {
  final int? id;
  final String imagePath;
  final String description;
  final String folderId;
  final int timestamp;

  GalleryItem({
    this.id,
    required this.imagePath,
    required this.description,
    required this.folderId,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'image_path': imagePath,
    'description': description,
    'folder_id': folderId,
    'timestamp': timestamp
  };

  factory GalleryItem.fromMap(Map<String, dynamic> map) => GalleryItem(
    id: map['id'],
    imagePath: map['image_path'],
    description: map['description'] ?? '',
    folderId: map['folder_id'] ?? 'default',
    timestamp: map['timestamp'] ?? 0,
  );
}

// SQLite DB 헬퍼
class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await openDatabase(
      join(await getDatabasesPath(), 'prompt_helper_v9.db'),
      onCreate: (db, version) async {
        await db.execute("CREATE TABLE gallery_folders(id TEXT PRIMARY KEY, name TEXT)");
        await db.execute(
            "CREATE TABLE gallery(id INTEGER PRIMARY KEY AUTOINCREMENT, image_path TEXT, description TEXT, folder_id TEXT, timestamp INTEGER)");
        await db.insert('gallery_folders', {'id': 'default', 'name': 'General'});
      },
      version: 1,
    );
    return _db!;
  }

  static Future<void> insertGallery(GalleryItem item) async =>
      (await database).insert('gallery', item.toMap());

  static Future<List<GalleryItem>> getGallery() async {
    final maps = await (await database).query('gallery', orderBy: 'timestamp DESC');
    return maps.map((m) => GalleryItem.fromMap(m)).toList();
  }

  static Future<void> deleteGallery(int id) async =>
      (await database).delete('gallery', where: 'id = ?', whereArgs: [id]);
}

// 저장된 프롬프트 아이템 (제목 필드 포함)
class SavedPromptItem {
  String id;
  String title; // 제목 (용도/목적)
  String english;
  String korean;
  String review;
  int timestamp;

  SavedPromptItem({
    required this.id,
    required this.title,
    required this.english,
    required this.korean,
    this.review = '',
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'english': english,
    'korean': korean,
    'review': review,
    'timestamp': timestamp
  };

  factory SavedPromptItem.fromJson(Map<String, dynamic> json) => SavedPromptItem(
    id: json['id'],
    title: json['title'] ?? 'Untitled', // 기존 데이터 호환
    english: json['english'],
    korean: json['korean'],
    review: json['review'] ?? '',
    timestamp: json['timestamp'],
  );
}

// 저장된 프롬프트 폴더
class SavedPromptFolder {
  String id;
  String name;
  List<SavedPromptItem> items;

  SavedPromptFolder({required this.id, required this.name, required this.items});

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((i) => i.toJson()).toList()
  };

  factory SavedPromptFolder.fromJson(Map<String, dynamic> json) => SavedPromptFolder(
    id: json['id'],
    name: json['name'],
    items: (json['items'] as List)
        .map((i) => SavedPromptItem.fromJson(i))
        .toList(),
  );
}

// 메모 아이템
class MemoItem {
  String id;
  String title;
  String content;
  int updatedAt;

  MemoItem({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'updatedAt': updatedAt
  };

  factory MemoItem.fromJson(Map<String, dynamic> json) => MemoItem(
    id: json['id'],
    title: json['title'] ?? 'Untitled',
    content: json['content'] ?? '',
    updatedAt: json['updatedAt'] ?? 0,
  );
}

// 메모 폴더
class MemoFolder {
  String id;
  String name;
  List<MemoItem> items;

  MemoFolder({required this.id, required this.name, required this.items});

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((i) => i.toJson()).toList()
  };

  factory MemoFolder.fromJson(Map<String, dynamic> json) => MemoFolder(
    id: json['id'],
    name: json['name'],
    items: (json['items'] as List).map((i) => MemoItem.fromJson(i)).toList(),
  );
}