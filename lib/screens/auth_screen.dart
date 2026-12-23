import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../utils/validators.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.register});

  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    if (widget.register) {
      await auth.register(_name.text, _phone.text, _password.text);
    } else {
      await auth.signIn(_phone.text, _password.text);
    }
    if (!mounted || auth.error == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(auth.error!)));
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    final heading = widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх';
    return Scaffold(
      appBar: AppBar(title: const Text('Миний Карго')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    heading,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  if (widget.register) ...[
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Нэр'),
                      maxLength: 100,
                      enabled: !busy,
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Нэрээ оруулна уу.'
                          : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextFormField(
                    controller: _phone,
                    decoration: const InputDecoration(labelText: 'Утас'),
                    keyboardType: TextInputType.phone,
                    enabled: !busy,
                    validator: validatePhone,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _password,
                    decoration: const InputDecoration(labelText: 'Нууц үг'),
                    obscureText: true,
                    enabled: !busy,
                    validator: validatePassword,
                    onFieldSubmitted: busy ? null : (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  if (busy) const LinearProgressIndicator(),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: Text(heading),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => context.go(
                            widget.register ? '/login' : '/register',
                          ),
                    child: Text(
                      widget.register
                          ? 'Нэвтрэх хэсэг рүү буцах'
                          : 'Шинээр бүртгүүлэх',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
