from app.models.schemas import IntentResponse, Workflow


RULES = {
    Workflow.CONTACTS: ("Contacts", ("contact", "contacts", "ரமேஷ்", "கான்டாக்ட்", "தொடர்பு")),
    Workflow.WHATSAPP: ("WhatsApp", ("whatsapp", "message", "மெசேஜ்", "வாட்ஸ்அப்", "செய்தி")),
    Workflow.RAPIDO: ("Rapido", ("rapido", "ride", "book", "ரேபிடோ", "புக்", "சவாரி")),
}


def detect_intent(transcript: str) -> IntentResponse:
    normalized = transcript.lower()
    for workflow, (name, words) in RULES.items():
        if any(word in normalized for word in words):
            return IntentResponse(
                workflow=workflow, display_name=name, confidence=0.85,
                instruction_tamil=f"{name} வழிகாட்டுதலை தொடங்கலாம்.",
                instruction_english=f"Starting {name} guidance.",
            )
    return IntentResponse(workflow=Workflow.UNKNOWN, display_name="Unknown", confidence=0.0,
        instruction_tamil="இந்த கோரிக்கையை புரிந்துகொள்ள முடியவில்லை. தொடர்புகள், WhatsApp அல்லது Rapido என்று சொல்லுங்கள்.",
        instruction_english="I could not understand. Please ask for Contacts, WhatsApp, or Rapido.")
