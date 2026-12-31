import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../radio_model.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/field.dart';
import '../widgets/reading_field.dart';

class WifiPage extends StatelessWidget {
  const WifiPage({super.key, required this.model, required this.onDemo});

  final RadioModel model;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context);
    final wifi = model.wifi;
    if (wifi == null) {
      return MessageField(
        color: Inks.none,
        icon: model.wifiRead ? AppIcons.noWifi : AppIcons.wifi,
        title: model.wifiRead ? strings.noWifi : strings.waiting,
        body: model.wifiRead ? strings.noWifiBody : '',
      );
    }
    String? speed(int? mbps) => mbps == null ? null : '$mbps Mbit/s';
    return FieldScroll(
      color: Inks.of(wifi.level),
      children: [
        ReadingField(
          name: wifi.ssid ?? strings.hiddenNetwork,
          level: wifi.level,
          dbm: wifi.rssi,
          tag: wifi.bandLabel,
          onLeaveDemo: model.source.isDemo ? onDemo : null,
          bottom: const SizedBox(height: 16),
        ),
        PageSection(
          title: strings.link,
          children: [
            FactRow(strings.security, wifi.security),
            FactRow(
              strings.standard,
              wifi.standard == null ? null : 'Wi-Fi ${wifi.standard}',
            ),
            FactRow(strings.channel, wifi.channel?.toString()),
            FactRow(
              strings.width,
              wifi.channelWidthMhz == null
                  ? null
                  : '${wifi.channelWidthMhz} MHz',
            ),
            FactRow(strings.sends, speed(wifi.txMbps)),
            FactRow(strings.receives, speed(wifi.rxMbps)),
          ],
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
