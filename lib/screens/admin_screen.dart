import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/cargo_repository.dart';
import '../models/admin_cargo.dart';
import '../models/cargo.dart';
import '../providers/auth_provider.dart';
import '../utils/cargo_rules.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<List<AdminCargo>> _entries;
  String _search = '';
  CargoStatus? _filter;

  @override
  void initState() {
    super.initState();
    _entries = context.read<CargoRepository>().listForAdmin();
  }

  Future<void> _refresh() async {
    final entries = context.read<CargoRepository>().listForAdmin();
    setState(() {
      _entries = entries;
    });
    try {
      await entries;
    } catch (_) {
      // FutureBuilder алдааг харуулна.
    }
  }

  Future<void> _open(AdminCargo entry) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _AdminCargoDetails(entry: entry)),
    );
    if (changed == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Админ'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Шинэчлэх',
          ),
          TextButton(
            onPressed: auth.busy ? null : auth.signOut,
            child: const Text('Гарах'),
          ),
        ],
      ),
      body: FutureBuilder<List<AdminCargo>>(
        future: _entries,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is CargoFailure
                        ? error.message
                        : 'Ачааны жагсаалтыг авахад алдаа гарлаа.',
                  ),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Дахин оролдох'),
                  ),
                ],
              ),
            );
          }
          final entries = snapshot.data ?? [];
          final search = _search.trim().toUpperCase();
          final counts = {for (final status in CargoStatus.values) status: 0};
          for (final entry in entries) {
            final status = entry.cargo.status;
            counts[status] = counts[status]! + 1;
          }
          final visible = entries.where((entry) {
            final matchesSearch =
                entry.cargo.trackCode.contains(search) ||
                entry.owner.phone.contains(search);
            return matchesSearch &&
                (_filter == null || entry.cargo.status == _filter);
          }).toList();

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (auth.error != null) Text(auth.error!),
                TextFormField(
                  initialValue: _search,
                  decoration: const InputDecoration(
                    labelText: 'Трак код, утсаар хайх',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _search = value),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('Бүгд (${entries.length})'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                    for (final status in CargoStatus.values)
                      ChoiceChip(
                        label: Text('${status.label} (${counts[status]})'),
                        selected: _filter == status,
                        onSelected: (selected) =>
                            setState(() => _filter = selected ? status : null),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (visible.isEmpty)
                  Text(
                    entries.isEmpty
                        ? 'Бүртгэсэн ачаа алга.'
                        : 'Тохирох ачаа олдсонгүй.',
                  ),
                for (final entry in visible)
                  Card(
                    child: ListTile(
                      title: Text(entry.cargo.trackCode),
                      subtitle: Text(
                        '${entry.owner.name} · ${entry.owner.phone}\n${entry.cargo.status.label}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(entry),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdminCargoDetails extends StatefulWidget {
  const _AdminCargoDetails({required this.entry});

  final AdminCargo entry;

  @override
  State<_AdminCargoDetails> createState() => _AdminCargoDetailsState();
}

class _AdminCargoDetailsState extends State<_AdminCargoDetails> {
  late final _weightController = TextEditingController(
    text: widget.entry.cargo.weightKg?.toString(),
  );
  Future<int>? _tariff;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (canSetWeight(widget.entry.cargo.status)) {
      _tariff = context.read<CargoRepository>().getTariff();
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _apply(Future<void> Function(CargoRepository) update) async {
    setState(() => _busy = true);
    try {
      await update(context.read<CargoRepository>());
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      final message = error is CargoFailure
          ? error.message
          : 'Өөрчлөлтийг хадгалж чадсангүй.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cargo = widget.entry.cargo;
    final owner = widget.entry.owner;
    final nextIndex = cargo.status.index + 1;
    final next = nextIndex < CargoStatus.values.length
        ? CargoStatus.values[nextIndex]
        : null;
    final savedPrice = cargo.price;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(cargo.trackCode)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('${owner.name} · ${owner.phone}'),
            Text(cargo.description),
            const SizedBox(height: 12),
            Text('Төлөв: ${cargo.status.label}'),
            Text(
              'Жин: ${cargo.weightKg == null ? 'Бүртгээгүй' : '${cargo.weightKg} кг'}',
            ),
            Text('Үнэ: ${savedPrice == null ? 'Бодоогүй' : '$savedPrice ₮'}'),
            if (_tariff != null)
              FutureBuilder<int>(
                future: _tariff,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LinearProgressIndicator();
                  }
                  final tariff = snapshot.data;
                  if (tariff == null) {
                    final error = snapshot.error;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          error is CargoFailure
                              ? error.message
                              : 'Тариф уншиж чадсангүй.',
                        ),
                        TextButton(
                          onPressed: () {
                            final future = context
                                .read<CargoRepository>()
                                .getTariff();
                            setState(() {
                              _tariff = future;
                            });
                          },
                          child: const Text('Тариф дахин унших'),
                        ),
                      ],
                    );
                  }
                  final weight = double.tryParse(
                    _weightController.text.trim().replaceAll(',', '.'),
                  );
                  final valid = weight != null && isValidWeight(weight);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Text('Тариф: $tariff ₮/кг'),
                      TextField(
                        controller: _weightController,
                        enabled: !_busy,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Жин (кг)',
                          errorText: !valid && _weightController.text.isNotEmpty
                              ? '0-ээс их, 1000 кг хүртэл оруулна уу.'
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      if (valid)
                        Text(
                          'Бодогдсон үнэ: ${calculatePrice(weight, tariff)} ₮',
                        ),
                      OutlinedButton(
                        onPressed: _busy || !valid
                            ? null
                            : () => _apply(
                                (repo) => repo.setWeight(
                                  cargo.id,
                                  weight,
                                  expectedTariff: tariff,
                                ),
                              ),
                        child: const Text('Жин хадгалах'),
                      ),
                    ],
                  );
                },
              ),
            const SizedBox(height: 12),
            if (_busy) const LinearProgressIndicator(),
            if (next != null)
              FilledButton(
                onPressed: _busy || !canAdvance(cargo, next)
                    ? null
                    : () => _apply((repo) => repo.advance(cargo.id, next)),
                child: Text('Дараагийн төлөв: ${next.label}'),
              ),
            if (next == CargoStatus.inTransit &&
                !canAdvance(cargo, CargoStatus.inTransit))
              const Text('Тээвэрт гаргахаас өмнө жинг хадгална уу.'),
          ],
        ),
      ),
    );
  }
}
