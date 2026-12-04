package com.nammaguideai

import android.Manifest
import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.nammaguideai.accessibility.NammaAccessibilityService
import com.nammaguideai.network.ApiFactory
import com.nammaguideai.viewmodel.GuideViewModel
import com.nammaguideai.voice.TamilTts

class MainActivity : ComponentActivity() {
    private val viewModel by viewModels<GuideViewModel> { viewModelFactory { initializer { GuideViewModel(ApiFactory.create(BuildConfig.BACKEND_URL, BuildConfig.API_TOKEN)) } } }
    private lateinit var tts: TamilTts
    private val microphonePermission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { }
    override fun onCreate(savedInstanceState: Bundle?) { super.onCreate(savedInstanceState); tts = TamilTts(this); microphonePermission.launch(Manifest.permission.RECORD_AUDIO)
        NammaAccessibilityService.listener = { viewModel.analyze(it) }
        setContent { NammaApp(viewModel, tts, { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)) }) }
    }
    override fun onDestroy() { NammaAccessibilityService.listener = null; tts.shutdown(); super.onDestroy() }
}

@Composable private fun NammaApp(vm: GuideViewModel, tts: TamilTts, openAccessibility: () -> Unit) {
    val state by vm.uiState.collectAsStateWithLifecycle()
    LaunchedEffect(state.instruction) { tts.speak(state.instruction, state.englishInstruction) }
    MaterialTheme(colorScheme = lightColorScheme(primary = androidx.compose.ui.graphics.Color(0xFF005AC1))) {
        Surface(Modifier.fillMaxSize()) { Column(Modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
            Text("நம்ம Guide AI", style = MaterialTheme.typography.displaySmall)
            Text("Namma Guide AI — உங்கள் குரல் வழிகாட்டி", style = MaterialTheme.typography.titleMedium)
            Card { Column(Modifier.padding(20.dp)) { Text("${state.task.ifBlank { "தயார்" }}  •  படி ${state.step}"); Spacer(Modifier.height(8.dp)); Text(state.instruction, style = MaterialTheme.typography.headlineSmall) } }
            Button(onClick = openAccessibility, modifier = Modifier.fillMaxWidth().height(64.dp)) { Text("Accessibility அனுமதியை திறக்கவும்") }
            Text("ஒரு உதவியைத் தேர்ந்தெடுக்கவும்", style = MaterialTheme.typography.titleLarge)
            AssistChip(onClick = { vm.handleTranscript("Ramesh contact கண்டுபிடிக்கணும்") }, label = { Text("Contacts தேடல்") })
            AssistChip(onClick = { vm.handleTranscript("WhatsApp-ல message அனுப்பணும்") }, label = { Text("WhatsApp வழிகாட்டுதல்") })
            AssistChip(onClick = { vm.handleTranscript("எனக்கு Rapido book பண்ணணும்") }, label = { Text("Rapido வழிகாட்டுதல்") })
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) { Button(onClick = { tts.speak(state.instruction, state.englishInstruction) }, modifier = Modifier.weight(1f)) { Text("மீண்டும்") }; OutlinedButton(onClick = vm::pause, modifier = Modifier.weight(1f)) { Text("இடைநிறுத்து") }; OutlinedButton(onClick = vm::stop, modifier = Modifier.weight(1f)) { Text("நிறுத்து") } }
            state.error?.let { Text(it, color = MaterialTheme.colorScheme.error) }
        } }
    }
}
