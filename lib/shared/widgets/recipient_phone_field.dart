import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/mock_data.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../features/topup/providers/saved_recipients_provider.dart';
import 'network_badge.dart';

class PickedPhoneContact {
  const PickedPhoneContact({required this.phone, this.name});

  final String phone;
  final String? name;
}

typedef ContactPickerCallback = Future<PickedPhoneContact?> Function();

/// Reusable recipient phone input with:
/// 1. Native Mobile Contacts picker button (zero broad READ_CONTACTS permission).
/// 2. Compact horizontal quick-pick chips of recently used numbers.
/// 3. Live autocomplete suggestion dropdown as the user types.
/// 4. Full searchable "Saved" bottom sheet with 1-tap select & delete.
class RecipientPhoneField extends ConsumerStatefulWidget {
  const RecipientPhoneField({
    super.key,
    required this.title,
    required this.controller,
    required this.selectedNetwork,
    required this.hintText,
    required this.onNetworkSelected,
    this.onContactLabelChanged,
    this.fieldKey,
    this.prefixIcon = Icons.phone_rounded,
    this.onPickContactOverride,
  });

  final String title;
  final TextEditingController controller;
  final TelecomNetwork selectedNetwork;
  final String hintText;
  final ValueChanged<TelecomNetwork> onNetworkSelected;
  final ValueChanged<String?>? onContactLabelChanged;
  final Key? fieldKey;
  final IconData prefixIcon;
  final ContactPickerCallback? onPickContactOverride;

  @override
  ConsumerState<RecipientPhoneField> createState() =>
      _RecipientPhoneFieldState();
}

class _RecipientPhoneFieldState extends ConsumerState<RecipientPhoneField> {
  final _focusNode = FocusNode();
  final _nativeContactPicker = FlutterNativeContactPicker();
  bool _hasFocus = false;
  bool _pickingContact = false;
  String? _activeContactName;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    widget.controller.addListener(_onTextChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    widget.controller.removeListener(_onTextChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!mounted) return;
    setState(() => _hasFocus = _focusNode.hasFocus);
  }

  void _onTextChange() {
    if (!mounted) return;
    setState(() {});
  }

  void _applyRecipient({
    required String rawPhone,
    TelecomNetwork? network,
    String? contactName,
  }) {
    final local = DynovasFormatters.toLocalNigerianPhone(rawPhone);
    widget.controller.value = TextEditingValue(
      text: local,
      selection: TextSelection.collapsed(offset: local.length),
    );
    setState(() => _activeContactName = contactName?.trim());
    widget.onContactLabelChanged?.call(_activeContactName);

    final resolvedNet = network ?? detectNigerianNetwork(local);
    if (resolvedNet != null && resolvedNet != widget.selectedNetwork) {
      widget.onNetworkSelected(resolvedNet);
    }
    _focusNode.unfocus();
  }

  Future<void> _pickFromMobileContacts() async {
    if (_pickingContact) return;
    setState(() => _pickingContact = true);
    try {
      PickedPhoneContact? picked;
      if (widget.onPickContactOverride != null) {
        picked = await widget.onPickContactOverride!();
      } else {
        final contact = await _nativeContactPicker.selectPhoneNumber();
        if (contact != null) {
          final rawNumber =
              contact.selectedPhoneNumber ??
              ((contact.phoneNumbers != null &&
                      contact.phoneNumbers!.isNotEmpty)
                  ? contact.phoneNumbers!.first
                  : '');
          if (rawNumber.trim().isNotEmpty) {
            picked = PickedPhoneContact(
              phone: rawNumber,
              name: contact.fullName,
            );
          }
        }
      }

      if (!mounted || picked == null) return;
      final local = DynovasFormatters.toLocalNigerianPhone(picked.phone);
      if (local.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected contact does not have a valid number.'),
          ),
        );
        return;
      }

      _applyRecipient(
        rawPhone: local,
        network: detectNigerianNetwork(local),
        contactName: picked.name,
      );
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open phone contacts on this device.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to read contact. Please enter the number.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _pickingContact = false);
    }
  }

  List<SavedRecipient> _matchingRecipients(List<SavedRecipient> all) {
    final query = widget.controller.text.trim();
    if (query.isEmpty) return all.take(4).toList();
    final digitsQuery = DynovasFormatters.normalizePhone(query);
    final lowerQuery = query.toLowerCase();
    return all
        .where((r) {
          if (r.phone == digitsQuery) return false;
          final matchesDigits =
              digitsQuery.isNotEmpty && r.phone.contains(digitsQuery);
          final matchesLabel =
              r.cleanLabel != null &&
              r.cleanLabel!.toLowerCase().contains(lowerQuery);
          return matchesDigits || matchesLabel;
        })
        .take(4)
        .toList();
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 2) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DynovasFormatters.shortDate(dt);
  }

  void _openSavedBottomSheet() {
    _focusNode.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _SavedRecipientsSheet(
        onSelected: (rec) {
          Navigator.of(sheetCtx).pop();
          _applyRecipient(
            rawPhone: rec.phone,
            network: rec.network,
            contactName: rec.cleanLabel,
          );
        },
        onPickContact: () {
          Navigator.of(sheetCtx).pop();
          _pickFromMobileContacts();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(savedRecipientsProvider);
    final query = widget.controller.text.trim();
    final digitsQuery = DynovasFormatters.normalizePhone(query);
    final matches = _matchingRecipients(saved);
    final showDropdown = _hasFocus && matches.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header + "Saved (N)" button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleSmall(context),
              ),
            ),
            if (saved.isNotEmpty)
              InkWell(
                key: const Key('open_saved_recipients_btn'),
                onTap: _openSavedBottomSheet,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 15,
                        color: AppColors.burntCopper,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Saved (${saved.length})',
                        style: AppTextStyles.labelMedium(
                          context,
                          color: AppColors.burntCopper,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.burntCopper,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: context.rs(10)),

        // Phone Input + Clear + Mobile Contacts Picker Button
        TextFormField(
          key: widget.fieldKey,
          controller: widget.controller,
          focusNode: _focusNode,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
            LengthLimitingTextInputFormatter(15),
          ],
          onChanged: (val) {
            if (_activeContactName != null) {
              setState(() => _activeContactName = null);
              widget.onContactLabelChanged?.call(null);
            }
            final local = DynovasFormatters.toLocalNigerianPhone(val);
            if (local.length == 11) {
              final detected = detectNigerianNetwork(local);
              if (detected != null && detected != widget.selectedNetwork) {
                widget.onNetworkSelected(detected);
              }
            }
          },
          validator: DynovasFormatters.validateNigerianPhone,
          decoration: InputDecoration(
            hintText: widget.hintText,
            helperText: _activeContactName != null
                ? 'Contact: $_activeContactName • ${widget.selectedNetwork.label}'
                : '${widget.selectedNetwork.label} prefixes: ${widget.selectedNetwork.samplePrefixes}',
            prefixIcon: Icon(widget.prefixIcon, color: AppColors.richMahogany),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (query.isNotEmpty)
                  IconButton(
                    key: const Key('clear_phone_btn'),
                    tooltip: 'Clear number',
                    onPressed: () {
                      widget.controller.clear();
                      setState(() => _activeContactName = null);
                      widget.onContactLabelChanged?.call(null);
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: AppColors.textSecondary,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: AppColors.softCopperTint,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      key: const Key('pick_contact_btn'),
                      onTap: _pickingContact ? null : _pickFromMobileContacts,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: _pickingContact
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.burntCopper,
                                ),
                              )
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.contacts_rounded,
                                    size: 18,
                                    color: AppColors.burntCopper,
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Live Autocomplete Suggestion Dropdown (while typing / focused)
        if (showDropdown) ...[
          const SizedBox(height: 8),
          Container(
            key: const Key('recipient_autocomplete_dropdown'),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.warmBorder, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepEspresso.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < matches.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.hairlineBorder,
                    ),
                  _AutocompleteRecipientTile(
                    recipient: matches[i],
                    digitsHighlight: digitsQuery,
                    relativeTime: _relativeTime(matches[i].lastUsedAt),
                    onTap: () => _applyRecipient(
                      rawPhone: matches[i].phone,
                      network: matches[i].network,
                      contactName: matches[i].cleanLabel,
                    ),
                    onDelete: () => ref
                        .read(savedRecipientsProvider.notifier)
                        .removeRecipient(matches[i].phone),
                  ),
                ],
              ],
            ),
          ),
        ] else if (saved.isNotEmpty) ...[
          // Compact Horizontal Quick-Pick Chips (when not typing)
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: saved.length > 5 ? 5 : saved.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final rec = saved[index];
                final isSelected = digitsQuery == rec.phone;
                return InkWell(
                  key: Key('recent_chip_${rec.phone}'),
                  onTap: () => _applyRecipient(
                    rawPhone: rec.phone,
                    network: rec.network,
                    contactName: rec.cleanLabel,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.warmContainer
                          : AppColors.warmCream,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.burntCopper
                            : AppColors.warmBorder,
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NetworkCircleAvatar(network: rec.network, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          rec.cleanLabel != null
                              ? '${rec.cleanLabel} · ${rec.phone.substring(0, 4)}…${rec.phone.substring(8)}'
                              : DynovasFormatters.formatNigerianPhone(
                                  rec.phone,
                                ),
                          style: AppTextStyles.labelSmall(
                            context,
                            color: AppColors.deepEspresso,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _AutocompleteRecipientTile extends StatelessWidget {
  const _AutocompleteRecipientTile({
    required this.recipient,
    required this.digitsHighlight,
    required this.relativeTime,
    required this.onTap,
    required this.onDelete,
  });

  final SavedRecipient recipient;
  final String digitsHighlight;
  final String relativeTime;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  TextSpan _highlightedPhoneSpan(BuildContext context) {
    final formatted = DynovasFormatters.formatNigerianPhone(recipient.phone);
    final baseStyle = AppTextStyles.titleSmall(
      context,
      color: AppColors.deepEspresso,
    ).copyWith(fontWeight: FontWeight.w600);
    if (digitsHighlight.isEmpty) {
      return TextSpan(text: formatted, style: baseStyle);
    }

    final rawIdx = recipient.phone.indexOf(digitsHighlight);
    if (rawIdx < 0) {
      return TextSpan(text: formatted, style: baseStyle);
    }

    final spans = <TextSpan>[];
    var digitPos = 0;
    final endRawIdx = rawIdx + digitsHighlight.length;
    for (var i = 0; i < formatted.length; i++) {
      final ch = formatted[i];
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      final inMatch = isDigit && digitPos >= rawIdx && digitPos < endRawIdx;
      spans.add(
        TextSpan(
          text: ch,
          style: inMatch
              ? baseStyle.copyWith(
                  color: AppColors.burntCopper,
                  fontWeight: FontWeight.w800,
                )
              : baseStyle,
        ),
      );
      if (isDigit) digitPos++;
    }
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final subParts = <String>[
      if (recipient.cleanLabel != null) recipient.cleanLabel!,
      recipient.lastService,
      recipient.useCount > 1 ? 'Used ${recipient.useCount}x' : relativeTime,
    ];

    return InkWell(
      key: Key('autocomplete_item_${recipient.phone}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            NetworkCircleAvatar(network: recipient.network, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: _highlightedPhoneSpan(context),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall(
                      context,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.softCopperTint,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                recipient.network.label,
                style: AppTextStyles.labelSmall(
                  context,
                  color: AppColors.burntCopper,
                ).copyWith(fontWeight: FontWeight.w700, fontSize: 10.5),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              key: Key('delete_recipient_${recipient.phone}'),
              onTap: onDelete,
              borderRadius: BorderRadius.circular(999),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedRecipientsSheet extends ConsumerStatefulWidget {
  const _SavedRecipientsSheet({
    required this.onSelected,
    required this.onPickContact,
  });

  final ValueChanged<SavedRecipient> onSelected;
  final VoidCallback onPickContact;

  @override
  ConsumerState<_SavedRecipientsSheet> createState() =>
      _SavedRecipientsSheetState();
}

class _SavedRecipientsSheetState extends ConsumerState<_SavedRecipientsSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(savedRecipientsProvider);
    final q = _searchCtrl.text.trim().toLowerCase();
    final digits = DynovasFormatters.normalizePhone(q);
    final filtered = q.isEmpty
        ? all
        : all.where((r) {
            return (digits.isNotEmpty && r.phone.contains(digits)) ||
                (r.cleanLabel?.toLowerCase().contains(q) ?? false) ||
                r.network.label.toLowerCase().contains(q);
          }).toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saved Recipients',
                          style: AppTextStyles.titleMedium(
                            context,
                            color: AppColors.deepEspresso,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap a number to auto-fill phone & network',
                          style: AppTextStyles.labelSmall(
                            context,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.onPickContact,
                    icon: const Icon(Icons.contacts_rounded, size: 17),
                    label: const Text('Contacts'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search saved numbers or names...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: AppColors.warmCream,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.warmBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.warmBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'No saved phone numbers found.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall(
                      context,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: AppColors.hairlineBorder,
                    ),
                    itemBuilder: (context, index) {
                      final rec = filtered[index];
                      return _AutocompleteRecipientTile(
                        recipient: rec,
                        digitsHighlight: digits,
                        relativeTime: DynovasFormatters.shortDate(
                          rec.lastUsedAt,
                        ),
                        onTap: () => widget.onSelected(rec),
                        onDelete: () => ref
                            .read(savedRecipientsProvider.notifier)
                            .removeRecipient(rec.phone),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
