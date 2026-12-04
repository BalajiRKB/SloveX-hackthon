import 'package:flutter_test/flutter_test.dart';
import 'package:namma_guide_ai/models/models.dart';

void main() {
  test('UI element serializes a temporary accessibility ID', () {
    const element = UiElement(
      id: 'element_1',
      text: 'Search',
      description: '',
      resourceId: '',
      bounds: {'left': 0, 'top': 0, 'right': 20, 'bottom': 20},
      clickable: true,
      visible: true,
      editable: false,
    );
    expect(element.toJson()['id'], 'element_1');
  });
}
