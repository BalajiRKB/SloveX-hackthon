class UiElement {
  const UiElement({
    required this.id,
    required this.text,
    required this.description,
    required this.resourceId,
    required this.bounds,
    required this.clickable,
    required this.visible,
    required this.editable,
  });
  final String id, text, description, resourceId;
  final Map<String, dynamic> bounds;
  final bool clickable, visible, editable;
  factory UiElement.fromJson(Map<dynamic, dynamic> json) => UiElement(
    id: json['id'] as String,
    text: (json['text'] ?? '') as String,
    description: (json['content_description'] ?? '') as String,
    resourceId: (json['resource_id'] ?? '') as String,
    bounds: Map<String, dynamic>.from(json['bounds'] as Map),
    clickable: json['clickable'] == true,
    visible: json['visible'] == true,
    editable: json['editable'] == true,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'content_description': description,
    'resource_id': resourceId,
    'class_name': '',
    'bounds': bounds,
    'clickable': clickable,
    'visible': visible,
    'editable': editable,
  };
}

class ScreenSnapshot {
  const ScreenSnapshot({
    required this.packageName,
    required this.signature,
    required this.elements,
  });
  final String packageName, signature;
  final List<UiElement> elements;
  factory ScreenSnapshot.fromJson(Map<dynamic, dynamic> json) => ScreenSnapshot(
    packageName: json['package_name'] as String,
    signature: json['screen_signature'] as String,
    elements: (json['elements'] as List)
        .map((e) => UiElement.fromJson(e as Map))
        .toList(),
  );
  Map<String, dynamic> toJson() => {
    'package_name': packageName,
    'screen_signature': signature,
    'elements': elements.map((e) => e.toJson()).toList(),
  };
}
