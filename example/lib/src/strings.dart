import 'package:flutter/widgets.dart';
import 'package:flutter_cell_signal_info/flutter_cell_signal_info.dart';

/// The app's words, in English and Turkish.
class Strings {
  const Strings._({
    required this.tabs,
    required this.levels,
    required this.points,
    required this.demo,
    required this.waiting,
    required this.waitingBody,
    required this.noService,
    required this.noServiceBody,
    required this.notReported,
    required this.quality,
    required this.powerHint,
    required this.qualityHint,
    required this.noiseHint,
    required this.dial,
    required this.dialUnknown,
    required this.identity,
    required this.technology,
    required this.band,
    required this.width,
    required this.channel,
    required this.physicalId,
    required this.area,
    required this.cellId,
    required this.path,
    required this.copyId,
    required this.copied,
    required this.history,
    required this.cellCount,
    required this.cellsBody,
    required this.inUse,
    required this.alsoInUse,
    required this.turnTitle,
    required this.turnBody,
    required this.turnStart,
    required this.turnStop,
    required this.turnAgain,
    required this.turnHold,
    required this.turnNext,
    required this.turnFace,
    required this.turnLead,
    required this.turnUnclear,
    required this.turnUnclearBody,
    required this.turnMovedBody,
    required this.turnCaveat,
    required this.noCompass,
    required this.noCompassBody,
    required this.noWifi,
    required this.noWifiBody,
    required this.hiddenNetwork,
    required this.link,
    required this.security,
    required this.standard,
    required this.sends,
    required this.receives,
    required this.askTitle,
    required this.askBody,
    required this.allow,
    required this.openSettings,
    required this.seeDemo,
    required this.leaveDemo,
    required this.locationOff,
    required this.locationOffBody,
    required this.noRadio,
    required this.noRadioBody,
    required this.failed,
  });

  static Strings of(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'tr' ? _tr : _en;

  final List<String> tabs;
  final List<String> levels;

  /// Eight compass points, clockwise from north.
  final List<String> points;
  final String demo;
  final String waiting;
  final String waitingBody;
  final String noService;
  final String noServiceBody;
  final String notReported;
  final String quality;
  final String powerHint;
  final String qualityHint;
  final String noiseHint;
  final String dial;
  final String dialUnknown;
  final String identity;
  final String technology;
  final String band;
  final String width;
  final String channel;
  final String physicalId;
  final String area;
  final String cellId;
  final String path;
  final String copyId;
  final String copied;
  final String Function(int low, int high) history;
  final String Function(int count) cellCount;
  final String cellsBody;
  final String inUse;
  final String alsoInUse;
  final String turnTitle;
  final String turnBody;
  final String turnStart;
  final String turnStop;
  final String turnAgain;
  final String turnHold;
  final String turnNext;
  final String Function(String point) turnFace;
  final String Function(String db) turnLead;
  final String turnUnclear;
  final String turnUnclearBody;
  final String turnMovedBody;
  final String turnCaveat;
  final String noCompass;
  final String noCompassBody;
  final String noWifi;
  final String noWifiBody;
  final String hiddenNetwork;
  final String link;
  final String security;
  final String standard;
  final String sends;
  final String receives;
  final String askTitle;
  final String askBody;
  final String allow;
  final String openSettings;
  final String seeDemo;
  final String leaveDemo;
  final String locationOff;
  final String locationOffBody;
  final String noRadio;
  final String noRadioBody;
  final String failed;

  String level(SignalLevel level) => levels[level.index];

  String point(double degrees) => points[((degrees % 360) / 45).round() % 8];

  static final _en = Strings._(
    tabs: const ['Signal', 'Cells', 'Turn', 'Wi-Fi'],
    levels: const ['No signal', 'Poor', 'Fair', 'Good', 'Excellent'],
    points: const [
      'north',
      'north-east',
      'east',
      'south-east',
      'south',
      'south-west',
      'west',
      'north-west',
    ],
    demo: 'Demo data',
    waiting: 'Listening',
    waitingBody: 'Waiting for the first measurement from the modem.',
    noService: 'No service',
    noServiceBody:
        'The phone is not registered on a network. Check the SIM and airplane '
        'mode.',
    notReported: 'Not reported',
    quality: 'Behind the number',
    powerHint: 'Power',
    qualityHint: 'Quality',
    noiseHint: 'Signal over noise',
    dial: 'On the dial',
    dialUnknown: 'This phone does not report the channel.',
    identity: 'This cell',
    technology: 'Technology',
    band: 'Band',
    width: 'Channel width',
    channel: 'Channel number',
    physicalId: 'Physical ID',
    area: 'Area code',
    cellId: 'Cell ID',
    path: 'Radio path',
    copyId: 'Copy the cell ID',
    copied: 'Copied. It tells roughly where you are, so share it with care.',
    history: (low, high) => 'Lowest $low, highest $high',
    cellCount: (count) => count == 1 ? '1 cell' : '$count cells',
    cellsBody: 'Everything the modem can hear from here.',
    inUse: 'In use',
    alsoInUse: 'Also in use',
    turnTitle: 'Which way is better?',
    turnBody:
        'Hold the phone in front of you and turn once, slowly. The app measures '
        'the signal in twelve directions and compares them.',
    turnStart: 'Start turning',
    turnStop: 'Stop',
    turnAgain: 'Turn again',
    turnHold: 'Hold still',
    turnNext: 'Turn to the next empty slice',
    turnFace: (point) => 'Face $point',
    turnLead: (db) => '$db dB above the average of the whole turn.',
    turnUnclear: 'No direction stands out',
    turnUnclearBody:
        'The differences are within the noise. Another spot will help more '
        'than another direction.',
    turnMovedBody:
        'The phone switched to another cell on the way, so the directions '
        "can't be compared. Try again.",
    turnCaveat:
        'This is where your phone hears best, not where the tower stands. '
        'Walls and your own body change it.',
    noCompass: 'No compass',
    noCompassBody: 'This phone has no compass, so a turn has no directions.',
    noWifi: 'Not on Wi-Fi',
    noWifiBody: 'Connect to a network and its reading shows up here.',
    hiddenNetwork: 'Name hidden',
    link: 'This network',
    security: 'Security',
    standard: 'Generation',
    sends: 'Sends at',
    receives: 'Receives at',
    askTitle: 'Cell data sits behind location',
    askBody:
        'A cell ID gives away roughly where you are, so Android asks for the '
        'location permission first. This app never reads your position and '
        'sends nothing anywhere.',
    allow: 'Allow',
    openSettings: 'Open settings',
    seeDemo: 'See it with demo data',
    leaveDemo: 'Leave the demo',
    locationOff: 'Location is off',
    locationOffBody:
        'Android hides cell data while location is switched off. Turn it on '
        'and the reading appears by itself.',
    noRadio: 'No cellular radio',
    noRadioBody: 'This device can\'t hear a mobile network.',
    failed: 'The read failed',
  );

  static final _tr = Strings._(
    tabs: const ['Sinyal', 'Hücreler', 'Dönüş', 'Wi-Fi'],
    levels: const ['Sinyal yok', 'Zayıf', 'Orta', 'İyi', 'Çok iyi'],
    points: const [
      'kuzey',
      'kuzeydoğu',
      'doğu',
      'güneydoğu',
      'güney',
      'güneybatı',
      'batı',
      'kuzeybatı',
    ],
    demo: 'Demo verisi',
    waiting: 'Dinleniyor',
    waitingBody: 'Modemden ilk ölçüm bekleniyor.',
    noService: 'Servis yok',
    noServiceBody:
        'Telefon bir şebekeye kayıtlı değil. SIM kartı ve uçak modunu '
        'kontrol et.',
    notReported: 'Bildirilmiyor',
    quality: 'Sayının arkası',
    powerHint: 'Güç',
    qualityHint: 'Kalite',
    noiseHint: 'Gürültüye göre sinyal',
    dial: 'Frekans cetveli',
    dialUnknown: 'Bu telefon kanalı bildirmiyor.',
    identity: 'Bu hücre',
    technology: 'Teknoloji',
    band: 'Bant',
    width: 'Kanal genişliği',
    channel: 'Kanal numarası',
    physicalId: 'Fiziksel kimlik',
    area: 'Alan kodu',
    cellId: 'Hücre kimliği',
    path: 'Radyo yolu',
    copyId: 'Hücre kimliğini kopyala',
    copied: 'Kopyalandı. Bulunduğun yeri kabaca gösterir, dikkatli paylaş.',
    history: (low, high) => 'En düşük $low, en yüksek $high',
    cellCount: (count) => '$count hücre',
    cellsBody: 'Modemin buradan duyabildiği her şey.',
    inUse: 'Kullanılıyor',
    alsoInUse: 'O da kullanılıyor',
    turnTitle: 'Hangi yön daha iyi?',
    turnBody:
        'Telefonu önünde tut ve yavaşça bir tur dön. Uygulama sinyali on iki '
        'yönde ölçüp karşılaştırır.',
    turnStart: 'Dönmeye başla',
    turnStop: 'Durdur',
    turnAgain: 'Yeniden dön',
    turnHold: 'Kıpırdama',
    turnNext: 'Sıradaki boş dilime dön',
    turnFace: (point) => 'En iyi yön: $point',
    turnLead: (db) => 'Turun ortalamasından $db dB daha güçlü.',
    turnUnclear: 'Öne çıkan bir yön yok',
    turnUnclearBody:
        'Farklar gürültü sınırında kaldı. Yön değil, yer değiştirmek daha çok '
        'işe yarar.',
    turnMovedBody:
        'Telefon yolda başka bir hücreye geçti, bu yüzden yönler '
        'karşılaştırılamıyor. Yeniden dene.',
    turnCaveat:
        'Bu, telefonunun en iyi duyduğu yön, baz istasyonunun yeri değil. '
        'Duvarlar ve kendi bedenin sonucu değiştirir.',
    noCompass: 'Pusula yok',
    noCompassBody: 'Bu telefonda pusula olmadığı için tur ölçülemiyor.',
    noWifi: 'Wi-Fi bağlı değil',
    noWifiBody: 'Bir ağa bağlan, ölçümü burada görünür.',
    hiddenNetwork: 'Adı gizli',
    link: 'Bu ağ',
    security: 'Güvenlik',
    standard: 'Nesil',
    sends: 'Gönderme hızı',
    receives: 'Alma hızı',
    askTitle: 'Hücre verisi konum izninin arkasında',
    askBody:
        'Hücre kimliği bulunduğun yeri kabaca ele verir, bu yüzden Android önce '
        'konum izni ister. Bu uygulama konumunu hiç okumaz ve hiçbir yere veri '
        'göndermez.',
    allow: 'İzin ver',
    openSettings: 'Ayarları aç',
    seeDemo: 'Demo verisiyle gör',
    leaveDemo: 'Demodan çık',
    locationOff: 'Konum kapalı',
    locationOffBody:
        'Konum kapalıyken Android hücre verisini gizler. Açınca ölçüm '
        'kendiliğinden gelir.',
    noRadio: 'Hücresel radyo yok',
    noRadioBody: 'Bu cihaz bir mobil şebekeyi duyamaz.',
    failed: 'Okuma başarısız oldu',
  );
}
