package com.nammaguideai.overlay

import android.accessibilityservice.AccessibilityService
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import com.nammaguideai.models.Rect

class HighlightOverlay(private val service: AccessibilityService) {
    private val windowManager = service.getSystemService(WindowManager::class.java)
    private var view: View? = null
    fun show(bounds: Rect) {
        remove()
        view = View(service).apply { background = GradientDrawable().apply { setColor(Color.TRANSPARENT); setStroke(8, Color.YELLOW); cornerRadius = 20f } }
        val params = WindowManager.LayoutParams(bounds.right - bounds.left, bounds.bottom - bounds.top, WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, android.graphics.PixelFormat.TRANSLUCENT).apply { gravity = Gravity.TOP or Gravity.START; x = bounds.left; y = bounds.top }
        windowManager.addView(view, params)
    }
    fun remove() { view?.let { windowManager.removeView(it) }; view = null }
}
