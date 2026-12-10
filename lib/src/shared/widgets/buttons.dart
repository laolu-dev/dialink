import 'package:material_ui/material_ui.dart';

import 'package:dialink/src/app/theme/app_palette.dart';
import 'package:dialink/src/shared/widgets/skeleton.dart';

/// The main action of a screen, full width. While [loading], a shimmer
/// sweeps across its label, as on the app's other loading states.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? () {} : onPressed,
        child: loading
            ? Shimmer(
                label: '$label in progress',
                base: p.onPrimary.withValues(alpha: .55),
                highlight: p.onPrimary,
                child: _Label(label: label, icon: icon),
              )
            : _Label(label: label, icon: icon),
      ),
    );
  }
}

/// A supporting action, full width. While [loading], it shimmers like
/// [PrimaryButton].
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: loading ? () {} : onPressed,
        child: loading
            ? Shimmer(
                label: '$label in progress',
                base: p.text.withValues(alpha: .45),
                highlight: p.text,
                child: _Label(label: label, icon: icon),
              )
            : _Label(label: label, icon: icon),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Icon(icon, size: 20),
        Flexible(child: text),
      ],
    );
  }
}
