import 'package:carnag/src/domain/models.dart';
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
        const SizedBox(height: 8),
        DropdownButton<String>(
          isExpanded: true,
          value: viewModel.activeVehicleId,
          items: [
            for (final vehicle in viewModel.vehicles)
              DropdownMenuItem<String>(
                value: vehicle.id,
                child: Text('${vehicle.name} (${vehicle.capacity} places)'),
              ),
          ],
          onChanged: viewModel.canChangeVehicle
              ? (vehicleId) {
                  if (vehicleId != null) {
                    viewModel.selectVehicle(vehicleId);
                  }
                }
              : null,
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: viewModel.progressFraction),
        const SizedBox(height: 12),
        _RouteTimeline(stops: viewModel.routeStops),
        const SizedBox(height: 12),
        Text('Ville actuelle : ${viewModel.currentCityName} (${viewModel.currentRegionLabel})'),
        Text('Arrêt suivant : ${viewModel.nextCityName}'),
        Text('État de la route : ${viewModel.nextRoadConditionLabel}'),
        Text('Météo du tronçon : ${viewModel.currentWeatherLabel}'),
        Text('Distance restante : ${viewModel.remainingKmToNextCity.toStringAsFixed(1)} km'),
        Text('Argent : ${viewModel.currentAriary} Ar'),
        Text('Temps écoulé : ${viewModel.totalJourneyTimeHours.toStringAsFixed(1)} h'),
        Text('Véhicule : ${viewModel.vehicleName}'),
        Text('Places réservées : ${viewModel.reservations.length} / ${viewModel.maxPassengerCapacity}'),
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
            FilledButton.tonal(
              onPressed: viewModel.canAct && viewModel.destinationOptions.isNotEmpty
                  ? () => _openBookingSheet(context)
                  : null,
              child: const Text('Réserver une place'),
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
        const Text('Passagers', style: TextStyle(fontWeight: FontWeight.bold)),
        if (viewModel.reservations.isEmpty) const Text('Aucune réservation.'),
        for (final reservation in viewModel.reservations)
          Text(viewModel.reservationLabel(reservation)),
        const SizedBox(height: 16),
        const Text('Journal', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final message in viewModel.messages) Text(message),
      ],
    );
  }

  void _openBookingSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _BookingSheet(viewModel: viewModel),
    );
  }
}

class _RouteTimeline extends StatelessWidget {
  const _RouteTimeline({required this.stops});

  final List<RouteStop> stops;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final stop in stops)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Icon(
                  stop.current
                      ? Icons.directions_bus
                      : stop.reached
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                  color: stop.current
                      ? colors.primary
                      : stop.reached
                          ? colors.tertiary
                          : colors.outline,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${stop.name} · ${stop.region}',
                    style: TextStyle(fontWeight: stop.current ? FontWeight.bold : FontWeight.normal),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BookingSheet extends StatefulWidget {
  const _BookingSheet({required this.viewModel});

  final JourneyViewModel viewModel;

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  final TextEditingController _nameController = TextEditingController();
  int _daysBeforeDeparture = 1;
  int? _destinationIndex;
  TicketPurchaseMethod _purchaseMethod = TicketPurchaseMethod.guichetStation;

  @override
  void initState() {
    super.initState();
    final options = widget.viewModel.destinationOptions;
    _destinationIndex = options.isEmpty ? null : options.first.index;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final destination = _destinationIndex;
    if (destination == null) {
      return;
    }
    final booked = widget.viewModel.bookTicket(
      passengerName: _nameController.text,
      daysBeforeDeparture: _daysBeforeDeparture,
      destinationIndex: destination,
      purchaseMethod: _purchaseMethod,
    );
    if (booked) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Réservation refusée.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.viewModel.destinationOptions;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Réserver une place', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Nom du passager'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: _destinationIndex,
            decoration: const InputDecoration(labelText: 'Destination'),
            items: [
              for (final option in options)
                DropdownMenuItem<int>(value: option.index, child: Text(option.name)),
            ],
            onChanged: (value) => setState(() => _destinationIndex = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: _daysBeforeDeparture,
            decoration: const InputDecoration(labelText: 'Jours avant le départ'),
            items: [
              for (var days = 1; days <= 30; days++)
                DropdownMenuItem<int>(value: days, child: Text('$days jour(s)')),
            ],
            onChanged: (value) => setState(() => _daysBeforeDeparture = value ?? 1),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<TicketPurchaseMethod>(
            value: _purchaseMethod,
            decoration: const InputDecoration(labelText: 'Mode d\'achat'),
            items: [
              for (final method in TicketPurchaseMethod.values)
                DropdownMenuItem<TicketPurchaseMethod>(value: method, child: Text(method.label)),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _purchaseMethod = value);
              }
            },
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: options.isEmpty ? null : _submit,
            child: const Text('Confirmer'),
          ),
        ],
      ),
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
