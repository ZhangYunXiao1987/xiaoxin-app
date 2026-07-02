// XiaoXin APP 热词配置测试

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoxin/modules/settings/keyword_config_service.dart';

void main() {
  group('KeywordConfigService', () {
    test('normalizes keyword text by trimming blank lines', () {
      final text = KeywordConfigService.normalizeKeywordsText('''

 x iǎo zh ì x iǎo zh ì @小智小智

x iǎo ān x iǎo ān @小安小安
''');

      expect(
        text,
        'x iǎo zh ì x iǎo zh ì @小智小智\n'
        'x iǎo ān x iǎo ān @小安小安\n',
      );
    });

    test('validates required sherpa keyword format', () {
      final result = KeywordConfigService.validateKeywordsText('''
x iǎo zh ì x iǎo zh ì @小智小智
x iǎo ān x iǎo ān
x iǎo q ǐ x iǎo q ǐ @
''');

      expect(result.isValid, isFalse);
      expect(result.errors, ['第 2 行缺少 @中文热词', '第 3 行 @ 后缺少中文热词']);
    });

    test('requires at least one keyword line', () {
      final result = KeywordConfigService.validateKeywordsText('  \n\n');

      expect(result.isValid, isFalse);
      expect(result.errors, ['至少保留一个热词']);
    });
  });
}
