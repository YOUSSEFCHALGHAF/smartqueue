import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/position_service.dart';

class SelecteurPosition extends StatefulWidget {
  const SelecteurPosition({
    super.key,
    this.latitude,
    this.longitude,
    this.rayon = 500,
    required this.onChanged,
  });

  final double? latitude;
  final double? longitude;
  final int rayon;
  final void Function(double? latitude, double? longitude, int rayon) onChanged;

  @override
  State<SelecteurPosition> createState() => _SelecteurPositionState();
}

class _SelecteurPositionState extends State<SelecteurPosition> {
  double? _lat;
  double? _lng;
  late double _rayon;
  bool _occupe = false;

  @override
  void initState() {
    super.initState();
    _lat = widget.latitude;
    _lng = widget.longitude;
    _rayon = widget.rayon.clamp(50, 2000).toDouble();
  }

  void _notifier() => widget.onChanged(_lat, _lng, _rayon.round());

  Future<void> _utiliserPosition() async {
    setState(() => _occupe = true);
    final pos = await PositionService.essayer();
    if (!mounted) return;
    setState(() => _occupe = false);
    if (pos == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Position indisponible : activez la localisation et autorisez l\'application.'),
      ));
      return;
    }
    setState(() {
      _lat = pos.latitude;
      _lng = pos.longitude;
    });
    _notifier();
  }

  @override
  Widget build(BuildContext context) {
    final definie = _lat != null && _lng != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Position du commerce',
            style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(
          definie
              ? 'Position enregistrée : ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}'
              : 'Aucune position : les clients peuvent prendre un ticket de n\'importe où.',
          style: const TextStyle(color: kTexteDiscret),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _occupe ? null : _utiliserPosition,
          icon: const Icon(Icons.my_location),
          label: Text(_occupe
              ? 'Localisation en cours…'
              : 'Utiliser ma position actuelle'),
        ),
        if (definie) ...[
          const SizedBox(height: 8),
          Text('Rayon autorisé : ${_rayon.round()} m'),
          Slider(
            value: _rayon,
            min: 50,
            max: 2000,
            divisions: 39,
            label: '${_rayon.round()} m',
            onChanged: (v) => setState(() => _rayon = v),
            onChangeEnd: (_) => _notifier(),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _lat = null;
                _lng = null;
              });
              _notifier();
            },
            child: const Text('Retirer le contrôle de distance'),
          ),
        ],
      ],
    );
  }
}