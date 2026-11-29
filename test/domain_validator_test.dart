import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/core/utils/domain_validator.dart';

void main() {
  group('DomainValidator.normalize', () {
    test('normalizes URLs, wildcards, trailing dots, and casing', () {
      expect(DomainValidator.normalize('Example.COM.'), 'example.com');
      expect(
        DomainValidator.normalize('https://Sub.Example.com/path?x=1#top'),
        'sub.example.com',
      );
      expect(DomainValidator.normalize('*.ads.example.net'), 'ads.example.net');
      expect(DomainValidator.normalize('||tracker.example.org^'), 'tracker.example.org');
    });

    test('rejects invalid inputs, raw IPs, and empty strings', () {
      expect(DomainValidator.normalize(null), isNull);
      expect(DomainValidator.normalize(''), isNull);
      expect(DomainValidator.normalize('   '), isNull);
      expect(DomainValidator.normalize('localhost'), isNull);
      expect(DomainValidator.normalize('192.168.1.1'), isNull);
      expect(DomainValidator.normalize('invalid domain.com'), isNull);
      expect(DomainValidator.normalize('-bad.com'), isNull);
    });
  });

  group('DomainValidator.parseBulkInput', () {
    test('parses hosts entries, plain domains, comments, and reports invalid lines', () {
      const raw = '''
# Comment line
0.0.0.0 ads.example.com
127.0.0.1 tracker.example.net
127.0.0.1 localhost
example.org
not a valid domain
''';
      final parsed = DomainValidator.parseBulkInput(raw);
      expect(parsed.valid, ['ads.example.com', 'example.org', 'tracker.example.net']);
      expect(parsed.invalidLines, containsAll(['127.0.0.1 localhost', 'not a valid domain']));
    });
  });

  group('DomainValidator.isValidIpLiteral', () {
    test('accepts valid IPv4 and IPv6 literals and rejects hostnames', () {
      expect(DomainValidator.isValidIpLiteral('1.1.1.3'), isTrue);
      expect(DomainValidator.isValidIpLiteral('185.228.168.168'), isTrue);
      expect(DomainValidator.isValidIpLiteral('2606:4700:4700::1113'), isTrue);
      expect(DomainValidator.isValidIpLiteral('999.1.1.1'), isFalse);
      expect(DomainValidator.isValidIpLiteral('dns.google'), isFalse);
    });
  });
}
