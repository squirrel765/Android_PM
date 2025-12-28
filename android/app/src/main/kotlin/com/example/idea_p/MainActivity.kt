package com.example.idea_p

// [중요] FlutterActivity 대신 FlutterFragmentActivity를 import 해야 합니다.
import io.flutter.embedding.android.FlutterFragmentActivity

// [중요] 클래스도 FlutterFragmentActivity를 상속받도록 변경합니다.
class MainActivity : FlutterFragmentActivity()