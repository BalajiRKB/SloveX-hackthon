from app.models.schemas import GuidanceResponse, ScreenSnapshot, UiElement, Workflow

SENSITIVE = ("password", "credit card", "cvv", "otp", "upi pin", "payment", "pay now")
TARGETS = {
    Workflow.CONTACTS: (("search", "தேடு"), ("ramesh", "ரமேஷ்")),
    Workflow.WHATSAPP: (("new chat", "search", "message", "chat", "தேடு"), ("send", "அனுப்பு")),
    Workflow.RAPIDO: (("where do", "want to go", "destination", "pickup", "drop", "search", "bike", "book", "ride"),),
}


def _label(element: UiElement) -> str:
    return " ".join((element.text, element.content_description, element.resource_id)).lower()


def _safe(element: UiElement) -> bool:
    label = _label(element)
    return element.visible and not any(term in label for term in SENSITIVE)


def _find(snapshot: ScreenSnapshot, terms: tuple[str, ...]) -> UiElement | None:
    return next((e for e in snapshot.elements if _safe(e) and (e.clickable or e.editable or "button" in e.class_name.lower()) and any(t in _label(e) for t in terms)), None)


def next_guidance(workflow: Workflow, snapshot: ScreenSnapshot) -> GuidanceResponse:
    # Only a current snapshot element can be returned; this prevents invented coordinates/IDs.
    for term_group in TARGETS.get(workflow, ()):
        candidate = _find(snapshot, term_group)
        if candidate:
            label = candidate.text or candidate.content_description or "button"
            return GuidanceResponse(status="GUIDE", target_element_id=candidate.id,
                instruction_tamil=f"{label} என்பதைத் தொடுங்கள்.",
                instruction_english=f"Tap {label}.", confidence=0.8)
    # Rapido versions frequently use an unlabeled editable destination field.
    # A visible editable node is safer than guessing a coordinate and still lets
    # the user choose every destination/result manually.
    if workflow == Workflow.RAPIDO:
        candidate = next((e for e in snapshot.elements if _safe(e) and e.visible and e.editable), None)
        if candidate:
            return GuidanceResponse(status="GUIDE", target_element_id=candidate.id,
                instruction_tamil="Destination தேடல் பெட்டியைத் தொடுங்கள்.",
                instruction_english="Tap the destination search box.", confidence=0.55)
    return GuidanceResponse(status="SAFE_FALLBACK", target_element_id=None,
        instruction_tamil="சரியான பொத்தான் தெரியவில்லை. திரையை மாற்றாமல் மீண்டும் முயற்சிக்கவும் அல்லது வழிகாட்டுதலை நிறுத்தவும்.",
        instruction_english="I cannot reliably see the next control. Please retry or stop guidance.", confidence=0.0)
