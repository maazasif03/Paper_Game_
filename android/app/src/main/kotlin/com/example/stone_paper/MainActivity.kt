package com.example.stone_paper

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var mediaPipeBridge: MediaPipeBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        mediaPipeBridge = MediaPipeBridge(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onDestroy() {
        mediaPipeBridge?.dispose()
        mediaPipeBridge = null
        super.onDestroy()
    }
}
