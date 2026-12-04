package com.nammaguideai.models

import kotlinx.serialization.Serializable

@Serializable data class Rect(val left: Int, val top: Int, val right: Int, val bottom: Int)
@Serializable data class UiElement(val id: String, val text: String = "", val content_description: String = "", val resource_id: String = "", val class_name: String = "", val bounds: Rect, val clickable: Boolean, val visible: Boolean, val editable: Boolean)
@Serializable data class ScreenSnapshot(val package_name: String, val screen_signature: String, val elements: List<UiElement>)
@Serializable data class IntentRequest(val transcript: String)
@Serializable data class IntentResponse(val workflow: String, val display_name: String, val confidence: Float, val instruction_tamil: String, val instruction_english: String)
@Serializable data class SessionStartRequest(val workflow: String, val transcript: String)
@Serializable data class SessionResponse(val session_id: String, val workflow: String, val status: String)
@Serializable data class GuidanceRequest(val session_id: String, val snapshot: ScreenSnapshot)
@Serializable data class GuidanceResponse(val status: String, val target_element_id: String? = null, val instruction_tamil: String, val instruction_english: String, val confidence: Float, val requires_user_confirmation: Boolean = false)
