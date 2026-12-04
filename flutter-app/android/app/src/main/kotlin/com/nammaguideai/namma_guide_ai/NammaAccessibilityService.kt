package com.nammaguideai.namma_guide_ai

import android.accessibilityservice.AccessibilityService
import android.graphics.Color
import android.graphics.Rect
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.flutter.plugin.common.EventChannel
import java.security.MessageDigest

class NammaAccessibilityService : AccessibilityService() {
    companion object { var eventSink: EventChannel.EventSink? = null; private var active: NammaAccessibilityService? = null
        fun setHighlight(id: String?) { active?.targetId = id; active?.refreshOverlay() }
        fun enabled() = active != null }
    private var targetId: String? = null; private var elements: List<Map<String, Any>> = emptyList(); private var signature = ""; private var lastEvent = 0L; private var overlay: View? = null
    private val sensitive = listOf("password", "pin", "cvv", "otp", "credit card", "payment")
    override fun onServiceConnected() { active = this }
    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType !in setOf(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED, AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED, AccessibilityEvent.TYPE_VIEW_CLICKED, AccessibilityEvent.TYPE_VIEW_SCROLLED)) return
        if (System.currentTimeMillis() - lastEvent < 350) return; lastEvent = System.currentTimeMillis()
        val root = rootInActiveWindow ?: return; val result = mutableListOf<Map<String, Any>>(); collect(root, result)
        val value = "${root.packageName}|${result.joinToString { it["text"].toString() + it["bounds"].toString() }}"; val next = MessageDigest.getInstance("SHA-256").digest(value.toByteArray()).joinToString("") { "%02x".format(it) }.take(32)
        if (next == signature) return; signature = next; elements = result; refreshOverlay()
        eventSink?.success(mapOf("package_name" to (root.packageName?.toString() ?: "unknown"), "screen_signature" to next, "elements" to result))
    }
    private fun collect(node: AccessibilityNodeInfo, out: MutableList<Map<String, Any>>) {
        val text = node.text?.toString().orEmpty(); val description = node.contentDescription?.toString().orEmpty(); val resource = node.viewIdResourceName.orEmpty(); val label = "$text $description $resource".lowercase(); val box = Rect(); node.getBoundsInScreen(box)
        if (node.isVisibleToUser && box.width() > 0 && box.height() > 0 && sensitive.none { label.contains(it) }) out += mapOf("id" to "element_${out.size}", "text" to text, "content_description" to description, "resource_id" to resource, "class_name" to (node.className?.toString().orEmpty()), "bounds" to mapOf("left" to box.left, "top" to box.top, "right" to box.right, "bottom" to box.bottom), "clickable" to node.isClickable, "visible" to true, "editable" to node.isEditable)
        for (index in 0 until node.childCount) node.getChild(index)?.let { collect(it, out); it.recycle() }
    }
    private fun refreshOverlay() { val target = elements.firstOrNull { it["id"] == targetId } ?: run { removeOverlay(); return }; val b = target["bounds"] as Map<*, *>; removeOverlay(); val view = View(this).apply { background = GradientDrawable().apply { setColor(Color.TRANSPARENT); setStroke(8, Color.YELLOW); cornerRadius = 20f } }; overlay = view
        val p = WindowManager.LayoutParams((b["right"] as Int) - (b["left"] as Int), (b["bottom"] as Int) - (b["top"] as Int), WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, android.graphics.PixelFormat.TRANSLUCENT).apply { gravity = Gravity.TOP or Gravity.START; x = b["left"] as Int; y = b["top"] as Int }; getSystemService(WindowManager::class.java).addView(view, p) }
    private fun removeOverlay() { overlay?.let { getSystemService(WindowManager::class.java).removeView(it) }; overlay = null }
    override fun onInterrupt() { removeOverlay() }
    override fun onDestroy() { if (active === this) active = null; removeOverlay(); super.onDestroy() }
}
