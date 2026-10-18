package com.mrololo.memory_info

import android.app.ActivityManager
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.Debug
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.os.storage.StorageManager

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** MemoryInfoPlugin */
class MemoryInfoPlugin : FlutterPlugin, MethodCallHandler, EventChannel.StreamHandler {
    private lateinit var channel: MethodChannel
    private lateinit var pressureChannel: EventChannel
    private var applicationContext: Context? = null
    private var executor: ExecutorService? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pressureCallbacks: ComponentCallbacks2? = null

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = flutterPluginBinding.applicationContext
        executor = Executors.newSingleThreadExecutor()
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "github.com/MrOlolo/memory_info")
        channel.setMethodCallHandler(this)
        pressureChannel = EventChannel(flutterPluginBinding.binaryMessenger, "github.com/MrOlolo/memory_info/pressure")
        pressureChannel.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        pressureChannel.setStreamHandler(null)
        onCancel(null)
        executor?.shutdown()
        executor = null
        applicationContext = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        val context = applicationContext
        val executor = executor
        if (context == null || executor == null) {
            result.error("NO_CONTEXT", "Plugin is not attached to an engine", null)
            return
        }
        when (call.method) {
            "getDiskSpace" -> runInBackground(executor, result) { getDiskSpace(context) }
            "getMemoryInfo" -> runInBackground(executor, result) { getMemInfo(context) }
            else -> result.notImplemented()
        }
    }

    /** Collects values off the main thread, `Debug.getMemoryInfo` can take a few ms. */
    private fun runInBackground(executor: ExecutorService, result: Result, block: () -> Map<String, Any?>) {
        executor.execute {
            try {
                val data = block()
                mainHandler.post { result.success(data) }
            } catch (e: Exception) {
                mainHandler.post { result.error("ERROR", e.message, null) }
            }
        }
    }

    private fun getDiskSpace(context: Context): Map<String, Any?> {
        val stat = StatFs(Environment.getDataDirectory().path)
        val bytesTotal = stat.totalBytes
        var bytesAvailable = stat.availableBytes
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Includes cached data the system can clear, same as iOS "important usage" capacity
            try {
                val storageManager = context.getSystemService(StorageManager::class.java)
                bytesAvailable = storageManager.getAllocatableBytes(StorageManager.UUID_DEFAULT)
            } catch (_: Exception) {
            }
        }
        return mapOf(
            "diskFreeSpace" to bytesAvailable.toMb(),
            "diskTotalSpace" to bytesTotal.toMb()
        )
    }

    private fun getMemInfo(context: Context): Map<String, Any?> {
        val actManager = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memInfo = ActivityManager.MemoryInfo()
        actManager.getMemoryInfo(memInfo)

        val processMemInfo = Debug.MemoryInfo()
        Debug.getMemoryInfo(processMemInfo)

        val runtime = Runtime.getRuntime()
        val advertised = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && memInfo.advertisedMem > 0) {
            memInfo.advertisedMem.toMb()
        } else {
            null
        }

        return mapOf(
            // totalPss is in kB
            "usedByApp" to processMemInfo.totalPss / 1024.0,
            "total" to memInfo.totalMem.toMb(),
            "free" to memInfo.availMem.toMb(),
            "lowMemory" to memInfo.lowMemory,
            "lowMemoryThreshold" to memInfo.threshold.toMb(),
            "advertised" to advertised,
            "javaHeapUsed" to (runtime.totalMemory() - runtime.freeMemory()).toMb(),
            "javaHeapMax" to runtime.maxMemory().toMb()
        )
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val context = applicationContext ?: return
        onCancel(null)
        val callbacks = object : ComponentCallbacks2 {
            override fun onTrimMemory(level: Int) {
                val pressure = when (level) {
                    ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL -> "critical"
                    ComponentCallbacks2.TRIM_MEMORY_RUNNING_MODERATE,
                    ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW -> "warning"
                    else -> "background"
                }
                events.success(mapOf("level" to pressure, "androidTrimLevel" to level))
            }

            override fun onLowMemory() {
                events.success(mapOf("level" to "critical", "androidTrimLevel" to null))
            }

            override fun onConfigurationChanged(newConfig: Configuration) {}
        }
        context.registerComponentCallbacks(callbacks)
        pressureCallbacks = callbacks
    }

    override fun onCancel(arguments: Any?) {
        pressureCallbacks?.let { applicationContext?.unregisterComponentCallbacks(it) }
        pressureCallbacks = null
    }

    private fun Long.toMb(): Double = this / (1024.0 * 1024.0)
}
