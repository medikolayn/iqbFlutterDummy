import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import 'package:flutkit/helpers/theme/app_theme.dart';
import '../../../homes/main_navigation.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _agreedToTerms = false;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kullanım koşullarını kabul etmelisiniz.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final success = await auth.signUp(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (success && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigation()),
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text('Hesap Oluştur', style: Theme.of(context).textTheme.displayMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),),
              const SizedBox(height: 8),
          
              const SizedBox(height: 40),
              Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  return Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (auth.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.onSurfaceVariant,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(auth.errorMessage!, style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: 'Ad Soyad',
                            prefixIcon: Icon(Icons.person_outline, size: 20, color: colorScheme.onSurfaceVariant),
                          ),
                          validator: (v) => v == null || v.isEmpty ? 'Ad gerekli' : null,
                          onChanged: (_) => auth.clearError(),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: 'Email adresiniz',
                            prefixIcon: Icon(Icons.email_outlined, size: 20, color: colorScheme.onSurfaceVariant),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Email gerekli';
                            if (!v.contains('@')) return 'Geçerli bir email girin';
                            return null;
                          },
                          onChanged: (_) => auth.clearError(),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            hintText: 'Şifre (en az 8 karakter)',
                            prefixIcon: Icon(Icons.lock_outlined, size: 20, color: colorScheme.onSurfaceVariant),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: colorScheme.onSurfaceVariant),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Şifre gerekli';
                            if (v.length < 8) return 'En az 8 karakter olmalı';
                            return null;
                          },
                          onChanged: (_) => auth.clearError(),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmController,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _register(),
                          decoration: InputDecoration(
                            hintText: 'Şifreyi onayla',
                            prefixIcon: Icon(Icons.lock_outlined, size: 20, color: colorScheme.onSurfaceVariant),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20, color: colorScheme.onSurfaceVariant),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                          validator: (v) {
                            if (v != _passwordController.text) return 'Şifreler eşleşmiyor';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Checkbox(
                              value: _agreedToTerms,
                              onChanged: (v) => setState(() => _agreedToTerms = v!),
                              activeColor: colorScheme.primary,
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _agreedToTerms = !_agreedToTerms),
                                child: RichText(
                                  text:  TextSpan(
                                    style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                                    children: [
                                      TextSpan(text: 'Kullanım '),
                                      TextSpan(text: 'koşullarını', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w500)),
                                      TextSpan(text: ' ve '),
                                      TextSpan(text: 'gizlilik politikasını', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w500)),
                                      TextSpan(text: ' kabul ediyorum.'),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: auth.isLoading ? null : _register,
                            child: auth.isLoading
                                ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                                  )
                                : const Text('Kayıt Ol'),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                             Text('Zaten hesabınız var mı?', style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14)),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text('Giriş Yap', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w600, fontSize: 14)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}