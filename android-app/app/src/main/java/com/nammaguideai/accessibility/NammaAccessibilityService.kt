package com.nammaguideai.accessibility

import android.accessibilityservice.AccessibilityService
import android.graphics.Rect
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import com.nammaguideai.models.ScreenSnapshot
import com.nammaguideai.models.UiElement
import com.nammaguideai.models.Rect as ApiRect
import com.nammaguideai.overlay.HighlightOverlay
import java.security.MessageDigest

class NammaAccessibilityService : AccessibilityService() {
    companion object {
        var listener: ((ScreenSnapshot) -> Unit)? = null
        private var active: NammaAccessibilityService? = null
        fun setHighlight(id: String?) { active?.highlightTargetId = id; active?.refreshHighlight() }
    }
    private var highlightTargetId: String? = null
    private var latestElements: List<UiElement> = emptyList()
    private val overlay by lazy { HighlightOverlay(this) }
    private var lastSignature = ""
    private var lastEventAt = 0L
    private val privateTerms = listOf("password", "pin", "cvv", "otp", "credit card")

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType !in setOf(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED, AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED, AccessibilityEvent.TYPE_VIEW_CLICKED, AccessibilityEvent.TYPE_VIEW_SCROLLED)) return
        val now = System.currentTimeMillis(); if (now - lastEventAt < 350) return; lastEventAt = now
        val root = rootInActiveWindow ?: return
        val elements = mutableListOf<UiElement>(); collect(root, elements)
        val raw = "${root.packageName}|" + elements.joinToString { "${it.text}:${it.bounds}" }
        val signature = MessageDigest.getInstance("SHA-256").digest(raw.toByteArray()).joinToString("") { "%02x".format(it) }.take(32)
        if (signature == lastSignature) return
        lastSignature = signature
        val snapshot = ScreenSnapshot(root.packageName?.toString() ?: "unknown", signature, elements)
        latestElements = elements
        refreshHighlight()
        listener?.invoke(snapshot)
    }

    private fun collect(node: AccessibilityNodeInfo, out: MutableList<UiElement>) {
        val text = node.text?.toString().orEmpty(); val description = node.contentDescription?.toString().orEmpty()
        val resource = node.viewIdResourceName.orEmpty(); val combined = "$text $description $resource".lowercase()
        val bounds = Rect(); node.getBoundsInScreen(bounds)
        if (node.isVisibleToUser && bounds.width() > 0 && bounds.height() > 0 && privateTerms.none { combined.contains(it) }) {
            out += UiElement("element_${out.size}", text, description, resource, node.className?.toString().orEmpty(), ApiRect(bounds.left, bounds.top, bounds.right, bounds.bottom), node.isClickable, true, node.isEditable)
        }
        for (i in 0 until node.childCount) node.getChild(i)?.let { child -> collect(child, out); child.recycle() }
    }
    private fun refreshHighlight() { val target = latestElements.firstOrNull { it.id == highlightTargetId && it.visible }; if (target != null) overlay.show(target.bounds) else overlay.remove() }
    override fun onServiceConnected() { super.onServiceConnected(); active = this }
    override fun onInterrupt() { overlay.remove() }
    override fun onDestroy() { if (active === this) active = null; overlay.remove(); super.onDestroy() }
}
