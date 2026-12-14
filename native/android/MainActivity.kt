package com.noblim.noblim_rdc

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noblim/icon")
            .setMethodCallHandler { call, result ->
                if (call.method == "set") {
                    val pick = call.argument<Int>("index") ?: 0
                    for (i in 0 until 5) {
                        val state = if (i == pick) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                                    else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                        packageManager.setComponentEnabledSetting(
                            ComponentName(packageName, "$packageName.Icon$i"),
                            state, PackageManager.DONT_KILL_APP)
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
