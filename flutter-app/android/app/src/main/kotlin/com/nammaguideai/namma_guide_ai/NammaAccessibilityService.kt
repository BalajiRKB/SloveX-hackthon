package com.nammaguideai.namma_guide_ai

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.graphics.Color
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.speech.tts.TextToSpeech
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.Locale
import java.util.concurrent.Executors

/**
 * Native background guidance engine. It intentionally never calls performAction
 * on target nodes: the overlay only points at a real, user-tappable control.
 */
class NammaAccessibilityService : AccessibilityService(), TextToSpeech.OnInitListener {
    data class GuidanceConfig(val sessionId: String, val workflow: String, val baseUrl: String, val token: String, val targetPackage: String)
    data class UiItem(val id: String, val text: String, val description: String, val resource: String, val className: String, val bounds: Rect, val clickable: Boolean, val editable: Boolean)

    companion object {
        var eventSink: EventChannel.EventSink? = null
        private var active: NammaAccessibilityService? = null
        fun setHighlight(id: String?) { active?.targetId = id; active?.refreshHighlight() }
        fun startGuidance(sessionId: String, workflow: String, baseUrl: String, token: String): Boolean = active?.start(sessionId, workflow, baseUrl, token) ?: false
        fun stopGuidance() { active?.stop("வழிகாட்டுதல் நிறுத்தப்பட்டது.") }
        fun enabled() = active != null
    }

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val privateTerms = listOf("password", "pin", "cvv", "otp", "credit card", "payment", "upi")
    private var guidance: GuidanceConfig? = null
    private var elements: List<UiItem> = emptyList()
    private var targetId: String? = null
    private var lastSignature = ""
    private var lastEventAt = 0L
    private var highlight: View? = null
    private var bubble: View? = null
    private var tts: TextToSpeech? = null
    private var tamilTtsReady = false

    override fun onServiceConnected() { active = this; tts = TextToSpeech(this, this) }
    override fun onInit(status: Int) { tamilTtsReady = status == TextToSpeech.SUCCESS && (tts?.isLanguageAvailable(Locale("ta", "IN")) ?: -1) >= TextToSpeech.LANG_AVAILABLE; if (tamilTtsReady) tts?.language = Locale("ta", "IN") }

    private fun start(sessionId: String, workflow: String, baseUrl: String, token: String): Boolean {
        val packageName = targetPackage(workflow) ?: return false
        if (packageManager.getLaunchIntentForPackage(packageName) == null) { speak("தேவையான செயலி இந்த phone-ல் இல்லை."); return false }
        guidance = GuidanceConfig(sessionId, workflow, baseUrl.trimEnd('/'), token, packageName)
        targetId = null; showBubble(); speak("$workflow வழிகாட்டுதல் தொடங்குகிறது. செயலியைத் திறக்கிறேன்.")
        packageManager.getLaunchIntentForPackage(packageName)?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }?.let(::startActivity)
        return true
    }

    private fun targetPackage(workflow: String): String? = when (workflow) {
        "RAPIDO" -> "com.rapido.passenger"
        "WHATSAPP" -> "com.whatsapp"
        "CONTACTS" -> "com.samsung.android.contacts" // Samsung first; generic Contacts fallback is handled by app launcher below.
        else -> null
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType !in setOf(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED, AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED, AccessibilityEvent.TYPE_VIEW_CLICKED, AccessibilityEvent.TYPE_VIEW_SCROLLED)) return
        val now = System.currentTimeMillis(); if (now - lastEventAt < 400) return; lastEventAt = now
        val root = rootInActiveWindow ?: return
        val current = mutableListOf<UiItem>(); collect(root, current)
        val raw = "${root.packageName}|${current.joinToString { it.text + it.description + it.bounds }}"
        val signature = MessageDigest.getInstance("SHA-256").digest(raw.toByteArray()).joinToString("") { "%02x".format(it) }.take(32)
        if (signature == lastSignature) return
        lastSignature = signature; elements = current; refreshHighlight()
        eventSink?.success(snapshotMap(root.packageName?.toString() ?: "unknown", signature, current))
        val config = guidance ?: return
        if (root.packageName?.toString() != config.targetPackage) return
        requestNativeGuidance(config, root.packageName.toString(), signature, current)
    }

    private fun collect(node: AccessibilityNodeInfo, output: MutableList<UiItem>) {
        val text = node.text?.toString().orEmpty(); val description = node.contentDescription?.toString().orEmpty(); val resource = node.viewIdResourceName.orEmpty(); val label = "$text $description $resource".lowercase()
        val bounds = Rect(); node.getBoundsInScreen(bounds)
        // Send a small actionable snapshot. Complex third-party screens otherwise exceed
        // the backend's 80-element privacy/performance limit and get rejected.
        val useful = node.isClickable || node.isEditable || text.isNotBlank() || description.isNotBlank() || resource.isNotBlank()
        if (output.size < 75 && node.isVisibleToUser && useful && bounds.width() > 0 && bounds.height() > 0 && privateTerms.none { label.contains(it) }) output += UiItem("element_${output.size}", text, description, resource, node.className?.toString().orEmpty(), bounds, node.isClickable, node.isEditable)
        for (index in 0 until node.childCount) node.getChild(index)?.let { child -> collect(child, output); child.recycle() }
    }

    private fun snapshotMap(packageName: String, signature: String, items: List<UiItem>): Map<String, Any> = mapOf("package_name" to packageName, "screen_signature" to signature, "elements" to items.map(::itemMap))
    private fun itemMap(item: UiItem): Map<String, Any> = mapOf("id" to item.id, "text" to item.text, "content_description" to item.description, "resource_id" to item.resource, "class_name" to item.className, "bounds" to mapOf("left" to item.bounds.left, "top" to item.bounds.top, "right" to item.bounds.right, "bottom" to item.bounds.bottom), "clickable" to item.clickable, "visible" to true, "editable" to item.editable)

    private fun requestNativeGuidance(config: GuidanceConfig, packageName: String, signature: String, items: List<UiItem>) = executor.execute {
        try {
            val payload = JSONObject().put("session_id", config.sessionId).put("snapshot", JSONObject(snapshotMap(packageName, signature, items)))
            val connection = (URL("${config.baseUrl}/api/v1/guidance").openConnection() as HttpURLConnection).apply { requestMethod = "POST"; connectTimeout = 8000; readTimeout = 20000; setRequestProperty("Content-Type", "application/json"); setRequestProperty("X-Namma-Token", config.token); doOutput = true }
            connection.outputStream.use { it.write(payload.toString().toByteArray()) }
            if (connection.responseCode !in 200..299) return@execute
            val response = connection.inputStream.bufferedReader().use { it.readText() }; val json = JSONObject(response)
            val selectedId = if (json.isNull("target_element_id")) null else json.getString("target_element_id")
            if (selectedId != null && items.none { it.id == selectedId }) return@execute
            val instruction = json.optString("instruction_tamil")
            // Network work is off-main-thread; overlays must be changed on the
            // service main thread or Android silently rejects the visual update.
            mainHandler.post {
                if (guidance?.sessionId != config.sessionId) return@post
                targetId = selectedId
                refreshHighlight()
                if (instruction.isNotBlank()) speak(instruction)
            }
        } catch (_: Exception) { /* Keep user interaction uninterrupted if LAN changes. */ }
    }

    private fun refreshHighlight() {
        val item = elements.firstOrNull { it.id == targetId }
        removeHighlight()
        if (item == null) return
        val view = View(this).apply { background = GradientDrawable().apply { setColor(Color.TRANSPARENT); setStroke(9, Color.YELLOW); cornerRadius = 22f } }
        highlight = view
        val b = item.bounds
        val params = WindowManager.LayoutParams(b.width(), b.height(), WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, android.graphics.PixelFormat.TRANSLUCENT).apply { gravity = Gravity.TOP or Gravity.START; x = b.left; y = b.top }
        getSystemService(WindowManager::class.java).addView(view, params)
    }

    private fun showBubble() {
        if (bubble != null) return
        val view = android.widget.TextView(this).apply { text = "  ✕  வழிகாட்டலை நிறுத்து  "; setTextColor(Color.WHITE); textSize = 14f; gravity = Gravity.CENTER; background = GradientDrawable().apply { setColor(Color.rgb(18, 42, 67)); cornerRadius = 48f }; setPadding(16, 0, 16, 0); setOnClickListener { stop("வழிகாட்டுதல் நிறுத்தப்பட்டது.") } }
        bubble = view
        val params = WindowManager.LayoutParams(WindowManager.LayoutParams.WRAP_CONTENT, 58, WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, android.graphics.PixelFormat.TRANSLUCENT).apply { gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL; y = 105 }
        getSystemService(WindowManager::class.java).addView(view, params)
    }

    private fun stop(message: String) { guidance = null; targetId = null; removeHighlight(); bubble?.let { getSystemService(WindowManager::class.java).removeView(it) }; bubble = null; speak(message) }
    private fun removeHighlight() { highlight?.let { getSystemService(WindowManager::class.java).removeView(it) }; highlight = null }
    private fun speak(text: String) { tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "namma-guidance") }
    // Android may interrupt spoken accessibility feedback when another service speaks.
    // This must not end an active user guidance session or remove its overlay.
    override fun onInterrupt() { tts?.stop() }
    override fun onDestroy() { if (active === this) active = null; stop(""); tts?.shutdown(); executor.shutdownNow(); super.onDestroy() }
}
