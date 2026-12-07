import 'package:flavor_hub/extensions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';
import '../interceptors/api_key_interceptor.dart';
import '../services/token_store.dart';
import '../widgets/app_bottom_navigation.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _apiKeyController = TextEditingController();

  bool _isSaving = false;
  String? _errorMessage;
  bool _obscureApiKey = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_apiKeyController.text.isEmpty) {
      _apiKeyController.text = context.read<TokenStore>().apiKey;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveApiKey() async {
    final newKey = _apiKeyController.text.trim();

    if (newKey.isEmpty) {
      setState(() {
        _errorMessage = 'API key cannot be empty.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await context.read<TokenStore>().updateApiKey(newKey);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API key saved successfully.')),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not save the API key. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _resetApiKey() {
    _apiKeyController.text = ApiKeyInterceptor.defaultApiKey;

    setState(() {
      _errorMessage = null;
    });
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await context.read<AuthService>().logout();

      if (!mounted) return;

      context.go('/login');
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokenStore = context.watch<TokenStore>();
    final hasApiKey = tokenStore.apiKey.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              Icons.settings_outlined,
              size: 64,
              color: context.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'App Settings',
              textAlign: TextAlign.center,
              style: context.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Manage your API configuration.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium,
            ),
            const SizedBox(height: 28),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TheMealDB API Key',
                      style: context.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'The key is used for recipe requests. '
                      'Your changes apply to subsequent requests.',
                      style: context.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _apiKeyController,
                      obscureText: _obscureApiKey,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'API Key',
                        hintText: 'Enter your API key',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.key_outlined),
                        suffixIcon: IconButton(
                          tooltip: _obscureApiKey
                              ? 'Show API key'
                              : 'Hide API key',
                          onPressed: () {
                            setState(() {
                              _obscureApiKey = !_obscureApiKey;
                            });
                          },
                          icon: Icon(
                            _obscureApiKey
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      ErrorView(message: _errorMessage!),
                    ],

                    const SizedBox(height: 16),

                    if (_isSaving)
                      const LoadingView(message: 'Saving API key...')
                    else
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saveApiKey,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save API Key'),
                        ),
                      ),

                    const SizedBox(height: 8),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _resetApiKey,
                        child: const Text('Reset to Default Key'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: const Text('API Configuration'),
                subtitle: Text(
                  hasApiKey ? 'API key configured' : 'No API key configured',
                ),
                trailing: Icon(
                  hasApiKey ? Icons.check_circle_outline : Icons.error_outline,
                  color: hasApiKey ? Colors.green : context.colorScheme.error,
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                subtitle: const Text('Sign out of your Flavor Hub account.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _logout,
              ),
            ),

            const SizedBox(height: 16),

            const EmptyView(
              title: 'About Flavor Hub',
              message:
                  'Discover recipes, explore categories, '
                  'and find meals from around the world.',
              icon: Icons.restaurant_menu,
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavigation(),
    );
  }
}
