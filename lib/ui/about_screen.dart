import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../content.dart';
import '../strings.dart';

/// 關於與資料來源（TBCL 為 CC BY，必須標示出處）。
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.manifest});
  final ContentManifest manifest;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('about'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('LC Lab', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final line in manifest.attribution.values)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(line)),
        TextButton(
          onPressed: () => launchUrl(Uri.parse('https://coct.naer.edu.tw/'),
              mode: LaunchMode.externalApplication),
          child: const Text('coct.naer.edu.tw'),
        ),
        TextButton(
          onPressed: () => showLicensePage(context: context),
          child: const Text('Open source licenses'),
        ),
      ]),
    );
  }
}
