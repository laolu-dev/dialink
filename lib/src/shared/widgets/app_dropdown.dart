import 'package:material_ui/material_ui.dart';
import 'package:iconsax/iconsax.dart';

import 'package:dialink/src/core/utils/extensions.dart';

class AppDropdown extends StatelessWidget {
  const AppDropdown({
    super.key,
    this.hint,
    this.controller,
    this.options = const [],
    required this.label,
  });

  final String? hint;
  final String label;
  final TextEditingController? controller;
  final List<String> options;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      // One node for screen readers, so the field is announced with its label.
      child: MergeSemantics(
        child: Column(
          spacing: 6,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.textTheme.labelLarge),
            DropdownMenu<String>(
              expandedInsets: EdgeInsets.zero,
              controller: controller,
              textStyle: context.textTheme.bodyLarge,
              // Material's menu has its own grey field, and an arrow button
              // that sits low when the app's field squeezes it. Use the app's
              // field with a plain arrow: the whole field is the tap target,
              // as on the Date of birth field it often sits beside.
              inputDecorationTheme: Theme.of(context).inputDecorationTheme,
              decorationBuilder: (context, menu) => InputDecoration(
                hintText: hint,
                suffixIconConstraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                suffixIcon: Icon(
                  menu.isOpen ? Iconsax.arrow_up_2 : Iconsax.arrow_down_1,
                  size: 20,
                ),
              ),
              dropdownMenuEntries: [
                for (final option in options)
                  DropdownMenuEntry<String>(value: option, label: option),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
