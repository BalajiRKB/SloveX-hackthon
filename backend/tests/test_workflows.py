from app.models.schemas import Rect, ScreenSnapshot, UiElement, Workflow
from app.workflows.guidance import next_guidance
from app.workflows.intent import detect_intent


def element(id: str, label: str, clickable: bool = True) -> UiElement:
    return UiElement(id=id, text=label, bounds=Rect(left=0, top=0, right=100, bottom=50), clickable=clickable)


def test_mixed_tamil_english_whatsapp_intent():
    assert detect_intent("WhatsApp-ல என் மகனுக்கு message அனுப்பணும்").workflow == Workflow.WHATSAPP


def test_tamil_rapido_intent():
    assert detect_intent("எனக்கு Rapido book பண்ணணும்").workflow == Workflow.RAPIDO


def test_target_is_real_element_id():
    screen = ScreenSnapshot(package_name="com.android.contacts", screen_signature="a", elements=[element("element_1", "Search")])
    response = next_guidance(Workflow.CONTACTS, screen)
    assert response.target_element_id == "element_1"


def test_rapido_unclickable_accessibility_button_is_guided():
    screen = ScreenSnapshot(package_name="com.rapido.passenger", screen_signature="home", elements=[UiElement(id="element_1", text="", content_description="Where do you want to go?", class_name="android.widget.Button", bounds=Rect(left=62, top=478, right=1018, bottom=586), clickable=False)])
    response = next_guidance(Workflow.RAPIDO, screen)
    assert response.target_element_id == "element_1"


def test_payment_control_is_never_selected():
    screen = ScreenSnapshot(package_name="x", screen_signature="a", elements=[element("element_1", "Pay now")])
    response = next_guidance(Workflow.RAPIDO, screen)
    assert response.target_element_id is None
    assert response.status == "SAFE_FALLBACK"
