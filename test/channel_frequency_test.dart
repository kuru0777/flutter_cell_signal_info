import 'package:flutter_cell_signal_info/src/channel_frequency.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LTE', () {
    test('turns an EARFCN into its band and frequency', () {
      // Worked examples: F = F_low + 0.1 (N - N_offset).
      expect(lteBandOf(300)!.band, 1);
      expect(lteFrequencyMhz(300), closeTo(2140, 0.001));
      expect(lteBandOf(1300)!.band, 3);
      expect(lteFrequencyMhz(1300), closeTo(1815, 0.001));
      expect(lteBandOf(3050)!.band, 7);
      expect(lteFrequencyMhz(3050), closeTo(2650, 0.001));
      expect(lteBandOf(6300)!.band, 20);
      expect(lteFrequencyMhz(6300), closeTo(806, 0.001));
      expect(lteBandOf(9310)!.band, 28);
      expect(lteFrequencyMhz(9310), closeTo(768, 0.001));
      expect(lteBandOf(66486)!.band, 66);
      expect(lteFrequencyMhz(66486), closeTo(2115, 0.001));
    });

    test('has no band for the gaps between ranges', () {
      expect(lteBandOf(-1), isNull);
      expect(lteBandOf(5000), isNull);
      expect(lteFrequencyMhz(20000), isNull);
    });

    test('lists bands that are in order and do not overlap', () {
      for (var i = 1; i < lteBands.length; i++) {
        expect(
          lteBands[i].first,
          greaterThan(lteBands[i - 1].last),
          reason: 'band ${lteBands[i].band}',
        );
        expect(lteBands[i].last, greaterThan(lteBands[i].first));
      }
    });
  });

  test('NR uses a different raster below 3 GHz, below 24.25 GHz and above', () {
    expect(nrFrequencyMhz(428000), closeTo(2140, 0.001));
    expect(nrFrequencyMhz(600000), closeTo(3000, 0.001));
    expect(nrFrequencyMhz(636666), closeTo(3549.99, 0.001));
    expect(nrFrequencyMhz(2016667), closeTo(24250.08, 0.001));
    expect(nrFrequencyMhz(-1), isNull);
    expect(nrFrequencyMhz(9999999), isNull);
  });

  test('WCDMA adds the offset of the band', () {
    expect(wcdmaFrequencyMhz(10562), closeTo(2112.4, 0.001));
    expect(wcdmaFrequencyMhz(3088), closeTo(957.6, 0.001));
    expect(wcdmaFrequencyMhz(1), isNull);
  });

  group('GSM', () {
    test('covers 900, 850 and 1800 MHz', () {
      expect(gsmFrequencyMhz(62), closeTo(947.4, 0.001));
      expect(gsmFrequencyMhz(975), closeTo(925.2, 0.001));
      expect(gsmFrequencyMhz(128), closeTo(869.2, 0.001));
      expect(gsmFrequencyMhz(700, mcc: '286'), closeTo(1842.8, 0.001));
      expect(gsmFrequencyMhz(885), closeTo(1879.8, 0.001));
    });

    test('does not guess where an ARFCN means two frequencies', () {
      expect(gsmFrequencyMhz(700), isNull);
      expect(gsmFrequencyMhz(700, mcc: '310'), isNull);
      expect(gsmFrequencyMhz(700, mcc: '724'), isNull);
    });
  });
}
