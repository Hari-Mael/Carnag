import 'package:carnag/ui/features/journey/view_models/journey_view_model.dart';
import 'package:flutter/material.dart';

class JourneyPage extends StatelessWidget {
  const JourneyPage({super.key, required this.viewModel});

  final JourneyViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Carnag')),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) => _JourneyContent(viewModel: viewModel),
      ),
    );
  }
}

class _JourneyContent extends StatelessWidget {
  const _JourneyContent({required this.viewModel});

  final JourneyViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButton<String>(
          isExpanded: true,
          value: viewModel.activeCircuitId,
          items: [
            for (final circuit in viewModel.circuits)
              DropdownMenuItem<String>(value: circuit.id, child: Text(circuit.name)),
          ],
          onChanged: (circuitId) {
            if (circuitId != null) {
              viewModel.selectCircuit(circuitId);
            }
          },
        ),
        const SizedBox(height: 12),
        Text('Arrêt suivant : ${viewModel.nextCityName}'),
        Text('Distance restante : ${viewModel.remainingKmToNextCity.toStringAsFixed(1)} km'),
        Text('Argent : ${viewModel.currentAriary} Ar'),
        Text('Temps écoulé : ${viewModel.totalJourneyTimeHours.toStringAsFixed(1)} h'),
        const SizedBox(height: 12),
        _Gauge(label: 'Carburant', value: viewModel.fuelLevel),
        _Gauge(label: 'État du véhicule', value: viewModel.vehicleHealth),
        const SizedBox(height: 12),
        if (viewModel.isUnderRepair)
          Text('En panne : ${viewModel.repairTimeRemainingHours.toStringAsFixed(1)} h restantes'),
        if (viewModel.isGameOver)
          const Text('Partie terminée : panne sèche ou véhicule hors service.'),
        if (viewModel.isJourneyCompleted) const Text('Terminus atteint !'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: viewModel.canAct && !viewModel.isUnderRepair
                  ? () => viewModel.drive(50)
                  : null,
              child: const Text('Rouler 50 km'),
            ),
            FilledButton(
              onPressed: viewModel.canAct ? viewModel.arrive : null,
              child: const Text('Arriver'),
            ),
            OutlinedButton(
              onPressed: viewModel.canAct ? () => viewModel.refuel(100) : null,
              child: const Text('Faire le plein'),
            ),
            OutlinedButton(
              onPressed: viewModel.canAct && !viewModel.isUnderRepair
                  ? () => viewModel.repair(100)
                  : null,
              child: const Text('Réparer'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Journal', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final message in viewModel.messages) Text(message),
      ],
    );
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label : ${value.toStringAsFixed(0)} %'),
          LinearProgressIndicator(value: value / 100),
        ],
      ),
    );
  }
}
