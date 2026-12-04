package com.nammaguideai.viewmodel

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.nammaguideai.accessibility.NammaAccessibilityService
import com.nammaguideai.models.*
import com.nammaguideai.network.NammaApi
import com.nammaguideai.workflow.GuidanceState
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch

data class GuideUiState(val state: GuidanceState = GuidanceState.IDLE, val transcript: String = "", val task: String = "", val instruction: String = "வணக்கம்! நான் எப்படி உதவலாம்?", val englishInstruction: String = "How can I help?", val step: Int = 0, val error: String? = null)

class GuideViewModel(private val api: NammaApi) : ViewModel() {
    private val mutableState = MutableStateFlow(GuideUiState())
    val uiState: StateFlow<GuideUiState> = mutableState
    private var sessionId: String? = null

    fun handleTranscript(transcript: String) = viewModelScope.launch {
        mutableState.value = mutableState.value.copy(state = GuidanceState.TRANSCRIBING, transcript = transcript)
        runCatching { api.intent(IntentRequest(transcript)) }.onSuccess { intent ->
            if (intent.workflow == "UNKNOWN") { mutableState.value = mutableState.value.copy(state = GuidanceState.ERROR, instruction = intent.instruction_tamil, englishInstruction = intent.instruction_english); return@onSuccess }
            runCatching { api.startSession(SessionStartRequest(intent.workflow, transcript)) }.onSuccess { session ->
                sessionId = session.session_id
                mutableState.value = mutableState.value.copy(state = GuidanceState.INTENT_DETECTED, task = intent.display_name, instruction = intent.instruction_tamil, englishInstruction = intent.instruction_english, step = 1)
            }.onFailure { fail(it) }
        }.onFailure { fail(it) }
    }
    fun analyze(snapshot: ScreenSnapshot) = viewModelScope.launch {
        val id = sessionId ?: return@launch
        mutableState.value = mutableState.value.copy(state = GuidanceState.ANALYZING_SCREEN)
        runCatching { api.guidance(GuidanceRequest(id, snapshot)) }.onSuccess { response ->
            val valid = response.target_element_id == null || snapshot.elements.any { it.id == response.target_element_id && it.visible }
            if (!valid) { fail(IllegalStateException("Backend returned stale element")); return@onSuccess }
            NammaAccessibilityService.setHighlight(response.target_element_id)
            mutableState.value = mutableState.value.copy(state = GuidanceState.GUIDING_USER, instruction = response.instruction_tamil, englishInstruction = response.instruction_english, step = mutableState.value.step + 1)
        }.onFailure { fail(it) }
    }
    fun pause() { mutableState.value = mutableState.value.copy(state = GuidanceState.PAUSED) }
    fun stop() { NammaAccessibilityService.setHighlight(null); sessionId = null; mutableState.value = GuideUiState(state = GuidanceState.STOPPED, instruction = "வழிகாட்டுதல் நிறுத்தப்பட்டது.", englishInstruction = "Guidance stopped.") }
    private fun fail(error: Throwable) { mutableState.value = mutableState.value.copy(state = GuidanceState.ERROR, error = error.message, instruction = "சேவையகத்துடன் இணைக்க முடியவில்லை.", englishInstruction = "Unable to connect to the local server.") }
}
