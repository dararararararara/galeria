import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class VaultSecurityScreen extends StatefulWidget {
  final Function onAuthenticated;

  const VaultSecurityScreen({super.key, required this.onAuthenticated});

  @override
  State<VaultSecurityScreen> createState() => _VaultSecurityScreenState();
}

class _VaultSecurityScreenState extends State<VaultSecurityScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  bool _hasPassword = false;
  final _pinController = TextEditingController();
  String _storedPin = '';

  @override
  void initState() {
    super.initState();
    _checkSecuritySetup();
  }

  Future<void> _checkSecuritySetup() async {
    _storedPin = await _secureStorage.read(key: 'vault_pin') ?? '';
    setState(() {
      _hasPassword = _storedPin.isNotEmpty;
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock,
              size: 100,
              color: Colors.blue,
            ),
            const SizedBox(height: 24),
            const Text(
              'Bóveda Privada',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Protege tus archivos con seguridad biométrica o PIN',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 48),
            if (!_hasPassword) _buildSetupOptions() else _buildAuthOptions(),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupOptions() {
    return Column(
      children: [
        const Text(
          'Configura un método de seguridad',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _setupPin,
            icon: const Icon(Icons.pin),
            label: const Text('Configurar PIN'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _setupBiometric,
            icon: const Icon(Icons.fingerprint),
            label: const Text('Usar huella digital'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthOptions() {
    return Column(
      children: [
        const Text(
          'Ingresa tu PIN para continuar',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _pinController,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'PIN',
            border: OutlineInputBorder(),
            counterText: '',
          ),
          onSubmitted: (_) => _verifyPin(),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _verifyPin,
            child: const Text('Verificar PIN'),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _authenticateWithBiometric,
            icon: const Icon(Icons.fingerprint),
            label: const Text('Usar huella digital'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _setupPin() async {
    final pin = await showDialog<String>(
      context: context,
      builder: (context) => _PinDialog(
        title: 'Configurar PIN',
        hint: 'Ingresa un PIN de 4-6 dígitos',
      ),
    );

    if (pin != null && pin.length >= 4) {
      await _secureStorage.write(key: 'vault_pin', value: pin);
      setState(() {
        _storedPin = pin;
        _hasPassword = true;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN configurado correctamente')),
        );
      }
    }
  }

  Future<void> _setupBiometric() async {
    try {
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (canCheckBiometrics && isDeviceSupported) {
        final didAuthenticate = await _localAuth.authenticate(
          localizedReason: 'Configura tu huella digital para la bóveda',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: true,
          ),
        );

        if (didAuthenticate) {
          await _secureStorage.write(key: 'use_biometric', value: 'true');
          _authenticate();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error configurando biometría: $e')),
        );
      }
    }
  }

  Future<void> _verifyPin() async {
    if (_pinController.text == _storedPin) {
      _authenticate();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN incorrecto')),
        );
      }
    }
  }

  Future<void> _authenticateWithBiometric() async {
    try {
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (canCheckBiometrics && isDeviceSupported) {
        final didAuthenticate = await _localAuth.authenticate(
          localizedReason: 'Desbloquea la bóveda privada',
          options: const AuthenticationOptions(
            stickyAuth: true,
            biometricOnly: true,
          ),
        );

        if (didAuthenticate) {
          _authenticate();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error con biometría: $e')),
        );
      }
    }
  }

  void _authenticate() {
    widget.onAuthenticated();
  }
}

class _PinDialog extends StatefulWidget {
  final String title;
  final String hint;

  const _PinDialog({
    required this.title,
    required this.hint,
  });

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        obscureText: true,
        maxLength: 6,
        decoration: InputDecoration(
          hintText: widget.hint,
          counterText: '',
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Aceptar'),
        ),
      ],
    );
  }
}
