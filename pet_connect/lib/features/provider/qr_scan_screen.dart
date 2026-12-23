import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/auth_service.dart';
import '../../services/providers.dart';

/// Scan the owner's booking QR to check them in.
class QrScanScreen extends ConsumerStatefulWidget {
  const QrScanScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends ConsumerState<QrScanScreen> {
  final _scanner = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  Booking? _booking;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _lookup(String value) async {
    if (_busy) return;
    final myProvider = ref.read(myProviderProvider).valueOrNull;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final b = await ref.read(databaseServiceProvider).findBooking(value);
      String? error;
      if (b == null) {
        error = 'Booking not found.';
      } else if (myProvider == null || b.providerId != myProvider.id) {
        error = 'This booking is for another provider.';
      } else if (b.status == BookingStatus.pending) {
        error = 'Accept this booking first.';
      } else if (b.status == BookingStatus.cancelled || b.status == BookingStatus.declined) {
        error = 'This booking was ${b.status.label.toLowerCase()}.';
      } else if (b.status == BookingStatus.expired) {
        error = 'This request expired because it was not answered in time.';
      } else if (b.status == BookingStatus.missed) {
        error = 'This visit was marked as missed. You can correct it in Bookings, under Closed.';
      } else if (!b.isToday && b.status == BookingStatus.accepted) {
        error = 'This booking is for ${Fmt.date(b.date)}, not today.';
      }
      setState(() {
        _booking = error == null ? b : null;
        _error = error;
      });
    } catch (e) {
      setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enterCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Enter booking code'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: '#PC-10245'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, controller.text), child: const Text('Find')),
        ],
      ),
    );
    if (code != null && code.trim().isNotEmpty) await _lookup(code);
  }

  Future<void> _setStatus(BookingStatus status) async {
    final b = _booking!;
    final ok = await runWithSnack(ref, context, () => ref.read(databaseServiceProvider).updateBookingStatus(b, status),
        success: status == BookingStatus.checkedIn ? 'Checked in. Service started.' : 'Service completed');
    if (ok && mounted) {
      setState(() => _booking = status == BookingStatus.completed ? null : b.withStatus(status));
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan booking QR')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: Text("Point the camera at the owner's check-in code.", style: TextStyle(color: AppColors.textMuted)),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.lg),
            child: SizedBox(
              height: 300,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _scanner,
                    errorBuilder: (_, error, __) => _CameraOff(
                      denied: error.errorCode == MobileScannerErrorCode.permissionDenied,
                    ),
                    onDetect: (capture) {
                      final value = capture.barcodes.firstOrNull?.rawValue;
                      if (value != null) _lookup(value);
                    },
                  ),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(Radii.lg),
                        ),
                      ),
                    ),
                  ),
                  if (_busy) const Center(child: CircularProgressIndicator(color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _scanner.toggleTorch(),
                  icon: const Icon(PhosphorIconsRegular.flashlight, size: 18),
                  label: const FitLabel('Flashlight'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(onPressed: _enterCode, child: const FitLabel('Enter code')),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.dangerLight, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(PhosphorIconsRegular.warningCircle, color: AppColors.danger),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_error!)),
                ],
              ),
            ),
          if (b != null) ...[
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      InitialAvatar(name: b.ownerName),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.ownerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${b.petName} · ${b.serviceName}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      StatusChip.booking(b.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('${b.time}  ·  ${Fmt.tk(b.price)}  ·  Pay at salon',
                      style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700)),
                  if (b.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Note: ${b.note}'),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (b.status == BookingStatus.accepted)
              PrimaryButton(label: 'Start service', onPressed: () => _setStatus(BookingStatus.checkedIn)),
            if (b.status == BookingStatus.checkedIn)
              PrimaryButton(label: 'Complete service', onPressed: () => _setStatus(BookingStatus.completed)),
          ],
        ],
      ),
    );
  }
}

/// Shown in place of the camera when it cannot be used. "Enter code" still works.
class _CameraOff extends StatelessWidget {
  const _CameraOff({required this.denied});

  final bool denied;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.surfaceMuted,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Text(
              denied
                  ? 'Allow camera access in your device settings to scan, or enter the booking code below.'
                  : 'The camera is not available here. Enter the booking code below.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ),
      );
}
