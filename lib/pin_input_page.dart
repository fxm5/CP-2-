import 'package:flutter/material.dart';
import 'app_localizations.dart';
import 'parental_service.dart';

enum PinMode { setup, unlock, change }

class PinInputPage extends StatefulWidget {
  final PinMode mode;
  final VoidCallback? onSuccess;

  const PinInputPage({
    super.key,
    required this.mode,
    this.onSuccess,
  });

  @override
  State<PinInputPage> createState() => _PinInputPageState();
}

class _PinInputPageState extends State<PinInputPage> {
  final pinController = TextEditingController();
  final confirmController = TextEditingController();
  String errorText = '';
  bool obscure = true;

  Future<void> _submit() async {
    final pin = pinController.text.trim();

    if (pin.length != 4) {
      setState(() => errorText = tr(context, 'pin_must_4'));
      return;
    }

    if (widget.mode == PinMode.setup || widget.mode == PinMode.change) {
      final confirm = confirmController.text.trim();
      if (pin != confirm) {
        setState(() => errorText = tr(context, 'pin_mismatch'));
        return;
      }
      await ParentalService().setPin(pin);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'pin_saved'))),
      );
      Navigator.pop(context, true);
      widget.onSuccess?.call();
      return;
    }

    // Unlock mode
    final ok = await ParentalService().verifyPin(pin);
    if (!ok) {
      setState(() => errorText = tr(context, 'wrong_pin'));
      pinController.clear();
      return;
    }

    if (!mounted) return;
    Navigator.pop(context, true);
    widget.onSuccess?.call();
  }

  String _titleForMode(BuildContext context) {
    switch (widget.mode) {
      case PinMode.setup:
        return tr(context, 'setup_pin');
      case PinMode.unlock:
        return tr(context, 'enter_pin_to_unlock');
      case PinMode.change:
        return tr(context, 'change_pin');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSetupOrChange =
        widget.mode == PinMode.setup || widget.mode == PinMode.change;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(_titleForMode(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline,
                size: 60,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 24),
            if (isSetupOrChange)
              Text(
                tr(context, 'create_pin_hint'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            const SizedBox(height: 30),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: obscure,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 12,
              ),
              decoration: InputDecoration(
                hintText: '••••',
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                suffixIcon: IconButton(
                  icon: Icon(obscure
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () => setState(() => obscure = !obscure),
                ),
              ),
            ),
            if (isSetupOrChange) ...[
              const SizedBox(height: 16),
              TextField(
                controller: confirmController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: obscure,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 12,
                ),
                decoration: InputDecoration(
                  hintText: tr(context, 'confirm_pin'),
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
            ],
            if (errorText.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        errorText,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _submit,
                child: Text(
                  isSetupOrChange ? tr(context, 'saved') : tr(context, 'login'),
                  style: const TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}