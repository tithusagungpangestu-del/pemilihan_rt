import 'package:flutter_test/flutter_test.dart';
import 'package:pemilihan_rt/core/utils/token_helper.dart';

void main() {
  test('hashToken konsisten meski huruf kecil, spasi, atau tanda hubung', () {
    final h1 = TokenHelper.hashToken(
      electionId: 'rt04-2026',
      rawCode: 'AB3K-9M2P',
    );
    final h2 = TokenHelper.hashToken(
      electionId: 'rt04-2026',
      rawCode: ' ab3k 9m2p ',
    );
    final hOther = TokenHelper.hashToken(
      electionId: 'rt05-2026',
      rawCode: 'AB3K9M2P',
    );

    expect(h1, equals(h2));
    expect(h1.length, equals(64));
    expect(h1, isNot(equals(hOther)));
  });

  test('generateCode menghasilkan panjang 8 dan bisa diformat cetak', () {
    final code = TokenHelper.generateCode();
    expect(code.length, equals(8));
    expect(TokenHelper.formatForPrint(code).length, equals(9));
  });
}
