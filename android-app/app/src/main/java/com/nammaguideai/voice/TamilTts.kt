package com.nammaguideai.voice

import android.content.Context
import android.speech.tts.TextToSpeech
import java.util.Locale

class TamilTts(context: Context) : TextToSpeech.OnInitListener {
    private val engine = TextToSpeech(context, this)
    var tamilAvailable = false; private set
    override fun onInit(status: Int) { tamilAvailable = status == TextToSpeech.SUCCESS && engine.isLanguageAvailable(Locale("ta", "IN")) >= TextToSpeech.LANG_AVAILABLE; if (tamilAvailable) engine.language = Locale("ta", "IN") }
    fun speak(tamil: String, englishFallback: String) { engine.speak(if (tamilAvailable) tamil else englishFallback, TextToSpeech.QUEUE_FLUSH, null, "guidance") }
    fun shutdown() = engine.shutdown()
}
