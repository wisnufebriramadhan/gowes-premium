import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_controller.dart';
import '../theme.dart';
import '../utils/map_styles.dart';
import '../widgets/panel.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Setelan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        children: <Widget>[
          const SectionLabel('Tampilan'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Tema aplikasi',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const <ButtonSegment<ThemeMode>>[
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: Text('Sistem'),
                      icon: Icon(Icons.brightness_auto_rounded, size: 18),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: Text('Terang'),
                      icon: Icon(Icons.light_mode_rounded, size: 18),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: Text('Gelap'),
                      icon: Icon(Icons.dark_mode_rounded, size: 18),
                    ),
                  ],
                  selected: <ThemeMode>{settings.themeMode},
                  onSelectionChanged: (selection) =>
                      settings.setThemeMode(selection.first),
                  showSelectedIcon: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Satuan jarak'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: settings.useMiles,
              onChanged: settings.setUseMiles,
              title: const Text(
                'Gunakan mil',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                settings.useMiles
                    ? 'Jarak & kecepatan dalam mil/mph'
                    : 'Jarak & kecepatan dalam kilometer/km/j',
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Target mingguan'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Target jarak per minggu',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${settings.weeklyGoalKm} km',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: accentColor(context),
                      ),
                    ),
                  ],
                ),
                const _GoalSlider(),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Gaya peta (open source)'),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: <Widget>[
                for (var index = 0; index < mapStyles.length; index++)
                  _MapStyleTile(
                    index: index,
                    selected: settings.mapStyleIndex == index,
                    onTap: () => settings.setMapStyle(index),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Semua tile peta berasal dari proyek OpenStreetMap dan turunannya '
            '(OpenTopoMap, HOT) — gratis dan tanpa API key.',
            style: TextStyle(
              fontSize: 11,
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Pelacakan'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: settings.simulate,
              onChanged: settings.setSimulate,
              title: const Text(
                'Mode simulasi GPS',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Membuat rute contoh tanpa GPS asli. Berguna untuk mencoba '
                'aplikasi di dalam ruangan atau di web.',
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Tentang'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 44,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Gowes Premium',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Versi 1.0.0',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Pencatatan perjalanan sepeda dengan peta OpenStreetMap, '
                  'statistik real-time, dan riwayat tersimpan lokal di perangkat.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Data peta © OpenStreetMap contributors (ODbL).',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalSlider extends StatefulWidget {
  const _GoalSlider();

  @override
  State<_GoalSlider> createState() => _GoalSliderState();
}

class _GoalSliderState extends State<_GoalSlider> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final value = _dragValue ?? settings.weeklyGoalKm.toDouble();
    return Slider(
      min: 20,
      max: 300,
      divisions: 28,
      value: value.clamp(20, 300),
      label: '${value.round()} km',
      onChanged: (next) => setState(() => _dragValue = next),
      onChangeEnd: (next) {
        setState(() => _dragValue = null);
        settings.setWeeklyGoalKm(next.round());
      },
    );
  }
}

class _MapStyleTile extends StatelessWidget {
  const _MapStyleTile({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = mapStyles[index];
    final scheme = Theme.of(context).colorScheme;
    final accent = accentColor(context);
    return ListTile(
      onTap: onTap,
      leading: Icon(
        selected ? Icons.map_rounded : Icons.map_outlined,
        color: selected ? accent : scheme.onSurfaceVariant,
      ),
      title: Text(
        style.name,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      subtitle: Text(
        style.description,
        style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
      ),
      trailing: selected
          ? Icon(Icons.check_circle_rounded, color: accent, size: 20)
          : null,
    );
  }
}
