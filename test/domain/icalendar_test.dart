import 'package:flutter_test/flutter_test.dart';
import 'package:zhonka/domain/icalendar.dart';

void main() {
  group('parseIcalendar', () {
    test('reads nested components, parameters and folded lines', () {
      final calendar = parseIcalendar(
        'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nBEGIN:VTODO\r\nUID:abc\r\nSUMMARY:A long\r\n  title\r\n'
        'DUE;VALUE=DATE:20261203\r\nATTENDEE;CN="Doe; Jane":mailto:jane@example.com\r\n'
        'BEGIN:VALARM\r\nACTION:DISPLAY\r\nEND:VALARM\r\nEND:VTODO\r\nEND:VCALENDAR\r\n',
      );
      final vtodo = calendar.childrenNamed('VTODO').single;
      expect(calendar.name, 'VCALENDAR');
      expect(vtodo.property('SUMMARY')!.value, 'A long title');
      expect(vtodo.property('DUE')!.parameters, {'VALUE': 'DATE'});
      expect(vtodo.property('ATTENDEE')!.parameters['CN'], 'Doe; Jane');
      expect(vtodo.property('ATTENDEE')!.value, 'mailto:jane@example.com');
      expect(vtodo.childrenNamed('VALARM').single.property('ACTION')!.value, 'DISPLAY');
      expect(vtodo.property('MISSING'), isNull);
    });

    test('accepts bare LF line endings and lower-case names', () {
      final calendar = parseIcalendar('begin:vcalendar\nuid:x\nend:vcalendar\n');
      expect(calendar.name, 'VCALENDAR');
      expect(calendar.property('UID')!.value, 'x');
    });

    test('rejects broken structure', () {
      expect(() => parseIcalendar(''), throwsA(isA<IcalFormatException>()));
      expect(() => parseIcalendar('BEGIN:VCALENDAR\r\n'), throwsA(isA<IcalFormatException>()));
      expect(() => parseIcalendar('BEGIN:A\r\nEND:B\r\n'), throwsA(isA<IcalFormatException>()));
      expect(() => parseIcalendar('UID:x\r\n'), throwsA(isA<IcalFormatException>()));
      expect(() => parseIcalendar('BEGIN:A\r\nNOVALUE\r\nEND:A\r\n'), throwsA(isA<IcalFormatException>()));
      expect(() => parseIcalendar('BEGIN:A\r\nEND:A\r\nBEGIN:B\r\nEND:B\r\n'), throwsA(isA<IcalFormatException>()));
      expect(const IcalFormatException('x').toString(), contains('x'));
    });
  });

  group('serialiseIcalendar', () {
    test('round-trips and quotes parameters that need it', () {
      final component = IcalComponent(
        'VCALENDAR',
        properties: [
          const IcalProperty('ATTENDEE', 'mailto:a@b.c', parameters: {'CN': 'Doe; Jane', 'ROLE': 'CHAIR'}),
        ],
        children: [
          IcalComponent('VTODO', properties: [const IcalProperty('UID', '1')]),
        ],
      );
      final text = serialiseIcalendar(component);
      expect(text, contains('ATTENDEE;CN="Doe; Jane";ROLE=CHAIR:mailto:a@b.c\r\n'));
      final reparsed = parseIcalendar(text);
      expect(reparsed.childrenNamed('VTODO').single.property('UID')!.value, '1');
    });

    test('folds long lines at 75 bytes without splitting a character', () {
      final summary = 'é' * 60;
      final text = serialiseIcalendar(IcalComponent('A', properties: [IcalProperty('SUMMARY', summary)]));
      for (final line in text.split('\r\n')) {
        expect(line.codeUnits.length, lessThanOrEqualTo(75));
      }
      expect(parseIcalendar(text).property('SUMMARY')!.value, summary);
    });
  });

  test('text escaping round-trips', () {
    const original = 'Milk, eggs; bread\\butter\nand jam';
    final escaped = escapeIcalText(original);
    expect(escaped, r'Milk\, eggs\; bread\\butter\nand jam');
    expect(unescapeIcalText(escaped), original);
    expect(unescapeIcalText(r'line\Nnext\'), 'line\nnext\\');
    expect(escapeIcalText('a\r\nb'), r'a\nb');
  });
}
