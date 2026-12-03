import 'dart:convert';

/// A minimal RFC 5545 reader and writer. It keeps every property it doesn't understand, so a task edited here
/// keeps the alarms, recurrence and vendor properties other clients wrote.

final class IcalProperty {
  const IcalProperty(this.name, this.value, {this.parameters = const {}});

  /// Upper case, e.g. `DUE`.
  final String name;

  /// Parameter names upper case; values unquoted.
  final Map<String, String> parameters;

  /// The raw value, still escaped. Use [textValue] for TEXT properties.
  final String value;

  String get textValue => unescapeIcalText(value);
}

final class IcalComponent {
  IcalComponent(this.name, {List<IcalProperty>? properties, List<IcalComponent>? children})
    : properties = properties ?? [],
      children = children ?? [];

  final String name;
  final List<IcalProperty> properties;
  final List<IcalComponent> children;

  IcalProperty? property(String name) {
    for (final property in properties) {
      if (property.name == name) return property;
    }
    return null;
  }

  Iterable<IcalProperty> propertiesNamed(String name) => properties.where((property) => property.name == name);

  Iterable<IcalComponent> childrenNamed(String name) => children.where((child) => child.name == name);
}

final class IcalFormatException implements Exception {
  const IcalFormatException(this.message);
  final String message;

  @override
  String toString() => 'IcalFormatException: $message';
}

/// Parses the outermost component, normally `VCALENDAR`.
IcalComponent parseIcalendar(String text) {
  final stack = <IcalComponent>[];
  IcalComponent? root;
  for (final line in _unfoldLines(text)) {
    if (line.isEmpty) continue;
    final property = _parseContentLine(line);
    if (property.name == 'BEGIN') {
      final component = IcalComponent(property.value.toUpperCase());
      if (stack.isEmpty) {
        if (root != null) throw const IcalFormatException('more than one top-level component');
        root = component;
      } else {
        stack.last.children.add(component);
      }
      stack.add(component);
    } else if (property.name == 'END') {
      if (stack.isEmpty || stack.last.name != property.value.toUpperCase()) {
        throw IcalFormatException('unexpected END:${property.value}');
      }
      stack.removeLast();
    } else {
      if (stack.isEmpty) throw IcalFormatException('property ${property.name} outside a component');
      stack.last.properties.add(property);
    }
  }
  if (root == null) throw const IcalFormatException('no component');
  if (stack.isNotEmpty) throw IcalFormatException('${stack.last.name} is never closed');
  return root;
}

String serialiseIcalendar(IcalComponent component) {
  final buffer = StringBuffer();
  void write(IcalComponent component) {
    buffer.write(_foldLine('BEGIN:${component.name}'));
    for (final property in component.properties) {
      buffer.write(_foldLine(_contentLine(property)));
    }
    component.children.forEach(write);
    buffer.write(_foldLine('END:${component.name}'));
  }

  write(component);
  return buffer.toString();
}

String escapeIcalText(String text) => text
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', r'\n')
    .replaceAll('\n', r'\n');

String unescapeIcalText(String value) {
  final buffer = StringBuffer();
  for (var index = 0; index < value.length; index++) {
    final character = value[index];
    final isEscape = character == r'\' && index + 1 < value.length;
    if (!isEscape) {
      buffer.write(character);
      continue;
    }
    index++;
    final escaped = value[index];
    buffer.write(escaped == 'n' || escaped == 'N' ? '\n' : escaped);
  }
  return buffer.toString();
}

/// Joins folded lines: a line break followed by a space or tab continues the line before it.
List<String> _unfoldLines(String text) {
  final lines = <String>[];
  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    final isContinuation = rawLine.startsWith(' ') || rawLine.startsWith('\t');
    if (isContinuation && lines.isNotEmpty) {
      lines.last += rawLine.substring(1);
    } else {
      lines.add(rawLine);
    }
  }
  return lines;
}

IcalProperty _parseContentLine(String line) {
  var index = 0;
  var isInsideQuotes = false;
  final segments = <String>[];
  var segmentStart = 0;
  for (; index < line.length; index++) {
    final character = line[index];
    if (character == '"') isInsideQuotes = !isInsideQuotes;
    if (isInsideQuotes) continue;
    if (character == ';') {
      segments.add(line.substring(segmentStart, index));
      segmentStart = index + 1;
    } else if (character == ':') {
      break;
    }
  }
  if (index >= line.length) throw IcalFormatException('no value in "$line"');
  segments.add(line.substring(segmentStart, index));

  final parameters = <String, String>{};
  for (final segment in segments.skip(1)) {
    final equals = segment.indexOf('=');
    if (equals < 0) continue;
    final rawParameterValue = segment.substring(equals + 1);
    final isQuoted =
        rawParameterValue.length >= 2 && rawParameterValue.startsWith('"') && rawParameterValue.endsWith('"');
    parameters[segment.substring(0, equals).toUpperCase()] = isQuoted
        ? rawParameterValue.substring(1, rawParameterValue.length - 1)
        : rawParameterValue;
  }
  return IcalProperty(segments.first.toUpperCase(), line.substring(index + 1), parameters: parameters);
}

String _contentLine(IcalProperty property) {
  final buffer = StringBuffer(property.name);
  property.parameters.forEach((name, value) {
    final needsQuotes = value.contains(RegExp('[;:,]'));
    buffer.write(';$name=${needsQuotes ? '"$value"' : value}');
  });
  buffer.write(':${property.value}');
  return buffer.toString();
}

/// Folds at 75 bytes, as RFC 5545 asks, without splitting a multi-byte character.
String _foldLine(String line) {
  const maximumLineBytes = 75;
  final buffer = StringBuffer();
  var bytesOnThisLine = 0;
  for (final rune in line.runes) {
    final character = String.fromCharCode(rune);
    final characterBytes = utf8.encode(character).length;
    if (bytesOnThisLine + characterBytes > maximumLineBytes) {
      buffer.write('\r\n ');
      bytesOnThisLine = 1;
    }
    buffer.write(character);
    bytesOnThisLine += characterBytes;
  }
  buffer.write('\r\n');
  return buffer.toString();
}
