import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/cargo_repository.dart';
import '../models/account.dart';
import '../models/cargo.dart';
import '../providers/auth_provider.dart';
import '../utils/cargo_rules.dart';
import '../utils/validators.dart';

class MyCargosScreen extends StatefulWidget {
  const MyCargosScreen({super.key, required this.account});

  final Account account;

  @override
  State<MyCargosScreen> createState() => _MyCargosScreenState();
}

class _MyCargosScreenState extends State<MyCargosScreen> {
  late Future<List<Cargo>> _cargos;

  @override
  void initState() {
    super.initState();
    _cargos = context.read<CargoRepository>().listMine(widget.account.id);
  }

  Future<void> _refresh() async {
    final next = context.read<CargoRepository>().listMine(widget.account.id);
    setState(() {
      _cargos = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder алдааны төлөвийг харуулна.
    }
  }

  Future<void> _open({Cargo? cargo}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => cargo == null
            ? _CargoForm(ownerId: widget.account.id)
            : _CargoDetails(cargo: cargo, ownerId: widget.account.id),
      ),
    );
    if (changed == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Миний ачаа'),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: const Text('Ачаа нэмэх'),
      ),
      body: FutureBuilder<List<Cargo>>(
        future: _cargos,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Ачааны жагсаалтыг авахад алдаа гарлаа.'),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Дахин оролдох'),
                  ),
                ],
              ),
            );
          }
          final cargos = snapshot.data ?? [];
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              children: [
                if (auth.error != null) Text(auth.error!),
                Text('Сайн байна уу, ${widget.account.name}'),
                const SizedBox(height: 8),
                Text(
                  'Нийт төлбөр: ${totalUnissuedPrice(cargos)} ₮',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                if (cargos.isEmpty) const Text('Бүртгүүлсэн ачаа алга.'),
                for (final cargo in cargos)
                  Card(
                    child: ListTile(
                      title: Text(cargo.trackCode),
                      subtitle: Text(cargo.status.label),
                      trailing: Text(_price(cargo)),
                      onTap: () => _open(cargo: cargo),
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

String _price(Cargo cargo) =>
    cargo.price == null ? 'Үнэ гараагүй' : '${cargo.price} ₮';

class _CargoDetails extends StatefulWidget {
  const _CargoDetails({required this.cargo, required this.ownerId});

  final Cargo cargo;
  final String ownerId;

  @override
  State<_CargoDetails> createState() => _CargoDetailsState();
}

class _CargoDetailsState extends State<_CargoDetails> {
  bool _deleting = false;

  Future<void> _edit() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _CargoForm(ownerId: widget.ownerId, cargo: widget.cargo),
      ),
    );
    if (changed == true && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ачаа устгах уу?'),
        content: Text(widget.cargo.trackCode),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await context.read<CargoRepository>().delete(
        widget.cargo,
        widget.ownerId,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _deleting = false);
      _showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cargo = widget.cargo;
    final history = cargo.history.isEmpty
        ? {CargoStatus.registered: cargo.createdAt}
        : cargo.history;
    final localizations = MaterialLocalizations.of(context);
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(title: Text(cargo.trackCode)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(cargo.description),
            const SizedBox(height: 16),
            Text('Төлөв: ${cargo.status.label}'),
            Text(
              'Жин: ${cargo.weightKg == null ? 'Бүртгээгүй' : '${cargo.weightKg} кг'}',
            ),
            Text('Үнэ: ${_price(cargo)}'),
            const SizedBox(height: 20),
            Text(
              'Төлөвийн түүх',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final status in CargoStatus.values)
              if (history[status] case final date?)
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(status.label),
                  subtitle: Text(
                    '${localizations.formatCompactDate(date.toLocal())} '
                    '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()), alwaysUse24HourFormat: true)}',
                  ),
                ),
            if (canEditCargo(cargo, widget.ownerId)) ...[
              OutlinedButton(
                onPressed: _deleting ? null : _edit,
                child: const Text('Засах'),
              ),
              TextButton(
                onPressed: _deleting ? null : _delete,
                child: const Text('Устгах'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CargoForm extends StatefulWidget {
  const _CargoForm({required this.ownerId, this.cargo});

  final String ownerId;
  final Cargo? cargo;

  @override
  State<_CargoForm> createState() => _CargoFormState();
}

class _CargoFormState extends State<_CargoForm> {
  final _form = GlobalKey<FormState>();
  late final _track = TextEditingController(text: widget.cargo?.trackCode);
  late final _description = TextEditingController(
    text: widget.cargo?.description,
  );
  bool _saving = false;

  @override
  void dispose() {
    _track.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<CargoRepository>().save(
        widget.ownerId,
        _track.text,
        _description.text,
        cargo: widget.cargo,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.cargo == null ? 'Ачаа нэмэх' : 'Ачаа засах'),
        ),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _track,
                enabled: !_saving,
                decoration: const InputDecoration(labelText: 'Трак код'),
                textCapitalization: TextCapitalization.characters,
                validator: validateTrackCode,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                enabled: !_saving,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Барааны тайлбар'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Тайлбараа бичнэ үү.'
                    : null,
              ),
              if (_saving) const LinearProgressIndicator(),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Хадгалах'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showError(BuildContext context, Object error) {
  final message = error is CargoFailure
      ? error.message
      : 'Үйлдэл амжилтгүй боллоо. Дахин оролдоно уу.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
