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
    required this.turnMoved,
    required this.turnMovedBody,
    required this.turnCaveat,
    required this.huntModes,
    required this.huntTarget,
    required this.huntServing,
    required this.huntServingBody,
    required this.huntPick,
    required this.huntSilent,
    required this.huntThis,
    required this.turnCount,
    required this.turnHoldBody,
    required this.turnRight,
    required this.turnLeft,
    required this.turnAhead,
    required this.cameraTitle,
    required this.cameraBody,
    required this.cameraAsk,
    required this.cameraAskBody,
    required this.cameraNone,
    required this.cameraNoneBody,
    required this.towerTitle,
    required this.towerBody,
    required this.towerStart,
    required this.towerGoOn,
    required this.towerWaiting,
    required this.towerWaitingBody,
    required this.towerGo,
    required this.towerNear,
    required this.towerMore,
    required this.towerCaveat,
    required this.towerOpen,
    required this.towerMap,
    required this.towerNoPosition,
    required this.towerShort,
    required this.towerGoBody,
    required this.towerAt,
    required this.towerWithin,
    required this.towerRecorded,
    required this.towerMissing,
    required this.towerMissingShort,
    required this.towerMissingBody,
    required this.towerMissingNetwork,
    required this.towerNearby,
    required this.recordsCut,
    required this.towerRecordedBody,
    required this.towerRecordedStart,
    required this.recordsTitle,
    required this.recordsNone,
    required this.recordsAdd,
    required this.recordsHave,
    required this.recordsOld,
    required this.recordsRenew,
    required this.recordsSteps,
    required this.recordsPrivate,
    required this.recordsPage,
    required this.recordsPick,
    required this.recordsReading,
    required this.recordsWrong,
    required this.recordsLarge,
    required this.recordsRemove,
    required this.recordsChanged,
    required this.updateReady,
    required this.updateGet,
    required this.updateHide,
    required this.updateTitle,
    required this.updateVersion,
    required this.updateCheck,
    required this.updateChecking,
    required this.updateNone,
    required this.updateFailed,
    required this.updateBody,
    required this.spotTitle,
    required this.spotBody,
    required this.spotMeasure,
    required this.spotMeasuring,
    required this.spotCancel,
    required this.spotName,
    required this.spotRename,
    required this.spotDelete,
    required this.spotBest,
    required this.spotBehind,
    required this.save,
    required this.cancel,
    required this.clear,
    required this.clearBody,
    required this.findings,
    required this.alsoFound,
    required this.log,
    required this.logRange,
    required this.logChanges,
    required this.percent,
    required this.average,
    required this.lowest,
    required this.highest,
    required this.movement,
    required this.changes,
    required this.readings,
    required this.duration,
    required this.usedCells,
    required this.exportTitle,
    required this.exportBody,
    required this.export,
    required this.clearLog,
    required this.frequency,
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
  final String turnMoved;
  final String turnMovedBody;
  final String turnCaveat;
  final List<String> huntModes;
  final String huntTarget;
  final String huntServing;
  final String huntServingBody;
  final String huntPick;
  final String huntSilent;
  final String huntThis;
  final String Function(int done, int total) turnCount;
  final String turnHoldBody;
  final String Function(int degrees) turnRight;
  final String Function(int degrees) turnLeft;
  final String turnAhead;
  final String cameraTitle;
  final String cameraBody;
  final String cameraAsk;
  final String cameraAskBody;
  final String cameraNone;
  final String cameraNoneBody;
  final String towerTitle;
  final String towerBody;
  final String towerStart;
  final String towerGoOn;
  final String towerWaiting;
  final String towerWaitingBody;
  final String towerGo;
  final String towerNear;
  final String towerMore;
  final String towerCaveat;
  final String towerOpen;
  final String towerMap;
  final String towerNoPosition;
  final String towerShort;
  final String Function(int done, int total) towerGoBody;
  final String Function(String distance, String way) towerAt;
  final String Function(String half, String most) towerWithin;
  final String towerRecorded;
  final String towerMissing;
  final String towerMissingShort;
  final String Function(String cells) towerMissingBody;
  final String towerMissingNetwork;
  final String towerNearby;
  final String recordsCut;
  final String Function(String most) towerRecordedBody;
  final String towerRecordedStart;
  final String recordsTitle;
  final String recordsNone;
  final String recordsAdd;
  final String Function(String count, String day) recordsHave;
  final String recordsOld;
  final String recordsRenew;
  final List<String> recordsSteps;
  final String recordsPrivate;
  final String recordsPage;
  final String recordsPick;
  final String recordsReading;
  final String recordsWrong;
  final String recordsLarge;
  final String recordsRemove;
  final String recordsChanged;
  final String Function(String version) updateReady;
  final String updateGet;
  final String updateHide;
  final String updateTitle;
  final String Function(String version) updateVersion;
  final String updateCheck;
  final String updateChecking;
  final String updateNone;
  final String updateFailed;
  final String updateBody;
  final String spotTitle;
  final String spotBody;
  final String spotMeasure;
  final String Function(int done, int total) spotMeasuring;
  final String spotCancel;
  final String Function(int number) spotName;
  final String spotRename;
  final String Function(String name) spotDelete;
  final String spotBest;
  final String Function(String db) spotBehind;
  final String save;
  final String cancel;
  final String clear;
  final String clearBody;
  final Map<SignalFinding, (String, String)> findings;
  final String alsoFound;
  final String log;
  final String Function(String low, String high) logRange;
  final String logChanges;
  final String Function(int value) percent;
  final String average;
  final String lowest;
  final String highest;
  final String movement;
  final String changes;
  final String readings;
  final String duration;
  final String usedCells;
  final String exportTitle;
  final String exportBody;
  final String export;
  final String clearLog;
  final String frequency;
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
    tabs: const ['Signal', 'Cells', 'Hunt', 'Analysis', 'Wi-Fi'],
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
        'the signal in eight directions and compares them.',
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
    turnMoved: 'The phone changed cells',
    turnMovedBody:
        "Directions on two cells can't be compared. Try again, or pick one cell "
        'at the top to stay with it.',
    turnCaveat:
        'This is where your phone hears best, not where the tower stands. '
        'Walls and your own body change it.',
    huntModes: const ['Direction', 'Camera', 'Place', 'Tower'],
    huntTarget: 'Hunting',
    huntServing: 'The cell in use',
    huntServingBody: 'Follows the phone when it moves to another cell.',
    huntPick: 'Which cell?',
    huntSilent: 'Not heard in the last read',
    huntThis: 'Hunt this cell',
    turnCount: (done, total) => '$done of $total measurements',
    turnHoldBody: 'The phone buzzes when this slice is done.',
    turnRight: (degrees) => '$degrees° to the right',
    turnLeft: (degrees) => '$degrees° to the left',
    turnAhead: 'Right in front of you',
    cameraTitle: 'Hunt through the camera',
    cameraBody:
        'Hold the phone upright and turn once, slowly. The strength of each '
        'direction stands in the picture, and an arrow leads to the best.',
    cameraAsk: 'The camera is off',
    cameraAskBody:
        'It only shows what is in front of you. Nothing is recorded or saved.',
    cameraNone: 'No camera',
    cameraNoneBody: 'The strengths below work without it.',
    towerTitle: 'Where is the tower?',
    towerBody:
        'One spot can not tell. Walk or drive around for a while and turn a few '
        'corners: from how the signal changes, the app works out where the tower '
        'probably stands.',
    towerStart: 'Start searching',
    towerGoOn: 'Go on searching',
    towerWaiting: 'Waiting for GPS',
    towerWaitingBody: 'Go outside if it takes long.',
    towerGo: 'Start moving',
    towerGoBody: (done, total) => done < total
        ? 'Measured in $done of at least $total places. A new one counts every '
              '40 metres.'
        : 'Go a little farther. The places are still too close together.',
    towerNear: 'Somewhere around here',
    towerAt: (distance, way) => 'About $distance $way',
    towerWithin: (half, most) =>
        'An even chance that it is within $half of the mark, and most likely '
        'within $most.',
    towerMore: 'Keep moving and turn a corner to narrow it down.',
    towerCaveat:
        'An estimate, not a measurement. Buildings can shift it by hundreds of '
        'metres. The app reads your position only during this search, and it '
        'stays on the phone.',
    towerOpen: 'Open in a map',
    towerMap: 'Map of the way so far and the likely place of the tower',
    towerNoPosition: 'No position',
    towerShort: 'Tower',
    towerMissing: 'Not on record',
    towerMissingShort: 'This tower is not in your file.',
    towerMissingBody: (cells) =>
        'Your file has $cells cells of this network, but not this tower. Walk or '
        'drive around and the app works out where it stands.',
    towerMissingNetwork:
        'Your file has no cells of this network. Check that it is the file of '
        'your country.',
    towerNearby:
        'Circled marks are other towers of this network from your file.',
    recordsCut:
        'This file breaks off in the middle, so its download did not finish. '
        'Download it again.',
    towerRecorded: 'This tower is on record',
    towerRecordedBody: (most) =>
        'From the records on your phone: most likely within $most of the mark. '
        'Walk or drive around to get closer.',
    towerRecordedStart: 'Start the search to see how far away it is.',
    recordsTitle: 'Tower records',
    recordsNone: 'With a file of known cells you see a first guess at once.',
    recordsAdd: 'Add the records',
    recordsHave: (count, day) => '$count cells, up to $day',
    recordsOld: 'There is a newer file. Yours is more than two months old.',
    recordsRenew: 'Renew',
    recordsSteps: const [
      'Open the OpenCelliD page and sign up for free. You get an access token.',
      'Enter the token there and download the file of your country. For Turkey '
          'it is number 286.',
      'Come back and choose the file. There is no need to unpack it.',
    ],
    recordsPrivate:
        'The app looks the cell up on your phone. Its number is sent nowhere.',
    recordsPage: 'Open the page',
    recordsPick: 'Choose the file',
    recordsReading: 'Reading the file',
    recordsWrong: 'This file holds no cell records. Choose the CSV or its .gz.',
    recordsLarge: 'This file is too large. Take the one of your country only.',
    recordsRemove: 'Remove the records',
    recordsChanged: 'The cells of one tower are averaged.',
    updateReady: (version) => 'Version $version is out',
    updateGet: 'Download',
    updateHide: 'Hide',
    updateTitle: 'This app',
    updateVersion: (version) => 'Version $version',
    updateCheck: 'Look for an update',
    updateChecking: 'Looking',
    updateNone: 'You have the newest version.',
    updateFailed: 'Could not look. Check the connection.',
    updateBody:
        'Once a day the app asks GitHub for its newest version. That is its only '
        'connection, and it sends no cell and no position.',
    spotTitle: 'Where is it better?',
    spotBody:
        'Stand in a place, measure it, then go to the next one. The best place '
        'moves to the top.',
    spotMeasure: 'Measure here',
    spotMeasuring: (done, total) => 'Stay here, $done of $total',
    spotCancel: 'Cancel',
    spotName: (number) => 'Place $number',
    spotRename: 'Name this place',
    spotDelete: (name) => 'Delete $name',
    spotBest: 'Best so far',
    spotBehind: (db) => '$db dB weaker than the best',
    save: 'Save',
    cancel: 'Cancel',
    clear: 'Nothing is in the way',
    clearBody:
        'Power and quality are fine here. If the internet is still slow, look '
        'at how busy the network is, or at the plan.',
    findings: const {
      SignalFinding.weakPower: (
        'The signal arrives weakly',
        'Put fewer walls in between: go to a window, or higher up. The Hunt tab '
            'measures which place and direction is better.',
      ),
      SignalFinding.interference: (
        'Strong enough, but noisy',
        'Other cells or heavy use cover the signal. Try the other side of the '
            'building, where walls may block the cell that disturbs.',
      ),
      SignalFinding.cellEdge: (
        'Between two cells',
        'A second cell on the same channel is almost as strong. Measure a few '
            'places to find where one of them clearly wins.',
      ),
      SignalFinding.highBand: (
        'On a high frequency',
        'Above 2 GHz, walls take more of the signal. An open window can make a '
            'clear difference.',
      ),
      SignalFinding.unsteady: (
        'The signal moves around',
        'It changed a lot in the last minute. Put the phone down and look '
            'again, because walking alone does this too.',
      ),
      SignalFinding.hopping: (
        'It keeps changing cells',
        'Three times or more in the last five minutes. That costs battery. A '
            'place where one cell is clearly the strongest calms it down.',
      ),
      SignalFinding.oldNetwork: (
        'On an old network',
        'The phone uses 2G or 3G. Check that 4G or 5G is on under the preferred '
            'network type. If it is, there may be no coverage here.',
      ),
      SignalFinding.roaming: (
        'Roaming',
        "This is not your operator's own network. Speed and cost can differ.",
      ),
    },
    alsoFound: 'Also found',
    log: 'Over time',
    logRange: (low, high) => 'From $low to $high dBm',
    logChanges: 'A blue line is a change of cell.',
    percent: (value) => '$value%',
    average: 'Average',
    lowest: 'Lowest',
    highest: 'Highest',
    movement: 'Movement',
    changes: 'Cell changes',
    readings: 'Measurements',
    duration: 'Duration',
    usedCells: 'Cells it used',
    exportTitle: 'Take it with you',
    exportBody:
        'A CSV file with every measurement since the app was opened. It holds '
        'cell IDs, which tell roughly where you were.',
    export: 'Share as CSV',
    clearLog: 'Start over',
    frequency: 'Frequency',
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
        'location permission first. This app reads your position only while you '
        'search for a tower, and sends neither to anyone.',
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
    tabs: const ['Sinyal', 'Hücreler', 'Avla', 'Analiz', 'Wi-Fi'],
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
        'Telefonu önünde tut ve yavaşça bir tur dön. Uygulama sinyali sekiz '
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
    turnMoved: 'Telefon hücre değiştirdi',
    turnMovedBody:
        'İki ayrı hücrenin yönleri karşılaştırılamaz. Yeniden dene ya da '
        'yukarıdan tek bir hücre seçip onda kal.',
    turnCaveat:
        'Bu, telefonunun en iyi duyduğu yön, baz istasyonunun yeri değil. '
        'Duvarlar ve kendi bedenin sonucu değiştirir.',
    huntModes: const ['Yön', 'Kamera', 'Yer', 'Kule'],
    huntTarget: 'Avlanan',
    huntServing: 'Kullandığın hücre',
    huntServingBody: 'Telefon başka hücreye geçerse onu izler.',
    huntPick: 'Hangi hücre?',
    huntSilent: 'Son okumada duyulmadı',
    huntThis: 'Bu hücreyi avla',
    turnCount: (done, total) => '$total ölçümden $done tamam',
    turnHoldBody: 'Bu dilim bitince telefon titrer.',
    turnRight: (degrees) => '$degrees° sağa dön',
    turnLeft: (degrees) => '$degrees° sola dön',
    turnAhead: 'Tam karşında',
    cameraTitle: 'Kamerayla avla',
    cameraBody:
        'Telefonu dik tut ve yavaşça bir tur dön. Her yönün gücü görüntünün '
        'üstünde durur, ok da en iyisine götürür.',
    cameraAsk: 'Kamera kapalı',
    cameraAskBody: 'Yalnızca önünü gösterir. Hiçbir şey kaydedilmez.',
    cameraNone: 'Kamera yok',
    cameraNoneBody: 'Alttaki güçler kamerasız da çalışır.',
    towerTitle: 'Kule nerede?',
    towerBody:
        'Tek noktadan bilinmez. Biraz yürü ya da arabayla gez, birkaç köşe dön: '
        'uygulama sinyalin değişiminden kulenin büyük olasılıkla nerede '
        'olduğunu hesaplar.',
    towerStart: 'Aramaya başla',
    towerGoOn: 'Aramaya devam et',
    towerWaiting: 'GPS bekleniyor',
    towerWaitingBody: 'Uzun sürerse açık havaya çık.',
    towerGo: 'Gezmeye başla',
    towerGoBody: (done, total) => done < total
        ? 'En az $total yerden $done tanesi ölçüldü. Her 40 metrede bir yenisi '
              'sayılır.'
        : 'Biraz daha uzağa git, ölçülen yerler birbirine çok yakın.',
    towerNear: 'Bu civarda bir yerde',
    towerAt: (distance, way) =>
        'Yaklaşık $distance $way${way.endsWith('ey') ? 'de' : 'da'}',
    towerWithin: (half, most) =>
        'Yarı yarıya olasılıkla işaretin $half yakınında, büyük olasılıkla '
        '$most içinde.',
    towerMore: 'Daraltmak için gezmeye devam et, bir köşe dön.',
    towerCaveat:
        'Bu bir tahmin, ölçüm değil. Binalar yüzlerce metre kaydırabilir. '
        'Uygulama konumunu yalnızca bu arama sürerken okur ve konumun telefonda '
        'kalır.',
    towerOpen: 'Haritada aç',
    towerMap: 'Şimdiye kadarki yol ve kulenin olası yeri',
    towerNoPosition: 'Konum alınamıyor',
    towerShort: 'Kule',
    towerMissing: 'Kule dosyada yok',
    towerMissingShort: 'Bu kule dosyanda yok.',
    towerMissingBody: (cells) =>
        'Dosyanda bu şebekeden $cells hücre var, ama bu kule yok. Yürü ya da '
        'arabayla gez, uygulama yerini ölçümden hesaplasın.',
    towerMissingNetwork:
        'Dosyanda bu şebekeden hiç hücre yok. Kendi ülkenin dosyası olduğuna '
        'bak.',
    towerNearby: 'Halkalı işaretler, dosyandaki bu şebekeye ait başka kuleler.',
    recordsCut:
        'Bu dosya yarıda kesiliyor, yani indirmesi bitmemiş. Yeniden indir.',
    towerRecorded: 'Bu kule kayıtta var',
    towerRecordedBody: (most) =>
        'Telefonundaki kayda göre büyük olasılıkla işaretin $most çevresinde. '
        'Daraltmak için gez.',
    towerRecordedStart: 'Ne kadar uzakta olduğunu görmek için aramayı başlat.',
    recordsTitle: 'Kule kayıtları',
    recordsNone: 'Bilinen hücrelerin dosyasıyla ilk tahmini hemen görürsün.',
    recordsAdd: 'Kayıtları ekle',
    recordsHave: (count, day) => '$count hücre, son kayıt $day',
    recordsOld: 'Daha yeni bir dosya var. Seninki iki aydan eski.',
    recordsRenew: 'Yenile',
    recordsSteps: const [
      'OpenCelliD sayfasını aç ve ücretsiz üye ol. Sana bir erişim anahtarı '
          'verir.',
      'Anahtarı oraya gir ve ülkenin dosyasını indir. Türkiye 286 numara.',
      'Buraya dön ve dosyayı seç. Açmana gerek yok.',
    ],
    recordsPrivate:
        'Uygulama hücreyi telefonunda arar. Numarası hiçbir yere gönderilmez.',
    recordsPage: 'Sayfayı aç',
    recordsPick: 'Dosyayı seç',
    recordsReading: 'Dosya okunuyor',
    recordsWrong:
        'Bu dosyada hücre kaydı yok. CSV dosyasını ya da .gz halini seç.',
    recordsLarge: 'Bu dosya çok büyük. Yalnızca ülkenin dosyasını al.',
    recordsRemove: 'Kayıtları kaldır',
    recordsChanged: 'Bir kulenin hücreleri ortalandı.',
    updateReady: (version) => '$version sürümü çıktı',
    updateGet: 'İndir',
    updateHide: 'Gizle',
    updateTitle: 'Bu uygulama',
    updateVersion: (version) => 'Sürüm $version',
    updateCheck: 'Güncellemeye bak',
    updateChecking: 'Bakılıyor',
    updateNone: 'En yeni sürüm sende.',
    updateFailed: 'Bakılamadı. Bağlantını kontrol et.',
    updateBody:
        "Uygulama günde bir kez GitHub'a en yeni sürümünü sorar. Tek bağlantısı "
        'budur, hücre ya da konum göndermez.',
    spotTitle: 'Neresi daha iyi?',
    spotBody:
        'Bir yerde dur, ölç, sonra ötekine geç. En iyi yer en üste çıkar.',
    spotMeasure: 'Burayı ölç',
    spotMeasuring: (done, total) => 'Burada kal, $done / $total',
    spotCancel: 'Vazgeç',
    spotName: (number) => 'Yer $number',
    spotRename: 'Bu yere ad ver',
    spotDelete: (name) => '$name kaydını sil',
    spotBest: 'Şimdilik en iyisi',
    spotBehind: (db) => 'En iyisinden $db dB zayıf',
    save: 'Kaydet',
    cancel: 'Vazgeç',
    clear: 'Engel görünmüyor',
    clearBody:
        'Burada güç de kalite de iyi. İnternet yine de yavaşsa şebekenin '
        'yoğunluğuna ya da tarifene bak.',
    findings: const {
      SignalFinding.weakPower: (
        'Sinyal zayıf geliyor',
        'Aradaki duvarı azalt: pencereye yaklaş ya da yukarı çık. Avla sekmesi '
            'hangi yerin ve yönün daha iyi olduğunu ölçer.',
      ),
      SignalFinding.interference: (
        'Güçlü ama gürültülü',
        'Başka hücreler ya da yoğunluk sinyalin üstünü örtüyor. Binanın öbür '
            'cephesini dene, duvarlar karışan hücreyi kesebilir.',
      ),
      SignalFinding.cellEdge: (
        'İki hücrenin arasındasın',
        'Aynı kanalda neredeyse eşit güçte ikinci bir hücre var. Birkaç yer '
            'ölç, birinin açıkça öne geçtiği yeri bul.',
      ),
      SignalFinding.highBand: (
        'Yüksek frekanstasın',
        '2 GHz üstünde duvarlar sinyali daha çok keser. Açık pencere belirgin '
            'fark yaratabilir.',
      ),
      SignalFinding.unsteady: (
        'Sinyal oynuyor',
        'Son bir dakikada çok değişti. Telefonu bırakıp yeniden bak, çünkü '
            'yürümek de bunu yapar.',
      ),
      SignalFinding.hopping: (
        'Hücre değiştirip duruyor',
        'Son beş dakikada en az üç kez geçiş yaptı. Bu pil de harcar. Tek '
            'hücrenin açıkça güçlü olduğu bir yer bunu durdurur.',
      ),
      SignalFinding.oldNetwork: (
        'Eski şebekedesin',
        'Telefon 2G ya da 3G kullanıyor. Tercih edilen ağ türünde 4G veya 5G '
            'açık mı bak. Açıksa burada kapsama olmayabilir.',
      ),
      SignalFinding.roaming: (
        'Dolaşımdasın',
        'Bu, operatörünün kendi şebekesi değil. Hız ve ücret farklı olabilir.',
      ),
    },
    alsoFound: 'Bunlar da var',
    log: 'Zaman içinde',
    logRange: (low, high) => '$low ile $high dBm arası',
    logChanges: 'Mavi çizgi, hücre değişimi.',
    percent: (value) => '%$value',
    average: 'Ortalama',
    lowest: 'En düşük',
    highest: 'En yüksek',
    movement: 'Oynama',
    changes: 'Hücre değişimi',
    readings: 'Ölçüm',
    duration: 'Süre',
    usedCells: 'Kullandığı hücreler',
    exportTitle: 'Yanında götür',
    exportBody:
        'Uygulama açıldığından beri yapılan bütün ölçümler, CSV dosyası olarak. '
        'İçindeki hücre kimlikleri nerede olduğunu kabaca gösterir.',
    export: 'CSV olarak paylaş',
    clearLog: 'Baştan başla',
    frequency: 'Frekans',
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
        'konum izni ister. Bu uygulama konumunu yalnızca kule ararken okur, '
        'ikisini de kimseye göndermez.',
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
