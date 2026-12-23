import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/offers_controller.dart';
import 'package:beldex_wallet/src/swap/util/utils.dart';
import 'package:flutter/material.dart';

const swapGreen = Color(0xff0BA70F);
const swapAccentBorder = Color(0xff00AD07);
const swapAccentText = Color(0xff20D030);

/// Colours of the swap screens in both themes.
class SwapColors {
  const SwapColors(this.dark);

  final bool dark;

  Color get background => dark ? const Color(0xff171720) : const Color(0xffF3F3F3);
  Color get card => dark ? const Color(0xff24242F) : Colors.white;
  Color get field => dark ? const Color(0xff333343) : const Color(0xffEBEBEB);
  Color get border => dark ? const Color(0xff484856) : const Color(0xffDADADA);
  Color get text => dark ? Colors.white : const Color(0xff060606);
  Color get muted => dark ? const Color(0xffAFAFBE) : const Color(0xff737373);
  Color get image => dark ? const Color(0xffffffff) : const Color(0xff16161D);
}

/// Logos are shown in their own colours.
Widget swapLogo(String? url, {double size = 24}) {
  if (url == null || url.isEmpty) {
    return Icon(Icons.currency_exchange, size: size, color: swapGreen);
  }
  final image = swapCoinImage(url, width: size, height: size);
  // swapCoinImage greys icons out; SwapSpace cards use the real colours.
  return image is ColorFiltered ? image.child! : image;
}

String coinAmount(double value) => toStringAsFixed(value.toString());

String capitalize(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

/// Rounded bottom sheet with a title and a close button.
Future<T?> showSwapSheet<T>({
  required BuildContext context,
  required SwapColors colors,
  required String title,
  required WidgetBuilder builder,
  Widget? trailing,
  double heightFactor = .85,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  backgroundColor: colors.background,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
  ),
  builder: (sheetContext) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * heightFactor,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 6, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: colors.text,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing,
                  IconButton(
                    icon: Icon(Icons.close, color: colors.muted),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            Expanded(child: builder(sheetContext)),
          ],
        ),
      ),
    ),
  ),
);

/// Green filled or outlined button spanning the width. [onPressed] null greys
/// it out.
Widget swapButton(
  SwapColors colors,
  String label,
  VoidCallback? onPressed, {
  bool outlined = false,
  // The 44 px "Primary" size from Figma. Outlined buttons always use it.
  bool compact = false,
}) {
  final small = outlined || compact;
  // The outlined button follows the "Secondary" SwapSpace button in Figma.
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(small ? 8 : 10),
  );
  final child = Text(
    label,
    style: TextStyle(
      fontSize: small ? 14 : 15,
      fontWeight: small ? FontWeight.w600 : FontWeight.w700,
    ),
  );
  return SizedBox(
    width: double.infinity,
    height: small ? 44 : 46,
    child: outlined
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              backgroundColor: swapAccentBorder.withAlpha(0x26),
              foregroundColor: swapAccentText,
              disabledBackgroundColor: Colors.transparent,
              side: BorderSide(
                color: onPressed == null ? colors.border : swapAccentBorder,
              ),
              shape: shape,
            ),
            child: child,
          )
        : ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: swapGreen,
              foregroundColor: Colors.white,
              disabledBackgroundColor: colors.field,
              shape: shape,
            ),
            child: child,
          ),
  );
}

/// "≈" is only used for floating offers; a fixed amount is exact.
String offerAmount(
  SwapspaceOffersController controller,
  ExchangeOffer offer,
) =>
    '${offer.fixed ? '' : '≈ '}${coinAmount(offer.toAmount)} '
    '${(controller.to.name ?? '').toUpperCase()}';

/// "~" is only used for floating offers; a fixed amount is exact.
String offerAmountWithoutCoin(
    SwapspaceOffersController controller,
    ExchangeOffer offer,
    ) =>
    '${offer.fixed ? '' : '~ '}${coinAmount(offer.toAmount)}';

String rateTypeLabel(BuildContext context, bool fixed) =>
    fixed ? tr(context).swap_fixed : tr(context).swap_float;
