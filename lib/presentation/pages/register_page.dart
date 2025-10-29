import 'package:flutter/material.dart';
// Removed flutter_signin_button; using a network image for the Google icon as requested.
import 'package:get/get.dart';

import '../../core/app_routes.dart';
import '../controllers/auth_controller.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String _role = 'parent';

  bool get _isGoogleSignedIn =>
      Get.find<AuthController>().firebaseUser.value != null &&
      (Get.parameters['google'] == '1');

  @override
  void initState() {
    super.initState();
    // Prefill from parameters if available (e.g., after Google sign-in)
    final params = Get.parameters;
    if (params['name']?.isNotEmpty == true) _nameCtrl.text = params['name']!;
    if (params['email']?.isNotEmpty == true) _emailCtrl.text = params['email']!;
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Create account',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Join as a Parent or Tutor',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Nama wajib diisi';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailCtrl,
                        enabled:
                            !_isGoogleSignedIn, // email is from Google when Google sign-in
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (_isGoogleSignedIn) return null;
                          if (v == null || v.isEmpty)
                            return 'Email wajib diisi';
                          if (!v.contains('@')) return 'Email tidak valid';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passCtrl,
                        enabled:
                            !_isGoogleSignedIn, // password not required when Google sign-in
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        validator: (v) {
                          if (_isGoogleSignedIn) return null;
                          if (v == null || v.isEmpty)
                            return 'Password wajib diisi';
                          if (v.length < 6) return 'Minimal 6 karakter';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _role,
                        items: const [
                          DropdownMenuItem(
                            value: 'parent',
                            child: Text('Parent'),
                          ),
                          DropdownMenuItem(
                            value: 'tutor',
                            child: Text('Tutor'),
                          ),
                        ],
                        onChanged: (v) => setState(() => _role = v ?? 'parent'),
                        decoration: const InputDecoration(labelText: 'Role'),
                      ),
                      const SizedBox(height: 20),
                      Obx(
                        () => ElevatedButton(
                          onPressed: auth.loading.value
                              ? null
                              : () async {
                                  if (_isGoogleSignedIn) {
                                    if (!_formKey.currentState!.validate())
                                      return;
                                    await auth.ensureProfile(
                                      role: _role,
                                      timezone: DateTime.now().timeZoneName,
                                      name: _nameCtrl.text.trim(),
                                    );
                                    _routeByRole(auth);
                                    Get.snackbar(
                                      'Berhasil',
                                      'Profil berhasil dibuat',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  } else {
                                    if (!_formKey.currentState!.validate())
                                      return;
                                    final ok = await auth.registerWithEmail(
                                      email: _emailCtrl.text.trim(),
                                      password: _passCtrl.text,
                                      role: _role,
                                      name: _nameCtrl.text.trim(),
                                      timezone: DateTime.now().timeZoneName,
                                    );
                                    if (ok) {
                                        // Pastikan langsung masuk ke halaman utama setelah registrasi berhasil
                                        _routeByRole(auth);
                                      Get.snackbar(
                                        'Berhasil',
                                        'Akun berhasil dibuat',
                                        snackPosition: SnackPosition.BOTTOM,
                                      );
                                    } else {
                                      Get.snackbar(
                                        'Gagal',
                                        auth.error.value,
                                        snackPosition: SnackPosition.BOTTOM,
                                        backgroundColor: Colors.red.shade50,
                                      );
                                    }
                                  }
                                },
                          child: Text(
                            auth.loading.value ? 'Creating…' : 'Create account',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_isGoogleSignedIn)
                        Obx(
                          () => OutlinedButton.icon(
                            onPressed: auth.loading.value
                                ? null
                                : () => auth.signInWithGoogle(),
                            icon: Image.network(
                              'https://image.similarpng.com/file/similarpng/very-thumbnail/2020/06/Logo-google-icon-PNG.png',
                              width: 18,
                              height: 18,
                              errorBuilder: (_, __, ___) => const Icon(Icons.login),
                            ),
                            label: const Text('Continue with Google'),
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => Get.offAllNamed(AppRoutes.login),
                        child: const Text('Already have an account? Sign in'),
                      ),
                      const SizedBox(height: 8),
                      Obx(
                        () => Text(
                          auth.error.value,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _routeByRole(AuthController auth) {
    final r = auth.profile.value?.role;
    if (r == 'tutor') {
      Get.offAllNamed(AppRoutes.tutorDashboard);
    } else {
      Get.offAllNamed(AppRoutes.dashboard);
    }
  }
}
