import 'package:flutter/material.dart';
// Removed flutter_signin_button; using a network image for the Google icon as requested.
import 'package:get/get.dart';

import '../../core/app_routes.dart';
import '../controllers/auth_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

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
                        'Welcome back',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in to continue',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.isEmpty)
                            return 'Email wajib diisi';
                          if (!v.contains('@')) return 'Email tidak valid';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        obscureText: true,
                        validator: (v) {
                          if (v == null || v.isEmpty)
                            return 'Password wajib diisi';
                          if (v.length < 6) return 'Minimal 6 karakter';
                          return null;
                        },
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () async {
                            final email = _emailCtrl.text.trim();
                            if (email.isEmpty) {
                              Get.snackbar(
                                'Reset Password',
                                'Masukkan email terlebih dahulu.',
                                snackPosition: SnackPosition.BOTTOM,
                              );
                              return;
                            }
                            final ok = await auth.sendPasswordReset(email);
                            if (ok) {
                              Get.snackbar(
                                'Reset Password',
                                'Tautan reset telah dikirim ke email.',
                                snackPosition: SnackPosition.BOTTOM,
                              );
                            } else {
                              Get.snackbar(
                                'Reset Password',
                                auth.error.value,
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.red.shade50,
                              );
                            }
                          },
                          child: const Text('Lupa password?'),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Obx(
                        () => ElevatedButton(
                          onPressed: auth.loading.value
                              ? null
                              : () async {
                                  if (!_formKey.currentState!.validate())
                                    return;
                                  final ok = await auth.signInWithEmail(
                                    _emailCtrl.text.trim(),
                                    _passCtrl.text,
                                  );
                                  if (ok) {
                                    Get.snackbar(
                                      'Berhasil',
                                      'Berhasil masuk',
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
                                },
                          child: Text(
                            auth.loading.value ? 'Signing in…' : 'Sign in',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: const [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('or'),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Obx(
                        () => OutlinedButton.icon(
                          onPressed: auth.loading.value
                              ? null
                              : () async {
                                  final ok = await auth.signInWithGoogle();
                                  if (ok) {
                                    Get.snackbar(
                                      'Berhasil',
                                      'Login Google berhasil',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  } else if (auth.error.value.isNotEmpty) {
                                    Get.snackbar(
                                      'Gagal',
                                      auth.error.value,
                                      snackPosition: SnackPosition.BOTTOM,
                                      backgroundColor: Colors.red.shade50,
                                    );
                                  }
                                },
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
                        onPressed: () => Get.toNamed(AppRoutes.register),
                        child: const Text("Don't have an account? Create one"),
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
}
