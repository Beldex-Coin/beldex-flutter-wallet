import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tells the user the offer changed before payment. Returns true when they
/// choose the new offer. [canAccept] is false when there is none to choose.
Future<bool?> showOfferChangedDialog(
  BuildContext context, {
  required String body,
  required bool canAccept,
}) {
  final isDark =
      Provider.of<SettingsStore>(context, listen: false).isDarkTheme;
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      surfaceTintColor: Colors.transparent,
      backgroundColor: isDark ? Color(0xff272733) : Color(0xffffffff),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      title: Text(
        tr(context).swap_offer_changed,
        textAlign: TextAlign.center,
        style: TextStyle(
          backgroundColor: Colors.transparent,
          color: isDark ? Colors.white : Colors.black,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      content: Text(
        body,
        textAlign: TextAlign.center,
        style: TextStyle(
          backgroundColor: Colors.transparent,
          color: isDark ? Colors.white : Color(0xff222222),
          fontSize: 15,
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: _offerDialogButton(
                label: tr(context).cancel,
                background: isDark ? Color(0xff383848) : Color(0xffE8E8E8),
                textColor: isDark ? Color(0xff93939B) : Color(0xff222222),
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ),
            if (canAccept) ...[
              SizedBox(width: 10),
              Expanded(
                child: _offerDialogButton(
                  label: tr(context).swap_use_new_offer,
                  background: Color(0xff0BA70F),
                  textColor: Colors.white,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

Widget _offerDialogButton({
  required String label,
  required Color background,
  required Color textColor,
  required VoidCallback onPressed,
}) {
  return ElevatedButton(
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: background,
      padding: EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 12),
      minimumSize: Size(0, 36),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        backgroundColor: Colors.transparent,
        color: textColor,
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
