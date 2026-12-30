/// Channel number to downlink frequency, from the 3GPP channel rasters.
library;

/// An E-UTRA operating band: its number, the first and last downlink EARFCN and
/// the frequency of the first one in MHz (3GPP TS 36.101, table 5.7.3-1).
typedef LteBand = ({int band, int first, int last, double lowMhz});

/// The E-UTRA bands, in EARFCN order. Their ranges do not overlap, so an EARFCN
/// names exactly one band.
const List<LteBand> lteBands = [
  (band: 1, first: 0, last: 599, lowMhz: 2110),
  (band: 2, first: 600, last: 1199, lowMhz: 1930),
  (band: 3, first: 1200, last: 1949, lowMhz: 1805),
  (band: 4, first: 1950, last: 2399, lowMhz: 2110),
  (band: 5, first: 2400, last: 2649, lowMhz: 869),
  (band: 6, first: 2650, last: 2749, lowMhz: 875),
  (band: 7, first: 2750, last: 3449, lowMhz: 2620),
  (band: 8, first: 3450, last: 3799, lowMhz: 925),
  (band: 9, first: 3800, last: 4149, lowMhz: 1844.9),
  (band: 10, first: 4150, last: 4749, lowMhz: 2110),
  (band: 11, first: 4750, last: 4949, lowMhz: 1475.9),
  (band: 12, first: 5010, last: 5179, lowMhz: 729),
  (band: 13, first: 5180, last: 5279, lowMhz: 746),
  (band: 14, first: 5280, last: 5379, lowMhz: 758),
  (band: 17, first: 5730, last: 5849, lowMhz: 734),
  (band: 18, first: 5850, last: 5999, lowMhz: 860),
  (band: 19, first: 6000, last: 6149, lowMhz: 875),
  (band: 20, first: 6150, last: 6449, lowMhz: 791),
  (band: 21, first: 6450, last: 6599, lowMhz: 1495.9),
  (band: 22, first: 6600, last: 7399, lowMhz: 3510),
  (band: 23, first: 7500, last: 7699, lowMhz: 2180),
  (band: 24, first: 7700, last: 8039, lowMhz: 1525),
  (band: 25, first: 8040, last: 8689, lowMhz: 1930),
  (band: 26, first: 8690, last: 9039, lowMhz: 859),
  (band: 27, first: 9040, last: 9209, lowMhz: 852),
  (band: 28, first: 9210, last: 9659, lowMhz: 758),
  (band: 29, first: 9660, last: 9769, lowMhz: 717),
  (band: 30, first: 9770, last: 9869, lowMhz: 2350),
  (band: 31, first: 9870, last: 9919, lowMhz: 462.5),
  (band: 32, first: 9920, last: 10359, lowMhz: 1452),
  (band: 33, first: 36000, last: 36199, lowMhz: 1900),
  (band: 34, first: 36200, last: 36349, lowMhz: 2010),
  (band: 35, first: 36350, last: 36949, lowMhz: 1850),
  (band: 36, first: 36950, last: 37549, lowMhz: 1930),
  (band: 37, first: 37550, last: 37749, lowMhz: 1910),
  (band: 38, first: 37750, last: 38249, lowMhz: 2570),
  (band: 39, first: 38250, last: 38649, lowMhz: 1880),
  (band: 40, first: 38650, last: 39649, lowMhz: 2300),
  (band: 41, first: 39650, last: 41589, lowMhz: 2496),
  (band: 42, first: 41590, last: 43589, lowMhz: 3400),
  (band: 43, first: 43590, last: 45589, lowMhz: 3600),
  (band: 44, first: 45590, last: 46589, lowMhz: 703),
  (band: 45, first: 46590, last: 46789, lowMhz: 1447),
  (band: 46, first: 46790, last: 54539, lowMhz: 5150),
  (band: 47, first: 54540, last: 55239, lowMhz: 5855),
  (band: 48, first: 55240, last: 56739, lowMhz: 3550),
  (band: 65, first: 65536, last: 66435, lowMhz: 2110),
  (band: 66, first: 66436, last: 67335, lowMhz: 2110),
  (band: 67, first: 67336, last: 67535, lowMhz: 738),
  (band: 68, first: 67536, last: 67835, lowMhz: 753),
  (band: 69, first: 67836, last: 68335, lowMhz: 2570),
  (band: 70, first: 68336, last: 68585, lowMhz: 1995),
  (band: 71, first: 68586, last: 68935, lowMhz: 617),
];

/// The band that a downlink [earfcn] belongs to, or `null` if it is in none.
LteBand? lteBandOf(int earfcn) {
  for (final band in lteBands) {
    if (earfcn >= band.first && earfcn <= band.last) return band;
  }
  return null;
}

/// The downlink frequency of an LTE [earfcn] in MHz.
double? lteFrequencyMhz(int earfcn) {
  final band = lteBandOf(earfcn);
  return band == null ? null : band.lowMhz + 0.1 * (earfcn - band.first);
}

/// The frequency of an NR-ARFCN in MHz (3GPP TS 38.104, section 5.4.2.1).
double? nrFrequencyMhz(int nrarfcn) => switch (nrarfcn) {
  < 0 => null,
  < 600000 => nrarfcn * 0.005,
  < 2016667 => 3000 + (nrarfcn - 600000) * 0.015,
  <= 3279165 => 24250.08 + (nrarfcn - 2016667) * 0.06,
  _ => null,
};

/// The downlink frequency of a WCDMA [uarfcn] in MHz (3GPP TS 25.101, 5.4.4).
double? wcdmaFrequencyMhz(int uarfcn) => switch (uarfcn) {
  >= 10562 && <= 10838 => uarfcn / 5, // Band 1
  >= 9662 && <= 9938 => uarfcn / 5, // Band 2
  >= 1162 && <= 1513 => 1575 + uarfcn / 5, // Band 3
  >= 1537 && <= 1738 => 1805 + uarfcn / 5, // Band 4
  >= 4357 && <= 4458 => uarfcn / 5, // Band 5
  >= 2237 && <= 2563 => 2175 + uarfcn / 5, // Band 7
  >= 2937 && <= 3088 => 340 + uarfcn / 5, // Band 8
  _ => null,
};

/// The downlink frequency of a GSM [arfcn] in MHz (3GPP TS 45.005, section 2).
///
/// ARFCN 512 to 810 is used twice: for the 1900 MHz band in the Americas and
/// for the 1800 MHz band elsewhere. The [mcc] settles it for most countries;
/// where it can't, this returns `null` rather than pick one.
double? gsmFrequencyMhz(int arfcn, {String? mcc}) {
  if (arfcn >= 0 && arfcn <= 124) return 935 + 0.2 * arfcn;
  if (arfcn >= 955 && arfcn <= 1023) return 935 + 0.2 * (arfcn - 1024);
  if (arfcn >= 128 && arfcn <= 251) return 869.2 + 0.2 * (arfcn - 128);
  if (arfcn >= 811 && arfcn <= 885) return 1805.2 + 0.2 * (arfcn - 512);
  if (arfcn >= 512 && arfcn <= 810) {
    // MCCs that start with 3 or 7 are the Americas, where both plans occur.
    if (mcc == null || mcc.startsWith('3') || mcc.startsWith('7')) return null;
    return 1805.2 + 0.2 * (arfcn - 512);
  }
  return null;
}
